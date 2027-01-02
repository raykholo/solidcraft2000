' x11win.bas - our own window on a desktop, with nothing but Xlib.
'
' The program draws into FreeBASIC's off-screen page, as it does in a test
' run; this file puts that page in a window and turns what X says back into
' events. That gives the window what FreeBASIC's own doesn't have: an icon, a
' name the taskbar and the menu know (WM_CLASS), a size that can change, a
' place that's remembered, and bigger pixels where the desktop is set to
' 125 % or more. The program keeps its one look: no color, font, or size comes
' from the desktop's theme. A dark one changes nothing.

#include "appicon.bi"

Type XID As UInteger            ' unsigned long: 32 or 64 bits, like UInteger

Type TXEventAny                 ' the part every mouse and key event shares
    kind As Long
    serial As UInteger
    sendEvent As Long
    dpy As Any Ptr
    win As XID
    root As XID
    subwin As XID
    t As UInteger
    x As Long
    y As Long
    xroot As Long
    yroot As Long
    state As ULong
    button As ULong             ' or the key's code
    sameScreen As Long
End Type
Type TXConfigure
    kind As Long
    serial As UInteger
    sendEvent As Long
    dpy As Any Ptr
    event As XID
    win As XID
    x As Long
    y As Long
    w As Long
    h As Long
End Type
Type TXClient
    kind As Long
    serial As UInteger
    sendEvent As Long
    dpy As Any Ptr
    win As XID
    messageType As XID
    fmt As Long
    l(0 To 4) As Integer
End Type
Union TXEvent
    kind As Long
    any_ As TXEventAny
    conf As TXConfigure
    client As TXClient
    pad(0 To 23) As Integer
End Union

Type TXVisualInfo
    visual As Any Ptr
    visualid As XID
    screen As Long
    depth As Long
    cls As Long
    redMask As UInteger
    greenMask As UInteger
    blueMask As UInteger
    colormapSize As Long
    bitsPerRgb As Long
End Type
Type TXSizeHints
    flags As Integer
    x As Long
    y As Long
    w As Long
    h As Long
    minW As Long
    minH As Long
    maxW As Long
    maxH As Long
    incW As Long
    incH As Long
    minAspX As Long
    minAspY As Long
    maxAspX As Long
    maxAspY As Long
    baseW As Long
    baseH As Long
    gravity As Long
End Type
Type TXClassHint
    nm As ZString Ptr
    cls As ZString Ptr
End Type
Type TXAttributes               ' XSetWindowAttributes
    backPixmap As XID
    backPixel As UInteger
    borderPixmap As XID
    borderPixel As UInteger
    bitGravity As Long
    winGravity As Long
    backingStore As Long
    backingPlanes As UInteger
    backingPixel As UInteger
    saveUnder As Long
    eventMask As Integer
    doNotPropagate As Integer
    overrideRedirect As Long
    colormap As XID
    cursor As XID
End Type
Type TXMonitor                  ' XRRMonitorInfo
    nm As XID
    primary As Long
    automatic As Long
    nOut As Long
    x As Long
    y As Long
    w As Long
    h As Long
    mw As Long
    mh As Long
    outs As Any Ptr
End Type

#inclib "X11"
Extern "C"
Declare Function XOpenDisplay(ByVal nm As ZString Ptr) As Any Ptr
Declare Function XDefaultScreen(ByVal d As Any Ptr) As Long
Declare Function XRootWindow(ByVal d As Any Ptr, ByVal s As Long) As XID
Declare Function XDefaultVisual(ByVal d As Any Ptr, ByVal s As Long) As Any Ptr
Declare Function XDefaultDepth(ByVal d As Any Ptr, ByVal s As Long) As Long
Declare Function XDisplayWidth(ByVal d As Any Ptr, ByVal s As Long) As Long
Declare Function XDisplayHeight(ByVal d As Any Ptr, ByVal s As Long) As Long
Declare Function XMatchVisualInfo(ByVal d As Any Ptr, ByVal s As Long, ByVal depth As Long, ByVal cls As Long, ByVal vi As TXVisualInfo Ptr) As Long
Declare Function XCreateColormap(ByVal d As Any Ptr, ByVal w As XID, ByVal vis As Any Ptr, ByVal alloc As Long) As XID
Declare Function XCreateWindow(ByVal d As Any Ptr, ByVal parent As XID, ByVal x As Long, ByVal y As Long, ByVal w As ULong, ByVal h As ULong, _
    ByVal border As ULong, ByVal depth As Long, ByVal cls As ULong, ByVal vis As Any Ptr, ByVal mask As UInteger, ByVal at As TXAttributes Ptr) As XID
