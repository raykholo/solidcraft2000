' fileio.bas - files and folders: writing a file whole or not at all, saying
' exactly what went wrong, and the few settings that are kept.
'
' Nothing here guesses. A message names the file or folder, and says what the
' system said about it.

#include "version.bi"

Extern "C"
Declare Function c_access Alias "access" (ByVal p As ZString Ptr, ByVal mode As Long) As Long
Declare Function c_mkdir Alias "mkdir" (ByVal p As ZString Ptr, ByVal mode As ULong) As Long
Declare Function c_creat Alias "creat" (ByVal p As ZString Ptr, ByVal mode As ULong) As Long
Declare Function c_close Alias "close" (ByVal fd As Long) As Long
Declare Function c_fsync Alias "fsync" (ByVal fd As Long) As Long
Declare Function c_unlink Alias "unlink" (ByVal p As ZString Ptr) As Long
Declare Function c_rename Alias "rename" (ByVal a As ZString Ptr, ByVal b As ZString Ptr) As Long
Declare Function c_realpath Alias "realpath" (ByVal p As ZString Ptr, ByVal res As ZString Ptr) As ZString Ptr
Declare Sub c_free Alias "free" (ByVal p As Any Ptr)
Declare Function c_strerror Alias "strerror" (ByVal e As Long) As ZString Ptr
Declare Function c_errno Alias "__errno_location" () As Long Ptr
Declare Function c_write Alias "write" (ByVal fd As Long, ByVal buf As Any Ptr, ByVal n As UInteger) As Integer
Declare Function c_opendir Alias "opendir" (ByVal p As ZString Ptr) As Any Ptr
Declare Function c_closedir Alias "closedir" (ByVal d As Any Ptr) As Long
Declare Function c_getpid Alias "getpid" () As Long
End Extern

Const A_EXISTS = 0, A_WRITE = 2, A_READ = 4
Const E_PERM = 1, E_NOENT = 2, E_ACCES = 13, E_NOTDIR = 20, E_ISDIR = 21, E_NOSPC = 28, E_ROFS = 30, E_DQUOT = 122

Dim Shared LastFileError As String       ' what went wrong, in words
Dim Shared LastFileErrno As Long         ' and as the system's own number

Function HomeDir() As String
    Dim As String h = Environ("HOME")
    If Len(h) = 0 Then h = "/"
    Return h
End Function

Function IsDir(ByRef p As String) As Boolean
    Dim As Any Ptr d
    If Len(p) = 0 Then Return False
    d = c_opendir(StrPtr(p))
    If d Then c_closedir d: Return True
    ' there, but it can't be listed: still a folder
    Return *c_errno() = E_ACCES And c_access(StrPtr(p), A_EXISTS) = 0
End Function

Function IsFile(ByRef p As String) As Boolean
    If Len(p) = 0 Then Return False
    Return c_access(StrPtr(p), A_EXISTS) = 0 And Not IsDir(p)
End Function

Function JoinPath(ByRef a As String, ByRef b As String) As String
    If Right(a, 1) = "/" Then Return a & b
    Return a & "/" & b
End Function

Function ParentDir(ByRef p As String) As String
    Dim As Long k = InStrRev(p, "/")
    If k = 0 Then Return "."
    If k = 1 Then Return "/"
    Return Left(p, k - 1)
End Function

Function FileNameOf(ByRef p As String) As String
    Return Mid(p, InStrRev(p, "/") + 1)
End Function

' Makes a folder, and the ones above it. True if it's there afterwards.
Function EnsureDir(ByRef p As String) As Boolean
    If IsDir(p) Then Return True
    If p = "/" Or p = "." Or Len(p) = 0 Then Return False
    If Not EnsureDir(ParentDir(p)) Then Return False
    c_mkdir StrPtr(p), &o777
    LastFileErrno = *c_errno()
    Return IsDir(p)
End Function

