
Unit raster2d;

{$MODE OBJFPC}{$H+}

Interface

Uses 
framebuffer;

Const 
  OUT_INSIDE = 0;
  OUT_LEFT = 1;
  OUT_RIGHT = 2;
  OUT_BOTTOM = 4;
  OUT_TOP = 8;

Function ClipLine2D(
                    Var X0, Y0, X1, Y1: Single;
                    XMin, YMin, XMax, YMax: Single
): Boolean;

Procedure DrawLineClipped(
                          Var Fb: TFramebuffer;
                          X0, Y0, X1, Y1: Integer;
                          ClipMinX, ClipMinY, ClipMaxX, ClipMaxY: Integer;
                          Color: TColor32
);

Procedure DrawLine(
                   Var Fb: TFramebuffer;
                   X0, Y0, X1, Y1: Integer;
                   Color: TColor32
);

Procedure DrawRectOutline(
                          Var Fb: TFramebuffer;
                          X0, Y0, X1, Y1: Integer;
                          Color: TColor32
);

Implementation

Uses 
Math;

Function ComputeOutCode(X, Y, XMin, YMin, XMax, YMax: Single): Integer;
Begin
  Result := OUT_INSIDE;
  If X < XMin Then
    Result := Result Or OUT_LEFT
  Else If X > XMax Then
         Result := Result Or OUT_RIGHT;

  If Y < YMin Then
    Result := Result Or OUT_TOP
  Else If Y > YMax Then
         Result := Result Or OUT_BOTTOM;
End;

Function ClipLine2D(
                    Var X0, Y0, X1, Y1: Single;
                    XMin, YMin, XMax, YMax: Single
): Boolean;

Var 
  Code0, Code1, CodeOut, Iter: Integer;
  X, Y, Dx, Dy: Single;
Begin
  Result := False;
  If (XMin > XMax) Or (YMin > YMax) Then
    Exit;

  Code0 := ComputeOutCode(X0, Y0, XMin, YMin, XMax, YMax);
  Code1 := ComputeOutCode(X1, Y1, XMin, YMin, XMax, YMax);
  X := 0.0;
  Y := 0.0;

  For Iter := 0 To 15 Do
    Begin
      If (Code0 Or Code1) = 0 Then
        Begin
          Result := True;
          Exit;
        End;
      If (Code0 And Code1) <> 0 Then
        Exit;

      If Code0 <> 0 Then
        CodeOut := Code0
      Else
        CodeOut := Code1;

      Dx := X1 - X0;
      Dy := Y1 - Y0;

      If (CodeOut And OUT_TOP) <> 0 Then
        Begin
          If Abs(Dy) < 1e-8 Then
            Exit;
          X := X0 + Dx * (YMin - Y0) / Dy;
          Y := YMin;
        End
      Else If (CodeOut And OUT_BOTTOM) <> 0 Then
             Begin
               If Abs(Dy) < 1e-8 Then
                 Exit;
               X := X0 + Dx * (YMax - Y0) / Dy;
               Y := YMax;
             End
      Else If (CodeOut And OUT_RIGHT) <> 0 Then
             Begin
               If Abs(Dx) < 1e-8 Then
                 Exit;
               Y := Y0 + Dy * (XMax - X0) / Dx;
               X := XMax;
             End
      Else If (CodeOut And OUT_LEFT) <> 0 Then
             Begin
               If Abs(Dx) < 1e-8 Then
                 Exit;
               Y := Y0 + Dy * (XMin - X0) / Dx;
               X := XMin;
             End;

      If CodeOut = Code0 Then
        Begin
          X0 := X;
          Y0 := Y;
          Code0 := ComputeOutCode(X0, Y0, XMin, YMin, XMax, YMax);
        End
      Else
        Begin
          X1 := X;
          Y1 := Y;
          Code1 := ComputeOutCode(X1, Y1, XMin, YMin, XMax, YMax);
        End;
    End;
End;

Procedure DrawLineClipped(
                          Var Fb: TFramebuffer;
                          X0, Y0, X1, Y1: Integer;
                          ClipMinX, ClipMinY, ClipMaxX, ClipMaxY: Integer;
                          Color: TColor32
);

Var 
  FX0, FY0, FX1, FY1: Single;
  MinX, MinY, MaxX, MaxY: Integer;
  IX0, IY0, IX1, IY1: Integer;
  Dx, Dy, Sx, Sy, Err, E2: Integer;
Begin
  If (Fb.Width <= 0) Or (Fb.Height <= 0) Then
    Exit;

  MinX := Max(0, ClipMinX);
  MinY := Max(0, ClipMinY);
  MaxX := Min(Fb.Width - 1, ClipMaxX);
  MaxY := Min(Fb.Height - 1, ClipMaxY);
  If (MinX > MaxX) Or (MinY > MaxY) Then
    Exit;

  FX0 := X0;
  FY0 := Y0;
  FX1 := X1;
  FY1 := Y1;
  If Not ClipLine2D(FX0, FY0, FX1, FY1, MinX, MinY, MaxX, MaxY) Then
    Exit;

  IX0 := Round(FX0);
  IY0 := Round(FY0);
  IX1 := Round(FX1);
  IY1 := Round(FY1);

  Dx := Abs(IX1 - IX0);
  If IX0 < IX1 Then
    Sx := 1
  Else
    Sx := -1;
  Dy := -Abs(IY1 - IY0);
  If IY0 < IY1 Then
    Sy := 1
  Else
    Sy := -1;
  Err := Dx + Dy;

  While True Do
    Begin
      FbPutPixel(Fb, IX0, IY0, Color);
      If (IX0 = IX1) And (IY0 = IY1) Then
        Break;
      E2 := 2 * Err;
      If E2 >= Dy Then
        Begin
          Err := Err + Dy;
          IX0 := IX0 + Sx;
        End;
      If E2 <= Dx Then
        Begin
          Err := Err + Dx;
          IY0 := IY0 + Sy;
        End;
    End;
End;

Procedure DrawLine(
                   Var Fb: TFramebuffer;
                   X0, Y0, X1, Y1: Integer;
                   Color: TColor32
);
Begin
  DrawLineClipped(Fb, X0, Y0, X1, Y1, 0, 0, Fb.Width - 1, Fb.Height - 1, Color);
End;

Procedure DrawRectOutline(
                          Var Fb: TFramebuffer;
                          X0, Y0, X1, Y1: Integer;
                          Color: TColor32
);
Begin
  DrawLine(Fb, X0, Y0, X1, Y0, Color);
  DrawLine(Fb, X1, Y0, X1, Y1, Color);
  DrawLine(Fb, X1, Y1, X0, Y1, Color);
  DrawLine(Fb, X0, Y1, X0, Y0, Color);
End;

End.
