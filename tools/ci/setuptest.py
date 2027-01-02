"""Tests SolidCraft 2000 Setup on the CI runner, with pictures of its pages.

    python tools/ci/setuptest.py out/SolidCraft2000-1.3.0-windows-setup.exe old/SolidCraft2000-1.2.0-setup.exe shots

1. No administrator: Setup's manifest says asInvoker, and a silent install
   works with the token of somebody who isn't one. Everything lands under the
   person's own profile and registry. The program opens a part named on its
   command line, and a double-click on a .sc2 opens it.
2. Setup asks to close a running SolidCraft 2000.
3. The whole wizard over the installed version, twice: in light mode, then in
   dark mode.
4. The uninstaller takes its own things away, and leaves the person's parts.
5. Upgrades over the released 1.2.0, which was installed for everybody: a
   silent one, and one through the wizard. One entry is left in Installed apps,
   the settings are kept, and the program starts. While 1.2.0 is running (there
   may be a part in it that isn't saved), Setup asks to close it, and a silent
   Setup stops and changes nothing.
6. When the old version can't be removed, the new one is installed anyway.

Everything runs, also after something fails, and then it fails with a list.
"""
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import time
import traceback
import winreg

from PIL import ImageGrab

import desk

SETUP, OLD, OUT = Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve(), Path(sys.argv[3])
OUT.mkdir(parents=True, exist_ok=True)
VERSION = SETUP.name.split("-")[1]
HOME = Path(os.environ["LOCALAPPDATA"]) / "Programs" / "SolidCraft 2000"
EXE = HOME / "SolidCraft2000.exe"
ENTRY = r"Software\Microsoft\Windows\CurrentVersion\Uninstall\{35AA5046-47F5-439D-B345-B854C4B941AF}_is1"
OPTIONS = r"Software\VB and VBA Program Settings\SolidCraft 2000\Options"
HKCU, HKLM = winreg.HKEY_CURRENT_USER, winreg.HKEY_LOCAL_MACHINE
VIEW32, VIEW64 = winreg.KEY_WOW64_32KEY, winreg.KEY_WOW64_64KEY
QUIET = ["/VERYSILENT", "/SUPPRESSMSGBOXES", "/NORESTART"]
# not mkdtemp: its folder is closed to the normal user of no_administrator
WORK = Path(tempfile.gettempdir()) / f"sc2k-setup-{os.getpid()}"
WORK.mkdir()
problems = []


def check(ok, what):
    print(("ok   " if ok else "FAIL ") + what, flush=True)
    if not ok:
        problems.append(what)
    return ok


def save(image, name):
    image.save(OUT / f"{name}.png")
    print(f"picture {name}.png", flush=True)


def entries():
    """SolidCraft 2000 in Installed apps: [(where, version)]."""
    found = []
    for where, root, view in (("everybody, 32-bit", HKLM, VIEW32), ("everybody, 64-bit", HKLM, VIEW64), ("this person", HKCU, 0)):
        version = desk.reg(root, ENTRY, "DisplayVersion", view)
        if version:
            found.append((where, version))
    return found


def stop_programs():
    for name in ("SolidCraft2000.exe", "notepad.exe"):
        subprocess.run(["taskkill", "/F", "/IM", name], capture_output=True)
    time.sleep(1)


def gone(path, seconds=60):
    end = time.monotonic() + seconds
    while path.exists() and time.monotonic() < end:
        time.sleep(0.5)
    return not path.exists()


def uninstall():
    """The uninstaller goes on from a copy of itself in %TEMP%, so wait for the file to go."""
    r = subprocess.run([str(HOME / "unins000.exe"), *QUIET], timeout=120)
    check(r.returncode == 0 and gone(HOME / "unins000.exe"), "the uninstaller runs to its end")
    time.sleep(1)


def starts(part, title):
    """The installed program opens this part."""
    app = desk.Remote(EXE, part)
    try:
        seen = app.look()
        check(title in seen and "Rebuild error" not in seen, f"the installed program opens {part.name}")
        app.do("menu Help > About SolidCraft 2000", "wait 500")
        check(f"Version {VERSION}" in app.look(), f"...and is version {VERSION}")
        app.do("key enter", "wait 300")
        return desk.picture(app.main())
    finally:
        app.quit()