' The Documents folder, under whatever name the desktop gave it
' (~/Dokumente, say), or ~/Documents. It may not exist yet: whoever
' suggests it makes it when it's used.
Function DocsDir() As String
    Dim As String cfg = Environ("XDG_CONFIG_HOME"), l
    If Len(cfg) = 0 Then cfg = JoinPath(HomeDir(), ".config")
    Dim As Long fh = FreeFile
    If Open(JoinPath(cfg, "user-dirs.dirs") For Input As #fh) = 0 Then
        Do Until EOF(fh)
            Line Input #fh, l
            l = Trim(l)
            If Left(l, 18) = "XDG_DOCUMENTS_DIR=" Then
                l = Trim(Mid(l, 19), """")
                If Left(l, 5) = "$HOME" Then l = HomeDir() & Mid(l, 6)
                Do While Len(l) > 1 And Right(l, 1) = "/"
                    l = Left(l, Len(l) - 1)
                Loop
                If Left(l, 1) = "/" Then Close #fh: Return l
            End If
        Loop
        Close #fh
    End If
    Return JoinPath(HomeDir(), "Documents")
End Function

' What the system said about writing sPath, in words, with the name of the
' thing it's about.
Function WriteTrouble(ByRef sPath As String, ByVal e As Long) As String
    Dim As String sDir = ParentDir(sPath)
    If Not IsDir(sDir) Then Return "This folder does not exist:" & Chr(10) & sDir
    If IsDir(sPath) Then Return "There is already a folder with that name:" & Chr(10) & sPath
    Select Case e
    Case E_ACCES, E_PERM
        If c_access(StrPtr(sDir), A_WRITE) <> 0 Then Return "You don't have permission to write in this folder:" & Chr(10) & sDir
        Return "You don't have permission to change this file:" & Chr(10) & sPath
    Case E_ROFS: Return "This folder is read-only:" & Chr(10) & sDir
    Case E_NOSPC, E_DQUOT: Return "There is no space left on the disk with this folder:" & Chr(10) & sDir
    End Select
    Return "The system says """ & *c_strerror(e) & """ about this file:" & Chr(10) & sPath
End Function

Function WriteFd(ByRef sPath As String, ByRef buf As String) As Long
    ' 0 if all of it was written, else the error number
    Dim As Long fd = c_creat(StrPtr(sPath), &o666), e
    Dim As Integer n, sent
    If fd < 0 Then Return *c_errno()
    Do While sent < Len(buf)
        n = c_write(fd, StrPtr(buf) + sent, Len(buf) - sent)
        If n <= 0 Then e = *c_errno(): c_close fd: Return IIf(e, e, E_NOSPC)
        sent += n
    Loop
    If c_fsync(fd) <> 0 Then
        e = *c_errno()
        If e = E_NOSPC Or e = E_DQUOT Or e = 5 Then c_close fd: Return e      ' some file systems can't sync at all: that's no error
    End If
    If c_close(fd) <> 0 Then Return *c_errno()
    Return 0
End Function

' Writes the whole file, or leaves the one that was there alone: it's written
' next to it first, and takes its place only when it's complete. False if it
' didn't work; LastFileError says why.
Function WriteWhole(ByRef sPath As String, ByRef buf As String) As Boolean
    Dim As String target = sPath, tmp
    Dim As ZString Ptr rp = c_realpath(StrPtr(sPath), 0)      ' through a link, to the file itself
    Dim As Long e
    If rp Then target = *rp: c_free rp
    Dim As String sDir = ParentDir(target)
    LastFileError = "": LastFileErrno = 0
    If IsDir(target) Then
        e = E_ISDIR
    ElseIf IsFile(target) AndAlso c_access(StrPtr(target), A_WRITE) <> 0 Then
        e = *c_errno()
    ElseIf IsFile(target) AndAlso c_access(StrPtr(sDir), A_WRITE) <> 0 Then
        e = WriteFd(target, buf)                 ' the file is ours, the folder isn't
    Else
        tmp = target & ".new" & c_getpid()
        e = WriteFd(tmp, buf)
        If e = 0 AndAlso c_rename(StrPtr(tmp), StrPtr(target)) <> 0 Then e = *c_errno()
        If e Then c_unlink StrPtr(tmp)
    End If
    If e = 0 Then Return True
    LastFileErrno = e
    LastFileError = WriteTrouble(sPath, e)
    Return False
End Function

' Why sPath can't be opened, or "" if it can.
Function ReadTrouble(ByRef sPath As String) As String
    If IsDir(sPath) Then Return "This is a folder, not a part:" & Chr(10) & sPath
    If c_access(StrPtr(sPath), A_EXISTS) <> 0 Then
        If *c_errno() = E_ACCES Then Return "You don't have permission to look in this folder:" & Chr(10) & ParentDir(sPath)
        If Not IsDir(ParentDir(sPath)) Then Return "This folder does not exist:" & Chr(10) & ParentDir(sPath)
        Return "This file does not exist:" & Chr(10) & sPath
    End If
    If c_access(StrPtr(sPath), A_READ) <> 0 Then Return "You don't have permission to read this file:" & Chr(10) & sPath
    Return ""
End Function

' ---- the settings: $XDG_CONFIG_HOME/SolidCraft2000/settings.ini ----

Function ConfigDir() As String
    Dim As String c = Environ("XDG_CONFIG_HOME")
    If Left(c, 1) <> "/" Then c = JoinPath(HomeDir(), ".config")
    Return JoinPath(c, "SolidCraft2000")
End Function

Function SettingsFile() As String
    Return JoinPath(ConfigDir(), "settings.ini")
End Function

Function SettingsText() As String
    Dim As String l, r
    Dim As Long fh = FreeFile
    If Open(SettingsFile() For Input As #fh) <> 0 Then Return ""
    Do Until EOF(fh)
        Line Input #fh, l
        If Len(Trim(l)) Then r &= Trim(l) & Chr(10)
    Loop
    Close #fh
    Return r
End Function

Function SettingGet(ByRef key As String, ByRef sDefault As String = "") As String
    Dim As String t = Chr(10) & SettingsText()
    Dim As Long p = InStr(t, Chr(10) & key & "=")
    If p = 0 Then Return sDefault
    p += Len(key) + 2
    Return Mid(t, p, InStr(p, t, Chr(10)) - p)
End Function

Function SettingPut(ByRef key As String, ByRef v As String) As Boolean
    Dim As String rest = SettingsText(), r, l
    If SettingGet(key, Chr(1)) = v Then Return True
    Do While Len(rest)
        Dim As Long p = InStr(rest, Chr(10))
        l = Left(rest, p - 1): rest = Mid(rest, p + 1)
        If Left(l, Len(key) + 1) <> key & "=" Then r &= l & Chr(10)
    Loop
    r &= key & "=" & v & Chr(10)
    If Not EnsureDir(ConfigDir()) Then
        LastFileError = WriteTrouble(SettingsFile(), LastFileErrno)
        Return False
    End If
    Return WriteWhole(SettingsFile(), r)
End Function
