"""What firstrun.py and setuptest.py need from Windows:

* find windows and press their buttons
* take a picture of one window
* set Windows to light or dark
* talk to SolidCraft 2000's remote control
* run a program without administrator rights

Stdlib and Pillow.
"""
import ctypes
from ctypes import wintypes
import os
import socket
import struct
import subprocess
import time
import winreg

from PIL import Image, ImageDraw, ImageGrab, ImageStat

user32 = ctypes.WinDLL("user32", use_last_error=True)
gdi32 = ctypes.WinDLL("gdi32", use_last_error=True)
advapi32 = ctypes.WinDLL("advapi32", use_last_error=True)
kernel32 = ctypes.WinDLL("kernel32", use_last_error=True)
dwmapi = ctypes.WinDLL("dwmapi")
CALLBACK = ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
P = ctypes.POINTER
LRESULT = ctypes.c_ssize_t
# Pointer-sized handles, declared: CI runs 64-bit Python.
for dll, name, args, result in [
    (user32, "EnumWindows", [CALLBACK, wintypes.LPARAM], wintypes.BOOL),
    (user32, "EnumChildWindows", [wintypes.HWND, CALLBACK, wintypes.LPARAM], wintypes.BOOL),
    (user32, "IsWindowVisible", [wintypes.HWND], wintypes.BOOL),
    (user32, "IsWindowEnabled", [wintypes.HWND], wintypes.BOOL),
    (user32, "GetClassNameW", [wintypes.HWND, wintypes.LPWSTR, ctypes.c_int], ctypes.c_int),
    (user32, "GetWindowTextW", [wintypes.HWND, wintypes.LPWSTR, ctypes.c_int], ctypes.c_int),
    (user32, "GetWindowThreadProcessId", [wintypes.HWND, P(wintypes.DWORD)], wintypes.DWORD),
    (user32, "GetWindowRect", [wintypes.HWND, P(wintypes.RECT)], wintypes.BOOL),
    (user32, "MoveWindow", [wintypes.HWND] + [ctypes.c_int] * 4 + [wintypes.BOOL], wintypes.BOOL),
    (user32, "ShowWindow", [wintypes.HWND, ctypes.c_int], wintypes.BOOL),
    (user32, "GetDC", [wintypes.HWND], wintypes.HDC),
    (user32, "ReleaseDC", [wintypes.HWND, wintypes.HDC], ctypes.c_int),
    (user32, "PrintWindow", [wintypes.HWND, wintypes.HDC, wintypes.UINT], wintypes.BOOL),
    (user32, "DrawIconEx", [wintypes.HDC, ctypes.c_int, ctypes.c_int, wintypes.HANDLE, ctypes.c_int, ctypes.c_int,
                            wintypes.UINT, wintypes.HANDLE, wintypes.UINT], wintypes.BOOL),
    (user32, "PostMessageW", [wintypes.HWND, wintypes.UINT, wintypes.WPARAM, wintypes.LPARAM], wintypes.BOOL),
    (user32, "SendMessageW", [wintypes.HWND, wintypes.UINT, wintypes.WPARAM, wintypes.LPARAM], LRESULT),
    (gdi32, "CreateCompatibleDC", [wintypes.HDC], wintypes.HDC),
    (gdi32, "CreateCompatibleBitmap", [wintypes.HDC, ctypes.c_int, ctypes.c_int], wintypes.HBITMAP),
    (gdi32, "SelectObject", [wintypes.HDC, wintypes.HANDLE], wintypes.HANDLE),
    (gdi32, "DeleteObject", [wintypes.HANDLE], wintypes.BOOL),
    (gdi32, "DeleteDC", [wintypes.HDC], wintypes.BOOL),
    (gdi32, "PatBlt", [wintypes.HDC] + [ctypes.c_int] * 4 + [wintypes.DWORD], wintypes.BOOL),
    (gdi32, "GetDIBits", [wintypes.HDC, wintypes.HBITMAP, wintypes.UINT, wintypes.UINT,
                          ctypes.c_void_p, ctypes.c_void_p, wintypes.UINT], ctypes.c_int),
    (kernel32, "CloseHandle", [wintypes.HANDLE], wintypes.BOOL),
    (kernel32, "WaitForSingleObject", [wintypes.HANDLE, wintypes.DWORD], wintypes.DWORD),
    (kernel32, "GetExitCodeProcess", [wintypes.HANDLE, P(wintypes.DWORD)], wintypes.BOOL),
    (dwmapi, "DwmGetWindowAttribute", [wintypes.HWND, wintypes.DWORD, ctypes.c_void_p, wintypes.DWORD], ctypes.c_long),
]:
    fn = getattr(dll, name)
    fn.argtypes, fn.restype = args, result