Declare Function XMapWindow(ByVal d As Any Ptr, ByVal w As XID) As Long
Declare Function XStoreName(ByVal d As Any Ptr, ByVal w As XID, ByVal nm As ZString Ptr) As Long
Declare Function XSetIconName(ByVal d As Any Ptr, ByVal w As XID, ByVal nm As ZString Ptr) As Long
Declare Function XInternAtom(ByVal d As Any Ptr, ByVal nm As ZString Ptr, ByVal onlyIf As Long) As XID
Declare Function XChangeProperty(ByVal d As Any Ptr, ByVal w As XID, ByVal prop As XID, ByVal ty As XID, ByVal fmt As Long, ByVal mode As Long, ByVal dat As Any Ptr, ByVal n As Long) As Long
Declare Function XGetWindowProperty(ByVal d As Any Ptr, ByVal w As XID, ByVal prop As XID, ByVal offs As Integer, ByVal ln As Integer, ByVal del As Long, ByVal ty As XID, _
    ByVal actualType As XID Ptr, ByVal actualFmt As Long Ptr, ByVal n As UInteger Ptr, ByVal after As UInteger Ptr, ByVal dat As Any Ptr Ptr) As Long
Declare Function XSetWMProtocols(ByVal d As Any Ptr, ByVal w As XID, ByVal atoms As XID Ptr, ByVal n As Long) As Long
Declare Sub XSetWMNormalHints(ByVal d As Any Ptr, ByVal w As XID, ByVal h As TXSizeHints Ptr)
Declare Function XSetClassHint(ByVal d As Any Ptr, ByVal w As XID, ByVal h As TXClassHint Ptr) As Long
Declare Function XCreateGC(ByVal d As Any Ptr, ByVal w As XID, ByVal mask As UInteger, ByVal vals As Any Ptr) As Any Ptr
Declare Function XCreateImage(ByVal d As Any Ptr, ByVal vis As Any Ptr, ByVal depth As ULong, ByVal fmt As Long, ByVal offs As Long, ByVal dat As Any Ptr, _
    ByVal w As ULong, ByVal h As ULong, ByVal pad As Long, ByVal bytesPerLine As Long) As Any Ptr
Declare Function XPutImage(ByVal d As Any Ptr, ByVal w As XID, ByVal gc As Any Ptr, ByVal img As Any Ptr, ByVal sx As Long, ByVal sy As Long, ByVal dx As Long, ByVal dy As Long, ByVal wd As ULong, ByVal ht As ULong) As Long
Declare Function XFree(ByVal p As Any Ptr) As Long
Declare Function XFlush(ByVal d As Any Ptr) As Long
Declare Function XPending(ByVal d As Any Ptr) As Long
Declare Function XNextEvent(ByVal d As Any Ptr, ByVal e As TXEvent Ptr) As Long
Declare Function XLookupString(ByVal e As TXEvent Ptr, ByVal buf As ZString Ptr, ByVal n As Long, ByVal sym As XID Ptr, ByVal comp As Any Ptr) As Long
Declare Function XRefreshKeyboardMapping(ByVal e As TXEvent Ptr) As Long
Declare Function XTranslateCoordinates(ByVal d As Any Ptr, ByVal a As XID, ByVal b As XID, ByVal x As Long, ByVal y As Long, ByVal rx As Long Ptr, ByVal ry As Long Ptr, ByVal child As XID Ptr) As Long
Declare Function XCreateBitmapFromData(ByVal d As Any Ptr, ByVal w As XID, ByVal dat As Any Ptr, ByVal wd As ULong, ByVal ht As ULong) As XID
Declare Function XCreatePixmapCursor(ByVal d As Any Ptr, ByVal src As XID, ByVal mask As XID, ByVal fg As Any Ptr, ByVal bg As Any Ptr, ByVal x As ULong, ByVal y As ULong) As XID
Declare Function XDefineCursor(ByVal d As Any Ptr, ByVal w As XID, ByVal c As XID) As Long
Declare Function XResourceManagerString(ByVal d As Any Ptr) As ZString Ptr
Declare Function XSetErrorHandler(ByVal fn As Any Ptr) As Any Ptr
Declare Function XDestroyWindow(ByVal d As Any Ptr, ByVal w As XID) As Long
Declare Function XCloseDisplay(ByVal d As Any Ptr) As Long
Declare Function c_gethostname Alias "gethostname" (ByVal buf As ZString Ptr, ByVal n As UInteger) As Long
Declare Function c_memcmp Alias "memcmp" (ByVal a As Any Ptr, ByVal b As Any Ptr, ByVal n As UInteger) As Long
Declare Function c_memcpy Alias "memcpy" (ByVal a As Any Ptr, ByVal b As Any Ptr, ByVal n As UInteger) As Any Ptr
End Extern