# ---- the wizard ----

def wizard():
    return desk.find(class_name="TWizardForm")


def control(text):
    return desk.child(wizard(), text)


def page(text, timeout=60):
    desk.wait_for(lambda: control(text), f"the page {text!r}", timeout)
    time.sleep(0.2)
    return desk.picture(wizard())


def click(text):
    desk.press(desk.wait_for(lambda: (c if (c := control(text)) and desk.user32.IsWindowEnabled(c) else None), f"the button {text!r}"))


def through_wizard(*options, older=False):
    """Every page with every default, and a picture of each: {name: picture}."""
    p = subprocess.Popen([str(SETUP), "/NORESTART", f"/LOG={OUT / 'wizard.log'}", *options])
    pages = {"Welcome": page("Next >")}
    click("Next >")
    if older:
        pages["Older version"] = page("An older version is installed")
        click("Next >")
    page("I accept the agreement")
    click("I accept the agreement")
    desk.wait_for(lambda: desk.user32.SendMessageW(control("I accept the agreement"), 0x00F0, 0, 0) == 1, "the accepted license")
    pages["License"] = desk.picture(wizard())
    click("Next >")
    for name, heading in (("Information", "Information"), ("Folder", "Select Destination Location"),
                          ("Components", "Select Components"), ("Start menu", "Select Start Menu Folder"),
                          ("Tasks", "Select Additional Tasks")):
        pages[name] = page(heading)
        click("Next >")
    pages["Ready"] = page("Ready to Install")
    click("Install")
    # Setup is asleep while it says this, so a picture of the screen, not of its window
    desk.wait_for(lambda: control("Registering fillets..."), "the page Installing", 60)
    time.sleep(0.2)
    pages["Installing"] = ImageGrab.grab(desk.rect_of(wizard()))
    pages["Read me"] = page("Information", timeout=180)     # InfoAfterFile
    click("Next >")
    pages["Finish"] = page("Finish")
    click("Finish")                                         # with "Launch SolidCraft 2000" ticked, as it is
    check(p.wait(timeout=60) == 0, "the wizard ends well")
    return pages


# ---- the tests ----

def no_administrator():
    data = SETUP.read_bytes()
    check(b'level="asInvoker"' in data and b'level="requireAdministrator"' not in data and b'level="highestAvailable"' not in data,
          "Setup's manifest asks for no administrator")
    here = WORK / "setup.exe"
    shutil.copy(SETUP, here)
    code = desk.run_as_normal_user([here, *QUIET, "/COMPONENTS=program,samples,stability", "/TASKS=assoc,assoc98,desktopicon",
                                    f"/LOG={WORK / 'setup.log'}"])
    if (WORK / "setup.log").exists():
        shutil.copy(WORK / "setup.log", OUT / "setup.log")
    check(code == 0, f"a silent install works for a normal user (exit code {code})")
    check(EXE.exists(), f"the program is in {HOME}")
    check((HOME / "Samples" / "Filleted Plate.sc2").exists(), "the samples are there")
    check((HOME / "README.TXT").exists() and (HOME / "LICENSE.TXT").exists(), "README.TXT and LICENSE.TXT are there")
    check(entries() == [("this person", VERSION)], f"one entry in Installed apps, for this person ({entries()})")
    classes = "Software\\Classes\\"
    check(desk.reg(HKCU, classes + ".sc2") == "SolidCraft2000.Part", ".sc2 is a SolidCraft 2000 Part")
    command = desk.reg(HKCU, classes + r"SolidCraft2000.Part\shell\open\command") or ""
    check(str(EXE).lower() in command.lower() and '"%1"' in command, f".sc2 opens with the installed program ({command})")
    check(desk.reg(HKCU, classes + ".sc98") == "SolidCraft2000.Part98", ".sc98 opens in SolidCraft 2000 too")
    check(desk.reg(HKLM, classes + ".sc2") is None, "nothing is registered for everybody")
    check(desk.reg(HKCU, OPTIONS, "StabilityPack") == "1", "the Stability Pack setting is on")
    starts(HOME / "Samples" / "Filleted Plate.sc2", "Filleted Plate")
    # ...and from a double-click, through the file type
    os.startfile(str(HOME / "Samples" / "Sheet Metal Tray.sc2"))
    try:
        desk.wait_for(lambda: desk.find("SolidCraft 2000"), "the window after a double-click", 30)
        check(True, "a double-click on a .sc2 starts the program")
        time.sleep(4)
        ImageGrab.grab().save(OUT / "screen-double-click.png")
    finally:
        stop_programs()


