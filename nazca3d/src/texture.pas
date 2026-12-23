
Unit texture;

{$MODE OBJFPC}{$H+}

Interface

Uses 
framebuffer;

Type 
  TTexture = Record
    Width: Integer;
    Height: Integer;
    Pixels: array Of TColor32;
  End;

Procedure TexInit(out Tex: TTexture; Width, Height: Integer);
Procedure TexFree(Var Tex: TTexture);
Function TexCreateCheckerboard(
                               Size, CellSize: Integer;
                               C1, C2: TColor32
): TTexture;
Function TexCreateBrick(Size: Integer): TTexture;
Function TexCreateUVGrid(Size: Integer): TTexture;
Function TexLoadPPM(
                    Const Path: String;
                    out Tex: TTexture;
                    out ErrMsg: String
): Boolean;
Function TexSampleNearest(
                          Const Tex: TTexture;
                          U, V: Single
): TColor32;
inline;

Implementation

Uses 
Classes,
Math,
SysUtils;

Procedure TexInit(out Tex: TTexture; Width, Height: Integer);

Var 
  I: Integer;
Begin
  Tex.Pixels := Nil;
  Tex.Width := 0;
  Tex.Height := 0;
  If (Width > 0) And (Height > 0) Then
    Begin
      Tex.Width := Width;
      Tex.Height := Height;
      SetLength(Tex.Pixels, Width * Height);
      For I := 0 To High(Tex.Pixels) Do
        Tex.Pixels[I] := ColorRGB(0, 0, 0);
    End;
End;

Procedure TexFree(Var Tex: TTexture);
Begin
  Tex.Width := 0;
  Tex.Height := 0;
  Tex.Pixels := Nil;
End;

Function TexCreateCheckerboard(
                               Size, CellSize: Integer;
                               C1, C2: TColor32
): TTexture;

Var 
  X, Y, Row: Integer;
Begin
  If Size < 2 Then
    Size := 2;
  If CellSize < 1 Then
    CellSize := 1;
  TexInit(Result, Size, Size);
  For Y := 0 To Size - 1 Do
    Begin
      Row := Y * Size;
      For X := 0 To Size - 1 Do
        If (((X Div CellSize) + (Y Div CellSize)) And 1) = 0 Then
          Result.Pixels[Row + X] := C1
        Else
          Result.Pixels[Row + X] := C2;
    End;
End;

Function ClampByteI(V: Integer): Byte;
Begin
  If V < 0 Then
    Result := 0
  Else If V > 255 Then
         Result := 255
  Else
    Result := Byte(V);
End;

Function TexCreateBrick(Size: Integer): TTexture;

Var 
  X, Y, Row, BrickH, BrickW, RowIdx, OffsetX, LocalX, LocalY: Integer;
  ColIdx, HashVal, Vary: Integer;
  IsMortar: Boolean;
Begin
  If Size < 8 Then
    Size := 8;
  TexInit(Result, Size, Size);
  BrickH := Max(4, Size Div 8);
  BrickW := Max(8, Size Div 4);

  For Y := 0 To Size - 1 Do
    Begin
      Row := Y * Size;
      RowIdx := Y Div BrickH;
      LocalY := Y Mod BrickH;
      If (RowIdx And 1) = 1 Then
        OffsetX := BrickW Div 2
      Else
        OffsetX := 0;

      For X := 0 To Size - 1 Do
        Begin
          ColIdx := (X + OffsetX) Div BrickW;
          LocalX := (X + OffsetX) Mod BrickW;
          IsMortar := (LocalY = 0) Or (LocalX = 0);
          If IsMortar Then
            Result.Pixels[Row + X] := ColorRGB(182, 178, 168)
          Else
            Begin
              HashVal := ((RowIdx * 73 + ColIdx * 151) xor (ColIdx * 29)) And 31;
              Vary := HashVal - 16;
              Result.Pixels[Row + X] := ColorRGB(
                                        ClampByteI(168 + Vary),
                                        ClampByteI(74 + Vary Div 2),
                                        ClampByteI(52 + Vary Div 3)
                                        );
            End;
        End;
    End;
End;

Function TexCreateUVGrid(Size: Integer): TTexture;

Var 
  X, Y, Row, Step, Half, Border: Integer;
  BaseR, BaseG, BaseB: Byte;
