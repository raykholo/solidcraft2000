"""Tests SolidCraft 2000 Setup on the CI runner, with screenshots.

    python tools/ci/setuptest.py out/SolidCraft2000-1.2.0-setup.exe shots

1. The complete wizard install, with window-only screenshots of every page.
2. A silent Custom install with everything: the files, the .sc2 and .sc98
   file types, and the Stability Pack setting.
3. The installed program opens a part named on its command line (through
   the remote control, to check it), and a double-click on a .sc2 opens it
   (a screenshot).
4. A silent uninstall takes the files, the file types, and the setting away.

Fails if any of it doesn't happen.
"""
import ctypes
from ctypes import wintypes
import os
import socket
import subprocess
import sys
import time
import winreg
from pathlib import Path

from PIL import Image, ImageGrab

SETUP, OUT = Path(sys.argv[1]).resolve(), Path(sys.argv[2])
OUT.mkdir(parents=True, exist_ok=True)
DIR = Path(r"C:\SC2K Test")
problems = []
user32 = ctypes.windll.user32


# Declare pointer-sized handles explicitly: CI runs 64-bit Python.
gdi32 = ctypes.windll.gdi32
CALLBACK = ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
for dll, name, args, result in [
    (user32, "EnumWindows", [CALLBACK, wintypes.LPARAM], wintypes.BOOL),
    (user32, "EnumChildWindows", [wintypes.HWND, CALLBACK, wintypes.LPARAM], wintypes.BOOL),
    (user32, "IsWindowVisible", [wintypes.HWND], wintypes.BOOL),
    (user32, "IsWindowEnabled", [wintypes.HWND], wintypes.BOOL),
    (user32, "GetClassNameW", [wintypes.HWND, wintypes.LPWSTR, ctypes.c_int], ctypes.c_int),
    (user32, "GetWindowTextW", [wintypes.HWND, wintypes.LPWSTR, ctypes.c_int], ctypes.c_int),
    (user32, "GetWindowRect", [wintypes.HWND, ctypes.POINTER(wintypes.RECT)], wintypes.BOOL),
    (user32, "GetDC", [wintypes.HWND], wintypes.HDC),
    (user32, "ReleaseDC", [wintypes.HWND, wintypes.HDC], ctypes.c_int),
    (user32, "PrintWindow", [wintypes.HWND, wintypes.HDC, wintypes.UINT], wintypes.BOOL),
    (user32, "PostMessageW", [wintypes.HWND, wintypes.UINT, wintypes.WPARAM, wintypes.LPARAM], wintypes.BOOL),
    (user32, "SendMessageW", [wintypes.HWND, wintypes.UINT, wintypes.WPARAM, wintypes.LPARAM], wintypes.LPARAM),
    (gdi32, "CreateCompatibleDC", [wintypes.HDC], wintypes.HDC),
    (gdi32, "CreateCompatibleBitmap", [wintypes.HDC, ctypes.c_int, ctypes.c_int], wintypes.HBITMAP),
    (gdi32, "SelectObject", [wintypes.HDC, wintypes.HANDLE], wintypes.HANDLE),
    (gdi32, "DeleteObject", [wintypes.HANDLE], wintypes.BOOL),
    (gdi32, "DeleteDC", [wintypes.HDC], wintypes.BOOL),
    (gdi32, "GetDIBits", [wintypes.HDC, wintypes.HBITMAP, wintypes.UINT, wintypes.UINT,
                          ctypes.c_void_p, ctypes.c_void_p, wintypes.UINT], ctypes.c_int),
]:
    fn = getattr(dll, name)
    fn.argtypes, fn.restype = args, result
user32.SetProcessDPIAware()


def windows(parent=None):
    found = []

    @CALLBACK
    def collect(hwnd, unused):
        found.append(hwnd)
        return True

    if parent is None:
        user32.EnumWindows(collect, 0)
    else:
        user32.EnumChildWindows(parent, collect, 0)
    return found


def caption(hwnd, class_name=False):
    buf = ctypes.create_unicode_buffer(2048)
    fn = user32.GetClassNameW if class_name else user32.GetWindowTextW
    fn(hwnd, buf, len(buf))
    return buf.value.replace("&", "")


def wizard():
    for hwnd in windows():
        rect = wintypes.RECT()
        user32.GetWindowRect(hwnd, ctypes.byref(rect))
        if (caption(hwnd, True) == "TWizardForm" and user32.IsWindowVisible(hwnd)
                and rect.right > rect.left and rect.bottom > rect.top):
            return hwnd
    return None


