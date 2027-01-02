{ fUpdate - the SolidCraft Update window (Help menu), and the quiet look once a
  day, which opens it only if there is a newer version. }
unit fUpdate;

{$mode objfpc}{$H+}

interface

{ Help, SolidCraft Update. }
procedure ShowUpdate;
{ Every second, from the main window's clock. Never waits for anything. }
procedure UpdateClock;

implementation

uses Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, Graphics, LCLIntf,
  uArt, uDocs, uLook, uSettings, uUpdate;

type
  TUpdateForm = class(TForm)
  public
    Pic: TPaintBox;
    Say: TLabel;
    Main, Other: TButton;
    Daily: TCheckBox;
    Timer: TTimer;
    Dots: Integer;
    Shown: TUpdateState;
    constructor CreateUpdate(AOwner: TComponent);
    procedure PicPaint(Sender: TObject);
    procedure Tick(Sender: TObject);
    procedure ShowState;
    procedure MainClick(Sender: TObject);
    procedure OtherClick(Sender: TObject);
    procedure DailyClick(Sender: TObject);
    procedure Gone(Sender: TObject; var CloseAction: TCloseAction);
  end;

const
  FIRST_LOOK = 5;             // seconds after the start

var
  mOpen: TUpdateForm = nil;
  mSeconds: Integer = 0;
  mLook: (lkWaiting, lkAsking, lkTell, lkOver) = lkWaiting;

constructor TUpdateForm.CreateUpdate(AOwner: TComponent);
begin
  inherited CreateNew(AOwner);
  Classic(Self);
  Caption := 'SolidCraft Update';
  BorderStyle := bsDialog;
  Position := poMainFormCenter;
  ClientWidth := 460; ClientHeight := 172;
  Pic := TPaintBox.Create(Self); Pic.Parent := Self; Pic.SetBounds(16, 16, 64, 64); Pic.OnPaint := @PicPaint;
  Say := TLabel.Create(Self); Say.Parent := Self; Say.AutoSize := False; Say.WordWrap := True;
  Say.SetBounds(96, 18, 348, 74);
  Main := TButton.Create(Self); Main.Parent := Self; Main.SetBounds(256, 98, 90, 26);
  Main.Default := True; Main.OnClick := @MainClick;
  Other := TButton.Create(Self); Other.Parent := Self; Other.SetBounds(354, 98, 90, 26);
  Other.Cancel := True; Other.OnClick := @OtherClick;
  Daily := TCheckBox.Create(Self); Daily.Parent := Self; Daily.SetBounds(16, 138, 420, 22);
  Daily.Caption := 'Look for a new version once a day';
  Daily.Checked := DailyCheckOn;
  Daily.OnClick := @DailyClick;
  Timer := TTimer.Create(Self); Timer.Interval := 250; Timer.OnTimer := @Tick; Timer.Enabled := False;
  OnClose := @Gone;
  FitToText(Self);
  Shown := usIdle;
end;

{ The logo on its teal, as in the About box. }
procedure TUpdateForm.PicPaint(Sender: TObject);
begin
  GradientV(Pic.Canvas, 0, 0, 64, 64, TEAL_LIGHT, TEAL_DARK);
  DrawLogo2000(Pic.Canvas, 31, 25, 7, clWhite);
end;

procedure TUpdateForm.ShowState;
begin
  Shown := UpdatePoll;
  Main.Enabled := True; Main.Visible := True;
  case Shown of
    usNewest:
      begin
        Say.Caption := 'This is the newest version: ' + APP_NAME + ' ' + APP_NUMBER + '.';
        Main.Visible := False;
        Other.Caption := 'Close';
      end;
    usNewer:
      begin
        Say.Caption := APP_NAME + ' ' + UpdateVersion + ' is ready. You have ' + APP_NUMBER + '.';
        Main.Caption := '&Get it';
        Other.Caption := '&Later';
      end;
    usFailed:
      begin
        Say.Caption := 'SolidCraft 2000 could not reach GitHub, so it does not know whether there is a newer version.';
        Main.Caption := '&Try again';
        Other.Caption := 'Close';
      end;
  else
    Say.Caption := 'Asking GitHub for the newest version number' + StringOfChar('.', 1 + Dots mod 3);
    Inc(Dots);
    Main.Visible := False;
    Other.Caption := 'Cancel';
  end;
  Timer.Enabled := Shown in [usIdle, usAsking];
  if Main.Visible then ActiveControl := Main else ActiveControl := Other;
end;

procedure TUpdateForm.Tick(Sender: TObject);
begin
  ShowState;
end;

procedure TUpdateForm.MainClick(Sender: TObject);
begin
  if Shown = usFailed then
  begin
    UpdateAsk;
    ShowState;
    Exit;
  end;
  if UpdateTestAnswer <> '' then SetStatus('Would open ' + RELEASE_PAGE)
  else if not OpenURL(RELEASE_PAGE) then
  begin
    MsgBox('The browser did not open. SolidCraft 2000 ' + UpdateVersion + ' is here:' + LineEnding + LineEnding + RELEASE_PAGE, MB_INFO, Caption);
    Exit;
  end;
  Close;
end;

procedure TUpdateForm.OtherClick(Sender: TObject);
begin
  Close;
end;

procedure TUpdateForm.DailyClick(Sender: TObject);
begin
  SetDailyCheck(Daily.Checked);
end;

procedure TUpdateForm.Gone(Sender: TObject; var CloseAction: TCloseAction);
begin
  CloseAction := caFree;
  mOpen := nil;
end;

{ Not modal, so a part can be finished while it's there. }
procedure OpenWindow;
begin
  if mOpen = nil then mOpen := TUpdateForm.CreateUpdate(Application);
  mOpen.ShowState;
  mOpen.Show;
  mOpen.BringToFront;
end;

procedure ShowUpdate;
begin
  mLook := lkOver;            // asked for by hand: the quiet look has nothing to add
  UpdateAsk;
  OpenWindow;
end;

procedure UpdateClock;
begin
  case mLook of
    lkWaiting:
      begin
        Inc(mSeconds);
        if mSeconds < FIRST_LOOK then Exit;
        if not DailyCheckDue then begin mLook := lkOver; Exit; end;
        DailyCheckDone;
        UpdateAsk;
        mLook := lkAsking;
      end;
    lkAsking:
      case UpdatePoll of
        usAsking: ;
        usNewer: mLook := lkTell;
      else
        mLook := lkOver;      // the newest, or no network: nothing to say
      end;
    lkTell:
      // not on top of a question that's waiting for its answer
      if Application.ModalLevel = 0 then
      begin
        mLook := lkOver;
        OpenWindow;
      end;
  end;
end;

end.
