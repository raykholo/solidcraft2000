' stl.bas - Export for Rapid Prototyping: the part as a binary STL file.
'
' The 1989 rules are kept: every triangle faces out, neighbours share whole
' edges, everything sits in the all-positive corner of space, millimeters.
' The header must not begin with "solid", or some programs read it as text.

' Writes n triangles to sPath. Returns True if it worked; LastFileError says
' what went wrong otherwise.
Function WriteStl(t() As TTri, ByVal n As Long, ByRef sPath As String, ByRef sTitle As String) As Boolean
    Dim As Long i, at = 84, k
    Dim As Double mx, my, mz, nx, ny, nz
    If n = 0 Then LastFileError = "There is nothing solid to write.": Return False
    ' the lowest corner, so everything can be moved to x, y, z >= 0
    mx = t(0).X1: my = t(0).Y1: mz = t(0).Z1
    For i = 0 To n - 1
        With t(i)
            mx = Min3(Min3(mx, .X1, .X2), .X3, .X3)
            my = Min3(Min3(my, .Y1, .Y2), .Y3, .Y3)
            mz = Min3(Min3(mz, .Z1, .Z2), .Z3, .Z3)
        End With
    Next i
    Dim As String hdr = Left("Binary STL from SolidCraft 2000: " & sTitle & ", mm" & Space(80), 80)
    Dim As String b = hdr & MkL(n) & String(n * 50, 0)
    For i = 0 To n - 1
        TriNormal t(i), nx, ny, nz
        With t(i)
            Dim v(0 To 11) As Single = {nx, ny, nz, .X1 - mx, .Y1 - my, .Z1 - mz, .X2 - mx, .Y2 - my, .Z2 - mz, .X3 - mx, .Y3 - my, .Z3 - mz}
            Dim As UByte Ptr p = CPtr(UByte Ptr, @v(0))
            For k = 0 To 47: b[at + k] = p[k]: Next k
        End With
        at += 50                          ' and two bytes of nothing
    Next i
    Return WriteWhole(sPath, b)
End Function