def question(words):
    """Setup's message box with these words in it, once it's there."""
    def asked():
        return next((w for w in desk.windows() if desk.user32.IsWindowVisible(w) and desk.caption(w, True) == "#32770"
                     and any(words in desk.content(c) for c in desk.windows(w))), None)
    return desk.wait_for(asked, f"Setup's question: {words}", 30)


def asks_to_close():
    app = desk.Remote(EXE)
    try:
        setup = subprocess.Popen([str(SETUP)])
        box = question("SolidCraft 2000 is currently running")
        check(True, "Setup asks to close a running SolidCraft 2000")
        desk.press(desk.child(box, "Cancel"))
        setup.wait(timeout=30)
        check(app.process.poll() is None, "Cancel leaves it running")
    finally:
        app.quit()


def both_themes():
    desk.reg_set(HKCU, OPTIONS, "StabilityPack", "0")
    for dark in (False, True):
        desk.set_theme(dark)
        try:
            pages = through_wizard()
            pages["The taskbar at the time"], light = desk.taskbar()
        finally:
            desk.set_theme(False)
        check((light < 100) == dark, f"Windows itself is {'dark' if dark else 'light'} (taskbar brightness {light})")
        desk.wait_for(lambda: desk.find("SolidCraft 2000"), "the program, started from the last page", 30)
        check(True, "the last page starts the program")
        stop_programs()
        for i, (name, image) in enumerate(pages.items(), 1):
            if not dark:
                save(image, f"setup-{i:02}-{name.lower().replace(' ', '-')}")
        save(desk.sheet(pages), "windows-installer-" + ("dark" if dark else "light"))
    check(entries() == [("this person", VERSION)], f"installed over itself: still one entry ({entries()})")


def uninstalls():
    mine = [HOME / "My Lid.sc2", HOME / "Samples" / "My Box.sc2"]
    for part in mine:
        shutil.copy(HOME / "Samples" / "Filleted Plate.sc2", part)
    uninstall()
    check(all(part.exists() for part in mine), "the uninstaller leaves the person's own parts")
    left = [p for p in HOME.rglob("*") if p.is_file() and p not in mine]
    check(not left, f"...and nothing of its own ({[p.name for p in left]})")
    check(entries() == [], "the entry in Installed apps is gone")
    for key in (r"Software\Classes\.sc2", r"Software\Classes\SolidCraft2000.Part", r"Software\Classes\.sc98",
                r"Software\Classes\SolidCraft2000.Part98"):
        check(desk.reg(HKCU, key) is None, f"{key} is gone")
    check(desk.reg(HKCU, OPTIONS, "StabilityPack") is None, "the settings are gone")
    shutil.rmtree(HOME)


def install_old():
    r = subprocess.run([str(OLD), *QUIET, "/COMPONENTS=program,samples,stability", "/TASKS=assoc"], timeout=120)
    folder = Path(desk.reg(HKLM, ENTRY, "InstallLocation", VIEW32) or "nowhere")
    check(r.returncode == 0 and (folder / "SolidCraft2000.exe").exists() and entries() == [("everybody, 32-bit", "1.2.0")],
          f"1.2.0 is installed for everybody, in {folder}")
    desk.reg_set(HKCU, OPTIONS, "Changed", "yes")     # a setting of the person's own
    return folder


def upgraded(folder):
    check(gone(folder / "SolidCraft2000.exe", 5), "the old version's files are gone")
    check(entries() == [("this person", VERSION)], f"one entry is left in Installed apps, the new one ({entries()})")
    check(desk.reg(HKCU, OPTIONS, "StabilityPack") == "1" and desk.reg(HKCU, OPTIONS, "Changed") == "yes", "the settings are kept")
    check(desk.reg(HKCU, r"Software\Classes\.sc2") == "SolidCraft2000.Part", ".sc2 opens in the new version")


