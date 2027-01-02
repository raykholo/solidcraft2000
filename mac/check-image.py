#!/usr/bin/env python3
"""Checks what's in the mounted disk image: check-image.py <mounted folder> <version>.
check-image.sh mounts it and runs this. Every missing thing is said, then it fails."""
import os
import plistlib
import sys
from pathlib import Path

from ds_store import DSStore

root, version = Path(sys.argv[1]), sys.argv[2]
NAME = "SolidCraft 2000.app"
bad = 0


def check(ok, what):
    global bad
    print(("  ok   " if ok else "  FAIL ") + what)
    bad += not ok


here = {p.name for p in root.iterdir()}
seen = sorted(n for n in here if not n.startswith("."))
check(seen == ["Applications", NAME], f"only the app and Applications in sight: {seen}")
link = root / "Applications"
check(link.is_symlink() and os.readlink(link) == "/Applications", "Applications is a link to /Applications")
volume_icon = root / ".VolumeIcon.icns"
check(volume_icon.is_file() and volume_icon.read_bytes()[:4] == b"icns", "the volume's icon")
pictures = [p for p in root.iterdir() if p.name.startswith(".background")]
check(len(pictures) == 1 and pictures[0].stat().st_size > 20000, f"the background picture: {[p.name for p in pictures]}")

store = root / ".DS_Store"
check(store.is_file(), "the window's layout (.DS_Store)")
if store.is_file():
    with DSStore.open(str(store), "r") as d:
        entries = {(e.filename, e.code.decode() if isinstance(e.code, bytes) else e.code): e.value for e in d}
    view = entries.get((".", "icvp"), {})
    window = entries.get((".", "bwsp"), {})
    check(view.get("backgroundType") == 2 and bool(view.get("backgroundImageAlias")), "the layout points at the picture")
    check(view.get("iconSize") == 128, f"big icons: {view.get('iconSize')}")
    check(window.get("ShowSidebar") is False and window.get("ShowToolbar") is False, "no sidebar, and no toolbar")
    check("660, 458" in str(window.get("WindowBounds")), f"the window's size: {window.get('WindowBounds')}")
    check((NAME, "Iloc") in entries and ("Applications", "Iloc") in entries, "both icons have their places")

app = root / NAME / "Contents"
info = plistlib.loads((app / "Info.plist").read_bytes()) if (app / "Info.plist").is_file() else {}
check(info.get("CFBundleShortVersionString") == version, f"the app says version {info.get('CFBundleShortVersionString')}")
check(info.get("CFBundleIdentifier") == "io.github.raykholo.solidcraft2000", "the app's identifier")
check(info.get("NSHighResolutionCapable") is True, "sharp on a sharp screen")
types = {t for d in info.get("CFBundleDocumentTypes", []) for t in d["LSItemContentTypes"]}
named = {t["UTTypeIdentifier"]: t["UTTypeTagSpecification"]["public.filename-extension"]
         for t in info.get("UTExportedTypeDeclarations", [])}
check(sorted(x for t in types for x in named.get(t, [])) == ["sc2", "sc98"], "opens .sc2 and .sc98")
check((app / "Resources/SolidCraft2000.icns").is_file(), "the app's icon")
check((app / "Resources/LICENSE").is_file() and (app / "Resources/NOTICE").is_file(), "the license")
check((app / "Resources/Samples/Filleted Plate.sc2").is_file(), "the sample parts")
sys.exit(1 if bad else 0)
