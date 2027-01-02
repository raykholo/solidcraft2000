Attribute VB_Name = "modUpdate"
' modUpdate - Help, SolidCraft Update: is there a newer version?
'
' Asks GitHub for the newest release's version number and sends nothing else.
' The request is WinHTTP's own (WinHttpRequest, a part of Windows), and runs
' in the background; the main window's tmrUpdate looks four times a second
' whether the answer is there, so nothing ever waits for the network. Where
' it can't work (no network, or Windows 2000 without today's encryption) the
' answer is "don't know".
'
' It also asks by itself: once a day, five seconds after the start, and then
' shows something only if there is a newer version. The window has a checkbox
' to turn that off.
'
' For tests, the environment variable SC2000_UPDATE_TEST is the answer, and
' the network isn't used: a version number ("v1.4.0"), or "offline". With CI
' set, or under the remote control, nothing is asked automatically unless
' SC2000_UPDATE_TEST says what the answer is.
Option Explicit

Public Const RELEASE_URL As String = "https://github.com/raykholo/solidcraft2000/releases/latest"
Private Const ASK_URL As String = "https://api.github.com/repos/raykholo/solidcraft2000/releases/latest"
Private Const TEST_NAME As String = "SC2000_UPDATE_TEST"

Public Const UP_ASKING As Integer = 1
Public Const UP_NEWEST As Integer = 2
Public Const UP_NEWER As Integer = 3
Public Const UP_UNKNOWN As Integer = 4

Private Const START_TICKS As Long = 20       ' five seconds of tmrUpdate
Private Const MAX_TICKS As Long = 120        ' half a minute, then give up

Public UpdateState As Integer
Public UpdateNumber As String                ' "1.4.0": what GitHub said
Public UpdateWindowOpen As Boolean           ' frmUpdate is on the screen

Private mHttp As Object
Private mFixed As String                     ' the test's answer, if there is one
Private mTicks As Long
Private mWait As Long                        ' ticks until the daily question, 0 for none
Private mAuto As Boolean                     ' asked by itself, not by hand
Private mNews As Boolean                     ' a newer version, not shown yet
Private mBusy As Boolean

' "1.3.0"
Public Function AppNumber() As String
    AppNumber = App.Major & "." & App.Minor & "." & App.Revision
End Function

' ---- the daily question ----

Public Function UpdateDaily() As Boolean
    UpdateDaily = (GetSetting(APP_NAME, "Update", "Daily", "1") <> "0")
End Function

Public Sub UpdateSetDaily(ByVal bOn As Boolean)
    SaveSetting APP_NAME, "Update", "Daily", IIf(bOn, "1", "0")
End Sub

' From Sub Main, once the program is up.
Public Sub UpdateStart()
    If Len(Environ$(TEST_NAME)) = 0 Then
        If Len(Environ$("CI")) > 0 Then Exit Sub
        If InStr(UCase$(Command$), "/REMOTE") > 0 Then Exit Sub
    End If
    mWait = START_TICKS
End Sub

Private Function Today() As String
    Today = Format$(Date, "yyyy-mm-dd")
End Function

Private Sub AskForToday()
    If Not UpdateDaily() Then Exit Sub
    If GetSetting(APP_NAME, "Update", "LastAsked", "") = Today() Then Exit Sub
    SaveSetting APP_NAME, "Update", "LastAsked", Today()
    UpdateAsk
    mAuto = True
End Sub

' ---- asking ----

Public Sub UpdateAsk()
    UpdateStop
    UpdateState = UP_ASKING
    UpdateNumber = ""
    mFixed = Environ$(TEST_NAME)
    If Len(mFixed) > 0 Then Exit Sub
    On Error GoTo NoHttp
    Set mHttp = CreateObject("WinHttp.WinHttpRequest.5.1")
    mHttp.SetTimeouts 10000, 10000, 10000, 10000
    mHttp.Open "GET", ASK_URL, True
    mHttp.SetRequestHeader "User-Agent", "SolidCraft2000"
    mHttp.SetRequestHeader "Accept", "application/vnd.github+json"
    mHttp.Send
    Exit Sub
NoHttp:
    Set mHttp = Nothing          ' the next tick says so
End Sub

' Forgets a question that hasn't been answered.
Public Sub UpdateStop()
    On Error Resume Next
    mWait = 0
    mTicks = 0
    mAuto = False
    mNews = False
    UpdateState = 0
    If Not mHttp Is Nothing Then mHttp.Abort
    Set mHttp = Nothing
End Sub

' Four times a second, from the main window.
Public Sub UpdateTick()
    Dim sTag As String
    If mBusy Then Exit Sub
    mBusy = True
    If mWait > 0 Then
        mWait = mWait - 1
        If mWait = 0 Then AskForToday
    ElseIf UpdateState = UP_ASKING Then
        If HaveAnswer(sTag) Then Answered sTag
    ElseIf mNews Then
        ' not over a dialog: wait until the main window can be used
        If MainWindowFree(frmMain.hWnd) Then
            mNews = False
            frmUpdate.PopUp
        End If
    End If
    mBusy = False
End Sub

' True once it's over. sTag is the version, or "" if GitHub couldn't be reached.
Private Function HaveAnswer(sTag As String) As Boolean
    sTag = ""
    mTicks = mTicks + 1
    If Len(mFixed) > 0 Then
        If LCase$(mFixed) <> "offline" Then sTag = mFixed
        HaveAnswer = True
        Exit Function
    End If
    If mHttp Is Nothing Or mTicks > MAX_TICKS Then
        HaveAnswer = True
        Exit Function
    End If
    On Error GoTo Failed
    If Not CBool(mHttp.WaitForResponse(0)) Then Exit Function
    If CLng(mHttp.Status) = 200 Then sTag = ReadTag(CStr(mHttp.ResponseText))
    HaveAnswer = True
    Exit Function
Failed:
    sTag = ""
    HaveAnswer = True
End Function

Private Sub Answered(ByVal sTag As String)
    Dim bAuto As Boolean
    bAuto = mAuto
    UpdateStop
    UpdateNumber = NumberIn(sTag)
    If Len(UpdateNumber) = 0 Then
        UpdateState = UP_UNKNOWN
    ElseIf CompareVersions(UpdateNumber, AppNumber()) > 0 Then
        UpdateState = UP_NEWER
    Else
        UpdateState = UP_NEWEST
    End If
    If UpdateWindowOpen Then
        frmUpdate.ShowState
    ElseIf bAuto And UpdateState = UP_NEWER Then
        mNews = True
    End If
End Sub

' ---- version numbers ----

' The value of "tag_name" in GitHub's answer, or "".
Private Function ReadTag(ByVal sJson As String) As String
    Dim p As Long, q As Long
    p = InStr(sJson, """tag_name""")
    If p = 0 Then Exit Function
    p = InStr(p + 10, sJson, """")
    If p = 0 Then Exit Function
    q = InStr(p + 1, sJson, """")
    If q = 0 Then Exit Function
    ReadTag = Mid$(sJson, p + 1, q - p - 1)
End Function

' "v1.4.0" -> "1.4.0", and "" for anything that isn't a version number.
Private Function NumberIn(ByVal s As String) As String
    Dim i As Long, c As String
    s = Trim$(s)
    If LCase$(Left$(s, 1)) = "v" Then s = Mid$(s, 2)
    For i = 1 To Len(s)
        c = Mid$(s, i, 1)
        If InStr("0123456789.", c) = 0 Then Exit For
        If i = 1 And c = "." Then Exit For
        NumberIn = NumberIn & c
    Next i
End Function

' 1 if a is newer than b, -1 if it's older, 0 if they're the same. Number by
' number, so 1.10 is newer than 1.9, and what's missing is 0.
Public Function CompareVersions(ByVal a As String, ByVal b As String) As Integer
    Dim aa() As String, bb() As String, i As Long, na As Double, nb As Double
    aa = Split(NumberIn(a) & ".0.0.0.0", ".")
    bb = Split(NumberIn(b) & ".0.0.0.0", ".")
    For i = 0 To 3
        na = Val(aa(i))
        nb = Val(bb(i))
        If na > nb Then
            CompareVersions = 1
            Exit Function
        End If
        If na < nb Then
            CompareVersions = -1
            Exit Function
        End If
    Next i
End Function

' SolidCraft2000.exe /UPDATETEST: nothing if it's right, a run-time error if not.
Public Sub TestUpdate()
    If CompareVersions("1.10", "1.9") <> 1 Then Err.Raise 5
    If CompareVersions("1.9", "1.10") <> -1 Then Err.Raise 5
    If CompareVersions("v1.2", "1.2.0") <> 0 Then Err.Raise 5
    If CompareVersions("V2", "1.99.99") <> 1 Then Err.Raise 5
    If CompareVersions("1.3.0", "1.3.1") <> -1 Then Err.Raise 5
    If CompareVersions("v1.3.0-rc1", "1.3") <> 0 Then Err.Raise 5
    If NumberIn("nightly") <> "" Then Err.Raise 5
    If NumberIn("v1.4.0") <> "1.4.0" Then Err.Raise 5
    If ReadTag("{""url"": ""x"", ""tag_name"": ""v1.4.0"", ""name"": ""y""}") <> "v1.4.0" Then Err.Raise 5
    If ReadTag("{""tag_name"":""v1.4.0""}") <> "v1.4.0" Then Err.Raise 5
    If ReadTag("{""message"": ""Not Found""}") <> "" Then Err.Raise 5
End Sub