Begin
  If Size < 8 Then
    Size := 8;
  TexInit(Result, Size, Size);
  Step := Max(4, Size Div 8);
  Half := Size Div 2;
  Border := Max(1, Size Div 32);

  For Y := 0 To Size - 1 Do
    Begin
      Row := Y * Size;
      For X := 0 To Size - 1 Do
        Begin
          If (X < Border) Or (X >= Size - Border) Or
             (Y < Border) Or (Y >= Size - Border) Then
            Result.Pixels[Row + X] := ColorRGB(245, 200, 70)
          Else If ((X Mod Step) = 0) Or ((Y Mod Step) = 0) Then
                 Result.Pixels[Row + X] := ColorRGB(90, 225, 240)
          Else
            Begin
              If (X < Half) And (Y < Half) Then
                Begin
                  BaseR := 42;
                  BaseG := 56;
                  BaseB := 92;
                End
              Else If (X >= Half) And (Y < Half) Then
                     Begin
                       BaseR := 96;
                       BaseG := 48;
                       BaseB := 58;
                     End
              Else If (X < Half) And (Y >= Half) Then
                     Begin
                       BaseR := 38;
                       BaseG := 84;
                       BaseB := 64;
                     End
              Else
                Begin
                  BaseR := 86;
                  BaseG := 74;
                  BaseB := 42;
                End;
              Result.Pixels[Row + X] := ColorRGB(BaseR, BaseG, BaseB);
            End;
        End;
    End;
End;

Function ReadToken(Stream: TStream; out Tok: String): Boolean;

Var 
  Ch: Char;
Begin
  Tok := '';
  Ch := #0;
  While Stream.Position < Stream.Size Do
    Begin
      If Stream.Read(Ch, 1) <> 1 Then
        Exit(False);
      If Ch = '#' Then
        Begin
          While (Stream.Position < Stream.Size) And (Ch <> #10) Do
            If Stream.Read(Ch, 1) <> 1 Then
              Exit(False);
        End
      Else If (Ch <> ' ') And (Ch <> #9) And (Ch <> #10) And (Ch <> #13) Then
             Begin
               Tok := Ch;
               Break;
             End;
    End;
  If Tok = '' Then
    Exit(False);

  While Stream.Position < Stream.Size Do
    Begin
      If Stream.Read(Ch, 1) <> 1 Then
        Break;
      If (Ch = ' ') Or (Ch = #9) Or (Ch = #10) Or (Ch = #13) Then
        Break;
      Tok := Tok + Ch;
    End;
  Result := True;
End;

Function TexLoadPPM(
                    Const Path: String;
                    out Tex: TTexture;
                    out ErrMsg: String
): Boolean;

Var 
  Stream: TFileStream;
  Tok: String;
  W, H, MaxVal, I, Count: Integer;
  Raw: array Of Byte;
Begin
  Tex.Width := 0;
  Tex.Height := 0;
  Tex.Pixels := Nil;
  Result := False;
  ErrMsg := 'Error: failed to load PPM file: ' + Path;

  If (Path = '') Or (Not FileExists(Path)) Then
    Exit;

  Stream := Nil;
  Raw := Nil;
  Try
    Try
      Stream := TFileStream.Create(Path, fmOpenRead Or fmShareDenyWrite);
      If (Not ReadToken(Stream, Tok)) Or (Tok <> 'P6') Then
        Exit;
      If (Not ReadToken(Stream, Tok)) Or (Not TryStrToInt(Tok, W)) Then
        Exit;
      If (Not ReadToken(Stream, Tok)) Or (Not TryStrToInt(Tok, H)) Then
        Exit;
      If (Not ReadToken(Stream, Tok)) Or (Not TryStrToInt(Tok, MaxVal)) Then
        Exit;
      If (W <= 0) Or (H <= 0) Or (MaxVal <> 255) Then
        Exit;

      Count := W * H;
      If Stream.Size - Stream.Position < Int64(Count) * 3 Then
        Exit;

      SetLength(Raw, Count * 3);
      Stream.ReadBuffer(Raw[0], Length(Raw));

      TexInit(Tex, W, H);
      For I := 0 To Count - 1 Do
        Tex.Pixels[I] := ColorRGB(
                         Raw[I * 3],
                         Raw[I * 3 + 1],
                         Raw[I * 3 + 2]
                         );

      ErrMsg := '';
      Result := True;
    Except
      TexFree(Tex);
      ErrMsg := 'Error: failed to load PPM file: ' + Path;
      Result := False;
End;
Finally
  Stream.Free;
  Raw := Nil;
End;
End;

Function TexSampleNearest(
                          Const Tex: TTexture;
                          U, V: Single
): TColor32;
inline;

Var 
  FU, FV: Single;
  TX, TY: Integer;
Begin
  If (Tex.Width <= 0) Or (Tex.Height <= 0) Or (Length(Tex.Pixels) = 0) Then
    Exit(0);
  FU := U - Floor(U);
  FV := V - Floor(V);
  TX := Trunc(FU * Tex.Width) Mod Tex.Width;
  TY := Trunc(FV * Tex.Height) Mod Tex.Height;
  If TX < 0 Then
    Inc(TX, Tex.Width);
  If TY < 0 Then
    Inc(TY, Tex.Height);
  Result := Tex.Pixels[TY * Tex.Width + TX];
End;

End.
