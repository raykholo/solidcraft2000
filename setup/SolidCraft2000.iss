; SolidCraft 2000 Setup, built with Inno Setup 5.6.1 (the last version whose
; setup runs on Windows 2000, so it runs on ReactOS too).
;
;   ISCC.exe /DAppVer=1.3.0 /DSrc=..\out setup\SolidCraft2000.iss
;
; Src is the folder with SolidCraft2000.exe in it (the EXE as built, not the
; UPX-packed floppy one). Writes SolidCraft2000-<AppVer>-windows-setup.exe to
; Out. AppVer comes from src\SolidCraft2000.vbp (the workflow reads it there).
;
; It installs for the person who runs it, and never asks for an administrator.
; Versions up to 1.2.0 were installed for everybody: one of those is removed
; first, and only that step needs Windows' permission (see [Code]).
;
; Typical installs the program and the samples, Compact the program alone,
; and the Stability Pack is only in Custom, as these things were.

#ifndef AppVer
  #error Say which version this is: /DAppVer=1.3.0
#endif
#ifndef Src
  #define Src "..\out"
#endif
#ifndef Out
  #define Out "..\out"
#endif

[Setup]
AppId={{35AA5046-47F5-439D-B345-B854C4B941AF}
AppName=SolidCraft 2000
AppVersion={#AppVer}
AppVerName=SolidCraft 2000 {#AppVer}
AppPublisher=SolidCraft 2000 and SolidCraft 98 contributors
AppPublisherURL=https://github.com/raykholo/solidcraft2000
AppSupportURL=https://github.com/raykholo/solidcraft2000/issues
AppCopyright=Copyright (C) 1998-2000 SolidCraft 2000 and SolidCraft 98 contributors. MIT License.
VersionInfoVersion={#AppVer}
VersionInfoDescription=SolidCraft 2000 Setup
VersionInfoProductName=SolidCraft 2000
VersionInfoProductVersion={#AppVer}
; On Windows 2000 {localappdata} is Local Settings\Application Data, which is
; there too, so the same folder does for both
DefaultDirName={localappdata}\Programs\SolidCraft 2000
DefaultGroupName=SolidCraft 2000
AllowNoIcons=yes
LicenseFile=..\LICENSE
InfoBeforeFile=BEFORE.TXT
InfoAfterFile=..\dist\README.TXT
OutputDir={#Out}
OutputBaseFilename=SolidCraft2000-{#AppVer}-windows-setup
SetupIconFile=..\src\SolidCraft2000.ico
UninstallDisplayIcon={app}\SolidCraft2000.exe
UninstallDisplayName=SolidCraft 2000
WizardImageFile=wizard.bmp
WizardSmallImageFile=wizard-small.bmp
WizardImageStretch=no
WizardImageBackColor=$585000
Compression=lzma2/max
SolidCompression=yes
ChangesAssociations=yes
PrivilegesRequired=lowest
AlwaysUsePersonalGroup=yes
; The program makes this mutex (modWindow.bas): Setup and the uninstaller ask
; to close it. 1.2.0 didn't, so Setup looks for that one itself (see [Code])
AppMutex=SolidCraft2000Running
CloseApplications=yes
RestartApplications=no
MinVersion=0,5.0
DisableWelcomePage=no
DisableDirPage=no
DisableProgramGroupPage=no
DisableReadyPage=no

[Messages]
WelcomeLabel2=This will install [name/ver] on your computer.%n%nIt is strongly recommended that you close all other applications before continuing, especially SolidCraft 98, which this version makes obsolete.
ClickNext=Click Next to continue, or Cancel to exit Setup and keep using 98.
SelectComponentsLabel2=Select the components you want to install. The Stability Pack is not part of a Typical installation. Most users will not need it, at first.
FinishedLabel=Setup has finished installing [name] on your computer. Your computer is Year 2000 compliant, at least as far as SolidCraft is concerned.%n%nThe application may be launched by selecting the installed icons.
ReadyLabel2a=Click Install to continue. This should take less than a minute, or about forty minutes from floppy disks.

[Types]
Name: "typical"; Description: "Typical installation"
Name: "compact"; Description: "Compact installation (fits on a floppy)"
Name: "custom"; Description: "Custom installation"; Flags: iscustom

[Components]
Name: "program"; Description: "SolidCraft 2000"; Types: typical compact custom; Flags: fixed
Name: "samples"; Description: "Sample parts"; Types: typical
Name: "stability"; Description: "Stability Pack (fewer blue screens)"

[Tasks]
Name: "desktopicon"; Description: "Create a &desktop icon"; GroupDescription: "Additional icons:"; Flags: unchecked
Name: "assoc"; Description: "Open SolidCraft 2000 &parts (.sc2) with SolidCraft 2000"; GroupDescription: "File types:"
Name: "assoc98"; Description: "Open SolidCraft &98 parts (.sc98) with SolidCraft 2000 too"; GroupDescription: "File types:"; Flags: unchecked

[Files]
Source: "{#Src}\SolidCraft2000.exe"; DestDir: "{app}"; Components: program; Flags: ignoreversion; BeforeInstall: ReplaceOld
Source: "..\dist\README.TXT"; DestDir: "{app}"; Components: program; Flags: isreadme
Source: "..\LICENSE"; DestDir: "{app}"; DestName: "LICENSE.TXT"; Components: program
Source: "..\NOTICE"; DestDir: "{app}"; DestName: "NOTICE.TXT"; Components: program
Source: "..\samples\*"; DestDir: "{app}\Samples"; Components: samples

[Icons]
Name: "{group}\SolidCraft 2000"; Filename: "{app}\SolidCraft2000.exe"; WorkingDir: "{app}"
Name: "{group}\Read Me"; Filename: "{app}\README.TXT"
Name: "{group}\Sample Parts"; Filename: "{app}\Samples"; Components: samples
Name: "{group}\Uninstall SolidCraft 2000"; Filename: "{uninstallexe}"
Name: "{userdesktop}\SolidCraft 2000"; Filename: "{app}\SolidCraft2000.exe"; WorkingDir: "{app}"; Tasks: desktopicon

[Registry]
; .sc2 parts, and (if asked) .sc98 parts, open in SolidCraft 2000
Root: HKCU; Subkey: "Software\Classes\.sc2"; ValueType: string; ValueData: "SolidCraft2000.Part"; Flags: uninsdeletevalue uninsdeletekeyifempty; Tasks: assoc
Root: HKCU; Subkey: "Software\Classes\SolidCraft2000.Part"; ValueType: string; ValueData: "SolidCraft 2000 Part"; Flags: uninsdeletekey; Tasks: assoc
Root: HKCU; Subkey: "Software\Classes\SolidCraft2000.Part\DefaultIcon"; ValueType: string; ValueData: "{app}\SolidCraft2000.exe,0"; Tasks: assoc
Root: HKCU; Subkey: "Software\Classes\SolidCraft2000.Part\shell\open\command"; ValueType: string; ValueData: """{app}\SolidCraft2000.exe"" ""%1"""; Tasks: assoc
Root: HKCU; Subkey: "Software\Classes\.sc98"; ValueType: string; ValueData: "SolidCraft2000.Part98"; Flags: uninsdeletevalue uninsdeletekeyifempty; Tasks: assoc98
Root: HKCU; Subkey: "Software\Classes\SolidCraft2000.Part98"; ValueType: string; ValueData: "SolidCraft 98 Part"; Flags: uninsdeletekey; Tasks: assoc98
Root: HKCU; Subkey: "Software\Classes\SolidCraft2000.Part98\DefaultIcon"; ValueType: string; ValueData: "{app}\SolidCraft2000.exe,0"; Tasks: assoc98
Root: HKCU; Subkey: "Software\Classes\SolidCraft2000.Part98\shell\open\command"; ValueType: string; ValueData: """{app}\SolidCraft2000.exe"" ""%1"""; Tasks: assoc98
; SolidCraft 2000's own settings go when it's uninstalled. Upgrading keeps them
Root: HKCU; Subkey: "Software\VB and VBA Program Settings\SolidCraft 2000"; Flags: dontcreatekey uninsdeletekey
; the Stability Pack is the same setting Help, Install Stability Pack writes
Root: HKCU; Subkey: "Software\VB and VBA Program Settings\SolidCraft 2000\Options"; ValueType: string; ValueName: "StabilityPack"; ValueData: "1"; Components: stability

[Run]
Filename: "{app}\SolidCraft2000.exe"; Description: "Launch SolidCraft 2000"; WorkingDir: "{app}"; Flags: nowait postinstall skipifsilent

[Code]
const
  UninstallKey = 'Software\Microsoft\Windows\CurrentVersion\Uninstall\{35AA5046-47F5-439D-B345-B854C4B941AF}_is1';
  OptionsKey = 'Software\VB and VBA Program Settings\SolidCraft 2000\Options';
  AccessRefused = 1223;   { ERROR_CANCELLED: No, to Windows' question }

var
  OldRoot: Integer;       { where the version for everybody is registered; 0 if there is none }
  OldUninstaller, OldFolder, OldVersion: String;
  StillThere: String;     { what to say if it couldn't be removed }

// ---- SolidCraft 2000 1.2.0 and older, installed for everybody ----

function LookForOld(Root: Integer): Boolean;
var
  S: String;
begin
  Result := RegQueryStringValue(Root, UninstallKey, 'UninstallString', S);
  if not Result then
    Exit;
  OldRoot := Root;
  OldUninstaller := RemoveQuotes(S);
  OldFolder := RemoveBackslashUnlessRoot(ExtractFilePath(OldUninstaller));
  if not RegQueryStringValue(Root, UninstallKey, 'DisplayVersion', OldVersion) then
    OldVersion := '';
end;

function OldIsThere: Boolean;
begin
  Result := (OldRoot <> 0) and RegKeyExists(OldRoot, UninstallKey);
end;

function OldName: String;
begin
  Result := Trim('SolidCraft 2000 ' + OldVersion);
end;

function WhatWillHappen: String;
begin
  Result := OldName + ', which is installed for everybody on this computer, will be removed first; your parts and your settings stay.';
end;

// Is the old version running? Windows is not left to close it: 1.2.0 only
// sometimes does when it's asked, and the part in it may not be saved.
function OldIsRunning: Boolean;
var
  Locator, Service, Programs, Path: Variant;
  I: Integer;
begin
  Result := False;
  try
    Locator := CreateOleObject('WbemScripting.SWbemLocator');
    Service := Locator.ConnectServer('.', 'root\CIMV2');
    Programs := Service.ExecQuery('SELECT ExecutablePath FROM Win32_Process WHERE Name = ''SolidCraft2000.exe''');
    for I := 0 to Programs.Count - 1 do
    begin
      Path := Programs.ItemIndex(I).ExecutablePath;
      if VarIsNull(Path) then
        Result := True    // started by an administrator, or by somebody else
      else if CompareText(Path, AddBackslash(OldFolder) + 'SolidCraft2000.exe') = 0 then
        Result := True;
    end;
  except
    // before Windows Vista, or where this service is turned off
    Log('Could not list the running programs: ' + GetExceptionMessage);
    Result := FindWindowByWindowName('SolidCraft 2000') <> 0;
  end;
end;

// Asks to close it until it's closed. False: the person chose Cancel, or
// nobody is there to ask, in a silent install.
function OldIsClosed: Boolean;
begin
  Result := True;
  while Result and (OldRoot <> 0) and OldIsRunning do
    Result := SuppressibleMsgBox(OldName + ' is running. Please save your part and close SolidCraft 2000, then choose Retry.',
      mbError, MB_RETRYCANCEL, IDCANCEL) = IDRETRY;
end;

function InitializeSetup: Boolean;
begin
  OldRoot := 0;
  if not LookForOld(HKLM32) then
    if IsWin64 then
      LookForOld(HKLM64);
  Result := OldIsClosed;
end;

// Once more after the wizard's pages: it may have been started meanwhile.
function PrepareToInstall(var NeedsRestart: Boolean): String;
begin
  Result := '';
  if not OldIsClosed then
    Result := OldName + ' is still running, so nothing was changed.';
end;

procedure InitializeWizard;
begin
  if OldRoot = 0 then
    Exit;
  CreateOutputMsgPage(wpWelcome, 'An older version is installed', 'Setup will replace it.',
    WhatWillHappen + #13#10#13#10 +
    'Windows will ask for permission to remove it. If you say No, Setup still installs the new version, and the old one stays beside it.');
  // not into the old version's folder, which needs an administrator
  if CompareText(RemoveBackslashUnlessRoot(WizardForm.DirEdit.Text), OldFolder) = 0 then
    WizardForm.DirEdit.Text := ExpandConstant('{localappdata}\Programs\SolidCraft 2000');
end;

function UpdateReadyMemo(Space, NewLine, MemoUserInfoInfo, MemoDirInfo, MemoTypeInfo,
  MemoComponentsInfo, MemoGroupInfo, MemoTasksInfo: String): String;
begin
  Result := '';
  if OldRoot <> 0 then
    Result := 'Older version:' + NewLine + Space + OldName + ' will be removed first' + NewLine + NewLine;
  Result := Result + MemoDirInfo;
  if MemoTypeInfo <> '' then
    Result := Result + NewLine + NewLine + MemoTypeInfo;
  if MemoComponentsInfo <> '' then
    Result := Result + NewLine + NewLine + MemoComponentsInfo;
  if MemoGroupInfo <> '' then
    Result := Result + NewLine + NewLine + MemoGroupInfo;
  if MemoTasksInfo <> '' then
    Result := Result + NewLine + NewLine + MemoTasksInfo;
end;

// Runs the old version's uninstaller, and waits until it's really over: it
// goes on from a copy of itself after the first process has ended. Its last
// steps are to delete its entry in Installed apps, and then itself.
function RemoveOld: Boolean;
var
  Verb: String;
  Code, I: Integer;
begin
  Result := False;
  StillThere := OldName + ' is still there, in ' + OldFolder + '.';
  if not FileExists(OldUninstaller) then
  begin
    StillThere := OldName + ' is still in the list of installed programs, but its uninstaller, ' + OldUninstaller + ', is gone.';
    Log('The old uninstaller is not there: ' + OldUninstaller);
    Exit;
  end;
  if IsAdminLoggedOn then
    Verb := 'open'
  else
    Verb := 'runas';
  if not ShellExec(Verb, OldUninstaller, '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART', '', SW_HIDE, ewWaitUntilTerminated, Code) then
  begin
    if Code = AccessRefused then
      Log('Permission to remove the old version was refused')
    else
      Log('The old uninstaller did not start: ' + SysErrorMessage(Code));
    Exit;
  end;
  for I := 1 to 480 do
  begin
    Result := not OldIsThere and not FileExists(OldUninstaller);
    if Result then
      Exit;
    // It may also have stopped with nothing done; two minutes is plenty
    Sleep(250);
  end;
  Log('The old uninstaller did not finish');
end;

// Called before the first file is copied: 1.2.0 is closed by then, and nothing
// of the new version is there yet.
procedure ReplaceOld;
var
  Stability, Status: String;
  HadStability: Boolean;
begin
  if OldRoot = 0 then
    Exit;
  Status := WizardForm.StatusLabel.Caption;
  WizardForm.StatusLabel.Caption := 'Removing ' + OldName + '...';
  WizardForm.StatusLabel.Repaint;
  // the old uninstaller takes this setting with it
  HadStability := RegQueryStringValue(HKCU, OptionsKey, 'StabilityPack', Stability);
  if not RemoveOld then
    SuppressibleMsgBox(StillThere + #13#10#13#10 +
      'Setup will go on and install the new version. To remove the old one later, open Installed apps (or Add/Remove Programs) in Windows.',
      mbInformation, MB_OK, IDOK);
  if HadStability and not RegValueExists(HKCU, OptionsKey, 'StabilityPack') then
    RegWriteStringValue(HKCU, OptionsKey, 'StabilityPack', Stability);
  OldRoot := 0;   // once is enough
  WizardForm.StatusLabel.Caption := Status;
end;

// A pause on the install page while Setup "checks" the computer, as they did.
// Not in a silent install: nobody is there to read it.
procedure CurStepChanged(CurStep: TSetupStep);
begin
  if (CurStep = ssPostInstall) and not WizardSilent then
  begin
    WizardForm.StatusLabel.Caption := 'Checking Year 2000 compliance...';
    WizardForm.StatusLabel.Repaint;
    Sleep(1200);
    WizardForm.StatusLabel.Caption := 'Registering fillets...';
    WizardForm.StatusLabel.Repaint;
    Sleep(800);
  end;
end;
