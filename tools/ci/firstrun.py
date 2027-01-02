"""SolidCraft 2000 as somebody meets it: first start, all defaults, errors,
updates, dark mode, and the next start. With a picture of each.

    python tools/ci/firstrun.py out/SolidCraft2000.exe shots

Everything runs, also after something fails, and then it fails with a list.
"""
import os
from pathlib import Path
import shutil
import struct
import subprocess
import sys
import tempfile
import time
import traceback
import winreg

from PIL import Image, ImageChops, ImageGrab, ImageStat

import desk

EXE, OUT = Path(sys.argv[1]).resolve(), Path(sys.argv[2])
OUT.mkdir(parents=True, exist_ok=True)
ROOT = Path(__file__).resolve().parents[2]
SETTINGS = r"Software\VB and VBA Program Settings\SolidCraft 2000"
VERSION = ".".join(line.split("=")[1].strip() for line in (ROOT / "src/SolidCraft2000.vbp").read_text().splitlines()
                   if line.startswith(("MajorVer=", "MinorVer=", "RevisionVer=")))
DOCUMENTS = Path(desk.reg(winreg.HKEY_CURRENT_USER, r"Software\Microsoft\Windows\CurrentVersion\Explorer\Shell Folders",
                          "Personal") or Path.home() / "Documents")
WORK = Path(tempfile.mkdtemp(prefix="sc2k-"))
log = open(OUT / "firstrun.log", "w", encoding="utf-8")
problems = []


def check(ok, what):
    print(("ok   " if ok else "FAIL ") + what, flush=True)
    if not ok:
        problems.append(what)
    return ok


def save(image, name):
    image.save(OUT / f"{name}.png")
    print(f"picture {name}.png", flush=True)


def start(*args, **env):
    return desk.Remote(EXE, *args, env=env, log=log)


def forget_settings():
    """As on an account that has never seen the program."""
    def delete(path):
        try:
            with winreg.OpenKey(winreg.HKEY_CURRENT_USER, path, 0, winreg.KEY_ALL_ACCESS) as k:
                while True:
                    try:
                        delete(path + "\\" + winreg.EnumKey(k, 0))
                    except OSError:
                        break
            winreg.DeleteKey(winreg.HKEY_CURRENT_USER, path)
        except FileNotFoundError:
            pass
    delete(SETTINGS)


def work_area():
    r = desk.wintypes.RECT()
    desk.user32.SystemParametersInfoW(0x30, 0, desk.ctypes.byref(r), 0)  # SPI_GETWORKAREA
    return r.left, r.top, r.right, r.bottom


def on_screen(hwnd):
    # 8 pixels: the invisible border, which a window that fills the screen has outside it
    x0, y0, x1, y1 = desk.rect_of(hwnd)
    a0, b0, a1, b1 = work_area()
    return x0 >= a0 - 8 and y0 >= b0 - 8 and x1 <= a1 + 8 and y1 <= b1 + 8


def brightness(image):
    return ImageStat.Stat(image.convert("L")).mean[0]


def new_block(app):
    """New part, and every default until there's a block."""
    # the button itself: "click New part" would find the toolbar's first
    desk.press(desk.child(app.main(), "New part"))
    check(app.until("This part is empty") != "", "New part opens an empty part")
    app.do("key r", "key enter", "wait 500")
    if "Cal, the caliper" in app.look():
        app.do("click Just draw the box without help")
    app.do("key e", "key enter", "wait 500")
    check("| Extrude1 |" in app.look(), "the defaults of Sketch and Extrude make a block")


# ---- the tests ----

def the_exe():
    data = EXE.read_bytes()
    pe = struct.unpack_from("<I", data, 0x3C)[0]
    check(struct.unpack_from("<H", data, pe + 24 + 68)[0] == 2, "the EXE is a window program: no console can flash up")
    check(b'level="asInvoker"' in data, "the EXE's manifest asks for no administrator")
    r = subprocess.run([str(EXE), "/UPDATETEST"], timeout=30)
    check(r.returncode == 0, "version numbers compare as they should (/UPDATETEST)")


