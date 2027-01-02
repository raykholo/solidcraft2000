# The Linux packages

A `.deb` and an AppImage of [the FreeBASIC edition](../freebasic/README.md), for
64-bit PCs and 64-bit ARM. GitHub makes them on every change
(`.github/workflows/editions.yml`): the artifact `linux-downloads` has every
Linux download and `SHA256SUMS-linux.txt`, and running the workflow by hand with
a release tag attaches them to that release.

| File | What it does |
|---|---|
| `version.sh` | Prints the version, which is written once, in `../freebasic/src/version.bi` |
| `tree.sh` | Lays out the installed program: what both packages have in common. A missing icon, sample, or license stops it |
| `deb.sh` | Makes `solidcraft2000_<version>_<arch>.deb`, with what it needs worked out by `dpkg-shlibdeps` |
| `appimage.sh` | Makes `SolidCraft2000-<version>-linux-<arch>.AppImage` and its `.zsync` file, with pinned tools |
| `appimage-loader/` | The small program every AppImage starts with: `loader.sh` gets one exact version of it, its licenses, and its source. The folder works on its own, so other programs can use a copy |
| `check.sh` | Checks the menu entry, the AppStream file, the file types, the icons, and the packages |
| `share/` | The menu entry, the file types, the AppStream file, the manual page, and the copyright file |
| `icons/mkicons.py` | Draws the icons, each size for itself. `--check` fails if the committed ones aren't what it draws |
| `ci/desktop-test.sh` | Uses the packages on a small desktop the way a person would, and takes the pictures |

## Making them

With `../freebasic/build.sh` done, on Ubuntu 22.04 with `dpkg-dev`, `zsync`,
`file`, and `curl`:

```
bash linux/deb.sh freebasic/build/sc2000 out
bash linux/appimage.sh freebasic/build/sc2000 out
bash linux/check.sh freebasic/build/sc2000 out
```

Both packages are made on the kind of computer they're for. An AppImage starts
with the AppImage project's loader, a separate program
(`appimage-loader/NOTICE.txt`). Nothing else is bundled: our program needs libX11 and the C library, which the system has.
`curl` (SolidCraft Update) and `xdg-open` (its Get it button) are used if
they're there.

## Trying them out

`ci/desktop-test.sh` runs as root in a fresh container, after `ci/deps.sh`:

```
podman run --rm --init --device /dev/fuse --cap-add SYS_ADMIN -v "$PWD":/r:z -w /r ubuntu:24.04 \
  bash -c 'bash linux/ci/deps.sh && bash linux/ci/desktop-test.sh out older pictures'
```

`older` holds a `.deb` with a lower version, for the upgrade: the same program,
renumbered by `ci/older.sh`.

The update data in the AppImage points at the newest release here, so an
AppImage updater finds the next version by itself. Installed from a `.deb`, the
new one is installed over the old one. Both keep the settings.
