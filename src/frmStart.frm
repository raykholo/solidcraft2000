VERSION 5.00
Begin VB.Form frmStart
   BackColor       =   &H00C8D0D4&
   Caption         =   "Start"
   ClientHeight    =   6000
   ClientLeft      =   60
   ClientTop       =   345
   ClientWidth     =   9000
   ControlBox      =   0   'False
   KeyPreview      =   -1  'True
   LinkTopic       =   "Form1"
   MaxButton       =   0   'False
   MDIChild        =   -1  'True
   MinButton       =   0   'False
   Begin VB.PictureBox picBand
      AutoRedraw      =   -1  'True
      BackColor       =   &H00585000&
      BorderStyle     =   0  'None
      Height          =   1500
      Left            =   0
      ScaleHeight     =   100
      ScaleMode       =   3  'Pixel
      ScaleWidth      =   600
      TabIndex        =   2
      TabStop         =   0   'False
      Top             =   0
      Width           =   9000
   End
   Begin VB.CommandButton cmdNew
      Caption         =   "&New part"
      Default         =   -1  'True
      Height          =   600
      Left            =   600
      TabIndex        =   0
      Top             =   2400
      Width           =   2700
   End
   Begin VB.CommandButton cmdSample
      Caption         =   "&Open a sample part"
      Height          =   600
      Left            =   600
      TabIndex        =   1
      Top             =   3300
      Width           =   2700
   End
   Begin VB.Label lblAsk
      BackStyle       =   0  'Transparent
      Caption         =   "What would you like to do?"
      BeginProperty Font
         Name            =   "Arial"
         Size            =   12
         Charset         =   0
         Weight          =   700
         Underline       =   0   'False
         Italic          =   0   'False
         Strikethrough   =   0   'False
      EndProperty
      ForeColor       =   &H00000000&
      Height          =   375
      Left            =   600
      TabIndex        =   3
      Top             =   1800
      Width           =   7500
   End
   Begin VB.Label lblNew
      BackStyle       =   0  'Transparent
      Caption         =   "Starts an empty part. Sketch a rectangle (R) or a circle (C) first, then extrude it (E)."
      ForeColor       =   &H00000000&
      Height          =   600
      Left            =   3540
      TabIndex        =   4
      Top             =   2475
      Width           =   4560
   End
   Begin VB.Label lblSample
      BackStyle       =   0  'Transparent
      Caption         =   "Opens a finished plate with fillets and holes. Change anything you like: it's your own copy."
      ForeColor       =   &H00000000&
      Height          =   600
      Left            =   3540
      TabIndex        =   5
      Top             =   3375
      Width           =   4560
   End
   Begin VB.Label lblMore
      BackStyle       =   0  'Transparent
      Caption         =   "File, Open opens a part of your own. SolidCraft 98 parts and SolidCraft designs work too."
      ForeColor       =   &H00404040&
      Height          =   495
      Left            =   600
      TabIndex        =   6
      Top             =   4260
      Width           =   7500
   End
End
Attribute VB_Name = "frmStart"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = False
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = False
' frmStart - what's in the main window while no part is open: New part, and
' Open a sample part. (modWindow shows it and takes it away.) The buttons
' leave the work to a timer of the main window, because a part that opens
' takes this page away, and it can't go while it's still handling the click.
Option Explicit

Private Sub Form_Load()
    ClassicLook Me
    StartPageOpen = True
End Sub

Private Sub Form_Unload(Cancel As Integer)
    StartPageOpen = False
End Sub

' As big as the main window has room for.
Public Sub Fit()
    Move 0, 0, frmMain.ScaleWidth, frmMain.ScaleHeight
    PaintBand
End Sub

Private Sub Form_Resize()
    Dim x0 As Single
    If WindowState = vbMinimized Then Exit Sub
    x0 = (ScaleWidth - 7500) / 2
    If x0 < 240 Then x0 = 240
    picBand.Move 0, 0, ScaleWidth, 1500
    lblAsk.Left = x0
    cmdNew.Left = x0
    cmdSample.Left = x0
    lblMore.Left = x0
    lblNew.Left = x0 + 2940
    lblSample.Left = x0 + 2940
    PaintBand
End Sub

Private Sub PaintBand()
    Dim p As PictureBox, x As Long
    Set p = picBand
    If p.ScaleWidth < 10 Then Exit Sub
    GradientH p, 0, 0, p.ScaleWidth, p.ScaleHeight, TEAL_DARK, TEAL_LIGHT
    x = (p.ScaleWidth - 500) / 2
    If x < 16 Then x = 16
    DrawLogo2000 p, x + 44, 32, 12, vbWhite
    p.FontName = "Arial"
    p.FontBold = True
    p.FontItalic = False
    p.FontSize = 24
    TextAt p, x + 130, 22, "SolidCraft 2000", vbWhite
    p.FontSize = 10
    TextAt p, x + 132, 62, APP_EDITION, RGB(255, 236, 140)
    p.FontBold = False
    p.Refresh
End Sub

Private Sub cmdNew_Click()
    frmMain.RunSoon "New"
End Sub

Private Sub cmdSample_Click()
    frmMain.RunSoon "Sample"
End Sub

' R and C sketch in a new part, as they do in an open one.
Private Sub Form_KeyDown(KeyCode As Integer, Shift As Integer)
    If Shift <> 0 Then Exit Sub
    Select Case KeyCode
    Case vbKeyR
        KeyCode = 0
        frmMain.RunSoon "New|SketchRect"
    Case vbKeyC
        KeyCode = 0
        frmMain.RunSoon "New|SketchCircle"
    End Select
End Sub
