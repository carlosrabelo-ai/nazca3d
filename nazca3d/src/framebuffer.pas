unit framebuffer;

{$MODE OBJFPC}{$H+}

interface

type
  TColor32 = LongWord;

  TFramebuffer = record
    Width: Integer;
    Height: Integer;
    Pixels: array of TColor32;
  end;

function ColorARGB(A, R, G, B: Byte): TColor32; inline;
function ColorRGB(R, G, B: Byte): TColor32; inline;
function ColorA(C: TColor32): Byte; inline;
function ColorR(C: TColor32): Byte; inline;
function ColorG(C: TColor32): Byte; inline;
function ColorB(C: TColor32): Byte; inline;

procedure FbInit(out Fb: TFramebuffer; Width, Height: Integer);
procedure FbFree(var Fb: TFramebuffer);
procedure FbClear(var Fb: TFramebuffer; Color: TColor32);
procedure FbPutPixel(var Fb: TFramebuffer; X, Y: Integer; Color: TColor32); inline;
function FbGetPixel(const Fb: TFramebuffer; X, Y: Integer): TColor32; inline;
procedure FbRenderTestCard(var Fb: TFramebuffer);

implementation

uses
  Math;

function ColorARGB(A, R, G, B: Byte): TColor32; inline;
begin
  Result := (LongWord(A) shl 24) or (LongWord(R) shl 16) or
    (LongWord(G) shl 8) or LongWord(B);
end;

function ColorRGB(R, G, B: Byte): TColor32; inline;
begin
  Result := ColorARGB($FF, R, G, B);
end;

function ColorA(C: TColor32): Byte; inline;
begin
  Result := Byte((C shr 24) and $FF);
end;

function ColorR(C: TColor32): Byte; inline;
begin
  Result := Byte((C shr 16) and $FF);
end;

function ColorG(C: TColor32): Byte; inline;
begin
  Result := Byte((C shr 8) and $FF);
end;

function ColorB(C: TColor32): Byte; inline;
begin
  Result := Byte(C and $FF);
end;

procedure FbInit(out Fb: TFramebuffer; Width, Height: Integer);
begin
  Fb.Pixels := nil;
  Fb.Width := 0;
  Fb.Height := 0;
  if (Width > 0) and (Height > 0) then
  begin
    Fb.Width := Width;
    Fb.Height := Height;
    SetLength(Fb.Pixels, Width * Height);
    FbClear(Fb, ColorRGB(0, 0, 0));
  end;
end;

procedure FbFree(var Fb: TFramebuffer);
begin
  Fb.Width := 0;
  Fb.Height := 0;
  Fb.Pixels := nil;
end;

procedure FbClear(var Fb: TFramebuffer; Color: TColor32);
var
  I: Integer;
begin
  if Length(Fb.Pixels) = 0 then
    Exit;
  for I := 0 to High(Fb.Pixels) do
    Fb.Pixels[I] := Color;
end;

procedure FbPutPixel(var Fb: TFramebuffer; X, Y: Integer; Color: TColor32); inline;
begin
  if (X >= 0) and (X < Fb.Width) and (Y >= 0) and (Y < Fb.Height) then
    Fb.Pixels[Y * Fb.Width + X] := Color;
end;

function FbGetPixel(const Fb: TFramebuffer; X, Y: Integer): TColor32; inline;
begin
  if (X >= 0) and (X < Fb.Width) and (Y >= 0) and (Y < Fb.Height) then
    Result := Fb.Pixels[Y * Fb.Width + X]
  else
    Result := 0;
end;

procedure FbRenderTestCard(var Fb: TFramebuffer);
var
  X, Y, DenomX, DenomY, RowOffset: Integer;
  R, G, B: Byte;
begin
  if (Fb.Width <= 0) or (Fb.Height <= 0) or
    (Length(Fb.Pixels) < Fb.Width * Fb.Height) then
    Exit;
  DenomX := Max(1, Fb.Width - 1);
  DenomY := Max(1, Fb.Height - 1);
  for Y := 0 to Fb.Height - 1 do
  begin
    G := Byte((Y * 255) div DenomY);
    RowOffset := Y * Fb.Width;
    for X := 0 to Fb.Width - 1 do
    begin
      R := Byte((X * 255) div DenomX);
      B := Byte((X xor Y) and $FF);
      Fb.Pixels[RowOffset + X] := ColorRGB(R, G, B);
    end;
  end;
end;

end.
