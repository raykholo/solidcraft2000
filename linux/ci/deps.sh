#!/bin/bash
# What linux/ci/desktop-test.sh needs: a small desktop on a virtual screen.
set -e
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq --no-install-recommends xvfb openbox obconf lxpanel lxmenu-data lxde-icon-theme pcmanfm gvfs dbus-x11 \
  xdotool wmctrl x11-utils x11-xserver-utils imagemagick fonts-dejavu-core libglib2.0-bin xdg-utils \
  shared-mime-info desktop-file-utils hicolor-icon-theme curl ca-certificates fuse3 file procps python3 > /tmp/deps.log 2>&1 || { tail -20 /tmp/deps.log; exit 1; }
