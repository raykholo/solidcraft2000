' start.bas - where to start: three buttons on an empty program, and the samples.

Const START_N = 3, START_W = 372, START_H = 206

' A part nobody has done anything to yet.
Function Untouched(ByVal p As Long) As Boolean
    Dim As Long s = Parts(p).slot
    Return Docs(s).Count = 0 And DocDirty(s) = False And Len(DocPath(s)) = 0
End Function

' It's there when there's nothing else to look at: no part, or only the empty
' one the program starts with.
Function StartPanelShown() As Boolean
    If ZCount = 0 Then Return True
    If ZCount > 1 Or StartGone Then Return False
    Return Not Parts(ZOrder(0)).minimized And Untouched(ZOrder(0))
End Function

Function StartCaption(ByVal k As Long) As String
    Return IIf(k = 0, "New part", IIf(k = 1, "Open a sample part", "Open..."))
End Function

Function StartHint(ByVal k As Long) As String
    Return IIf(k = 0, "Sketch a shape, then extrude it into a solid.", IIf(k = 1, "See a finished part, and change its numbers.", "A part you have already, or a SolidCraft design."))
End Function

Sub StartRect(ByRef x As Long, ByRef y As Long)
    If ZCount = 0 Then
        x = MdiX + (MdiW - START_W) \ 2: y = MdiY + (MdiH - START_H) \ 2
    Else
        Dim As Long vx, vy, vw, vh
        ViewRect ZOrder(0), vx, vy, vw, vh
        x = vx + (vw - START_W) \ 2: y = vy + (vh - START_H) \ 2
    End If
End Sub

Sub StartButtonRect(ByVal k As Long, ByRef x As Long, ByRef y As Long, ByRef w As Long, ByRef h As Long)
    StartRect x, y
    x += 14: y += 40 + k * 52: w = START_W - 28: h = 46
End Sub

Sub DrawStartPanel()
    Dim As Long x, y, w, h, k, off
    If Not StartPanelShown() Then Exit Sub
    StartRect x, y
    Fill x, y, START_W, START_H, C_FACE
    Bevel x, y, START_W, START_H, BEV_RAISED
    GradientH x + 3, y + 3, START_W - 6, DLG_TITLE_H, C_TITLE1, C_TITLE2
    Text x + 8, y + 7, "Welcome to SolidCraft 2000", C_HILITE, True
    For k = 0 To START_N - 1
        StartButtonRect k, x, y, w, h
        off = IIf(StartDown = k And StartHot = k, 1, 0)
        Fill x, y, w, h, C_FACE
        Bevel x, y, w, h, IIf(off, BEV_PRESSED, BEV_BUTTON)
        DrawIcon x + 9 + off, y + 7 + off, IIf(k = 0, "New", IIf(k = 1, "Shaded", "Open")), 2
        Text x + 54 + off, y + 10 + off, StartCaption(k), C_TEXT, True
        Text x + 54 + off, y + 26 + off, StartHint(k), C_TEXT
        If StartSel = k Then FocusRect x + 4, y + 4, w - 8, h - 8
    Next k
End Sub

Function StartButtonAt(ByVal mx As Long, ByVal my As Long) As Long
    Dim As Long k, x, y, w, h
    If Not StartPanelShown() Then Return -1
    For k = 0 To START_N - 1
        StartButtonRect k, x, y, w, h
        If mx >= x And mx < x + w And my >= y And my < y + h Then Return k
    Next k
    Return -1
End Function

' ---- the samples ----

Function IsPartName(ByRef nm As String) As Boolean
    Return MatchesPattern(nm, "*.sc2;*.sc98;*.solidcraft")
End Function

Function HasParts(ByRef sDir As String) As Boolean
    If Not IsDir(sDir) Then Return False
    Dim As String n = Dir(JoinPath(sDir, "*"), fbReadOnly Or fbArchive)
    Do While Len(n)
        If IsPartName(n) Then Return True
        n = Dir()
    Loop
    Return False
