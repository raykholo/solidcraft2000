Attribute VB_Name = "modFileDlg"
' modFileDlg - Open and Save As through comdlg32, no OCX needed.
Option Explicit

Private Type OPENFILENAME
    lStructSize As Long
    hwndOwner As Long
    hInstance As Long
    lpstrFilter As String
    lpstrCustomFilter As String
    nMaxCustFilter As Long
    nFilterIndex As Long
    lpstrFile As String
    nMaxFile As Long
    lpstrFileTitle As String
    nMaxFileTitle As Long
    lpstrInitialDir As String
    lpstrTitle As String
    Flags As Long
    nFileOffset As Integer
    nFileExtension As Integer
    lpstrDefExt As String
    lCustData As Long
    lpfnHook As Long
    lpTemplateName As String
End Type

Private Declare Function GetOpenFileName Lib "comdlg32.dll" Alias "GetOpenFileNameA" (pOpenfilename As OPENFILENAME) As Long
Private Declare Function GetSaveFileName Lib "comdlg32.dll" Alias "GetSaveFileNameA" (pOpenfilename As OPENFILENAME) As Long

Private Declare Function GetFileAttributes Lib "kernel32" Alias "GetFileAttributesA" (ByVal lpFileName As String) As Long
Private Declare Function SHGetFolderPath Lib "shell32.dll" Alias "SHGetFolderPathA" (ByVal hwndOwner As Long, ByVal nFolder As Long, ByVal hToken As Long, ByVal dwFlags As Long, ByVal pszPath As String) As Long
Private Const CSIDL_PERSONAL As Long = &H5
Private Const CSIDL_FLAG_CREATE As Long = &H8000&
Private Const INVALID_FILE_ATTRIBUTES As Long = -1
Private Const FILE_ATTRIBUTE_DIRECTORY As Long = &H10

Private Const OFN_HIDEREADONLY As Long = &H4
Private Const OFN_OVERWRITEPROMPT As Long = &H2
Private Const OFN_PATHMUSTEXIST As Long = &H800
Private Const OFN_FILEMUSTEXIST As Long = &H1000

Public Const PART_EXT As String = "sc2"      ' three letters: 8.3 names are back in fashion

' Whether a file or folder is there. GetFileAttributes, rather than Dir$,
' because it works the same on every Windows since NT, and on ReactOS.
Public Function FileExists(ByVal sPath As String) As Boolean
    Dim a As Long
    a = GetFileAttributes(sPath)
    FileExists = (a <> INVALID_FILE_ATTRIBUTES) And ((a And FILE_ATTRIBUTE_DIRECTORY) = 0)
End Function

Public Function FolderExists(ByVal sPath As String) As Boolean
    Dim a As Long
    a = GetFileAttributes(sPath)
    FolderExists = (a <> INVALID_FILE_ATTRIBUTES) And ((a And FILE_ATTRIBUTE_DIRECTORY) <> 0)
End Function

