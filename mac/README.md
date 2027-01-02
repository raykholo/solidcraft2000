# SolidCraft 2000 for the Mac

The [Delphi Edition](../delphi/README.md) as a Mac app: one
`SolidCraft 2000.app` for both Apple silicon and Intel, in a disk image. It needs
macOS 11 or newer. Everything here is what goes around the program. The program itself is in
`delphi/`.

To install it, open `SolidCraft2000-1.3.0-macos-universal.dmg` and drag
SolidCraft 2000 to Applications. The app is signed ad hoc, without an Apple
account, so the first time macOS asks: open it once, then System Settings >
Privacy & Security > Open Anyway.

Parts go in Documents, or where you say. The settings are in
`~/Library/Application Support/SolidCraft 2000/SolidCraft2000.ini`.

## What's here

| | |
|---|---|
| `tools.sh` | gets Free Pascal 3.2.4 and Lazarus 4.8, checked by SHA-256 |
| `compile.sh` | compiles the program for one chip, and runs the core test on it |
| `bundle.sh`, `Info.plist.in` | joins both into the app, with its icon, samples, and license, and signs it |
| `image.sh`, `dmg-settings.py` | makes the disk image with `dmgbuild` (MIT), which needs no screen |
| `check-image.sh`, `check-image.py` | mounts the image and checks what's in it |
| `cask.sh`, `solidcraft2000.rb` | the Homebrew cask |
| `look.sh` | installs the app on a throwaway Mac, uses it, and takes pictures |
| `art/` | the icon and the image's background, and `draw.py`, which draws them |

## Build it

On a Mac with Xcode's command line tools. The program is compiled once for each
chip, and either kind of Mac can do both, but only tests the one it can run:

    mac/tools.sh build/tools
    mac/compile.sh aarch64 build/tools
    mac/compile.sh x86_64 build/tools
    mac/bundle.sh
    python3 -m pip install --require-hashes -r mac/requirements.txt
    mac/image.sh
    mac/check-image.sh
    mac/cask.sh

Everything lands in `build/mac`. A picture, a size of the icon, or a piece of the
window's layout that's missing stops the build. There is no plain window to fall
back on.

GitHub does the same in `.github/workflows/mac.yml`, on both kinds of Mac. It
fails if the two don't write the same `.sc2`, `.stl`, and `.DXF` files, byte for
byte. Then `look.sh` starts the app on a Mac that has never seen it. Its pictures
are in the `mac-pictures` artifact: look at them before a release.
