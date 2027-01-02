{ uLook - SolidCraft 2000 looks like 2000 wherever it runs: warm gray, black
  words, white boxes, teal where something is picked. A dark desktop doesn't
  change that (half of it changing would be white words on white), and bigger
  system text makes the dialogs bigger instead of cutting the words off. }
unit uLook;

{$mode objfpc}{$H+}

interface

uses Forms, Controls;

{ Once, after Application.Initialize. }
procedure SetLook;
{ The gray and the black for a dialog built in code. Call it first. }
procedure Classic(f: TCustomForm);
{ How much bigger the system's text is than the dialogs were drawn for: 1, or more. }
function TextScale: Double;
{ Call it last: makes a finished dialog, and everything in it, that much bigger. }
procedure FitToText(f: TCustomForm);
{ Makes what's in w that much bigger, but not w itself. }
procedure Grow(w: TWinControl; k: Double);
{ How wide s is in the system's font. Works before there's a window to measure on. }
function TextWide(const s: string): Integer;

implementation

uses Graphics, Math, uArt {$IFDEF LCLGtk2}, glib2, gtk2{$ENDIF};

procedure SetLook;
{$IFDEF LCLGtk2}
const
  Look =
    'style "sc2000" {' +
    ' bg[NORMAL]="#D4D0C8" bg[ACTIVE]="#BDB9B1" bg[PRELIGHT]="#E2DFD8" bg[SELECTED]="#005058" bg[INSENSITIVE]="#D4D0C8"' +
    ' fg[NORMAL]="#000000" fg[ACTIVE]="#000000" fg[PRELIGHT]="#000000" fg[SELECTED]="#FFFFFF" fg[INSENSITIVE]="#808080"' +
    ' base[NORMAL]="#FFFFFF" base[ACTIVE]="#005058" base[PRELIGHT]="#FFFFFF" base[SELECTED]="#005058" base[INSENSITIVE]="#D4D0C8"' +
    ' text[NORMAL]="#000000" text[ACTIVE]="#FFFFFF" text[PRELIGHT]="#000000" text[SELECTED]="#FFFFFF" text[INSENSITIVE]="#808080"' +
    '}' +
    'style "sc2000-menu" { bg[PRELIGHT]="#005058" fg[PRELIGHT]="#FFFFFF" }' +
    'style "sc2000-tip" { bg[NORMAL]="#FFFFE1" fg[NORMAL]="#000000" }' +
    'class "GtkWidget" style:highest "sc2000"' +
    'widget_class "*MenuItem*" style:highest "sc2000-menu"' +
    'widget "gtk-tooltip*" style:highest "sc2000-tip"';
begin
  // GTK's own plain look from back then, not the desktop's theme. Before the
  // first window, and without gtk_rc_reset_styles: that leaves Lazarus with
  // styles that have no colors, and drawing a line with one crashes.
  gtk_settings_set_string_property(gtk_settings_get_default, 'gtk-theme-name', 'Raleigh', 'sc2000');
  gtk_rc_parse_string(Look);
end;
{$ELSE}
begin
  // Windows draws a program like this one light, and the Mac app's Info.plist asks for it
end;
{$ENDIF}

procedure Classic(f: TCustomForm);
begin
  f.Color := FACE_2000;
  f.Font.Color := clBlack;
end;

var
  mScale: Double = 0;

function TextWide(const s: string): Integer;
var
  b: TBitmap;
begin
  b := TBitmap.Create;
  try
    b.SetSize(8, 8);
    Result := b.Canvas.TextWidth(s);
  finally
    b.Free;
  end;
end;

function TextScale: Double;
const
  SAMPLE = 'SolidCraft 2000 says which rule it broke.';
  DRAWN_FOR = 275;            // SAMPLE in pixels, where the dialogs were drawn
begin
  if mScale = 0 then
  begin
    mScale := Max(1, Min(3, TextWide(SAMPLE) / DRAWN_FOR));
    if mScale < 1.04 then mScale := 1;
  end;
  Result := mScale;
end;

procedure Grow(w: TWinControl; k: Double);
var
  i: Integer;
  c: TControl;
begin
  for i := 0 to w.ControlCount - 1 do
  begin
    c := w.Controls[i];
    if c.Align = alNone then
      c.SetBounds(Round(c.Left * k), Round(c.Top * k), Round(c.Width * k), Round(c.Height * k))
    else if c.Align in [alTop, alBottom] then
      c.Height := Round(c.Height * k);
    if c is TWinControl then Grow(TWinControl(c), k);
  end;
end;

procedure FitToText(f: TCustomForm);
var
  k: Double;
begin
  k := TextScale;
  if k = 1 then Exit;
  f.ClientWidth := Round(f.ClientWidth * k);
  f.ClientHeight := Round(f.ClientHeight * k);
  Grow(f, k);
end;

end.