Const XE_KEY = 2, XE_BUTTON = 4, XE_RELEASE = 5, XE_MOTION = 6, XE_ENTER = 7, XE_LEAVE = 8
Const XE_EXPOSE = 12, XE_CONFIGURE = 22, XE_CLIENT = 33, XE_MAPPING = 34
Const XM_EVENTS = &h1 Or &h4 Or &h8 Or &h10 Or &h20 Or &h40 Or &h8000 Or &h20000     ' keys, buttons, in, out, motion, exposure, structure
Const XA_ATOM = 4, XA_CARDINAL = 6, XA_STRING = 31

Const WM_CLASS_NAME = "solidcraft2000"
Const WM_CLASS_CLASS = "SolidCraft2000"        ' StartupWMClass in the menu entry (linux/solidcraft2000.desktop.in)

Const WANT_W = 1280, WANT_H = 800              ' the size on an ordinary screen, and
Const LEAST_W = 640, LEAST_H = 480             ' the smallest that holds every dialog

Dim Shared XwDpy As Any Ptr, XwScr As Long, XwRoot As XID, XwWin As XID
Dim Shared XwGC As Any Ptr, XwVisual As Any Ptr, XwDepth As Long, XwBytes As Long = 4
Dim Shared XwW As Long, XwH As Long            ' the window, in the screen's pixels
Dim Shared XwFx As Long = 4                    ' how big our pixels are, in quarters: 4 is 1:1, 5 is 125 %
Dim Shared XwSent() As ULong                   ' the picture as last sent
Dim Shared XwSentOk As Boolean                 ' False: send it all
Dim Shared XwOut() As UByte                    ' the same, in the window's pixels
Dim Shared XwImg As Any Ptr, XwImgW As Long, XwImgH As Long
Dim Shared XwSettled As Double                 ' when it last moved or changed size
Dim Shared XwX As Long, XwY As Long            ' where it is when it isn't maximized
Dim Shared XwNormW As Long, XwNormH As Long

Declare Sub AppResized(ByVal oldW As Long, ByVal oldH As Long)

Function XwIgnoreError Cdecl (ByVal d As Any Ptr, ByVal e As Any Ptr) As Long
    Return 0                                   ' a window manager without some feature isn't an error
End Function

Function XwAtom(ByRef nm As String) As XID
    Return XInternAtom(XwDpy, StrPtr(nm), 0)
End Function

' A property made of numbers (or atoms) of window w, up to 64 of them.
Function XwNumbers(ByVal w As XID, ByRef prop As String, v() As Integer) As Long
    Dim As XID ty
    Dim As Long f, i
    Dim As UInteger n, after
    Dim As Any Ptr p
    If XGetWindowProperty(XwDpy, w, XwAtom(prop), 0, 64, 0, 0, @ty, @f, @n, @after, @p) <> 0 Then Return 0
    If p = 0 Then Return 0
    If f = 32 Then
        ReDim v(0 To 63)
        For i = 0 To n - 1: v(i) = CPtr(Integer Ptr, p)[i]: Next
    Else
        n = 0
    End If
    XFree p
    Return n
End Function

Function XwHasState(ByRef nm As String) As Boolean
    Dim v() As Integer
    Dim As Long i, n = XwNumbers(XwWin, "_NET_WM_STATE", v())
    Dim As XID a = XwAtom(nm)
    For i = 0 To n - 1
        If CULngInt(v(i)) = a Then Return True
    Next
    Return False
End Function

' ---- the screens ----

Type TRect
    x As Long
    y As Long
    w As Long
    h As Long
End Type
Dim Shared Mon(0 To 15) As TRect, MonN As Long    ' the first is the main one

