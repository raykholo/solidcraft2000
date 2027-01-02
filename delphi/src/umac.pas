{ uMac - the few things only a Mac has: the blue screen over the menu bar and
  the Dock, and how much memory there is. Empty everywhere else. }
unit uMac;

{$mode objfpc}{$H+}
{$IFDEF LCLCocoa}{$modeswitch objectivec1}{$ENDIF}

interface

{ While the blue screen is up: there's no menu bar and no Dock. }
procedure MacHideBars(AHide: Boolean);
{ The Mac's memory in bytes, or 0. }
function MacMemory: QWord;

implementation

{$IFDEF LCLCocoa}
uses CocoaAll;

procedure MacHideBars(AHide: Boolean);
begin
  if AHide then
    NSApplication.sharedApplication.setPresentationOptions(
      NSApplicationPresentationHideDock or NSApplicationPresentationHideMenuBar)
  else
    NSApplication.sharedApplication.setPresentationOptions(NSApplicationPresentationDefault);
end;
{$ELSE}
procedure MacHideBars(AHide: Boolean);
begin
end;
{$ENDIF}

{$IFDEF DARWIN}
function sysctlbyname(name: PAnsiChar; oldp: Pointer; oldlenp: PSizeUInt; newp: Pointer; newlen: SizeUInt): LongInt;
  cdecl; external 'c' name 'sysctlbyname';

function MacMemory: QWord;
var
  len: SizeUInt;
begin
  Result := 0;
  len := SizeOf(Result);
  if sysctlbyname('hw.memsize', @Result, @len, nil, 0) <> 0 then Result := 0;
end;
{$ELSE}
function MacMemory: QWord;
begin
  Result := 0;
end;
{$ENDIF}

end.
