
Unit raster_flat;

{$MODE OBJFPC}{$H+}

Interface

Uses 
framebuffer,
math3d;

Function Edge2D(Const A, B, C: TVec2): Single;
inline;
Procedure FillTriangleTopLeft(
                              Var Fb: TFramebuffer;
                              Const V0, V1, V2: TVec2;
                              Color: TColor32
);
Procedure FillTriangleTopLeftCoverage(
                                      Var Coverage: Array Of Integer;
                                      Width, Height: Integer;
                                      Const V0, V1, V2: TVec2
);

Implementation

Uses 
Math;

Function Edge2D(Const A, B, C: TVec2): Single;
inline;
Begin
  Result := (B.X - A.X) * (C.Y - A.Y) - (B.Y - A.Y) * (C.X - A.X);
End;

Procedure SwapVec2(Var A, B: TVec2);

Var 
  Tmp: TVec2;
Begin
  Tmp := A;
  A := B;
  B := Tmp;
End;

Function InterpX(Const P0, P1: TVec2; SY: Double): Double;
inline;

Var 
  DY, T: Double;
Begin
  DY := Double(P1.Y) - Double(P0.Y);
  If Abs(DY) < 1e-12 Then
    Exit(Double(P0.X));
  T := (SY - Double(P0.Y)) / DY;
  Result := Double(P0.X) + (Double(P1.X) - Double(P0.X)) * T;
End;

Procedure SortVerticesYX(Var A, B, C: TVec2);
Begin
  If (A.Y > B.Y) Or ((A.Y = B.Y) And (A.X > B.X)) Then
    SwapVec2(A, B);
  If (B.Y > C.Y) Or ((B.Y = C.Y) And (B.X > C.X)) Then
    SwapVec2(B, C);
  If (A.Y > B.Y) Or ((A.Y = B.Y) And (A.X > B.X)) Then
    SwapVec2(A, B);
End;

Procedure ComputeSpan(
                      Const A, B, C: TVec2;
                      Y, Width: Integer;
                      out XStart, XEnd: Integer
);

Var 
  SY, XL, XR, Tmp: Double;
Begin
  SY := Double(Y) + 0.5;
  XL := InterpX(A, C, SY);
  If SY < Double(B.Y) Then
    XR := InterpX(A, B, SY)
  Else
    XR := InterpX(B, C, SY);
  If XL > XR Then
    Begin
      Tmp := XL;
      XL := XR;
      XR := Tmp;
    End;
  XStart := Max(0, Ceil(XL - 0.5));
  XEnd := Min(Width - 1, Ceil(XR - 0.5) - 1);
End;

Procedure FillTriangleTopLeft(
                              Var Fb: TFramebuffer;
                              Const V0, V1, V2: TVec2;
                              Color: TColor32
);

Var 
  A, B, C: TVec2;
  YStart, YEnd, Y, XStart, XEnd, X, RowOffset: Integer;
Begin
  If (Fb.Width <= 0) Or (Fb.Height <= 0) Then
    Exit;
  If Abs(Edge2D(V0, V1, V2)) < 1e-6 Then
    Exit;

  A := V0;
  B := V1;
  C := V2;
  SortVerticesYX(A, B, C);

  YStart := Max(0, Ceil(Double(A.Y) - 0.5));
  YEnd := Min(Fb.Height - 1, Ceil(Double(C.Y) - 0.5) - 1);
  For Y := YStart To YEnd Do
    Begin
      ComputeSpan(A, B, C, Y, Fb.Width, XStart, XEnd);
      If XStart > XEnd Then
        Continue;
      RowOffset := Y * Fb.Width;
      For X := XStart To XEnd Do
        Fb.Pixels[RowOffset + X] := Color;
    End;
End;

Procedure FillTriangleTopLeftCoverage(
                                      Var Coverage: Array Of Integer;
                                      Width, Height: Integer;
                                      Const V0, V1, V2: TVec2
);

Var 
  A, B, C: TVec2;
  YStart, YEnd, Y, XStart, XEnd, X, RowOffset: Integer;
Begin
  If (Width <= 0) Or (Height <= 0) Then
    Exit;
  If Length(Coverage) < Width * Height Then
    Exit;
  If Abs(Edge2D(V0, V1, V2)) < 1e-6 Then
    Exit;

  A := V0;
  B := V1;
  C := V2;
  SortVerticesYX(A, B, C);

  YStart := Max(0, Ceil(Double(A.Y) - 0.5));
  YEnd := Min(Height - 1, Ceil(Double(C.Y) - 0.5) - 1);
  For Y := YStart To YEnd Do
    Begin
      ComputeSpan(A, B, C, Y, Width, XStart, XEnd);
      If XStart > XEnd Then
        Continue;
      RowOffset := Y * Width;
      For X := XStart To XEnd Do
        Inc(Coverage[RowOffset + X]);
    End;
End;

End.