Sub XwFindScreens()
    Dim As Long i, n
    MonN = 0
    ' libXrandr knows the separate screens of a desktop. It's asked for only if
    ' it's there: without it, the desktop counts as one screen.
    Dim As Any Ptr rr = DyLibLoad("libXrandr.so.2")
    If rr Then
        Dim As Function Cdecl (ByVal d As Any Ptr, ByVal w As XID, ByVal act As Long, ByVal n As Long Ptr) As TXMonitor Ptr getMon
        Dim As Sub Cdecl (ByVal m As TXMonitor Ptr) freeMon
        getMon = DyLibSymbol(rr, "XRRGetMonitors"): freeMon = DyLibSymbol(rr, "XRRFreeMonitors")
        If getMon <> 0 And freeMon <> 0 Then
            Dim As TXMonitor Ptr m = getMon(XwDpy, XwRoot, 1, @n)
            If m Then
                For i = 0 To n - 1
                    If MonN < 16 And m[i].w > 0 And m[i].h > 0 Then
                        Mon(MonN).x = m[i].x: Mon(MonN).y = m[i].y: Mon(MonN).w = m[i].w: Mon(MonN).h = m[i].h
                        If m[i].primary Then Swap Mon(0), Mon(MonN)
                        MonN += 1
                    End If
                Next
                freeMon(m)
            End If
        End If
    End If
    If MonN = 0 Then
        MonN = 1
        Mon(0).x = 0: Mon(0).y = 0: Mon(0).w = XDisplayWidth(XwDpy, XwScr): Mon(0).h = XDisplayHeight(XwDpy, XwScr)
    End If
    ' less the taskbar, where the desktop says where it is
    Dim v() As Integer
    If XwNumbers(XwRoot, "_NET_WORKAREA", v()) >= 4 Then
        For i = 0 To MonN - 1
            Dim As Long x1 = IIf(v(0) > Mon(i).x, v(0), Mon(i).x), y1 = IIf(v(1) > Mon(i).y, v(1), Mon(i).y)
            Dim As Long x2 = IIf(v(0) + v(2) < Mon(i).x + Mon(i).w, v(0) + v(2), Mon(i).x + Mon(i).w)
            Dim As Long y2 = IIf(v(1) + v(3) < Mon(i).y + Mon(i).h, v(1) + v(3), Mon(i).y + Mon(i).h)
            If x2 - x1 > 200 And y2 - y1 > 200 Then Mon(i).x = x1: Mon(i).y = y1: Mon(i).w = x2 - x1: Mon(i).h = y2 - y1
        Next
    End If
End Sub

' How much bigger than 1:1 the desktop wants things, in quarters. SC2000_SCALE
' (1.25, say) has the last word.
Function XwScaleWanted() As Long
    Dim As Double f = Val(Environ("SC2000_SCALE"))
    If f <= 0 Then
        f = Val(Environ("GDK_SCALE"))
        Dim As ZString Ptr r = XResourceManagerString(XwDpy)
        If r Then
            Dim As String t = *r
            Dim As Long p = InStr(t, "Xft.dpi:")
            If p Then
                Dim As Double dpi = Val(LTrim(Mid(t, p + 8, 12), Any " " & Chr(9)))
                If dpi / 96 > f Then f = dpi / 96
            End If
        End If
    End If
    Dim As Long q = CLng(f * 4)
    If q < 4 Then q = 4
    If q > 16 Then q = 16
    Return q
End Function

' ---- opening it ----

' The saved place, or the ordinary one: landscape, on a screen that's there,
' and all of it in sight. Returns False if the window manager should choose.
Function XwChoosePlace(ByRef x As Long, ByRef y As Long, ByRef w As Long, ByRef h As Long, ByRef maxi As Boolean) As Boolean
    Const SIDE = 16, TOP = 40                  ' room for the frame round it
    Dim As Long i, best = -1, bestArea
    Dim As Boolean known
    w = Val(SettingGet("window-width")): h = Val(SettingGet("window-height"))
    x = Val(SettingGet("window-x")): y = Val(SettingGet("window-y"))
    maxi = SettingGet("window-maximized") = "1"
    known = (w > 0 And h > 0 And Len(SettingGet("window-x")) > 0)
    If known Then
        For i = 0 To MonN - 1
            Dim As Long ow = IIf(x + w < Mon(i).x + Mon(i).w, x + w, Mon(i).x + Mon(i).w) - IIf(x > Mon(i).x, x, Mon(i).x)
            Dim As Long oh = IIf(y + h < Mon(i).y + Mon(i).h, y + h, Mon(i).y + Mon(i).h) - IIf(y > Mon(i).y, y, Mon(i).y)
            If ow > 0 And oh > 0 AndAlso ow * oh > bestArea Then best = i: bestArea = ow * oh
        Next
    Else
        w = WANT_W * XwFx \ 4: h = WANT_H * XwFx \ 4
    End If
    Dim As TRect m = Mon(IIf(best < 0, 0, best))
    If w > m.w - SIDE Then w = m.w - SIDE
    If h > m.h - TOP Then h = m.h - TOP
    If w < LEAST_W * XwFx \ 4 Then w = LEAST_W * XwFx \ 4
    If h < LEAST_H * XwFx \ 4 Then h = LEAST_H * XwFx \ 4
    If Not known And h > w * 3 \ 4 Then h = w * 3 \ 4         ' landscape on a tall screen too
    If Not known Or best < 0 Then
        x = m.x + (m.w - w) \ 2: y = m.y + (m.h - h) \ 2 + TOP \ 4
        If Not known Then Return False
    End If
    If x + w > m.x + m.w - 4 Then x = m.x + m.w - 4 - w
    If y + h > m.y + m.h - 4 Then y = m.y + m.h - 4 - h
    If x < m.x + 2 Then x = m.x + 2
    If y < m.y + TOP - 10 Then y = m.y + TOP - 10
    Return True