def wait_for(predicate, description, timeout=60):
    until = time.monotonic() + timeout
    while time.monotonic() < until:
        value = predicate()
        if value:
            return value
        time.sleep(0.1)
    raise RuntimeError("Timed out waiting for " + description)


def control(text):
    hwnd = wizard()
    return next((child for child in windows(hwnd) if user32.IsWindowVisible(child)
                 and caption(child) == text), None) if hwnd else None


def page(text, timeout=60):
    wait_for(lambda: control(text), text, timeout)


def click(text):
    child = wait_for(lambda: (h if (h := control(text)) and user32.IsWindowEnabled(h)
                             else None), "enabled " + text)
    # Post the click so Install can keep processing while we capture progress.
    if not user32.PostMessageW(child, 0x00F5, 0, 0):  # BM_CLICK
        raise ctypes.WinError()


def shot(name, hwnd=None):
    screen_name = name.replace("setup-", "screen-", 1)
    ImageGrab.grab().save(OUT / f"{screen_name}.png")
    if hwnd is not None:
        rect = wintypes.RECT()
        if not user32.GetWindowRect(hwnd, ctypes.byref(rect)):
            raise ctypes.WinError()
        width, height = rect.right - rect.left, rect.bottom - rect.top
        dc = user32.GetDC(hwnd)
        mem = gdi32.CreateCompatibleDC(dc)
        bitmap = gdi32.CreateCompatibleBitmap(dc, width, height)
        old = gdi32.SelectObject(mem, bitmap)
        try:
            if not user32.PrintWindow(hwnd, mem, 2):  # PW_RENDERFULLCONTENT
                raise ctypes.WinError()
            gdi32.SelectObject(mem, old)
            # BITMAPINFOHEADER: top-down, 32-bit uncompressed BGRX pixels.
            import struct
            info = ctypes.create_string_buffer(struct.pack(
                "<IiiHHIIiiII", 40, width, -height, 1, 32, 0, 0, 0, 0, 0, 0))
            pixels = ctypes.create_string_buffer(width * height * 4)
            if gdi32.GetDIBits(mem, bitmap, 0, height, pixels, info, 0) != height:
                raise ctypes.WinError()
            window = Image.frombytes("RGB", (width, height), pixels.raw, "raw", "BGRX")
            canvas = Image.new("RGB", (width + 32, height + 32), "#3A6EA5")
            canvas.paste(window, (16, 16))
            canvas.save(OUT / f"{name}.png")
        finally:
            gdi32.SelectObject(mem, old)
            gdi32.DeleteObject(bitmap)
            gdi32.DeleteDC(mem)
            user32.ReleaseDC(hwnd, dc)
    print(f"screenshot {name if hwnd else screen_name}.png", flush=True)


def check(ok, what):
    print(("ok   " if ok else "FAIL ") + what, flush=True)
    if not ok:
        problems.append(what)


def reg(root, path, name=""):
    try:
        with winreg.OpenKey(root, path) as k:
            return winreg.QueryValueEx(k, name)[0]
    except OSError:
        return None


# 1. Install through every wizard page, retaining a separate silent-install check.
install_options = [f"/DIR={DIR}", "/COMPONENTS=program,samples,stability",
                   "/TASKS=assoc,assoc98,desktopicon", "/NORESTART"]
p = subprocess.Popen([str(SETUP), *install_options, f"/LOG={OUT / 'wizard.log'}"])
page("Next >")
shot("setup-01-welcome", wizard())
click("Next >")
page("I accept the agreement")
click("I accept the agreement")
wait_for(lambda: user32.SendMessageW(control("I accept the agreement"),
                                    0x00F0, 0, 0) == 1, "accepted licence")
shot("setup-02-licence", wizard())
click("Next >")
for name, heading in [
    ("03-information", "Information"),
    ("04-folder", "Select Destination Location"),
    ("05-components", "Select Components"),
    ("06-start-menu-folder", "Select Start Menu Folder"),
    ("07-tasks", "Select Additional Tasks"),
    ("08-ready", "Ready to Install"),
]:
    page(heading)
    shot("setup-" + name, wizard())
    if name != "08-ready":
        click("Next >")
click("Install")
page("Installing")
shot("setup-09-installing", wizard())
# InfoAfterFile adds a second Information page after installation.
page("Information", timeout=300)
click("Next >")
page("Finish")
# Prevent post-install application/readme windows from disturbing later checks.
for text in ("Launch SolidCraft 2000", "View README.TXT"):
    child = control(text)
    if child and user32.SendMessageW(child, 0x00F0, 0, 0) == 1:
        click(text)
        wait_for(lambda: user32.SendMessageW(child, 0x00F0, 0, 0) == 0,
                 "unchecked " + text)
