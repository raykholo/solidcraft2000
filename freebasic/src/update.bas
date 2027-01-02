' update.bas - SolidCraft Update (Help menu): is there a newer version?
'
' It asks GitHub one thing, the name of the newest release, and sends nothing
' but the question. curl does the asking, in the background: the window never
' waits. By itself it asks at most once a day, and then it says something only
' if there is a newer version. Without curl, or without a network, the answer
' is "don't know", which it mentions only to somebody who asked.
'
' For tests, SC2000_UPDATE_TEST gives the answer, and no network is used:
' "offline", or a version such as v1.4.0. Where CI is set, and in a headless or
' remote-controlled run, it never asks by itself, unless SC2000_UPDATE_AUTO is 1.

Const UPD_API = "https://api.github.com/repos/raykholo/solidcraft2000/releases/latest"
Const UPD_PAGE = "https://github.com/raykholo/solidcraft2000/releases/latest"
Const UPD_OFFLINE_TEXT = "SolidCraft 2000 could not reach GitHub, so it does not know whether there is a newer version."

Enum
    UPD_IDLE
    UPD_ASKING
    UPD_NEWEST
    UPD_READY
    UPD_OFFLINE
End Enum

Dim Shared UpdPhase As Long
Dim Shared UpdNew As String              ' the newest version, as "1.4.0"
Dim Shared UpdAskedAt As Double
Dim Shared UpdAutoAt As Double           ' when to ask by itself; 0: not
Dim Shared UpdOpen As Boolean            ' the window is up

' ---- asking ----

Function ShellQuote(ByRef s As String) As String
    Dim As String r = "'"
    Dim As Long i
    For i = 1 To Len(s)
        If Mid(s, i, 1) = "'" Then r &= "'\''" Else r &= Mid(s, i, 1)
    Next
    Return r & "'"
End Function

Function InPath(ByRef nm As String) As Boolean
    Dim As String p = Environ("PATH") & ":"
    Do While Len(p)
        Dim As Long k = InStr(p, ":")
        Dim As String f = JoinPath(Left(p, k - 1), nm)
        If k > 1 AndAlso c_access(StrPtr(f), 1) = 0 Then Return True
        p = Mid(p, k + 1)
    Loop
    Return False
End Function

Function UpdFile(ByRef ending As String) As String
    Return JoinPath(ConfigDir(), "update-check." & ending)
End Function

Sub UpdForget()
    Dim As String a = UpdFile("new"), b = UpdFile("ok"), c = UpdFile("no")
    c_unlink StrPtr(a): c_unlink StrPtr(b): c_unlink StrPtr(c)
End Sub

Sub UpdAnswer(ByRef tag As String)
    UpdNew = VersionNumber(tag)
    If Len(UpdNew) = 0 Then
        UpdPhase = UPD_OFFLINE
    ElseIf CompareVersions(UpdNew, SC_VERSION) > 0 Then
        UpdPhase = UPD_READY
    Else
        UpdPhase = UPD_NEWEST
    End If
    LogLine "update: " & IIf(UpdPhase = UPD_OFFLINE, "no answer", IIf(UpdPhase = UPD_READY, "newer: " & UpdNew, "this is the newest"))
    NeedRedraw = True
End Sub

Sub UpdAsk()
    UpdPhase = UPD_ASKING: UpdAskedAt = Timer: UpdNew = ""
    If Len(Environ("SC2000_UPDATE_TEST")) Then Exit Sub
    If Not InPath("curl") OrElse Not EnsureDir(ConfigDir()) Then Exit Sub          ' UpdPoll says "offline"
    UpdForget
    Dim As String a = ShellQuote(UpdFile("new")), b = ShellQuote(UpdFile("ok")), c = ShellQuote(UpdFile("no"))
    Shell "( curl -fsS --proto '=https' --max-time 20 --max-filesize 2000000 -A SolidCraft2000 -H 'Accept: application/vnd.github+json' -o " & a & _
        " '" & UPD_API & "' && mv " & a & " " & b & " || { rm -f " & a & "; : > " & c & "; } ) < /dev/null > /dev/null 2>&1 &"