End Function

' Opens the window. wantW and wantH are --size, or 0. False: there's no X.
Function XwOpen(ByVal wantW As Long, ByVal wantH As Long, ByVal full As Boolean) As Boolean
    Dim As Long x, y, i
    Dim As Boolean placed, maxi
    XwDpy = XOpenDisplay(0)
    If XwDpy = 0 Then Return False
    XSetErrorHandler @XwIgnoreError
    XwScr = XDefaultScreen(XwDpy): XwRoot = XRootWindow(XwDpy, XwScr)
    XwVisual = XDefaultVisual(XwDpy, XwScr): XwDepth = XDefaultDepth(XwDpy, XwScr)
    Dim at As TXAttributes, mask As UInteger = &h800 Or &h10 Or &h2       ' event mask, bit gravity, background
    Dim vi As TXVisualInfo
    If XwDepth <> 24 AndAlso XMatchVisualInfo(XwDpy, XwScr, 24, 4, @vi) Then
        XwVisual = vi.visual: XwDepth = 24
        at.colormap = XCreateColormap(XwDpy, XwRoot, XwVisual, 0)
        mask Or= &h2000 Or &h8                                            ' colormap, border
    End If
    If XwDepth = 16 Then XwBytes = 2
    If XwDepth <> 24 And XwDepth <> 32 And XwDepth <> 16 Then XCloseDisplay XwDpy: XwDpy = 0: Return False
    at.eventMask = XM_EVENTS: at.bitGravity = 1: at.backPixel = IIf(XwBytes = 2, &h8410, &h808080)
    XwFindScreens
    XwFx = XwScaleWanted()
    If full Then
        x = Mon(0).x: y = Mon(0).y: XwW = Mon(0).w: XwH = Mon(0).h: placed = True
    ElseIf wantW > 0 Then
        XwW = wantW * XwFx \ 4: XwH = wantH * XwFx \ 4
    Else
        placed = XwChoosePlace(x, y, XwW, XwH, maxi)
    End If
    XwX = x: XwY = y: XwNormW = XwW: XwNormH = XwH
    XwWin = XCreateWindow(XwDpy, XwRoot, x, y, XwW, XwH, 0, XwDepth, 1, XwVisual, mask, @at)
    If XwWin = 0 Then XCloseDisplay XwDpy: XwDpy = 0: Return False

    ' its name, for the title bar, the taskbar, and the menu
    Dim As String nm = "SolidCraft 2000", cn = WM_CLASS_NAME, cc = WM_CLASS_CLASS
    XStoreName XwDpy, XwWin, StrPtr(nm)
    XSetIconName XwDpy, XwWin, StrPtr(nm)
    Dim As XID utf8 = XwAtom("UTF8_STRING")
    XChangeProperty XwDpy, XwWin, XwAtom("_NET_WM_NAME"), utf8, 8, 0, StrPtr(nm), Len(nm)
    XChangeProperty XwDpy, XwWin, XwAtom("_NET_WM_ICON_NAME"), utf8, 8, 0, StrPtr(nm), Len(nm)
    Dim ch As TXClassHint
    ch.nm = StrPtr(cn): ch.cls = StrPtr(cc)
    XSetClassHint XwDpy, XwWin, @ch
    ' its icon, in every size there is (made by linux/icons/mkicons.py)
    Dim ic(0 To APPICON_COUNT - 1) As Integer
    For i = 0 To APPICON_COUNT - 1: ic(i) = AppIcon(i): Next
    XChangeProperty XwDpy, XwWin, XwAtom("_NET_WM_ICON"), XA_CARDINAL, 32, 0, @ic(0), APPICON_COUNT
    ' whose it is
    Dim As Integer pid = c_getpid()
    Dim As ZString * 256 host
    XChangeProperty XwDpy, XwWin, XwAtom("_NET_WM_PID"), XA_CARDINAL, 32, 0, @pid, 1
    If c_gethostname(@host, 255) = 0 Then XChangeProperty XwDpy, XwWin, XwAtom("WM_CLIENT_MACHINE"), XA_STRING, 8, 0, @host, Len(host)
    Dim As XID ty = XwAtom("_NET_WM_WINDOW_TYPE_NORMAL")
    XChangeProperty XwDpy, XwWin, XwAtom("_NET_WM_WINDOW_TYPE"), XA_ATOM, 32, 0, @ty, 1
    Dim As XID del = XwAtom("WM_DELETE_WINDOW")
    XSetWMProtocols XwDpy, XwWin, @del, 1
    If full Or maxi Then
        Dim As XID st(0 To 1)
        Dim As Long n = 1
        If full Then
            st(0) = XwAtom("_NET_WM_STATE_FULLSCREEN")
        Else
            st(0) = XwAtom("_NET_WM_STATE_MAXIMIZED_VERT"): st(1) = XwAtom("_NET_WM_STATE_MAXIMIZED_HORZ"): n = 2
        End If
        XChangeProperty XwDpy, XwWin, XwAtom("_NET_WM_STATE"), XA_ATOM, 32, 0, @st(0), n
    End If
    Dim sh As TXSizeHints
    sh.flags = 8 Or 16 Or 512                                 ' the size, the smallest size, and what the place means:
    sh.gravity = 10                                           ' the picture itself stays put, the frame goes round it
    If placed Then sh.flags Or= 1 Or 4
    sh.x = x: sh.y = y: sh.w = XwW: sh.h = XwH
    sh.minW = LEAST_W * XwFx \ 4: sh.minH = LEAST_H * XwFx \ 4
    If wantW > 0 Then
        If sh.minW > XwW Then sh.minW = XwW
        If sh.minH > XwH Then sh.minH = XwH
    End If
    XSetWMNormalHints XwDpy, XwWin, @sh

    ' we draw our own pointer, so X's is a picture of nothing
    Dim As UByte none(0 To 7)
    Dim As UByte black(0 To 31)
    Dim As XID bm = XCreateBitmapFromData(XwDpy, XwWin, @none(0), 8, 8)
    XDefineCursor XwDpy, XwWin, XCreatePixmapCursor(XwDpy, bm, bm, @black(0), @black(0), 0, 0)
    XwGC = XCreateGC(XwDpy, XwWin, 0, 0)
    XMapWindow XwDpy, XwWin
    XFlush XwDpy
    XwActive = True
    Return True