End Function

' Installed, in an AppImage, next to the program (the .tar.gz), or in the source.
Function SamplesDir() As String
    Dim As String e = ExePath(), r
    r = JoinPath(ParentDir(e), "share/solidcraft2000/samples"): If HasParts(r) Then Return r
    r = JoinPath(e, "Samples"): If HasParts(r) Then Return r
    r = JoinPath(ParentDir(ParentDir(e)), "samples"): If HasParts(r) Then Return r
    Return "/usr/share/solidcraft2000/samples"
End Function

Function SampleClick(ByVal dp As Any Ptr, ByVal ci As Long) As Boolean
    Dim As TDlg Ptr d = dp
    If ci = 1 Then
        If d->c(1).tag = 2 Then d->result = IDOK: Return True
        Return False
    End If
    d->result = d->c(ci).id
    Return True
End Function

' The list of samples; the path of the one chosen, or "".
Function ChooseSample(ByRef sDir As String) As String
    Dim d As TDlg
    Dim As Long i
    Dim As String n
    ListCount = 0
    ReDim ListRows(0 To 255)
    n = Dir(JoinPath(sDir, "*"), fbReadOnly Or fbArchive)
    Do While Len(n) > 0 And ListCount < 255
        If IsPartName(n) Then ListRows(ListCount) = "F" & n: ListCount += 1
        n = Dir()
    Loop
    SortRows 0, ListCount - 1
    d.title = "Open a Sample Part"
    d.w = 336: d.h = 222
    CenterDialog d
    AddCtl d, CT_LABEL, 12, 12, 300, 13, "These parts come with SolidCraft 2000:"
    AddCtl d, CT_LIST, 12, 30, 306, 120
    i = AddCtl(d, CT_BUTTON, 162, 162, 75, 23, "&Open", IDOK): d.c(i).isDefault = True
    i = AddCtl(d, CT_BUTTON, 243, 162, 75, 23, "Cancel", IDCANCEL): d.c(i).isCancel = True
    d.clickFn = @SampleClick
    d.focus = 1
    LogLine "samples: " & ListCount & " in " & sDir
    If RunDialog(d) <> IDOK Then Return ""
    If d.c(1).sel < 0 Or d.c(1).sel >= ListCount Then Return ""
    Return JoinPath(sDir, Mid(ListRows(d.c(1).sel), 2))
End Function

Sub CmdSample()
    Dim As String sDir = SamplesDir(), sPath
    If Not HasParts(sDir) Then
        If Ask2("The sample parts were not found. They should be in this folder:" & Chr(10) & sDir, MB_EXCLAMATION, APP_NAME, "Choose a &part...", "Cancel") = 1 Then RunCommand "Open"
        Exit Sub
    End If
    sPath = ChooseSample(sDir)
    ' a sample is opened as a copy: Save asks where to put it
    If Len(sPath) Then OpenFile sPath, True
End Sub

Sub StartPress(ByVal k As Long)
    StartSel = -1
    If k = 1 Then CmdSample: Exit Sub
    If k = 2 Then RunCommand "Open": Exit Sub
    If ZCount = 0 Then CmdNew
    StartGone = True
    SetStatus "New part. Sketch a rectangle (R) or a circle (C), then extrude it (E)."
End Sub

' Tab and the arrows walk over the buttons, Enter presses one.
Function StartKey(ByRef ev As UIEvent) As Boolean
    If ev.ctrl Or ev.alt Or Not StartPanelShown() Then Return False
    Select Case ev.key
    Case K_TAB, K_DOWN, K_UP
        StartSel = IIf(StartSel < 0, 0, (StartSel + IIf(ev.key = K_UP Or ev.shift, START_N - 1, 1)) Mod START_N)
        Return ev.key = K_TAB           ' the arrows are somebody else's too
    Case K_ENTER, K_SPACE
        If StartSel >= 0 Then StartPress StartSel: Return True
    End Select
    Return False
End Function