' Where dialogs start: the user's documents folder, not wherever the
' program was started from (which may be a CD). Windows knows where it is, and
' makes it if it isn't there.
Public Function MyDocuments() As String
    Dim s As String, p As Long
    On Error Resume Next             ' not in every shell32.dll of the year 2000
    s = String$(260, vbNullChar)
    If SHGetFolderPath(0, CSIDL_PERSONAL Or CSIDL_FLAG_CREATE, 0, 0, s) = 0 Then
        p = InStr(s, vbNullChar)
        If p > 1 Then MyDocuments = Left$(s, p - 1)
    End If
    If Right$(MyDocuments, 1) = "\" Then MyDocuments = Left$(MyDocuments, Len(MyDocuments) - 1)
    If Len(MyDocuments) > 0 Then
        If FolderExists(MyDocuments & "\") Then Exit Function
    End If
    MyDocuments = ""
    s = Environ$("USERPROFILE")
    If Len(s) = 0 Then Exit Function
    If FolderExists(s & "\Documents") Then
        MyDocuments = s & "\Documents"
    ElseIf FolderExists(s & "\My Documents") Then
        MyDocuments = s & "\My Documents"
    Else
        MyDocuments = s
    End If
End Function

' A name Windows will take: a design from SolidCraft may be called "Lid 1/2".
Public Function SafeFileName(ByVal s As String) As String
    Dim i As Integer
    For i = 1 To 9
        s = Replace(s, Mid$("\/:*?<>|" & Chr$(34), i, 1), "-")
    Next i
    s = Trim$(Left$(Trim$(Replace(s, vbNullChar, "")), 100))
    If Len(s) = 0 Then s = "Part"
    SafeFileName = s
End Function

' <folder>\<name>.<ext>, with (2), (3)... if that's taken. The folder is My
' Documents if sFolder is "" or has gone.
Public Function FreeFileName(ByVal sFolder As String, ByVal sName As String, ByVal sExt As String) As String
    Dim sBase As String, n As Integer
    If Len(sFolder) > 0 Then
        If Not FolderExists(sFolder & "\") Then sFolder = ""
    End If
    If Len(sFolder) = 0 Then sFolder = MyDocuments()
    sBase = sFolder & "\" & SafeFileName(sName)
    FreeFileName = sBase & "." & sExt
    n = 1
    Do While FileExists(FreeFileName)
        n = n + 1
        FreeFileName = sBase & " (" & n & ")." & sExt
    Loop
End Function

' sFilter is "Description|*.ext", sExt the default extension. Both default to
' parts. sDefault is a name, or a whole path: then the dialog starts there.
Public Function FileDialog(ByVal hOwner As Long, ByVal bSave As Boolean, ByVal sDefault As String, _
                           Optional ByVal sFilter As String = "", Optional ByVal sExt As String = "") As String
    Dim ofn As OPENFILENAME, r As Long, p As Long, sDir As String
    sDir = FolderOf(sDefault)
    If Len(sDir) > 0 Then
        sDefault = Mid$(sDefault, Len(sDir) + 2)
        sDir = sDir & "\"               ' "C:" alone would be wherever C: was last
        If Not FolderExists(sDir) Then sDir = ""
    End If
    If Len(sDir) = 0 Then sDir = MyDocuments()
    If Len(sFilter) = 0 Then sFilter = "SolidCraft 2000 Parts (*." & PART_EXT & ")|*." & PART_EXT
    If Len(sExt) = 0 Then sExt = PART_EXT
    ofn.lStructSize = Len(ofn)
    ofn.hwndOwner = hOwner
    ofn.lpstrFilter = Replace(sFilter, "|", vbNullChar) & vbNullChar & _
                      "All Files (*.*)" & vbNullChar & "*.*" & vbNullChar & vbNullChar
    ofn.nFilterIndex = 1
    ofn.lpstrInitialDir = sDir
    ofn.lpstrFile = sDefault & String$(260 - Len(sDefault), vbNullChar)
    ofn.nMaxFile = 260
    ofn.lpstrDefExt = sExt
    ofn.Flags = OFN_HIDEREADONLY Or OFN_PATHMUSTEXIST
    If bSave Then
        If sExt = PART_EXT Then ofn.lpstrTitle = "Save Part As" Else ofn.lpstrTitle = "Save As"
        ofn.Flags = ofn.Flags Or OFN_OVERWRITEPROMPT
        r = GetSaveFileName(ofn)
    Else
        ofn.lpstrTitle = "Open Part"
        ofn.Flags = ofn.Flags Or OFN_FILEMUSTEXIST
        r = GetOpenFileName(ofn)
    End If
    If r = 0 Then Exit Function
    p = InStr(ofn.lpstrFile, vbNullChar)
    If p > 0 Then FileDialog = Left$(ofn.lpstrFile, p - 1) Else FileDialog = ofn.lpstrFile
End Function