End Function

' The program's own size for this window: whole pixels of ours.
Function XwOurW() As Long
    Return XwW * 4 \ XwFx
End Function
Function XwOurH() As Long
    Return XwH * 4 \ XwFx
End Function

' ---- the picture ----

' Rows a to b - 1 of the picture: made into the window's own pixels, then sent.
' Each of its pixels covers one or two of ours each way, and gets their colors
' by how much of each it covers: letters stay sharp, and no row is lost.
Sub XwPutRows(ByVal a As Long, ByVal b As Long)
    Dim As Long y, x, i, oy1 = a * XwFx \ 4, oy2 = (b * XwFx + 3) \ 4
    Dim As Long pitch = XwImgW * XwBytes
    If oy2 > XwImgH Or b >= ScrH Then oy2 = XwImgH
    For y = oy1 To oy2 - 1
        ' in units of a quarter of one of our pixels * XwFx: this row covers [y*4, y*4+4) of ScrH*XwFx
        Dim As Long sy = y * 4 \ XwFx, wy = (sy + 1) * XwFx - y * 4
        If wy > 4 Then wy = 4
        If sy > ScrH - 1 Then sy = ScrH - 1: wy = 4
        Dim As ULong Ptr r0 = @XwSent(sy * ScrW), r1 = r0
        If wy < 4 And sy + 1 < ScrH Then r1 = @XwSent((sy + 1) * ScrW)
        Dim As ULong Ptr o4 = CPtr(ULong Ptr, @XwOut(y * pitch))
        Dim As UShort Ptr o2 = CPtr(UShort Ptr, o4)
        For x = 0 To XwImgW - 1
            Dim As ULong c
            If XwFx = 4 Then
                c = IIf(x < ScrW, r0[x], 0)
            Else
                Dim As Long sx = x * 4 \ XwFx, wx = (sx + 1) * XwFx - x * 4
                If wx > 4 Then wx = 4
                If sx > ScrW - 1 Then sx = ScrW - 1: wx = 4
                Dim As Long s2 = IIf(wx < 4 And sx + 1 < ScrW, sx + 1, sx)
                Dim As ULong p00 = r0[sx], p10 = r0[s2], p01 = r1[sx], p11 = r1[s2]
                If p00 = p10 And p00 = p01 And p00 = p11 Then
                    c = p00
                Else
                    Dim As ULong w00 = wx * wy, w10 = (4 - wx) * wy, w01 = wx * (4 - wy), w11 = (4 - wx) * (4 - wy)
                    Dim As ULong rb = ((p00 And &hFF00FF) * w00 + (p10 And &hFF00FF) * w10 + (p01 And &hFF00FF) * w01 + (p11 And &hFF00FF) * w11) Shr 4
                    Dim As ULong g = ((p00 And &hFF00) * w00 + (p10 And &hFF00) * w10 + (p01 And &hFF00) * w01 + (p11 And &hFF00) * w11) Shr 4
                    c = (rb And &hFF00FF) Or (g And &hFF00)
                End If
            End If
            If XwBytes = 2 Then
                o2[x] = ((c Shr 8) And &hF800) Or ((c Shr 5) And &h7E0) Or ((c Shr 3) And &h1F)
            Else
                o4[x] = c Or &hFF000000
            End If
        Next x
    Next y
    If oy2 > oy1 Then XPutImage XwDpy, XwWin, XwGC, XwImg, 0, oy1, 0, oy1, XwImgW, oy2 - oy1
