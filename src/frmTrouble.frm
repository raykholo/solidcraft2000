VERSION 5.00
Begin VB.Form frmTrouble
   BorderStyle     =   3  'Fixed Dialog
   Caption         =   "SolidCraft 2000"
   ClientHeight    =   3060
   ClientLeft      =   45
   ClientTop       =   330
   ClientWidth     =   6900
   LinkTopic       =   "Form1"
   MaxButton       =   0   'False
   MinButton       =   0   'False
   ShowInTaskbar   =   0   'False
   StartUpPosition =   1  'CenterOwner
   Begin VB.PictureBox picIcon
      AutoRedraw      =   -1  'True
      BorderStyle     =   0  'None
      Height          =   480
      Left            =   240
      ScaleHeight     =   32
      ScaleMode       =   3  'Pixel
      ScaleWidth      =   32
      TabIndex        =   3
      TabStop         =   0   'False
      Top             =   240
      Width           =   480
   End
   Begin VB.TextBox txtPath
      BackColor       =   &H8000000F&
      Height          =   690
      Left            =   960
      Locked          =   -1  'True
      MultiLine       =   -1  'True
      TabIndex        =   2
      Top             =   600
      Width           =   5700
   End
   Begin VB.CommandButton cmdHelp
      Caption         =   "Choose another..."
      Default         =   -1  'True
      Height          =   375
      Left            =   2880
      TabIndex        =   0
      Top             =   2460
      Width           =   2535
   End
   Begin VB.CommandButton cmdNo
      Cancel          =   -1  'True
      Caption         =   "Close"
      Height          =   375
      Left            =   5565
      TabIndex        =   1
      Top             =   2460
      Width           =   1095
   End
   Begin VB.Label lblWhat
      Height          =   285
      Left            =   960
      TabIndex        =   4
      Top             =   270
      Width           =   5700
   End
   Begin VB.Label lblWhy
      Height          =   855
      Left            =   960
      TabIndex        =   5
      Top             =   1440
      Width           =   5700
   End
End
Attribute VB_Name = "frmTrouble"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = False
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = False
' frmTrouble - something is wrong with a file: which file, with its whole
' path, what is wrong with it, and a button that helps. (modTrouble has the
' words.) The path is in a box because a label would cut a long one off.
Option Explicit

Private Declare Function LoadIcon Lib "user32" Alias "LoadIconA" (ByVal hInstance As Long, ByVal lpIconName As Long) As Long
Private Declare Function DrawIcon Lib "user32" (ByVal hDC As Long, ByVal X As Long, ByVal Y As Long, ByVal hIcon As Long) As Long
Private Const IDI_EXCLAMATION As Long = 32515

Private mHelp As Boolean

Private Sub Form_Load()
    ClassicLook Me
    picIcon.Cls
    DrawIcon picIcon.hDC, 0, 0, LoadIcon(0, IDI_EXCLAMATION)
    picIcon.Refresh
End Sub

' True if the button that helps was pressed.
Public Function Ask(ByVal sWhat As String, ByVal sPath As String, ByVal sWhy As String, _
                    ByVal sHelp As String, ByVal sNo As String) As Boolean
    lblWhat.Caption = sWhat
    txtPath.Text = sPath
    lblWhy.Caption = sWhy
    cmdHelp.Caption = sHelp
    cmdNo.Caption = sNo
    mHelp = False
    Show vbModal, frmMain
    Ask = mHelp
End Function

Private Sub Form_Activate()
    cmdHelp.SetFocus
End Sub

Private Sub cmdHelp_Click()
    mHelp = True
    Hide
End Sub

Private Sub cmdNo_Click()
    Hide
End Sub

Private Sub Form_QueryUnload(Cancel As Integer, UnloadMode As Integer)
    If UnloadMode = vbFormControlMenu Then
        Cancel = 1
        Hide
    End If
End Sub
