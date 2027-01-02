{ SolidCraft 2000, the Delphi Edition. Startup: splash, main window, and the
  parts named on the command line. }
program SolidCraft2000;

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Interfaces, Forms, SysUtils, LMessages,
  uModel, uDocs, uStability, uSettings, uLook, fDialogs, fMain, uCommands;

{ On a Mac the icon is in the app, in every size, and this small one would replace it in the Dock. }
{$IFNDEF DARWIN}{$R *.res}{$ENDIF}

type
  TCrash = class
    { Anything unexpected: where it happened goes to the console, then the
      usual message box. }
    procedure Report(Sender: TObject; E: Exception);
    { While the splash is up a key does nothing. (It would be looked up in the
      main window's menu, and the main window is only half there.) }
    procedure NoKeysYet(var Msg: TLMKey; var Handled: Boolean);
  end;

procedure TCrash.Report(Sender: TObject; E: Exception);
begin
  WriteLn(StdErr, 'Unhandled ', E.ClassName, ': ', E.Message);
  DumpExceptionBackTrace(StdErr);
  Flush(StdErr);                // in a log file too, before anything else can go wrong
  Application.ShowException(E);
end;

procedure TCrash.NoKeysYet(var Msg: TLMKey; var Handled: Boolean);
begin
  Handled := True;
end;

var
  splash: TForm;
  i: Integer;

begin
  RequireDerivedFormResource := False;
  Application.Title := 'SolidCraft 2000';
  Application.Scaled := False;
  Application.Initialize;
  SetLook;
  Application.OnException := @TCrash(nil).Report;
  Application.OnShortcut := @TCrash(nil).NoKeysYet;
  InitClock;
  StabilityStart;
  splash := ShowSplash;
  Application.CreateForm(TMainForm, MainForm);
  SplashProgress(splash, 'Loading geometry kernel...');
  SplashProgress(splash, 'Registering MSCOMCTL.OCX...');
  SplashProgress(splash, 'Reticulating B-splines...');
  Application.OnQueryEndSession := @MainForm.MayQuit;
  MainForm.Show;
  SplashProgress(splash, 'Ready.');
  splash.Free;
  Application.OnShortcut := nil;
  // the parts named on the command line; one that's gone is said out loud
  for i := 1 to ParamCount do
    if not IsSwitch(ParamStr(i)) then OpenLater(ParamStr(i));
  Application.Run;
end.