user32.SetProcessDPIAware()


# ---- windows ----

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


def content(hwnd):
    """The text in a text box of another program, which GetWindowText doesn't give."""
    buf = ctypes.create_unicode_buffer(4096)
    user32.SendMessageW(hwnd, 0x000D, len(buf), ctypes.addressof(buf))      # WM_GETTEXT
    return buf.value


def rect_of(hwnd):
    r = wintypes.RECT()
    user32.GetWindowRect(hwnd, ctypes.byref(r))
    return r.left, r.top, r.right, r.bottom


def pid_of(hwnd):
    pid = wintypes.DWORD()
    user32.GetWindowThreadProcessId(hwnd, ctypes.byref(pid))
    return pid.value


def child(hwnd, text):
    """The visible control with this caption."""
    return next((c for c in windows(hwnd) if user32.IsWindowVisible(c) and caption(c) == text), None) if hwnd else None


def find(title=None, pid=None, button=None, class_name=None):
    """A visible top-level window by its title, its program, or a button in it."""
    for hwnd in windows():
        if not user32.IsWindowVisible(hwnd):
            continue
        x0, y0, x1, y1 = rect_of(hwnd)
        if x1 <= x0 or y1 <= y0:
            continue
        if ((title is None or caption(hwnd) == title) and (pid is None or pid_of(hwnd) == pid)
                and (class_name is None or caption(hwnd, True) == class_name)
                and (button is None or child(hwnd, button))):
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


def press(button):
    # Posted, so the other program can keep working while we take pictures.
    if not user32.PostMessageW(button, 0x00F5, 0, 0):  # BM_CLICK
        raise ctypes.WinError(ctypes.get_last_error())


# ---- pictures ----

def _bitmap(width, height, draw):
    """What draw(dc) paints, as a picture."""
    screen = user32.GetDC(None)
    mem = gdi32.CreateCompatibleDC(screen)
    bitmap = gdi32.CreateCompatibleBitmap(screen, width, height)
    old = gdi32.SelectObject(mem, bitmap)
    try:
        draw(mem)
        gdi32.SelectObject(mem, old)
        # BITMAPINFOHEADER: top-down, 32-bit uncompressed BGRX pixels.
        info = ctypes.create_string_buffer(struct.pack("<IiiHHIIiiII", 40, width, -height, 1, 32, 0, 0, 0, 0, 0, 0))
        pixels = ctypes.create_string_buffer(width * height * 4)
        if gdi32.GetDIBits(mem, bitmap, 0, height, pixels, info, 0) != height:
            raise ctypes.WinError(ctypes.get_last_error())
        return Image.frombytes("RGB", (width, height), pixels.raw, "raw", "BGRX")
    finally:
        gdi32.SelectObject(mem, old)
        gdi32.DeleteObject(bitmap)
        gdi32.DeleteDC(mem)
        user32.ReleaseDC(None, screen)


def picture(hwnd):
    """One window and nothing else. The invisible border of Windows 10 is cut off."""
    x0, y0, x1, y1 = rect_of(hwnd)

    def draw(dc):
        if not user32.PrintWindow(hwnd, dc, 2):  # PW_RENDERFULLCONTENT
            raise ctypes.WinError(ctypes.get_last_error())

    image = _bitmap(x1 - x0, y1 - y0, draw)
    seen = wintypes.RECT()
    if dwmapi.DwmGetWindowAttribute(hwnd, 9, ctypes.byref(seen), ctypes.sizeof(seen)) == 0:
        box = (max(seen.left - x0, 0), max(seen.top - y0, 0), min(seen.right - x0, x1 - x0), min(seen.bottom - y0, y1 - y0))
        if box[2] > box[0] and box[3] > box[1]:
            image = image.crop(box)
    return image


