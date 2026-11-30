; SolidCraft 2000 Setup, built with Inno Setup 5.6.1 (the last version whose
; setup runs on Windows 2000, so it runs on ReactOS too).
;
;   ISCC.exe /DAppVer=1.2.0 /DSrc=..\out setup\SolidCraft2000.iss
;
; Src is the folder with SolidCraft2000.exe in it (the EXE as built, not the
; UPX-packed floppy one). Writes SolidCraft2000-<AppVer>-setup.exe to Out.
;
; Typical installs the program and the samples, Compact the program alone,
; and the Stability Pack is only in Custom, as these things were.

#ifndef AppVer
  #define AppVer "0.0.0"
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
DefaultDirName={pf}\SolidCraft 2000
DefaultGroupName=SolidCraft 2000
AllowNoIcons=yes
LicenseFile=..\LICENSE
InfoBeforeFile=BEFORE.TXT
InfoAfterFile=..\dist\README.TXT
OutputDir={#Out}
OutputBaseFilename=SolidCraft2000-{#AppVer}-setup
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
PrivilegesRequired=admin
MinVersion=0,5.0
DisableWelcomePage=no
DisableDirPage=no
DisableProgramGroupPage=no
DisableReadyPage=no

[Messages]
WelcomeLabel2=This will install [name/ver] on your computer.%n%nIt is strongly recommended that you close all other applications before continuing, especially SolidCraft 98, which this version makes obsolete.%n%nClick Next to continue, or Cancel to exit Setup and keep using 98.
SelectComponentsLabel2=Select the components you want to install. The Stability Pack is not part of a Typical installation. Most users will not need it, at first.
FinishedLabel=Setup has finished installing [name] on your computer. Your computer is Year 2000 compliant, at least as far as SolidCraft is concerned.%n%nThe application may be launched by selecting the installed icons.
ReadyLabel2a=Setup is now ready to begin installing [name] on your computer. This should take less than a minute, or about forty minutes from floppy disks.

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
Source: "{#Src}\SolidCraft2000.exe"; DestDir: "{app}"; Components: program; Flags: ignoreversion
Source: "..\dist\README.TXT"; DestDir: "{app}"; Components: program; Flags: isreadme
Source: "..\LICENSE"; DestDir: "{app}"; DestName: "LICENSE.TXT"; Components: program
Source: "..\NOTICE"; DestDir: "{app}"; DestName: "NOTICE.TXT"; Components: program
Source: "..\samples\*"; DestDir: "{app}\Samples"; Components: samples

[Icons]
Name: "{group}\SolidCraft 2000"; Filename: "{app}\SolidCraft2000.exe"; WorkingDir: "{app}"
Name: "{group}\Read Me"; Filename: "{app}\README.TXT"
Name: "{group}\Sample Parts"; Filename: "{app}\Samples"; Components: samples
Name: "{group}\Uninstall SolidCraft 2000"; Filename: "{uninstallexe}"
Name: "{commondesktop}\SolidCraft 2000"; Filename: "{app}\SolidCraft2000.exe"; WorkingDir: "{app}"; Tasks: desktopicon

[Registry]
; .sc2 parts, and (if asked) .sc98 parts, open in SolidCraft 2000
Root: HKCR; Subkey: ".sc2"; ValueType: string; ValueData: "SolidCraft2000.Part"; Flags: uninsdeletevalue; Tasks: assoc
Root: HKCR; Subkey: "SolidCraft2000.Part"; ValueType: string; ValueData: "SolidCraft 2000 Part"; Flags: uninsdeletekey; Tasks: assoc
Root: HKCR; Subkey: "SolidCraft2000.Part\DefaultIcon"; ValueType: string; ValueData: "{app}\SolidCraft2000.exe,0"; Tasks: assoc
Root: HKCR; Subkey: "SolidCraft2000.Part\shell\open\command"; ValueType: string; ValueData: """{app}\SolidCraft2000.exe"" ""%1"""; Tasks: assoc
Root: HKCR; Subkey: ".sc98"; ValueType: string; ValueData: "SolidCraft2000.Part98"; Flags: uninsdeletevalue; Tasks: assoc98
Root: HKCR; Subkey: "SolidCraft2000.Part98"; ValueType: string; ValueData: "SolidCraft 98 Part"; Flags: uninsdeletekey; Tasks: assoc98
Root: HKCR; Subkey: "SolidCraft2000.Part98\DefaultIcon"; ValueType: string; ValueData: "{app}\SolidCraft2000.exe,0"; Tasks: assoc98
Root: HKCR; Subkey: "SolidCraft2000.Part98\shell\open\command"; ValueType: string; ValueData: """{app}\SolidCraft2000.exe"" ""%1"""; Tasks: assoc98
; the Stability Pack is the same setting Help, Install Stability Pack writes
Root: HKCU; Subkey: "Software\VB and VBA Program Settings\SolidCraft 2000\Options"; ValueType: string; ValueName: "StabilityPack"; ValueData: "1"; Flags: uninsdeletevalue; Components: stability

[Run]
Filename: "{app}\SolidCraft2000.exe"; Description: "Launch SolidCraft 2000"; WorkingDir: "{app}"; Flags: nowait postinstall skipifsilent

[Code]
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