def upgrade_silent():
    folder = install_old()
    old = subprocess.Popen([str(folder / "SolidCraft2000.exe")])
    desk.wait_for(lambda: desk.find("SolidCraft 2000", old.pid), "the window of 1.2.0", 30)
    time.sleep(6)                                    # its splash screen
    # without the Stability Pack: the setting has to come from the old version
    command = [str(SETUP), *QUIET, "/COMPONENTS=program,samples", "/TASKS=assoc"]
    r = subprocess.run([*command, f"/LOG={OUT / 'upgrade-running.log'}"], timeout=240)
    check(r.returncode != 0 and old.poll() is None, f"a silent upgrade stops while 1.2.0 is running, and leaves it running (exit code {r.returncode})")
    check((folder / "SolidCraft2000.exe").exists() and not EXE.exists() and entries() == [("everybody, 32-bit", "1.2.0")],
          f"...and changes nothing ({entries()})")
    setup = subprocess.Popen([str(SETUP)])
    box = question("SolidCraft 2000 1.2.0 is running")
    save(desk.picture(box), "setup-close-first")
    desk.press(desk.child(box, "Cancel"))
    setup.wait(timeout=30)
    check(old.poll() is None and not EXE.exists(), "the wizard asks to close 1.2.0, and Cancel leaves it running")
    setup = subprocess.Popen([str(SETUP)])
    box = question("SolidCraft 2000 1.2.0 is running")
    old.kill()
    old.wait()
    desk.press(desk.child(box, "Retry"))
    check(bool(page("Next >")), "once 1.2.0 is closed, Retry goes on to the wizard")
    subprocess.run(["taskkill", "/F", "/T", "/PID", str(setup.pid)], capture_output=True)
    setup.wait(timeout=30)
    r = subprocess.run([*command, f"/LOG={OUT / 'upgrade-silent.log'}"], timeout=240)
    check(r.returncode == 0, f"a silent upgrade works (exit code {r.returncode})")
    upgraded(folder)
    uninstall()


def upgrade_wizard():
    folder = install_old()
    pages = through_wizard(older=True)
    stop_programs()
    upgraded(folder)
    window = starts(HOME / "Samples" / "Filleted Plate.sc2", "Filleted Plate")
    save(desk.sheet({"Setup finds 1.2.0": pages["Older version"], "Ready": pages["Ready"],
                     "Finish": pages["Finish"], "The upgraded program": window}, 2), "windows-upgrade")
    uninstall()


def old_stays():
    """An entry for everybody whose uninstaller doesn't run: as when the person says No."""
    desk.reg_set(HKLM, ENTRY, "UninstallString", r'"C:\Gone\unins000.exe"', VIEW32)
    desk.reg_set(HKLM, ENTRY, "DisplayVersion", "1.2.0", VIEW32)
    try:
        log = OUT / "old-stays.log"
        r = subprocess.run([str(SETUP), *QUIET, f"/LOG={log}"], timeout=120)
        check(r.returncode == 0 and EXE.exists(), "when the old version can't be removed, the new one is installed anyway")
        check("is still in the list of installed programs" in log.read_text(encoding="utf-8-sig", errors="replace"),
              "...and Setup says that the old one is still there")
        uninstall()
    finally:
        try:
            winreg.DeleteKeyEx(HKLM, ENTRY, VIEW32, 0)
        except FileNotFoundError:
            pass    # a Setup run by an administrator, as here, takes this entry away itself


for test in (no_administrator, asks_to_close, both_themes, uninstalls, upgrade_silent, upgrade_wizard, old_stays):
    print(f"--- {test.__name__}", flush=True)
    try:
        test()
    except Exception as e:
        traceback.print_exc()
        problems.append(f"{test.__name__}: {e}")
        ImageGrab.grab().save(OUT / f"failed-{test.__name__}.png")
        stop_programs()
        for name in (SETUP.stem + ".tmp", SETUP.name, "setup.tmp"):
            subprocess.run(["taskkill", "/F", "/IM", name], capture_output=True)
shutil.rmtree(WORK, ignore_errors=True)
for name in ("installer-light", "installer-dark", "upgrade"):
    check((OUT / f"windows-{name}.png").exists(), f"windows-{name}.png is there")
if problems:
    print("PROBLEMS:\n  " + "\n  ".join(problems))
    sys.exit(1)
print("setup test OK")