def icon_picture(hwnd, size):
    """The icon a window shows, on white, or None. size is 16 or 32."""
    icon = user32.SendMessageW(hwnd, 0x007F, 0 if size == 16 else 1, 0)  # WM_GETICON
    if not icon:
        return None

    def draw(dc):
        gdi32.PatBlt(dc, 0, 0, size, size, 0x00FF0062)  # WHITENESS
        user32.DrawIconEx(dc, 0, 0, icon, size, size, 0, None, 3)

    return _bitmap(size, size, draw)


def sheet(pictures, columns=3, background="#3A6EA5"):
    """A contact sheet: {name: picture}, each with its name above it."""
    if not pictures:
        raise RuntimeError("no pictures for the contact sheet")
    w = max(p.width for p in pictures.values()) + 16
    h = max(p.height for p in pictures.values()) + 34
    rows = -(-len(pictures) // columns)
    page = Image.new("RGB", (w * min(columns, len(pictures)) + 16, h * rows + 16), background)
    draw = ImageDraw.Draw(page)
    for i, (name, p) in enumerate(pictures.items()):
        x, y = 16 + i % columns * w, 12 + i // columns * h
        draw.text((x, y), name, fill="white")
        page.paste(p, (x, y + 16))
    return page


# ---- settings ----

def reg(root, path, name="", view=0):
    try:
        with winreg.OpenKey(root, path, 0, winreg.KEY_READ | view) as k:
            return winreg.QueryValueEx(k, name)[0]
    except OSError:
        return None


def reg_set(root, path, name, value, view=0):
    with winreg.CreateKeyEx(root, path, 0, winreg.KEY_WRITE | view) as k:
        winreg.SetValueEx(k, name, 0, winreg.REG_DWORD if isinstance(value, int) else winreg.REG_SZ, value)


def set_theme(dark):
    """Windows' own light or dark setting. The taskbar follows it."""
    path = r"Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"
    for name in ("AppsUseLightTheme", "SystemUsesLightTheme"):
        reg_set(winreg.HKEY_CURRENT_USER, path, name, 0 if dark else 1)
    text = ctypes.create_unicode_buffer("ImmersiveColorSet")
    user32.SendMessageTimeoutW(wintypes.HWND(0xFFFF), 0x001A, 0, text, 2, 2000, None)  # WM_SETTINGCHANGE
    time.sleep(1)


def taskbar(width=480):
    """The right end of the taskbar, and how bright it is (0 to 255). It follows
    the theme, so it shows which one a picture was taken in."""
    left, top, right, bottom = rect_of(find(class_name="Shell_TrayWnd"))
    image = ImageGrab.grab((max(left, right - width), top, right, bottom)).convert("RGB")
    return image, ImageStat.Stat(image.convert("L")).median[0]


# ---- SolidCraft 2000 under the remote control ----

class Remote:
    """SolidCraft 2000 started with /REMOTE, and its answers."""

    def __init__(self, exe, *args, env=None, log=None):
        self.log = log
        self.process = subprocess.Popen([str(exe), "/REMOTE", *map(str, args)], env={**os.environ, **(env or {})})
        self.pid, self.buf = self.process.pid, b""
        for _ in range(90):
            try:
                self.socket = socket.create_connection(("127.0.0.1", 9898), timeout=60)
                break
            except OSError:
                if self.process.poll() is not None:
                    raise RuntimeError("SolidCraft 2000 ended before it answered on port 9898")
                time.sleep(0.5)
        else:
            self.process.kill()
            raise RuntimeError("SolidCraft 2000 never answered on port 9898")
        self.say("wait 1000")                # the splash goes

    def say(self, command):
        self.socket.sendall(command.encode("latin-1") + b"\r\n")
        lines = []
        while True:
            while b"\n" not in self.buf:
                chunk = self.socket.recv(4096)
                if not chunk:
                    raise OSError("the connection closed")
                self.buf += chunk
            raw, self.buf = self.buf.split(b"\n", 1)
            line = raw.decode("latin-1").rstrip("\r")
            if line == ".":
                break
            lines.append(line)
        text = "\n".join(lines)
        if self.log:
            self.log.write(f"> {command}\n{text}\n\n")
            self.log.flush()
        return text

    def do(self, *commands):
        for command in commands:
            answer = self.say(command)
            if answer.lower().startswith("error"):
                raise RuntimeError(f"{command}: {answer.splitlines()[0]}")

    def look(self):
        return self.say("look")

    def until(self, text, timeout=15):
        """Looks until this is on the screen, and returns all of it, or "" if it never is."""
        end = time.monotonic() + timeout
        while time.monotonic() < end:
            seen = self.look()
            if text in seen:
                return seen
            time.sleep(0.3)
        return ""

    def window(self, title="SolidCraft 2000"):
        return wait_for(lambda: find(title, self.pid), f"the window {title!r}", 15)

    def main(self):
        """The main window: the biggest one the program has."""
        def area(hwnd):
            x0, y0, x1, y1 = rect_of(hwnd)
            return (x1 - x0) * (y1 - y0)
        mine = [w for w in windows() if user32.IsWindowVisible(w) and pid_of(w) == self.pid]
        if not mine:
            raise RuntimeError("SolidCraft 2000 has no window")
        return max(mine, key=area)

    def quit(self):
        """At once, nothing saved."""
        try:
            self.say("quit")
        except OSError:
            pass
        self.ended()

    def ended(self, timeout=20):
        """True if the program is over by itself; stops it if not."""
        try:
            self.process.wait(timeout=timeout)
            return True
        except subprocess.TimeoutExpired:
            self.process.kill()
            self.process.wait()
            return False
        finally:
            self.socket.close()


# ---- without administrator rights ----

class STARTUPINFO(ctypes.Structure):
    _fields_ = [("cb", wintypes.DWORD), ("reserved", wintypes.LPWSTR), ("desktop", wintypes.LPWSTR),
                ("title", wintypes.LPWSTR), ("x", wintypes.DWORD), ("y", wintypes.DWORD), ("w", wintypes.DWORD),
                ("h", wintypes.DWORD), ("cw", wintypes.DWORD), ("ch", wintypes.DWORD), ("fill", wintypes.DWORD),
                ("flags", wintypes.DWORD), ("show", wintypes.WORD), ("reserved2n", wintypes.WORD),
                ("reserved2", ctypes.c_void_p), ("stdin", wintypes.HANDLE), ("stdout", wintypes.HANDLE),
                ("stderr", wintypes.HANDLE)]


class PROCESS_INFORMATION(ctypes.Structure):
    _fields_ = [("process", wintypes.HANDLE), ("thread", wintypes.HANDLE),
                ("pid", wintypes.DWORD), ("tid", wintypes.DWORD)]


def run_as_normal_user(command, timeout=120):
    """Runs a command with the token of somebody who isn't an administrator
    (Windows' "normal user" safer level), and returns its exit code."""
    level, token = wintypes.HANDLE(), wintypes.HANDLE()
    fail = lambda: ctypes.WinError(ctypes.get_last_error())
    if not advapi32.SaferCreateLevel(2, 0x20000, 1, ctypes.byref(level), None):  # user scope, normal user
        raise fail()
    if not advapi32.SaferComputeTokenFromLevel(level, None, ctypes.byref(token), 0, None):
        raise fail()
    start, info = STARTUPINFO(), PROCESS_INFORMATION()
    start.cb = ctypes.sizeof(start)
    line = ctypes.create_unicode_buffer(subprocess.list2cmdline(map(str, command)))
    if not advapi32.CreateProcessAsUserW(token, None, line, None, None, False, 0, None, None,
                                         ctypes.byref(start), ctypes.byref(info)):
        raise fail()
    code = wintypes.DWORD()
    done = kernel32.WaitForSingleObject(info.process, int(timeout * 1000)) == 0
    kernel32.GetExitCodeProcess(info.process, ctypes.byref(code))
    for handle in (info.process, info.thread, token):
        kernel32.CloseHandle(handle)
    advapi32.SaferCloseLevel(level)
    if not done:
        raise RuntimeError(f"{command[0]} didn't finish in {timeout} s")
    return code.value