End Sub

' Sends the rows that changed since last time.
Sub XwPresent()
    Dim As Long w, h, pitch, y, a
    ScreenInfo w, h, , , pitch
    Dim As UByte Ptr src = ScreenPtr()
    If src = 0 Or w <> ScrW Or h <> ScrH Then Exit Sub
    If XwImg = 0 Or XwImgW <> XwW Or XwImgH <> XwH Or UBound(XwSent) + 1 <> w * h Then
        ReDim XwSent(0 To w * h - 1)
        ReDim XwOut(0 To ((XwW * XwBytes + 3) And Not 3) * XwH - 1)
        If XwImg Then XFree XwImg                       ' the header only: the pixels are ours
        XwImgW = XwW: XwImgH = XwH
        If XwBytes = 2 Then XwImgW = XwW And Not 1
        XwImg = XCreateImage(XwDpy, XwVisual, XwDepth, 2, 0, @XwOut(0), XwImgW, XwImgH, 32, XwImgW * XwBytes)
        If XwImg = 0 Then Exit Sub
        XwSentOk = False
    End If
    Do While y < h
        Dim As Boolean same = XwSentOk AndAlso c_memcmp(src + y * pitch, @XwSent(y * w), w * 4) = 0
        If same Then
            y += 1
        Else
            a = y
            Do
                c_memcpy @XwSent(y * w), src + y * pitch, w * 4
                y += 1
            Loop While y < h AndAlso (Not XwSentOk OrElse c_memcmp(src + y * pitch, @XwSent(y * w), w * 4) <> 0)
            ' scaled, a row shares pixels with the one above it
            XwPutRows IIf(a > 0 And XwFx <> 4, a - 1, a), y
        End If
    Loop
    XwSentOk = True
    XFlush XwDpy
End Sub

' ---- what X says ----

Function XwKey(ByVal sym As XID) As Long
    Select Case sym
    Case &hFF1B: Return K_ESC
    Case &hFF0D, &hFF8D: Return K_ENTER
    Case &hFF09, &hFE20: Return K_TAB
    Case &hFF08: Return K_BACK
    Case &hFF52, &hFF97: Return K_UP
    Case &hFF54, &hFF99: Return K_DOWN
    Case &hFF51, &hFF96: Return K_LEFT
    Case &hFF53, &hFF98: Return K_RIGHT
    Case &hFF50, &hFF95: Return K_HOME
    Case &hFF57, &hFF9C: Return K_END
    Case &hFF55, &hFF9A: Return K_PGUP
    Case &hFF56, &hFF9B: Return K_PGDN
    Case &hFFFF, &hFF9F: Return K_DEL
    Case &hFF63, &hFF9E: Return K_INS
    Case &hFFBE To &hFFC9: Return K_F1 + sym - &hFFBE
    Case 32: Return K_SPACE
    Case 33 To 126: Return Asc(UCase(Chr(sym)))
    End Select
    Return 0
End Function

