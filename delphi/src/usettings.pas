{ uSettings - where things are: the settings file, the Documents folder, and
  the samples. Nothing is asked and nothing has to exist: a folder is made when
  it's used.

  The settings are one file, SolidCraft2000.ini: in
  ~/Library/Application Support/SolidCraft 2000/ on a Mac, in the user's config
  folder everywhere else. }
unit uSettings;

{$mode objfpc}{$H+}

interface

{ The one place this edition's version number is written down is version.inc:
  the About box, the update check, the packages, and the Mac app all read it. }
const
  APP_NUMBER = {$I version.inc};

function IniPath: string;
function ReadSetting(const ASection, AKey, ADefault: string): string;
procedure WriteSetting(const ASection, AKey, AValue: string);
{ The user's Documents folder, with the path delimiter. Made if it isn't there. }
function DocumentsDir: string;
{ The folder with the sample parts, or where it ought to be. }
function SamplesDir: string;
{ Started with this switch? Both spellings: --stable and /STABLE. }
function HasParam(const a, b: string): Boolean;
{ A switch, and not a file to open. (On Unix a path starts with / too.) }
function IsSwitch(const a: string): Boolean;

implementation

uses SysUtils, Classes, IniFiles {$IFDEF WINDOWS}, WinDirs{$ENDIF};

function IniPath: string;
begin
  {$IFDEF DARWIN}
  Result := IncludeTrailingPathDelimiter(GetUserDir) + 'Library/Application Support/SolidCraft 2000/SolidCraft2000.ini';
  {$ELSE}
  Result := IncludeTrailingPathDelimiter(GetAppConfigDir(False)) + 'SolidCraft2000.ini';
  {$ENDIF}
end;

function ReadSetting(const ASection, AKey, ADefault: string): string;
var
  ini: TIniFile;
begin
  Result := ADefault;
  try
    if not FileExists(IniPath) then Exit;
    ini := TIniFile.Create(IniPath);
    try
      Result := ini.ReadString(ASection, AKey, ADefault);
    finally
      ini.Free;
    end;
  except
    Result := ADefault;
  end;
end;

procedure WriteSetting(const ASection, AKey, AValue: string);
var
  ini: TIniFile;
begin
  try
    ForceDirectories(ExtractFilePath(IniPath));
    ini := TIniFile.Create(IniPath);
    try
      ini.WriteString(ASection, AKey, AValue);
    finally
      ini.Free;
    end;
  except
    // a read-only home folder: the setting lasts until you quit, which is the honest version
  end;
end;

{$IFNDEF WINDOWS}
{$IFNDEF DARWIN}
{ The desktop's own name for it ("Dokumente"), from ~/.config/user-dirs.dirs. }
function XdgDocuments: string;
var
  cfg, s: string;
  sl: TStringList;
  i: Integer;
begin
  Result := '';
  cfg := GetEnvironmentVariable('XDG_CONFIG_HOME');
  if cfg = '' then cfg := IncludeTrailingPathDelimiter(GetUserDir) + '.config';
  cfg := IncludeTrailingPathDelimiter(cfg) + 'user-dirs.dirs';
  if not FileExists(cfg) then Exit;
  sl := TStringList.Create;
  try
    try
      sl.LoadFromFile(cfg);
    except
      Exit;
    end;
    for i := 0 to sl.Count - 1 do
      if Pos('XDG_DOCUMENTS_DIR=', Trim(sl[i])) = 1 then
      begin
        s := StringReplace(Copy(Trim(sl[i]), 19, MaxInt), '"', '', [rfReplaceAll]);
        Result := StringReplace(s, '$HOME', ExcludeTrailingPathDelimiter(GetUserDir), []);
      end;
  finally
    sl.Free;
  end;
end;
{$ENDIF}
{$ENDIF}

function DocumentsDir: string;
begin
  Result := '';
  {$IFDEF WINDOWS}
  Result := GetWindowsSpecialDir(CSIDL_PERSONAL);
  {$ELSE}
  {$IFNDEF DARWIN}
  Result := XdgDocuments;
  {$ENDIF}
  {$ENDIF}
  if Result = '' then Result := IncludeTrailingPathDelimiter(GetUserDir) + 'Documents';
  if not DirectoryExists(Result) then ForceDirectories(Result);
  Result := IncludeTrailingPathDelimiter(Result);
end;

function SamplesDir: string;
var
  exe: string;
  i: Integer;
  places: array[0..4] of string;
begin
  exe := ExtractFilePath(ExpandFileName(ParamStr(0)));
  places[0] := ExpandFileName(exe + '../Resources/Samples');     // inside the Mac app
  places[1] := exe + 'Samples';                                  // next to the program, in the download
  places[2] := exe + 'samples';
  places[3] := ExpandFileName(exe + '../../samples');            // delphi/build, in the source
  places[4] := ExpandFileName(exe + '../../../samples');
  for i := 0 to High(places) do
    if DirectoryExists(places[i]) then Exit(IncludeTrailingPathDelimiter(places[i]));
  {$IFDEF DARWIN}
  Result := IncludeTrailingPathDelimiter(places[0]);
  {$ELSE}
  Result := IncludeTrailingPathDelimiter(places[1]);
  {$ENDIF}
end;

function HasParam(const a, b: string): Boolean;
var
  i: Integer;
begin
  Result := False;
  for i := 1 to ParamCount do
    if (UpperCase(ParamStr(i)) = UpperCase(a)) or (UpperCase(ParamStr(i)) = UpperCase(b)) then Exit(True);
end;

function IsSwitch(const a: string): Boolean;
begin
  if a = '' then Exit(True);
  if a[1] = '-' then Exit(True);
  {$IFDEF WINDOWS}
  Result := a[1] = '/';
  {$ELSE}
  Result := (a = '/CRASHTEST') or (a = '/STABLE') or (a = '/Y2KTEST') or (a = '/REMOTE');
  {$ENDIF}
end;

end.
