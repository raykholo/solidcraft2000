VERSION 5.00
Begin VB.Form frmUpdate
   BorderStyle     =   3  'Fixed Dialog
   Caption         =   "SolidCraft Update"
   ClientHeight    =   2760
   ClientLeft      =   45
   ClientTop       =   330
   ClientWidth     =   6300
   LinkTopic       =   "Form1"
   MaxButton       =   0   'False
   MinButton       =   0   'False
   ShowInTaskbar   =   0   'False
   StartUpPosition =   0  'Manual
   Begin VB.PictureBox picIcon
      AutoRedraw      =   -1  'True
      BackColor       =   &H00585000&
      Height          =   1260
      Left            =   240
      ScaleHeight     =   80
      ScaleMode       =   3  'Pixel
      ScaleWidth      =   80
      TabIndex        =   3
      TabStop         =   0   'False
      Top             =   240
      Width           =   1260
   End
   Begin VB.CommandButton cmdDo
      Caption         =   "&Get it"
      Height          =   375
      Left            =   3720
      TabIndex        =   0
      Top             =   2160
      Visible         =   0   'False
      Width           =   1095
   End
   Begin VB.CommandButton cmdClose
      Cancel          =   -1  'True
      Caption         =   "Close"
      Height          =   375
      Left            =   4965
      TabIndex        =   1
      Top             =   2160
      Width           =   1095
   End
   Begin VB.CheckBox chkDaily
      Caption         =   "&Look for a new version once a day"
      Height          =   285
      Left            =   240
      TabIndex        =   2
      Top             =   2205
      Width           =   3300
   End
   Begin VB.Label lblSay
      Height          =   1260
      Left            =   1740
      TabIndex        =   4
      Top             =   300
      Width           =   4320
   End
   Begin VB.Line linSep
      BorderColor     =   &H00808080&
      X1              =   240
      X2              =   6060
      Y1              =   1860
      Y2              =   1860
   End
End
Attribute VB_Name = "frmUpdate"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = False
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = False
' frmUpdate - Help, SolidCraft Update. Says what modUpdate found out. It isn't
' modal: the part can be worked on while GitHub thinks about it.
Option Explicit

Private Declare Function ShowWindow Lib "user32" (ByVal hWnd As Long, ByVal nCmdShow As Long) As Long
Private Declare Function SetWindowLong Lib "user32" Alias "SetWindowLongA" (ByVal hWnd As Long, ByVal nIndex As Long, ByVal dwNewLong As Long) As Long
Private Const SW_SHOWNORMAL As Long = 1
Private Const SW_SHOWNOACTIVATE As Long = 4
Private Const GWL_HWNDPARENT As Long = -8

Private Sub Form_Load()
    ClassicLook Me
    Gradient picIcon, TEAL_LIGHT, TEAL_DARK
    DrawLogo2000 picIcon, 36, 24, 9, vbWhite
    picIcon.Refresh
    If UpdateDaily() Then chkDaily.Value = vbChecked Else chkDaily.Value = vbUnchecked
    UpdateWindowOpen = True
End Sub

Private Sub Form_Unload(Cancel As Integer)
    UpdateWindowOpen = False
End Sub

' From the menu: asks now.
Public Sub OpenByHand()
    UpdateAsk
    ShowState
    Display SW_SHOWNORMAL
End Sub

' By itself, when there is news: without taking the keyboard from the part.
Public Sub PopUp()
    ShowState
    Display SW_SHOWNOACTIVATE
End Sub

' Owned by the main window, so it stays on top of it.
Private Sub Display(ByVal nHow As Long)
    CentreOnMain Me
    SetWindowLong hWnd, GWL_HWNDPARENT, frmMain.hWnd
    ShowWindow hWnd, nHow
End Sub

Public Sub ShowState()
    cmdDo.Visible = (UpdateState = UP_NEWER Or UpdateState = UP_UNKNOWN)
    cmdClose.Caption = "Close"
    Select Case UpdateState
    Case UP_NEWER
        lblSay.Caption = "SolidCraft 2000 " & UpdateNumber & " is ready. You have " & AppNumber() & "." & vbCrLf & vbCrLf & _
            "Get it opens the download page in your browser. Your parts and settings stay as they are."
        cmdDo.Caption = "&Get it"
        cmdClose.Caption = "Later"
    Case UP_NEWEST
        lblSay.Caption = "You have SolidCraft 2000 " & AppNumber() & ". This is the newest version."
    Case UP_UNKNOWN
        lblSay.Caption = "SolidCraft 2000 could not reach GitHub, so it does not know whether there is a newer version."
        cmdDo.Caption = "&Try again"
    Case Else
        lblSay.Caption = "Asking GitHub for the newest version number..." & vbCrLf & vbCrLf & _
            "(Nothing else is sent. This will be over before you can say 28,800 bps.)"
    End Select
End Sub

Private Sub cmdDo_Click()
    If UpdateState = UP_NEWER Then
        OpenWebPage RELEASE_URL
        Unload Me
    Else
        UpdateAsk
        ShowState
    End If
End Sub

Private Sub cmdClose_Click()
    Unload Me
End Sub

Private Sub chkDaily_Click()
    UpdateSetDaily (chkDaily.Value = vbChecked)
End Sub