' The next event that means something to the program. False: none.
Function XwPoll(ByRef ev As UIEvent) As Boolean
    Dim e As TXEvent
    Do While XPending(XwDpy) > 0
        XNextEvent XwDpy, @e
        Select Case e.kind
        Case XE_KEY, XE_BUTTON, XE_RELEASE, XE_MOTION, XE_ENTER, XE_LEAVE
            Dim As Long mx = e.any_.x * 4 \ XwFx, my = e.any_.y * 4 \ XwFx
            If mx < 0 Then mx = 0
            If my < 0 Then my = 0
            If mx > ScrW - 1 Then mx = ScrW - 1
            If my > ScrH - 1 Then my = ScrH - 1
            ev.x = mx: ev.y = my
            ' crossing events keep their state elsewhere, and need none
            If e.kind <= XE_MOTION Then
                ev.shift = (e.any_.state And 1) <> 0
                ev.ctrl = (e.any_.state And 4) <> 0
                ev.alt = (e.any_.state And 8) <> 0
            End If
            Select Case e.kind
            Case XE_ENTER, XE_MOTION
                XwInside = True
                If mx = MouseX And my = MouseY Then PointerMoved = True: Continue Do
                ev.kind = EV_MOVE
                Return True
            Case XE_LEAVE
                XwInside = False: PointerMoved = True
            Case XE_BUTTON, XE_RELEASE
                XwInside = True
                Select Case e.any_.button
                Case 1: ev.btn = 1
                Case 2: ev.btn = 4
                Case 3: ev.btn = 2
                Case 4, 5
                    If e.kind = XE_RELEASE Then Continue Do
                    ev.kind = EV_WHEEL: ev.wheel = IIf(e.any_.button = 4, 1, -1)
                    Return True
                Case Else: Continue Do
                End Select
                ev.kind = IIf(e.kind = XE_BUTTON, EV_DOWN, EV_UP)
                Return True
            Case XE_KEY
                Dim As ZString * 16 buf
                Dim As XID sym
                Dim As Long n = XLookupString(@e, @buf, 15, @sym, 0)
                ev.kind = EV_KEY
                ev.key = XwKey(sym)
                If n = 1 Then
                    Dim As Long c = buf[0]
                    If c >= 32 And c < 127 Then ev.ch = Chr(c)
                    If c >= 160 Then ev.ch = Chr(&hC0 Or (c Shr 6), &h80 Or (c And 63))     ' file names are UTF-8
                    If ev.key = 0 And c >= 32 And c < 127 Then ev.key = Asc(UCase(Chr(c)))      ' the number pad
                End If
                If ev.ctrl Then ev.ch = ""
                If ev.key = 0 And Len(ev.ch) > 0 Then ev.key = Asc(ev.ch)
                If ev.key = 0 Then ev.kind = EV_NONE: Continue Do
                ev.x = MouseX: ev.y = MouseY
                Return True
            End Select
        Case XE_EXPOSE
            XwSentOk = False: NeedRedraw = True
        Case XE_CONFIGURE
            XwSettled = Timer
            If e.conf.w <> XwW Or e.conf.h <> XwH Then XwW = e.conf.w: XwH = e.conf.h: NeedRedraw = True
        Case XE_CLIENT
            If e.client.messageType = XwAtom("WM_PROTOCOLS") And CULngInt(e.client.l(0)) = XwAtom("WM_DELETE_WINDOW") Then
                ev.kind = EV_CLOSE
                Return True
            End If
        Case XE_MAPPING
            XRefreshKeyboardMapping @e
        End Select
    Loop
    Return False
End Function

' Writes down where the window is, if it's somewhere new.
Sub XwRemember()
    If FullScreenMode Or XwKeepPlace = False Then Exit Sub
    Dim As Boolean maxi = XwHasState("_NET_WM_STATE_MAXIMIZED_VERT") And XwHasState("_NET_WM_STATE_MAXIMIZED_HORZ")
    Dim As Long x, y
    Dim As XID child
    If Not maxi Then
        XTranslateCoordinates XwDpy, XwWin, XwRoot, 0, 0, @x, @y, @child
        XwX = x: XwY = y: XwNormW = XwW: XwNormH = XwH
    End If
    SettingPut "window-x", Str(XwX)
    SettingPut "window-y", Str(XwY)
    SettingPut "window-width", Str(XwNormW)
    SettingPut "window-height", Str(XwNormH)
    SettingPut "window-maximized", IIf(maxi, "1", "0")
End Sub

' Called on every turn of the event loop: a new size, and a place to remember
' once the window has stopped moving.
Sub XwTick()
    Dim As Long w = XwOurW(), h = XwOurH(), oldW = ScrW, oldH = ScrH
    If w < 320 Then w = 320
    If h < 240 Then h = 240
    If w <> ScrW Or h <> ScrH Then
        ScreenControl FB.SET_DRIVER_NAME, "null"
        If ScreenRes(w, h, 32) = 0 Then
            ScrW = w: ScrH = h
            AppResized oldW, oldH
            NeedRedraw = True
        End If
    End If
    If XwSettled > 0 And Timer - XwSettled > 0.5 Then XwSettled = 0: XwRemember
End Sub

' Keeps the window alive while the splash is up: no events for the program yet.
Sub XwWait(ByVal ms As Long)
    Dim As Double t = Timer
    Dim ev As UIEvent
    Do
        XwPresent
        Do While XwPoll(ev)
            If ev.kind = EV_CLOSE Then QuitRequested = True
            If ev.kind = EV_MOVE Then MouseX = ev.x: MouseY = ev.y
        Loop
        Sleep 10, 1
    Loop Until Timer - t >= ms / 1000 Or Timer < t
End Sub

Sub XwClose()
    If Not XwActive Then Exit Sub
    XwRemember
    XDestroyWindow XwDpy, XwWin
    XCloseDisplay XwDpy
    XwActive = False
End Sub