def first_start():
    forget_settings()
    before = set(DOCUMENTS.glob("*")) if DOCUMENTS.exists() else set()
    app = start()
    try:
        seen = app.until("start page")
        check("button [New part]" in seen and "button [Open a sample part]" in seen,
              "the first screen offers New part and Open a sample part")
        check("Message box" not in seen and "on top" not in seen, "the first start asks nothing")
        main = app.main()
        x0, y0, x1, y1 = desk.rect_of(main)
        check(x1 - x0 > y1 - y0 and on_screen(main), f"the window is landscape and fits the screen ({x1 - x0} x {y1 - y0})")
        save(desk.picture(main), "windows-first-screen")
        icons(app, main)

        new_block(app)
        app.do("key ctrl+s", "wait 1500", "key enter", "wait 1000")
        seen = app.look()
        check("Status bar: Saved " in seen, "Save works with every default")
        app.do("menu File > Show all items", "wait 800", "key escape", "key escape")
        app.do("menu File > Export for Rapid Prototyping", "wait 1500", "key enter", "wait 1000")
        check("triangles to" in app.look(), "Export works with every default")
        app.do("key enter", "wait 500")
        new = set(DOCUMENTS.glob("*")) - before
        parts = [p for p in new if p.suffix.lower() == ".sc2"]
        stls = [p for p in new if p.suffix.lower() == ".stl"]
        check(len(parts) == 1 and parts[0].stat().st_size == 8648, f"one .sc2 in Documents ({[p.name for p in parts]})")
        # a box is 12 triangles: an 80-byte header, the count, and 50 bytes each
        check(len(stls) == 1 and stls[0].stat().st_size == 84 + 12 * 50, f"one .stl of a box in Documents ({[p.name for p in stls]})")
        save(desk.picture(app.main()), "windows-defaults-work")

        # the same again, next to the first one: still every default
        app.do("key ctrl+n", "key r", "key enter", "key ctrl+s", "wait 1500", "key enter", "wait 1000")
        check("Status bar: Saved " in app.look(), "a second part saves with every default too")
    finally:
        app.quit()


def icons(app, main):
    """Our own icon on the window: compared with the .ico, pixel by pixel."""
    ico = Image.open(ROOT / "src/SolidCraft2000.ico")
    for size in (16, 32):
        shown = desk.icon_picture(main, size)
        ico.size = (size, size)
        own = ico.convert("RGBA")
        want = Image.new("RGB", own.size, "white")
        want.paste(own, (0, 0), own)
        differ = ImageStat.Stat(ImageChops.difference(shown, want).convert("L")).mean[0] if shown else 255
        check(differ < 8, f"the window has SolidCraft 2000's own {size} x {size} icon (difference {differ:.1f} of 255)")
    app.do("menu Help > About SolidCraft 2000", "wait 500")
    seen = app.look()
    for words in (f"Version {VERSION}", "MIT License", "SolidCraft 2000 and SolidCraft 98 contributors",
                  "SolidCraft 2000 is a parody. It is not affiliated with SolidCraft.",
                  "Your parts stay on this computer. Once a day SolidCraft 2000 asks GitHub for the newest version number, "
                  "and sends nothing else."):
        check(words in seen, f"About says: {words}")
    about = desk.picture(app.window("About SolidCraft 2000"))
    save(about, "windows-about")
    window = desk.picture(main)
    pictures = {"window": window.crop((0, 0, 420, 90)), "About": about}
    tray = desk.find(class_name="Shell_TrayWnd")
    if check(tray is not None, "there is a taskbar to take a picture of"):
        pictures["taskbar"] = ImageGrab.grab(desk.rect_of(tray))
    save(desk.sheet(pictures, 1), "windows-icon")
    app.do("key enter", "wait 300")


def sample():
    app = start()
    try:
        app.do("click Open a sample part", "wait 800")
        seen = app.look()
        check("| Hole3 |" in seen and "Rebuild error" not in seen, "Open a sample part opens a part that builds")
        save(desk.picture(app.main()), "windows-sample")
    finally:
        app.quit()


