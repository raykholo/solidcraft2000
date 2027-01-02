Attribute VB_Name = "modWindow"
' modWindow - the main window's size and place, kept for the next start and
' never off the screen; the program's own icon on every window; and the mark
' by which Setup sees that SolidCraft 2000 is running.
Option Explicit

Private Type POINTAPI
    X As Long
    Y As Long
End Type

Private Type RECT
    Left As Long
    Top As Long
    Right As Long
    Bottom As Long
End Type

Private Type WINDOWPLACEMENT
    cbSize As Long
    nFlags As Long
    showCmd As Long
    ptMin As POINTAPI
    ptMax As POINTAPI
    rcNormal As RECT
End Type

Private Type MONITORINFO
    cbSize As Long
    rcMonitor As RECT
    rcWork As RECT
    dwFlags As Long
End Type

Private Declare Function GetWindowPlacement Lib "user32" (ByVal hWnd As Long, lpwndpl As WINDOWPLACEMENT) As Long
Private Declare Function SetWindowPlacement Lib "user32" (ByVal hWnd As Long, lpwndpl As WINDOWPLACEMENT) As Long
Private Declare Function MonitorFromRect Lib "user32" (lprc As RECT, ByVal dwFlags As Long) As Long
Private Declare Function GetMonitorInfo Lib "user32" Alias "GetMonitorInfoA" (ByVal hMonitor As Long, lpmi As MONITORINFO) As Long
Private Declare Function GetWindowRect Lib "user32" (ByVal hWnd As Long, lpRect As RECT) As Long
Private Declare Function IsZoomed Lib "user32" (ByVal hWnd As Long) As Long
Private Declare Function IsIconic Lib "user32" (ByVal hWnd As Long) As Long
Private Declare Function IsWindowEnabled Lib "user32" (ByVal hWnd As Long) As Long
Private Declare Function SendMessage Lib "user32" Alias "SendMessageA" (ByVal hWnd As Long, ByVal wMsg As Long, ByVal wParam As Long, ByVal lParam As Long) As Long
Private Declare Function GetModuleFileName Lib "kernel32" Alias "GetModuleFileNameA" (ByVal hModule As Long, ByVal lpFileName As String, ByVal nSize As Long) As Long
Private Declare Function ExtractIconEx Lib "shell32.dll" Alias "ExtractIconExA" (ByVal lpszFile As String, ByVal nIconIndex As Long, phiconLarge As Long, phiconSmall As Long, ByVal nIcons As Long) As Long
Private Declare Function CreateMutex Lib "kernel32" Alias "CreateMutexA" (ByVal lpMutexAttributes As Long, ByVal bInitialOwner As Long, ByVal lpName As String) As Long

Private Const MONITOR_DEFAULTTONEAREST As Long = 2
Private Const WPF_RESTORETOMAXIMIZED As Long = 2
Private Const SW_HIDE As Long = 0
Private Const SW_SHOWNORMAL As Long = 1
Private Const SW_SHOWMINIMIZED As Long = 2
Private Const SW_SHOWMAXIMIZED As Long = 3
Private Const WM_SETICON As Long = &H80

Private Const FIRST_W As Long = 1280         ' the first start, if the screen has the room
Private Const FIRST_H As Long = 800
Private Const SMALLEST_W As Long = 480
Private Const SMALLEST_H As Long = 320

Private mBig As Long                         ' the program's icon, both sizes
Private mSmall As Long

' ---- running ----

' The same name is AppMutex in setup\SolidCraft2000.iss. Windows lets go of it
' when the program ends.
Public Sub MarkRunning()
    CreateMutex 0, 0, "SolidCraft2000Running"
End Sub

' ---- the icon ----

Public Sub OwnIcon(ByVal hWnd As Long)
    Dim s As String, n As Long
    If hWnd = 0 Then Exit Sub
    If mBig = 0 Then
        s = String$(260, vbNullChar)
        n = GetModuleFileName(0, s, 260)
        ExtractIconEx Left$(s, n), 0, mBig, mSmall, 1
    End If
    If mSmall <> 0 Then SendMessage hWnd, WM_SETICON, 0, mSmall
    If mBig <> 0 Then SendMessage hWnd, WM_SETICON, 1, mBig
End Sub

' ---- size and place ----

' Called while the main window loads (bShown False), and once more when it's
' on the screen, in case showing it moved it. Returns True if it should fill
' the screen.
Public Function PlaceMainWindow(ByVal hWnd As Long, ByVal bShown As Boolean) As Boolean
    Dim wp As WINDOWPLACEMENT, want As RECT, bMax As Boolean
    WantedPlace want, bMax
    PlaceMainWindow = bMax
    wp.cbSize = Len(wp)
    If GetWindowPlacement(hWnd, wp) = 0 Then Exit Function
    If bShown And SameRect(wp.rcNormal, want) And (IsZoomed(hWnd) <> 0) = bMax Then Exit Function
    wp.nFlags = 0
    wp.showCmd = SW_HIDE
    If bShown Then wp.showCmd = IIf(bMax, SW_SHOWMAXIMIZED, SW_SHOWNORMAL)
    wp.rcNormal = want
    SetWindowPlacement hWnd, wp
End Function

