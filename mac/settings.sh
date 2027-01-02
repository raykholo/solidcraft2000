# What the Mac scripts share. Source it. Everything is built in build/mac.
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
MAC=$ROOT/mac
OUT=${OUT:-$ROOT/build/mac}
NAME="SolidCraft 2000"
EXE=SolidCraft2000
ID=io.github.raykholo.solidcraft2000
MINIMUM=11.0                                    # macOS 11, the first one on Apple silicon
VERSION=$(tr -d "'[:space:]" < "$ROOT/delphi/src/version.inc")   # the one place it's written down
APP="$OUT/$NAME.app"
DMG="$OUT/SolidCraft2000-$VERSION-macos-universal.dmg"
VOLUME="$NAME $VERSION"
die() { echo "FAILED: $*" >&2; exit 1; }
[[ $VERSION =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "version.inc says '$VERSION', which isn't a version number"