def trouble(path, words, name=None):
    """Starts with a file that can't be opened: the message, and its buttons."""
    p = subprocess.Popen([str(EXE), str(path)])
    try:
        box = desk.wait_for(lambda: desk.find(pid=p.pid, button="Choose another part..."), f"the message about {path}", 30)
        time.sleep(0.5)
        texts = [desk.content(c) for c in desk.windows(box)]
        check(str(path) in texts, f"the message names {path}")
        if name:
            save(desk.picture(box), name)
        desk.press(desk.child(box, "Close"))
        desk.wait_for(lambda: desk.find(pid=p.pid, button="Open a sample part"), "the start page after the message", 20)
        check(True, f"{words}: after the message, the start page")
    finally:
        p.kill()
        p.wait()


def errors():
    trouble(WORK / "Lids" / "Lid.sc2", "a folder that's gone", "windows-error")
    fake = WORK / "Notes.sc2"
    fake.write_text("This is a letter and not a part. " * 20)
    trouble(fake, "a file that isn't a part")
    half = WORK / "Half.sc2"
    half.write_bytes((ROOT / "samples/Filleted Plate.sc2").read_bytes()[:3000])
    trouble(half, "half a part")


def folder_gone():
    """The folder goes while its part is open: Save says so, and helps."""
    folder = WORK / "Stick"
    folder.mkdir()
    shutil.copy(ROOT / "samples/Filleted Plate.sc2", folder / "Lid.sc2")
    app = start(folder / "Lid.sc2")
    try:
        check("Lid" in app.look(), "the part named on the command line opened")
        shutil.rmtree(folder)
        app.do("key ctrl+s", "wait 500")
        seen = app.look()
        check(str(folder / "Lid.sc2") in seen and 'The folder "Stick" in that path isn\'t there.' in seen,
              "Save names the file and the folder that's gone")
        save(desk.picture(desk.find(pid=app.pid, button="Choose another folder...")), "windows-error-save")
        app.do("click Choose another folder", "wait 1500", "key enter", "wait 1000")
        check("Status bar: Saved " in app.look(), "Choose another folder... saves it there")
    finally:
        app.quit()


def update():
    news = {"SC2000_UPDATE_TEST": "v9.10.0"}
    forget_settings()
    app = start(**news)
    try:
        seen = app.until("SolidCraft Update")
        check(f"SolidCraft 2000 9.10.0 is ready. You have {VERSION}." in seen and "[Get it]" in seen and "[Later]" in seen,
              "a newer version is announced by itself")
        check("(ticked)" in seen and "Look for a new version once a day" in seen, "the daily checkbox is on")
        check(bool(desk.user32.IsWindowEnabled(app.main())), "the main window isn't blocked by it")
        save(desk.picture(app.window("SolidCraft Update")), "windows-update")
        app.do("click Later", "wait 300")
        check("SolidCraft Update" not in app.look().split("Menu bar")[0], "Later closes it")
    finally:
        app.quit()

    app = start(**news)
    try:
        app.say("wait 8000")
        check("is ready. You have" not in app.look(), "it asks once a day, not at every start")
    finally:
        app.quit()

    app = start(SC2000_UPDATE_TEST="v1.2")
    try:
        app.do("menu Help > SolidCraft Update", "wait 1000")
        check("This is the newest version." in app.look(), "asked by hand, an older release is no news")
        app.do("click Look for a new version once a day", "wait 300", "click Close")
        check(desk.reg(winreg.HKEY_CURRENT_USER, SETTINGS + r"\Update", "Daily") == "0", "the checkbox turns the daily question off")
    finally:
        app.quit()

    forget_settings()
    app = start(SC2000_UPDATE_TEST="offline")
    try:
        app.say("wait 8000")
        check("could not reach" not in app.look(), "without a network the daily question is silent")
        app.do("menu Help > SolidCraft Update", "wait 1000")
        seen = app.look()
        check("SolidCraft 2000 could not reach GitHub, so it does not know whether there is a newer version." in seen
              and "[Try again]" in seen and "[Close]" in seen, "without a network, asked by hand, it says so")
    finally:
        app.quit()

    # once for real. GitHub may refuse a busy CI machine, so either answer will
    # do, but there has to be one, and the window mustn't freeze meanwhile
    app = start()
    try:
        app.do("menu Help > SolidCraft Update")
        began = time.monotonic()
        app.look()
        check(time.monotonic() - began < 3, "the window answers while GitHub is asked")
        end, seen = time.monotonic() + 45, ""
        while time.monotonic() < end and not any(w in seen for w in ("newest version.", "is ready.", "could not reach")):
            time.sleep(0.5)
            seen = app.look()
        answer = next((w for w in ("newest version.", "is ready.", "could not reach") if w in seen), None)
        check(answer is not None, f"GitHub itself: {answer}")
    finally:
        app.quit()


