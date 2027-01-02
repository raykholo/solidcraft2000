Attribute VB_Name = "modTrouble"
' modTrouble - errors with files. Each one names the file with its path, says
' what is wrong with it (only what SolidCraft 2000 has checked, no guesses),
' and has a button that helps. The joke errors are elsewhere, and stay jokes.
Option Explicit

Public LoadWhy As String         ' why LoadDesign or ImportSolidCraft said no
Public LoadNewer As Boolean      ' ...because the part is from a newer version
Public SaveWhy As String         ' why a file couldn't be written

' "C:\Parts\Lid.sc2" -> "C:\Parts"
Public Function FolderOf(ByVal sPath As String) As String
    Dim p As Long
    p = InStrRev(sPath, "\")
    If p > 1 Then FolderOf = Left$(sPath, p - 1)
End Function

' The first folder on the way to this file that isn't there, or "".
Private Function MissingFolder(ByVal sPath As String) As String
    Dim s As String
    s = FolderOf(sPath)
    Do While Len(s) > 0
        If FolderExists(s & "\") Then Exit Function
        If Left$(s, 2) = "\\" And InStr(3, s, "\") = 0 Then Exit Function     ' a computer, not a folder
        MissingFolder = s
        s = FolderOf(s)
    Loop
End Function

' "" if the folder is there.
Private Function FolderTrouble(ByVal sPath As String) As String
    Dim m As String
    m = MissingFolder(sPath)
    If Len(m) = 0 Then Exit Function
    If Len(m) = 2 And Right$(m, 1) = ":" Then
        FolderTrouble = "There is no drive " & m & " on this computer now."
    Else
        FolderTrouble = "The folder """ & Mid$(m, InStrRev(m, "\") + 1) & """ in that path isn't there."
    End If
End Function

' Why this file can't be opened, as far as the disk can tell, or "".
Public Function FileTrouble(ByVal sPath As String) As String
    If FileExists(sPath) Then Exit Function
    FileTrouble = FolderTrouble(sPath)
    If Len(FileTrouble) > 0 Then Exit Function
    If FolderExists(sPath) Then
        FileTrouble = "That's a folder, not a part."
    Else
        FileTrouble = "There is no file with that name in that folder."
    End If
End Function

Public Sub CantOpen(ByVal sPath As String, ByVal sWhy As String)
    If SplashUp Then frmSplash.Hide
    Screen.MousePointer = vbDefault
    If LoadNewer Then
        If frmTrouble.Ask("SolidCraft 2000 can't open this part:", sPath, sWhy, "SolidCraft &Update...", "Close") Then RunCommand "Update"
    Else
        If frmTrouble.Ask("SolidCraft 2000 can't open this part:", sPath, sWhy, "&Choose another part...", "Close") Then RunCommand "Open"
    End If
End Sub

' True if the person wants another folder. sWhat is "this part", "the STL file"...
Public Function CantSave(ByVal sPath As String, ByVal sWhat As String) As Boolean
    Dim sWhy As String
    Screen.MousePointer = vbDefault
    sWhy = FolderTrouble(sPath)
    If Len(sWhy) = 0 Then sWhy = "What happened: " & SaveWhy & "."
    sWhy = Replace(sWhy, "..", ".") & vbCrLf & "The part is still open in SolidCraft 2000, with everything in it."
    CantSave = frmTrouble.Ask("SolidCraft 2000 can't save " & sWhat & ":", sPath, sWhy, "&Choose another folder...", "Cancel")
End Function
