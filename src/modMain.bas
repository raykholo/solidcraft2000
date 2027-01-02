Attribute VB_Name = "modMain"
' modMain - startup: splash, main window, and the start page, or the part named
' on the command line.
Option Explicit

Public SplashUp As Boolean         ' the splash is on the screen
Public Started As Boolean          ' ...and it's done

Sub Main()
    If UCase$(Trim$(Command$)) = "/LISTTEST" Then
        TestEnglishList
        End
    End If
    If UCase$(Trim$(Command$)) = "/UPDATETEST" Then
        TestUpdate
        End
    End If
    MarkRunning
    InitClock
    StabilityStart
    frmSplash.Show
    SplashUp = True
    frmSplash.Paint
    frmSplash.Refresh
    Load frmMain
    frmSplash.Progress "Loading geometry kernel..."
    frmSplash.Progress "Registering MSCOMCTL.OCX..."
    frmSplash.Progress "Reticulating B-splines..."
    frmSplash.Progress "Rounding edges..."
    frmSplash.Progress "Hiding menu items you don't use..."
    frmSplash.Progress "Checking Year 2000 compliance..."
    frmMain.Show
    PlaceMainWindow frmMain.hWnd, True
    OwnIcon frmMain.hWnd
    Dim sFile As String
    sFile = CommandLineFile()
    If Len(sFile) > 0 Then
        frmSplash.Progress "Opening " & FileTitle(sFile) & "..."
        OpenPartFile sFile
    Else
        StartPageShow
    End If
    RemoteStart
    frmSplash.Progress "Ready."
    ' /SPLASH leaves the splash up for 15 seconds, for screenshots
    If InStr(UCase$(Command$), "/SPLASH") > 0 Then
        Dim t As Single
        frmSplash.ZOrder 0
        t = Timer
        Do While Timer - t < 15 And Timer >= t
            DoEvents
        Loop
    End If
    Unload frmSplash
    SplashUp = False
    Started = True
    UpdateStart
    If InStr(UCase$(Command$), "/UPGRADE") > 0 Then RunCommand "Upgrade"
End Sub

' The file named on the command line, with its whole path, or "": the
' first thing that isn't a /SWITCH, with or without quotes round it.
Private Function CommandLineFile() As String
    Dim s As String, q As Long
    s = Trim$(Command$)
    Do While Left$(s, 1) = "/"
        q = InStr(s, " ")
        If q = 0 Then Exit Function
        s = Trim$(Mid$(s, q + 1))
    Loop
    If Left$(s, 1) = Chr$(34) Then
        q = InStr(2, s, Chr$(34))
        If q = 0 Then q = Len(s) + 1
        s = Mid$(s, 2, q - 2)
    Else
        q = InStr(s, " /")
        If q > 0 Then s = Left$(s, q - 1)
        s = Trim$(s)
    End If
    If Len(s) = 0 Then Exit Function
    If Mid$(s, 2, 1) <> ":" And Left$(s, 1) <> "\" Then
        If Right$(CurDir$, 1) = "\" Then s = CurDir$ & s Else s = CurDir$ & "\" & s
    End If
    CommandLineFile = s
End Function