def dark():
    desk.set_theme(dark=True)
    try:
        app = start()
        try:
            pictures = {"start page": desk.picture(app.main())}
            new_block(app)
            app.do("key h", "wait 500")
            dialog = desk.picture(app.window("Hole on top face of Extrude1"))
            pictures["dialog"] = dialog
            check(brightness(dialog) > 150, "a dialog keeps its light face in dark mode")
            check(dialog.convert("L").getextrema()[0] < 60, "...with dark text on it")
            app.do("key enter", "wait 500")
            pictures["part"] = desk.picture(app.main())
            check(brightness(pictures["part"]) > 150, "the main window keeps its light face in dark mode")
            pictures["the taskbar at the time"], light = desk.taskbar()
            check(light < 100, f"Windows itself is dark (taskbar brightness {light})")
            save(desk.sheet(pictures, 1), "windows-dark")
        finally:
            app.quit()
    finally:
        desk.set_theme(dark=False)


def place():
    forget_settings()
    app = start()
    main = app.main()
    desk.user32.ShowWindow(main, 9)          # SW_RESTORE: a small screen starts maximized
    time.sleep(0.5)
    desk.user32.MoveWindow(main, 90, 60, 820, 560, True)
    time.sleep(0.5)
    want = desk.rect_of(main)
    desk.user32.PostMessageW(main, 0x0010, 0, 0)  # WM_CLOSE
    check(app.ended(), "closing the window ends the program")
    app = start()
    got = desk.rect_of(app.main())
    check(got == want, f"the next start has the same size and place ({want}, then {got})")
    app.quit()

    desk.reg_set(winreg.HKEY_CURRENT_USER, SETTINGS + r"\Window", "Place", "9000,9000,9800,9500,0")
    app = start()
    check(on_screen(app.main()), f"never off the screen ({desk.rect_of(app.main())})")
    # closing with something unsaved asks, and No ends the program
    app.do("key r", "key enter", "wait 500")
    desk.user32.PostMessageW(app.main(), 0x0010, 0, 0)
    check(app.until("Save changes to") != "", "closing with unsaved changes asks")
    app.do("click Cancel", "wait 500")
    check("| Sketch1 |" in app.look(), "Cancel keeps the part")
    desk.user32.PostMessageW(app.main(), 0x0010, 0, 0)
    app.until("Save changes to")
    try:
        app.say("click No")
    except OSError:
        pass                                 # it may be gone before it can answer
    check(app.ended(), "No closes without saving")


for test in (the_exe, first_start, sample, errors, folder_gone, update, dark, place):
    print(f"--- {test.__name__}", flush=True)
    try:
        test()
    except Exception as e:
        traceback.print_exc()
        problems.append(f"{test.__name__}: {e}")
        ImageGrab.grab().save(OUT / f"failed-{test.__name__}.png")
        subprocess.run(["taskkill", "/F", "/IM", EXE.name], capture_output=True)
log.close()
shutil.rmtree(WORK, ignore_errors=True)
for name in ("first-screen", "defaults-work", "icon", "about", "update", "error", "dark"):
    check((OUT / f"windows-{name}.png").exists(), f"windows-{name}.png is there")
if problems:
    print("PROBLEMS:\n  " + "\n  ".join(problems))
    sys.exit(1)
print("first run OK")