shot("setup-10-finish", wizard())
click("Finish")
check(p.wait(timeout=30) == 0, "wizard install exits 0")
# Inno's postinstall run list may launch the program on Finish. Close that
# instance before the independent command-line/remote-control checks below.
subprocess.run(["taskkill", "/F", "/IM", "SolidCraft2000.exe"], capture_output=True)

# 2. a silent Custom install, everything ticked
r = subprocess.run([str(SETUP), "/VERYSILENT", "/SUPPRESSMSGBOXES", "/NORESTART", f"/DIR={DIR}",
                    "/COMPONENTS=program,samples,stability", "/TASKS=assoc,assoc98,desktopicon",
                    f"/LOG={OUT / 'setup.log'}"], timeout=300)
check(r.returncode == 0, f"silent install exits 0 (got {r.returncode})")
exe = DIR / "SolidCraft2000.exe"
check(exe.exists(), "SolidCraft2000.exe installed")
check((DIR / "Samples" / "Filleted Plate.sc2").exists(), "the samples installed")
check((DIR / "README.TXT").exists() and (DIR / "LICENSE.TXT").exists(), "README.TXT and LICENSE.TXT installed")
check(reg(winreg.HKEY_CLASSES_ROOT, ".sc2") == "SolidCraft2000.Part", ".sc2 is a SolidCraft 2000 Part")
cmd = reg(winreg.HKEY_CLASSES_ROOT, r"SolidCraft2000.Part\shell\open\command") or ""
check(str(exe).lower() in cmd.lower() and '"%1"' in cmd, f".sc2 opens with the installed EXE ({cmd})")
check(reg(winreg.HKEY_CLASSES_ROOT, ".sc98") == "SolidCraft2000.Part98", ".sc98 opens in SolidCraft 2000 too")
check(reg(winreg.HKEY_CURRENT_USER, r"Software\VB and VBA Program Settings\SolidCraft 2000\Options",
          "StabilityPack") == "1", "the Stability Pack setting is on")

# 3. the installed program opens a part named on its command line
part = DIR / "Samples" / "Filleted Plate.sc2"
p = subprocess.Popen([str(exe), "/REMOTE", str(part)])
s = None
for _ in range(60):
    try:
        s = socket.create_connection(("127.0.0.1", 9898), timeout=60)
        break
    except OSError:
        time.sleep(1)
if s is None:
    check(False, "the installed program answers on port 9898")
else:
    buf = b""

    def say(c):
        global buf
        s.sendall(c.encode("latin-1") + b"\r\n")
        lines = []
        while True:
            while b"\n" not in buf:
                buf += s.recv(4096)
            raw, buf = buf.split(b"\n", 1)
            line = raw.decode("latin-1").rstrip("\r")
            if line == ".":
                return "\n".join(lines)
            lines.append(line)

    say("wait 4000")
    t = say("look")
    (OUT / "setup-open.log").write_text(t, encoding="utf-8")
    shot("setup-6-opened")
    check("Filleted Plate" in t and "Rebuild error" not in t, "the part named on the command line opened")
    try:
        say("quit")
    except OSError:
        pass
    s.close()
try:
    p.wait(timeout=30)
except subprocess.TimeoutExpired:
    p.kill()
    p.wait()

# ...and from a double-click, through the file type
os.startfile(str(DIR / "Samples" / "Sheet Metal Tray.sc2"))
time.sleep(12)
shot("setup-7-double-click")
subprocess.run(["taskkill", "/F", "/IM", "SolidCraft2000.exe"], capture_output=True)
time.sleep(2)

# 4. a silent uninstall leaves nothing behind
r = subprocess.run([str(DIR / "unins000.exe"), "/VERYSILENT", "/SUPPRESSMSGBOXES", "/NORESTART"], timeout=120)
for _ in range(60):                  # the uninstaller runs on from a copy in %TEMP%
    if not exe.exists():
        break
    time.sleep(1)
time.sleep(2)
check(not exe.exists(), "the uninstaller removed SolidCraft2000.exe")
check(reg(winreg.HKEY_CLASSES_ROOT, ".sc2") is None, "the uninstaller removed the .sc2 file type")
check(reg(winreg.HKEY_CLASSES_ROOT, "SolidCraft2000.Part") is None, "the uninstaller removed SolidCraft2000.Part")
check(reg(winreg.HKEY_CURRENT_USER, r"Software\VB and VBA Program Settings\SolidCraft 2000\Options",
          "StabilityPack") is None, "the uninstaller removed the Stability Pack setting")

if problems:
    print("PROBLEMS:\n  " + "\n  ".join(problems))
    sys.exit(1)
print("setup test OK")
