
Unit raster_simple;

{$MODE OBJFPC}{$H+}

Interface

Uses 
framebuffer,
math3d;

Procedure FillTriangleFlatSimple(
                                 Var Fb: TFramebuffer;
                                 Const V0, V1, V2: TVec2;
                                 Color: TColor32
);

Implementation

Uses 
Math;

Function Clamp01(V: Single): Single;
Begin
  If V < 0.0 Then
    Result := 0.0
  Else If V > 1.0 Then
         Result := 1.0
  Else
    Result := V;
End;

Procedure SwapVec2(Var A, B: TVec2);

Var 
  Tmp: TVec2;
Begin
  Tmp := A;
  A := B;
  B := Tmp;
End;

Procedure DrawScanline(
                       Var Fb: TFramebuffer;
                       Y: Integer;
                       XL, XR: Single;
                       Color: TColor32
);

Var 
  XStart, XEnd, X, RowOffset: Integer;
  Tmp: Single;
Begin
  If (Y < 0) Or (Y >= Fb.Height) Then
    Exit;
  If XL > XR Then
    Begin
      Tmp := XL;
      XL := XR;
      XR := Tmp;
    End;
  XStart := Max(0, Ceil(XL - 0.5));
  XEnd := Min(Fb.Width - 1, Ceil(XR - 0.5) - 1);
  If XStart > XEnd Then
    Exit;
  RowOffset := Y * Fb.Width;
  For X := XStart To XEnd Do
    Fb.Pixels[RowOffset + X] := Color;
End;

Procedure FillTriangleFlatSimple(
                                 Var Fb: TFramebuffer;
                                 Const V0, V1, V2: TVec2;
                                 Color: TColor32
);

Var 
  A, B, C: TVec2;
  TotalH, SegH, Alpha, Beta, SY: Single;
  YStart, YEnd, Y: Integer;
  XL, XR: Single;
Begin
  If (Fb.Width <= 0) Or (Fb.Height <= 0) Then
    Exit;

  A := V0;
  B := V1;
  C := V2;
  If A.Y > B.Y Then
    SwapVec2(A, B);
  If B.Y > C.Y Then
    SwapVec2(B, C);
  If A.Y > B.Y Then
    SwapVec2(A, B);

  TotalH := C.Y - A.Y;
  If TotalH < 1e-6 Then
    Exit;

  YStart := Max(0, Ceil(A.Y - 0.5));
  YEnd := Min(Fb.Height - 1, Ceil(C.Y - 0.5) - 1);
  For Y := YStart To YEnd Do
    Begin
      SY := Y + 0.5;
      Alpha := Clamp01((SY - A.Y) / TotalH);
      XL := A.X + (C.X - A.X) * Alpha;
      If SY < B.Y Then
        Begin
          SegH := B.Y - A.Y;
          If SegH < 1e-6 Then
            Continue;
          Beta := Clamp01((SY - A.Y) / SegH);
          XR := A.X + (B.X - A.X) * Beta;
        End
      Else
        Begin
          SegH := C.Y - B.Y;
          If SegH < 1e-6 Then
            Beta := 0.0
          Else
            Beta := Clamp01((SY - B.Y) / SegH);
          XR := B.X + (C.X - B.X) * Beta;
        End;
      DrawScanline(Fb, Y, XL, XR, Color);
    End;
End;

End.
