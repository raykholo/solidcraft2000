{ uUpdate - SolidCraft Update, the part without a window: asks GitHub for the
  newest version number, and compares it with this one. It sends nothing else.

  UpdateAsk starts the question and comes back at once; UpdatePoll, called from
  a timer, says how far it is. On a Mac and on Linux curl asks, as a process in
  the background; on Windows it's WinINet, in a thread (no console window).

  For tests, the SC2000_UPDATE_TEST environment variable is the answer, and
  nothing goes near a network: a version number (v1.4.0), or "offline". Without
  it, the daily check stays off where CI is set. }
unit uUpdate;

{$mode objfpc}{$H+}

interface

const
  RELEASE_API = 'https://api.github.com/repos/raykholo/solidcraft2000/releases/latest';
  RELEASE_PAGE = 'https://github.com/raykholo/solidcraft2000/releases/latest';

type
  TUpdateState = (usIdle, usAsking, usNewest, usNewer, usFailed);

{ -1, 0, or 1, by the numbers: 1.10 is newer than 1.9, and v1.2 is 1.2.0. }
function CompareVersions(const a, b: string): Integer;
{ "1.4.0" from "v1.4.0", or '' if it isn't a version number. }
function CleanVersion(const ATag: string): string;
{ The tag_name in GitHub's answer, cleaned, or ''. }
function VersionFromJson(const s: string): string;

procedure UpdateAsk;
function UpdatePoll: TUpdateState;
{ The newest version. UpdatePoll says usNewest or usNewer first. }
function UpdateVersion: string;

{ "Look for a new version once a day". }
function DailyCheckOn: Boolean;
procedure SetDailyCheck(AOn: Boolean);
{ Should the program look by itself now? }
function DailyCheckDue: Boolean;
procedure DailyCheckDone;
function UpdateTestAnswer: string;

implementation

uses SysUtils, Classes, uJson, uSettings,
  {$IFDEF WINDOWS}Windows, WinINet{$ELSE}Process{$ENDIF};

const
  GIVE_UP_MS = 25000;
  MAX_ANSWER = 2 * 1024 * 1024;

var
  mState: TUpdateState = usIdle;
  mVersion: string;
  mStarted: QWord;

function CleanVersion(const ATag: string): string;
var
  s: string;
  i: Integer;
begin
  s := Trim(ATag);
  if (s <> '') and (s[1] in ['v', 'V']) then Delete(s, 1, 1);
  Result := '';
  if (s = '') or (Length(s) > 30) or not (s[1] in ['0'..'9']) then Exit;
  for i := 1 to Length(s) do
  begin
    if not (s[i] in ['0'..'9', '.']) then Exit;
    if (s[i] = '.') and ((i = Length(s)) or not (s[i + 1] in ['0'..'9'])) then Exit;
  end;
  Result := s;
end;

{ Takes the first number off s. Nothing left counts as 0. }
function NextNumber(var s: string): Int64;
var
  p: Integer;
begin
  p := Pos('.', s);
  if p = 0 then p := Length(s) + 1;
  Result := StrToInt64Def(Copy(s, 1, p - 1), 0);
  Delete(s, 1, p);
end;

function CompareVersions(const a, b: string): Integer;
var
  x, y: string;
  n, m: Int64;
begin
  x := CleanVersion(a); y := CleanVersion(b);
  while (x <> '') or (y <> '') do
  begin
    n := NextNumber(x);
    m := NextNumber(y);
    if n > m then Exit(1);
    if n < m then Exit(-1);
  end;
  Result := 0;
end;

function VersionFromJson(const s: string): string;
var
  root: Integer;
begin
  Result := '';
  if Trim(s) = '' then Exit;
  root := JsonParse(s);
  if JsonErr <> '' then Exit;
  Result := CleanVersion(JStr(JGet(root, 'tag_name')));
end;

function UpdateTestAnswer: string;
begin
  Result := Trim(SysUtils.GetEnvironmentVariable('SC2000_UPDATE_TEST'));
end;

procedure Answer(const AVersion: string);
begin
  mVersion := AVersion;
  if AVersion = '' then mState := usFailed
  else if CompareVersions(AVersion, APP_NUMBER) > 0 then mState := usNewer
  else mState := usNewest;
end;

{$IFDEF WINDOWS}
type
  { One question. The thread frees itself; whoever asked has given up on it
    if mAsk is somebody else by then. }
  TAsk = class(TThread)
  public
    Got: RawByteString;
    Done: Boolean;
    procedure Execute; override;
  end;

var
  mAsk: TAsk = nil;

procedure TAsk.Execute;
var
  net, req: HINTERNET;
  buf: array[0..8191] of AnsiChar;
  n, code, len, idx, ms: DWORD;
  part: RawByteString;
begin
  net := InternetOpenA('SolidCraft2000', INTERNET_OPEN_TYPE_PRECONFIG, nil, nil, 0);
  if net <> nil then
  begin
    ms := 20000;
    InternetSetOptionA(net, INTERNET_OPTION_CONNECT_TIMEOUT, @ms, SizeOf(ms));
    InternetSetOptionA(net, INTERNET_OPTION_RECEIVE_TIMEOUT, @ms, SizeOf(ms));
    req := InternetOpenUrlA(net, RELEASE_API, nil, 0,
      INTERNET_FLAG_SECURE or INTERNET_FLAG_RELOAD or INTERNET_FLAG_NO_CACHE_WRITE or INTERNET_FLAG_NO_COOKIES or INTERNET_FLAG_NO_UI, 0);
    if req <> nil then
    begin
      code := 0; len := SizeOf(code); idx := 0;
      if HttpQueryInfoA(req,
        HTTP_QUERY_STATUS_CODE or HTTP_QUERY_FLAG_NUMBER, @code, @len, @idx) and (code = 200) then
      begin
        n := 0;
        while InternetReadFile(req, @buf, SizeOf(buf), n) and (n > 0) and (Length(Got) < MAX_ANSWER) do
        begin
          SetString(part, PAnsiChar(@buf), n);
          Got := Got + part;
        end;
      end;
      InternetCloseHandle(req);
    end;
    InternetCloseHandle(net);
  end;
  Done := True;
end;

procedure StartAsking;
begin
  mAsk := TAsk.Create(True);
  mAsk.Start;
end;

procedure LookAtAnswer;
var
  s: string;
begin
  if (mAsk = nil) or not mAsk.Done then Exit;
  s := mAsk.Got;
  mAsk.WaitFor;
  FreeAndNil(mAsk);
  Answer(VersionFromJson(s));
end;

procedure StopAsking;
begin
  // still in WinINet: let it finish by itself
  if mAsk <> nil then mAsk.FreeOnTerminate := True;
  mAsk := nil;
end;
{$ELSE}
var
  mAsk: TProcess = nil;
  mGot: string;

function CurlPath: string;
begin
  Result := '/usr/bin/curl';                  // every Mac has it here
  if not FileExists(Result) then Result := ExeSearch('curl', GetEnvironmentVariable('PATH'));
end;

procedure StopAsking;
begin
  if mAsk = nil then Exit;
  if mAsk.Running then mAsk.Terminate(1);
  FreeAndNil(mAsk);
end;

procedure StartAsking;
var
  p: string;
begin
  mGot := '';
  p := CurlPath;
  if p = '' then begin Answer(''); Exit; end;
  mAsk := TProcess.Create(nil);
  mAsk.Executable := p;
  mAsk.Parameters.Add('--silent');
  mAsk.Parameters.Add('--fail');
  mAsk.Parameters.Add('--location');
  mAsk.Parameters.Add('--max-time');
  mAsk.Parameters.Add('20');
  mAsk.Parameters.Add('--user-agent');
  mAsk.Parameters.Add('SolidCraft2000');
  mAsk.Parameters.Add(RELEASE_API);
  mAsk.Options := [poUsePipes];
  try
    mAsk.Execute;
  except
    StopAsking;
    Answer('');
  end;
end;

procedure ReadWhatIsThere;
var
  n: Integer;
  part: string;
begin
  n := mAsk.Output.NumBytesAvailable;
  while n > 0 do
  begin
    SetLength(part, n);
    n := mAsk.Output.Read(part[1], n);
    SetLength(part, n);
    if Length(mGot) < MAX_ANSWER then mGot := mGot + part;
    n := mAsk.Output.NumBytesAvailable;
  end;
end;

procedure LookAtAnswer;
var
  ok: Boolean;
begin
  if mAsk = nil then Exit;
  ok := not mAsk.Running;                     // first this, then the last of the output
  ReadWhatIsThere;
  if not ok then Exit;
  ok := mAsk.ExitStatus = 0;
  StopAsking;
  if ok then Answer(VersionFromJson(mGot)) else Answer('');
end;
{$ENDIF}

procedure UpdateAsk;
begin
  if mState = usAsking then Exit;
  mState := usAsking;
  mVersion := '';
  mStarted := GetTickCount64;
  if UpdateTestAnswer = '' then StartAsking;
end;

function UpdatePoll: TUpdateState;
begin
  if mState = usAsking then
  begin
    if UpdateTestAnswer <> '' then Answer(CleanVersion(UpdateTestAnswer))
    else
    begin
      LookAtAnswer;
      if (mState = usAsking) and (GetTickCount64 - mStarted > GIVE_UP_MS) then
      begin
        StopAsking;
        Answer('');
      end;
    end;
  end;
  Result := mState;
end;

function UpdateVersion: string;
begin
  Result := mVersion;
end;

function DailyCheckOn: Boolean;
begin
  Result := ReadSetting('Update', 'Daily', '1') <> '0';
end;

procedure SetDailyCheck(AOn: Boolean);
begin
  if AOn then WriteSetting('Update', 'Daily', '1') else WriteSetting('Update', 'Daily', '0');
end;

function Today: string;
begin
  Result := FormatDateTime('yyyy"-"mm"-"dd', Now);
end;

function DailyCheckDue: Boolean;
begin
  if (UpdateTestAnswer = '') and (SysUtils.GetEnvironmentVariable('CI') <> '') then Exit(False);
  Result := DailyCheckOn and (ReadSetting('Update', 'Last', '') <> Today);
end;

procedure DailyCheckDone;
begin
  WriteSetting('Update', 'Last', Today);
end;

finalization
  {$IFNDEF WINDOWS}
  StopAsking;
  {$ENDIF}
end.
