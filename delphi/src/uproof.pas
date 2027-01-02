{ uProof - for the tests only: with SC2000_PROOF set to a folder, the program
  writes a picture of its front window there when a file called "want" shows up
  in it, named by what the file says. For machines that don't allow a picture of
  the screen. }
unit uProof;

{$mode objfpc}{$H+}

interface

procedure ProofClock;

implementation

uses SysUtils, Classes, Forms, Graphics, uMac;

procedure ProofClock;
var
  dir, name: string;
  sl: TStringList;
  f: TCustomForm;
  b: TBitmap;
  p: TPortableNetworkGraphic;
begin
  dir := GetEnvironmentVariable('SC2000_PROOF');
  if (dir = '') or not FileExists(dir + '/want') then Exit;
  sl := TStringList.Create;
  try
    sl.LoadFromFile(dir + '/want');
    name := Trim(sl.Text);
  finally
    sl.Free;
  end;
  DeleteFile(dir + '/want');
  f := Screen.ActiveCustomForm;
  if f = nil then f := Application.MainForm;
  if (f = nil) or (name = '') then Exit;
  {$IFDEF DARWIN}
  if not MacPicture(PtrUInt(f.Handle), dir + '/' + name + '.png') then WriteLn(StdErr, 'no picture of ', name);
  Exit;
  {$ENDIF}
  p := TPortableNetworkGraphic.Create;
  b := nil;
  try
    try
      b := f.GetFormImage;
      p.Assign(b);
      p.SaveToFile(dir + '/' + name + '.png');
    except
      on e: Exception do WriteLn(StdErr, 'no picture of ', name, ': ', e.Message);
    end;
  finally
    b.Free;
    p.Free;
  end;
end;

end.