End Sub

' Has the answer come?
Sub UpdPoll()
    If UpdPhase <> UPD_ASKING Then Exit Sub
    Dim As String fixed = Environ("SC2000_UPDATE_TEST")
    Dim As Double waited = Timer - UpdAskedAt
    If Len(fixed) Then
        If waited > 0.4 Or waited < 0 Then UpdAnswer IIf(fixed = "offline", "", fixed)
        Exit Sub
    End If
    If IsFile(UpdFile("ok")) Then
        Dim As Long fh = FreeFile
        Dim As String t
        If Open(UpdFile("ok") For Binary Access Read As #fh) = 0 Then
            t = String(LOF(fh), 0)
            If Len(t) Then Get #fh, , t
            Close #fh
        End If
        UpdForget
        UpdAnswer TagIn(t)
    ElseIf IsFile(UpdFile("no")) Or waited > 25 Or waited < 0 Or Not InPath("curl") Then
        UpdForget
        UpdAnswer ""
    End If
End Sub

' ---- the window ----

Const UC_HEAD = 0, UC_TEXT = 1, UC_DAILY = 2, UC_A = 3, UC_B = 4

Sub UpdShow(ByVal d As TDlg Ptr)
    Dim As String hd, tx, a, b
    Select Case UpdPhase
    Case UPD_ASKING: hd = "One moment...": tx = "Asking GitHub for the newest version number.": b = "Cancel"
    Case UPD_NEWEST: hd = "You are up to date.": tx = "SolidCraft 2000 " & SC_VERSION & " is the newest version.": b = "Close"
    Case UPD_READY: hd = "There is a new version!": tx = "SolidCraft 2000 " & UpdNew & " is ready. You have " & SC_VERSION & ".": a = "&Get it": b = "&Later"
    Case Else: hd = "No answer.": tx = UPD_OFFLINE_TEXT: a = "&Try again": b = "Close"
    End Select
    d->c(UC_HEAD).text = hd
    d->c(UC_TEXT).text = FitLines(tx, 270)
    d->c(UC_A).text = a: d->c(UC_A).hidden = (Len(a) = 0)
    d->c(UC_A).isDefault = (Len(a) > 0): d->c(UC_B).isDefault = (Len(a) = 0)
    d->c(UC_B).text = b
    d->focus = IIf(Len(a), UC_A, UC_B)
    d->user = CPtr(Any Ptr, CInt(UpdPhase))
End Sub

Sub UpdDraw(ByVal dp As Any Ptr)
    Dim As TDlg Ptr d = dp
    Dim As Long ox = ClientX(*d), oy = ClientY(*d), h = d->h - 25
    GradientV ox, oy, 116, h, TEAL_LIGHT, TEAL_DARK
    DrawLogo ox + 54, oy + 58, 11, &hFFFFFFFF
    TextAt ox + 10, oy + 112, "SolidCraft", &hFFFFFFFF, True
    TextAt ox + 10, oy + 128, "Update", &hFFFFEC8C, True, 2
    HLine ox + 130, oy + 104, d->w - 150, C_SHADOW: HLine ox + 130, oy + 105, d->w - 150, C_HILITE
    If UpdPhase = UPD_ASKING Then
        ' the little bar that slides along
        Dim As Long bx = (CLng(Int(Timer * 60)) Mod 210)
        Bevel ox + 132, oy + 76, 266, 14, BEV_SUNKEN
        Fill ox + 134, oy + 78, 262, 10, C_WINDOW
        Fill ox + 134 + bx, oy + 78, 52, 10, TEAL_DARK
    End If
End Sub

Sub UpdDlgTick(ByVal dp As Any Ptr)
    Dim As TDlg Ptr d = dp
    UpdPoll
    If CInt(d->user) <> UpdPhase Then UpdShow d
End Sub

Sub OpenWebPage(ByRef url As String)
    LogLine "open: " & url
    If InPath("xdg-open") Then
        Shell "xdg-open " & ShellQuote(url) & " < /dev/null > /dev/null 2>&1 &"
    Else
        MsgBox "This computer has no xdg-open, which opens web pages. The page is:" & Chr(10) & Chr(10) & url, MB_INFO, "SolidCraft Update"
    End If
End Sub

Function UpdClick(ByVal dp As Any Ptr, ByVal ci As Long) As Boolean
    Dim As TDlg Ptr d = dp
    Select Case ci
    Case UC_DAILY
        If Not SettingPut("update-daily", IIf(d->c(UC_DAILY).checked, "1", "0")) Then
            d->c(UC_DAILY).checked = Not d->c(UC_DAILY).checked
            MsgBox "The setting was not saved, so nothing has changed." & Chr(10) & Chr(10) & LastFileError, MB_EXCLAMATION, "SolidCraft Update"
        End If
        Return False
    Case UC_A
        If UpdPhase = UPD_READY Then OpenWebPage UPD_PAGE: Return True
        UpdAsk: UpdShow d
        Return False
    Case UC_B
        Return True
    End Select
    Return False
End Function

Sub UpdWindow()
    Dim d As TDlg
    If UpdOpen Then Exit Sub
    UpdOpen = True
    d.title = "SolidCraft Update"
    d.w = 426: d.h = 212
    CenterDialog d
    AddCtl d, CT_LABEL, 132, 18, 270, 13, "": d.c(UC_HEAD).bold = True
    AddCtl d, CT_LABEL, 132, 40, 270, 52, ""
    AddCtl d, CT_CHECK, 132, 116, 270, 16, "Look for a new version &once a day"
    d.c(UC_DAILY).checked = SettingGet("update-daily", "1") <> "0"
    AddCtl d, CT_BUTTON, 246, 150, 75, 23, ""
    AddCtl d, CT_BUTTON, 327, 150, 75, 23, "": d.c(UC_B).isCancel = True
    d.drawFn = @UpdDraw
    d.clickFn = @UpdClick
    d.tickFn = @UpdDlgTick
    UpdShow @d
    RunDialog d
    UpdPhase = UPD_IDLE
    UpdOpen = False
End Sub

' Help, SolidCraft Update...
Sub CmdUpdate()
    UpdAutoAt = 0
    If UpdPhase <> UPD_ASKING Then UpdAsk
    UpdWindow
End Sub

' ---- by itself, once a day ----

Sub UpdStart()
    Dim As Double last = Val(SettingGet("update-asked"))
    Dim As Boolean force = Environ("SC2000_UPDATE_AUTO") = "1"
    If Not force And (HeadlessMode Or RemoteMode Or Len(Environ("CI")) > 0) Then Exit Sub
    If SettingGet("update-daily", "1") = "0" Then Exit Sub
    If Now - last < 1 And Now >= last Then Exit Sub
    UpdAutoAt = Timer + 4
End Sub

Sub UpdTick()
    If UpdOpen Then Exit Sub
    If UpdAutoAt > 0 And Timer > UpdAutoAt Then
        UpdAutoAt = 0
        ' written down first: if that fails, it would ask at every start
        If SettingPut("update-asked", Str(Now)) Then LogLine "update: asking by itself": UpdAsk
    End If
    If UpdPhase = UPD_ASKING Then UpdPoll
    If UpdPhase = UPD_NEWEST Or UpdPhase = UPD_OFFLINE Then UpdPhase = UPD_IDLE        ' nothing to say
    ' a newer version: said when nobody is in the middle of something
    If UpdPhase = UPD_READY And DlgTop < 0 And OpenMenu < 0 And MouseBtn = 0 Then UpdWindow
End Sub
