"""The disk image's window, for dmgbuild (MIT). It writes the window's layout
itself: no Finder, no screen. image.sh runs it.

The numbers match mac/art/draw.py: the icons stand where the arrow points. The
window is 660 x 430 points inside, and its last 44 are empty, because Finder's
path bar covers the bottom for people who have it on."""
import os

app = os.environ["SC_APP"]
name = os.path.basename(app)

format = "UDZO"
compression_level = 9
filesystem = "HFS+"
files = [app]
symlinks = {"Applications": "/Applications"}
# No hide_extensions: it puts a Finder mark on the app, and a strict check of the
# signature refuses that. Finder leaves .app off the name by itself.
icon = os.environ["SC_ICNS"]
background = os.environ["SC_BACKGROUND"]

TITLE_BAR = 28
window_rect = ((200, 160), (660, 430 + TITLE_BAR))
default_view = "icon-view"
include_icon_view_settings = True
include_list_view_settings = False
show_toolbar = False
show_sidebar = False
show_tab_view = False
show_pathbar = False
show_status_bar = False
show_icon_preview = False
show_item_info = False
arrange_by = None
label_pos = "bottom"
text_size = 13
icon_size = 128
icon_locations = {name: (165, 176), "Applications": (495, 176)}
