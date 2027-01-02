{ uMac - the few things only a Mac has: the blue screen over the menu bar and
  the Dock, how much memory there is, and a window drawn into a file. Empty
  everywhere else. }
unit uMac;

{$mode objfpc}{$H+}
{$IFDEF LCLCocoa}{$modeswitch objectivec1}{$ENDIF}

interface

{ While the blue screen is up: there's no menu bar and no Dock. }
procedure MacHideBars(AHide: Boolean);
{ The window a form is in, title bar too, drawn into a PNG file. It works without
  the permission a picture of the screen needs. AHandle is the form's Handle. }
function MacPicture(AHandle: PtrUInt; const AFile: string): Boolean;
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

function MacPicture(AHandle: PtrUInt; const AFile: string): Boolean;
var
  v: NSView;
  rep: NSBitmapImageRep;
  data: NSData;
begin
  Result := False;
  v := NSView(AHandle);
  if (v = nil) or (v.window = nil) then Exit;
  v := NSView(v.window.contentView);
  if v.superview <> nil then v := v.superview;
  rep := v.bitmapImageRepForCachingDisplayInRect(v.bounds);
  if rep = nil then Exit;
  v.cacheDisplayInRect_toBitmapImageRep(v.bounds, rep);
  data := rep.representationUsingType_properties(NSPNGFileType, NSDictionary.dictionary);
  Result := (data <> nil) and data.writeToFile_atomically(NSSTR(AFile), True);
end;
{$ELSE}
procedure MacHideBars(AHide: Boolean);
begin
end;

function MacPicture(AHandle: PtrUInt; const AFile: string): Boolean;
begin
  Result := False;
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
