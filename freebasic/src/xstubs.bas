' xstubs.bas - what FreeBASIC's runtime would otherwise drag in.
'
' SolidCraft 2000 opens its own window with Xlib (x11win.bas) and never uses
' FreeBASIC's X11 screen driver or its terminal tricks. The linker doesn't know
' that, and would ask for libXext, libXpm, libXrandr, libXrender, and ncurses
' on every computer. These stand in for the few names it's missing. Each one
' answers the way the real library does when a feature isn't there.

Extern "C"

' ncurses: "this terminal has no description"
Function tgetent(ByVal buf As Any Ptr, ByVal nm As Any Ptr) As Long
    Return 0
End Function
Function tgetflag(ByVal id As Any Ptr) As Long
    Return 0
End Function
Function tgetnum(ByVal id As Any Ptr) As Long
    Return -1
End Function
Function tgetstr(ByVal id As Any Ptr, ByVal area As Any Ptr) As Any Ptr
    Return 0
End Function
Function tputs(ByVal t As Any Ptr, ByVal n As Long, ByVal fn As Any Ptr) As Long
    Return -1
End Function
Function tgoto(ByVal t As Any Ptr, ByVal col As Long, ByVal row As Long) As Any Ptr
    Static As ZString * 2 nothing
    Return @nothing
End Function
Extern tcUp Alias "UP" As ZString Ptr
Extern tcBack Alias "BC" As ZString Ptr
Extern tcPad Alias "PC" As Byte
Extern tcSpeed Alias "ospeed" As Short

' libXext: "this display has no shared memory", and no odd-shaped windows
Sub XShapeCombineMask(ByVal dpy As Any Ptr, ByVal win As UInteger, ByVal kind As Long, ByVal x As Long, ByVal y As Long, ByVal mask As UInteger, ByVal op As Long)
End Sub
Function XShmQueryExtension(ByVal dpy As Any Ptr) As Long
    Return 0
End Function
Function XShmAttach(ByVal dpy As Any Ptr, ByVal info As Any Ptr) As Long
    Return 0
End Function
Function XShmDetach(ByVal dpy As Any Ptr, ByVal info As Any Ptr) As Long
    Return 0
End Function
Function XShmCreateImage(ByVal dpy As Any Ptr, ByVal vis As Any Ptr, ByVal depth As ULong, ByVal fmt As Long, ByVal dat As Any Ptr, _
                         ByVal info As Any Ptr, ByVal w As ULong, ByVal h As ULong) As Any Ptr
    Return 0
End Function
Function XShmPutImage(ByVal dpy As Any Ptr, ByVal dr As UInteger, ByVal gc As Any Ptr, ByVal img As Any Ptr, ByVal sx As Long, ByVal sy As Long, _
                      ByVal dx As Long, ByVal dy As Long, ByVal w As ULong, ByVal h As ULong, ByVal sendEvent As Long) As Long
    Return 0
End Function

' libXpm: "couldn't allocate the picture"
Function XpmCreatePixmapFromData(ByVal dpy As Any Ptr, ByVal dr As UInteger, ByVal dat As Any Ptr, ByVal pix As Any Ptr, ByVal mask As Any Ptr, ByVal attr As Any Ptr) As Long
    Return -3
End Function

' libXrandr: "this display can't change its size"
Function XRRQueryExtension(ByVal dpy As Any Ptr, ByVal ev As Long Ptr, ByVal er As Long Ptr) As Long
    Return 0
End Function
Function XRRQueryVersion(ByVal dpy As Any Ptr, ByVal major As Long Ptr, ByVal minor As Long Ptr) As Long
    Return 0
End Function
Function XRRGetScreenInfo(ByVal dpy As Any Ptr, ByVal win As UInteger) As Any Ptr
    Return 0
End Function
Sub XRRFreeScreenConfigInfo(ByVal cfg As Any Ptr)
End Sub
Function XRRConfigCurrentConfiguration(ByVal cfg As Any Ptr, ByVal rot As Any Ptr) As UShort
    Return 0
End Function
Function XRRConfigCurrentRate(ByVal cfg As Any Ptr) As Short
    Return 0
End Function
Function XRRConfigSizes(ByVal cfg As Any Ptr, ByVal n As Long Ptr) As Any Ptr
    If n Then *n = 0
    Return 0
End Function
Function XRRConfigRates(ByVal cfg As Any Ptr, ByVal idx As Long, ByVal n As Long Ptr) As Any Ptr
    If n Then *n = 0
    Return 0
End Function
Function XRRSetScreenConfig(ByVal dpy As Any Ptr, ByVal cfg As Any Ptr, ByVal dr As UInteger, ByVal idx As Long, ByVal rot As UShort, ByVal t As UInteger) As Long
    Return 1
End Function
Function XRRSetScreenConfigAndRate(ByVal dpy As Any Ptr, ByVal cfg As Any Ptr, ByVal dr As UInteger, ByVal idx As Long, ByVal rot As UShort, ByVal rate As Short, ByVal t As UInteger) As Long
    Return 1
End Function

End Extern

Dim Shared tcUp As ZString Ptr
Dim Shared tcBack As ZString Ptr
Dim Shared tcPad As Byte
Dim Shared tcSpeed As Short
