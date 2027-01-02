' versions.bas - comparing version numbers, and finding one in GitHub's answer.

' "v1.10.2-beta" to "1.10.2"; "" if there's no number in it.
Function VersionNumber(ByRef t As String) As String
    Dim As String r, s = Trim(t)
    Dim As Long i
    If LCase(Left(s, 1)) = "v" Then s = Mid(s, 2)
    For i = 0 To Len(s) - 1
        If (s[i] >= Asc("0") And s[i] <= Asc("9")) Or (s[i] = Asc(".") And i > 0) Then r &= Chr(s[i]) Else Exit For
    Next
    Do While Right(r, 1) = "."
        r = Left(r, Len(r) - 1)
    Loop
    Return r
End Function

' -1, 0, or 1: is a older than, the same as, or newer than b? Number by
' number, so 1.10 is newer than 1.9, and 1.2 is the same as 1.2.0.
Function CompareVersions(ByRef a As String, ByRef b As String) As Long
    Dim As String x = VersionNumber(a) & ".", y = VersionNumber(b) & "."
    Do While Len(x) > 0 Or Len(y) > 0
        Dim As Long p = InStr(x, "."), q = InStr(y, ".")
        Dim As LongInt u = ValLng(Left(x, p)), v = ValLng(Left(y, q))
        If u < v Then Return -1
        If u > v Then Return 1
        x = Mid(x, p + 1): y = Mid(y, q + 1)
        If p = 0 Then x = ""
        If q = 0 Then y = ""
    Loop
    Return 0
End Function

' The release's name in GitHub's answer: "tag_name": "v1.4.0"
Function TagIn(ByRef t As String) As String
    Dim As Long p = InStr(t, """tag_name"""), q
    If p = 0 Then Return ""
    p = InStr(p + 10, t, """")
    If p = 0 Then Return ""
    q = InStr(p + 1, t, """")
    If q = 0 Or q - p > 40 Then Return ""
    Return VersionNumber(Mid(t, p + 1, q - p - 1))
End Function