Public Sub SavePlace(ByVal hWnd As Long)
    Dim wp As WINDOWPLACEMENT, bMax As Boolean
    wp.cbSize = Len(wp)
    If GetWindowPlacement(hWnd, wp) = 0 Then Exit Sub
    bMax = (wp.showCmd = SW_SHOWMAXIMIZED)
    If wp.showCmd = SW_SHOWMINIMIZED Then bMax = (wp.nFlags And WPF_RESTORETOMAXIMIZED) <> 0
    SaveSetting APP_NAME, "Window", "Place", wp.rcNormal.Left & "," & wp.rcNormal.Top & "," & _
        wp.rcNormal.Right & "," & wp.rcNormal.Bottom & "," & IIf(bMax, "1", "0")
End Sub

Private Function SameRect(a As RECT, b As RECT) As Boolean
    SameRect = (a.Left = b.Left And a.Top = b.Top And a.Right = b.Right And a.Bottom = b.Bottom)
End Function

' Last time's place. If not all of it is on a screen that's there now, it's
' moved in, and shrunk if it has to be. The first time: landscape, in the middle, or the whole
' screen if that's a small one.
Private Sub WantedPlace(r As RECT, bMax As Boolean)
    Dim bFirst As Boolean, mi As MONITORINFO, w As Long, h As Long, sw As Long, sh As Long
    bFirst = Not ReadPlace(r, bMax)
    If bFirst Then
        r.Left = 0: r.Top = 0: r.Right = 1: r.Bottom = 1      ' the main screen
    End If
    mi.cbSize = Len(mi)
    If GetMonitorInfo(MonitorFromRect(r, MONITOR_DEFAULTTONEAREST), mi) = 0 Then
        mi.rcWork.Right = Screen.Width / Screen.TwipsPerPixelX
        mi.rcWork.Bottom = Screen.Height / Screen.TwipsPerPixelY
    End If
    ' a window's place is counted from the corner of the work area (the
    ' screen less the taskbar), so only the work area's size matters here
    sw = mi.rcWork.Right - mi.rcWork.Left
    sh = mi.rcWork.Bottom - mi.rcWork.Top
    If bFirst Then
        bMax = (sw < FIRST_W + 40 Or sh < FIRST_H + 40) And sw > sh
        w = AtMost(FIRST_W, sw * 0.95)
        h = AtMost(AtMost(FIRST_H, sh * 0.95), w * 0.75)
        r.Left = mi.rcMonitor.Left + (sw - w) \ 2
        r.Top = mi.rcMonitor.Top + (sh - h) \ 2
    Else
        w = AtMost(AtLeast(r.Right - r.Left, SMALLEST_W), sw)
        h = AtMost(AtLeast(r.Bottom - r.Top, SMALLEST_H), sh)
        r.Left = AtLeast(AtMost(r.Left, mi.rcMonitor.Left + sw - w), mi.rcMonitor.Left)
        r.Top = AtLeast(AtMost(r.Top, mi.rcMonitor.Top + sh - h), mi.rcMonitor.Top)
    End If
    r.Right = r.Left + w
    r.Bottom = r.Top + h
End Sub

Private Function ReadPlace(r As RECT, bMax As Boolean) As Boolean
    Dim v() As String
    On Error GoTo Nonsense
    v = Split(GetSetting(APP_NAME, "Window", "Place", ""), ",")
    If UBound(v) <> 4 Then Exit Function
    r.Left = CLng(v(0))
    r.Top = CLng(v(1))
    r.Right = CLng(v(2))
    r.Bottom = CLng(v(3))
    bMax = (v(4) = "1")
    ReadPlace = (r.Right > r.Left And r.Bottom > r.Top)
Nonsense:
End Function

Private Function AtMost(ByVal a As Long, ByVal b As Long) As Long
    If a < b Then AtMost = a Else AtMost = b
End Function

Private Function AtLeast(ByVal a As Long, ByVal b As Long) As Long
    If a > b Then AtLeast = a Else AtLeast = b
End Function

' Puts a small window of ours in the middle of the main one.
Public Sub CentreOnMain(ByVal f As Object)
    Dim r As RECT, tx As Single, ty As Single
    tx = Screen.TwipsPerPixelX
    ty = Screen.TwipsPerPixelY
    If GetWindowRect(frmMain.hWnd, r) = 0 Then Exit Sub
    f.Move (r.Left + r.Right) * tx / 2 - f.Width / 2, (r.Top + r.Bottom) * ty / 2 - f.Height / 2
End Sub

' False while a dialog or message box has the main window locked, or it's
' minimized.
Public Function MainWindowFree(ByVal hWnd As Long) As Boolean
    MainWindowFree = (IsWindowEnabled(hWnd) <> 0 And IsIconic(hWnd) = 0)
End Function

' ---- the start page ----

' Shown whenever no part is open: at the start, and after the last one closes.
Public Sub StartPageShow()
    If StartPageOpen Then Exit Sub
    frmStart.Show
    frmStart.Fit
End Sub

Public Sub StartPageClose()
    If StartPageOpen Then Unload frmStart
End Sub

' From a timer of the main window: the last part may have closed.
Public Sub StartPageTick()
    If Not Started Or StartPageOpen Then Exit Sub
    If AnyPartOpen() Then Exit Sub
    If MainWindowFree(frmMain.hWnd) Then StartPageShow
End Sub
