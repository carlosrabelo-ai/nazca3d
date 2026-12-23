
Unit framebuffer;

{$MODE OBJFPC}{$H+}

Interface

Type 
  TColor32 = LongWord;

  TFramebuffer = Record
    Width: Integer;
    Height: Integer;
    Pixels: array Of TColor32;
  End;

Function ColorARGB(A, R, G, B: Byte): TColor32;
inline;
Function ColorRGB(R, G, B: Byte): TColor32;
inline;
Function ColorA(C: TColor32): Byte;
inline;
Function ColorR(C: TColor32): Byte;
inline;
Function ColorG(C: TColor32): Byte;
inline;
Function ColorB(C: TColor32): Byte;
inline;

Procedure FbInit(out Fb: TFramebuffer; Width, Height: Integer);
Procedure FbFree(Var Fb: TFramebuffer);
Procedure FbClear(Var Fb: TFramebuffer; Color: TColor32);
Procedure FbPutPixel(Var Fb: TFramebuffer; X, Y: Integer; Color: TColor32);
inline;
Function FbGetPixel(Const Fb: TFramebuffer; X, Y: Integer): TColor32;
inline;
Procedure FbRenderTestCard(Var Fb: TFramebuffer);

Implementation

Uses 
Math;

Function ColorARGB(A, R, G, B: Byte): TColor32;
inline;
Begin
  Result := (LongWord(A) shl 24) Or (LongWord(R) shl 16) Or
            (LongWord(G) shl 8) Or LongWord(B);
End;

Function ColorRGB(R, G, B: Byte): TColor32;
inline;
Begin
  Result := ColorARGB($FF, R, G, B);
End;

Function ColorA(C: TColor32): Byte;
inline;
Begin
  Result := Byte((C shr 24) And $FF);
End;

Function ColorR(C: TColor32): Byte;
inline;
Begin
  Result := Byte((C shr 16) And $FF);
End;

Function ColorG(C: TColor32): Byte;
inline;
Begin
  Result := Byte((C shr 8) And $FF);
End;

Function ColorB(C: TColor32): Byte;
inline;
Begin
  Result := Byte(C And $FF);
End;

Procedure FbInit(out Fb: TFramebuffer; Width, Height: Integer);
Begin
  Fb.Pixels := Nil;
  Fb.Width := 0;
  Fb.Height := 0;
  If (Width > 0) And (Height > 0) Then
    Begin
      Fb.Width := Width;
      Fb.Height := Height;
      SetLength(Fb.Pixels, Width * Height);
      FbClear(Fb, ColorRGB(0, 0, 0));
    End;
End;

Procedure FbFree(Var Fb: TFramebuffer);
Begin
  Fb.Width := 0;
  Fb.Height := 0;
  Fb.Pixels := Nil;
End;

Procedure FbClear(Var Fb: TFramebuffer; Color: TColor32);

Var 
  I: Integer;
Begin
  If Length(Fb.Pixels) = 0 Then
    Exit;
  For I := 0 To High(Fb.Pixels) Do
    Fb.Pixels[I] := Color;
End;

Procedure FbPutPixel(Var Fb: TFramebuffer; X, Y: Integer; Color: TColor32);
inline;
Begin
  If (X >= 0) And (X < Fb.Width) And (Y >= 0) And (Y < Fb.Height) Then
    Fb.Pixels[Y * Fb.Width + X] := Color;
End;

Function FbGetPixel(Const Fb: TFramebuffer; X, Y: Integer): TColor32;
inline;
Begin
  If (X >= 0) And (X < Fb.Width) And (Y >= 0) And (Y < Fb.Height) Then
    Result := Fb.Pixels[Y * Fb.Width + X]
  Else
    Result := 0;
End;

Procedure FbRenderTestCard(Var Fb: TFramebuffer);

Var 
  X, Y, DenomX, DenomY, RowOffset: Integer;
  R, G, B: Byte;
Begin
  If (Fb.Width <= 0) Or (Fb.Height <= 0) Or
     (Length(Fb.Pixels) < Fb.Width * Fb.Height) Then
    Exit;
  DenomX := Max(1, Fb.Width - 1);
  DenomY := Max(1, Fb.Height - 1);
  For Y := 0 To Fb.Height - 1 Do
    Begin
      G := Byte((Y * 255) Div DenomY);
      RowOffset := Y * Fb.Width;
      For X := 0 To Fb.Width - 1 Do
        Begin
          R := Byte((X * 255) Div DenomX);
          B := Byte((X xor Y) And $FF);
          Fb.Pixels[RowOffset + X] := ColorRGB(R, G, B);
        End;
    End;
End;

End.
