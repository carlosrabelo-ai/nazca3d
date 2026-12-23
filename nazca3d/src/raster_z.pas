
Unit raster_z;

{$MODE OBJFPC}{$H+}

Interface

Uses 
framebuffer,
zbuffer;

Type 
  TScreenVertex = Record
    X, Y: Single;
    InvZ: Single;
    R, G, B: Single;
    U, V: Single;
    NX, NY, NZ: Single;
    WX, WY, WZ: Single;
  End;

Procedure FillTriangleFlatZ(
                            Var Fb: TFramebuffer;
                            Var Zb: TZBuffer;
                            Const V0, V1, V2: TScreenVertex;
                            Color: TColor32
);

Implementation

Uses 
Math;

Function EdgeArea2D(Const A, B, C: TScreenVertex): Double;
Begin
  Result := 
            (Double(B.X) - Double(A.X)) * (Double(C.Y) - Double(A.Y)) -
            (Double(B.Y) - Double(A.Y)) * (Double(C.X) - Double(A.X));
End;

Procedure SwapSV(Var A, B: TScreenVertex);

Var 
  Tmp: TScreenVertex;
Begin
  Tmp := A;
  A := B;
  B := Tmp;
End;

Procedure SortVerticesYX(Var A, B, C: TScreenVertex);
Begin
  If (A.Y > B.Y) Or ((A.Y = B.Y) And (A.X > B.X)) Then
    SwapSV(A, B);
  If (B.Y > C.Y) Or ((B.Y = C.Y) And (B.X > C.X)) Then
    SwapSV(B, C);
  If (A.Y > B.Y) Or ((A.Y = B.Y) And (A.X > B.X)) Then
    SwapSV(A, B);
End;

Procedure InterpEdge(
                     Const P0, P1: TScreenVertex;
                     SY: Double;
                     out XVal, InvZVal: Double
);

Var 
  DY, T: Double;
Begin
  DY := Double(P1.Y) - Double(P0.Y);
  If Abs(DY) < 1e-12 Then
    Begin
      XVal := Double(P0.X);
      InvZVal := Double(P0.InvZ);
      Exit;
    End;
  T := (SY - Double(P0.Y)) / DY;
  XVal := Double(P0.X) + (Double(P1.X) - Double(P0.X)) * T;
  InvZVal := Double(P0.InvZ) + (Double(P1.InvZ) - Double(P0.InvZ)) * T;
End;

Procedure FillTriangleFlatZ(
                            Var Fb: TFramebuffer;
                            Var Zb: TZBuffer;
                            Const V0, V1, V2: TScreenVertex;
                            Color: TColor32
);

Var 
  A, B, C: TScreenVertex;
  W, H, YStart, YEnd, Y, XStart, XEnd, X, RowOffset: Integer;
  SY, XL, XR, InvZL, InvZR, Tmp, SpanW, DInvZDX, CurInvZ: Double;
Begin
  If (Fb.Width <= 0) Or (Fb.Height <= 0) Or
     (Zb.Width <= 0) Or (Zb.Height <= 0) Then
    Exit;
  If Abs(EdgeArea2D(V0, V1, V2)) < 1e-6 Then
    Exit;

  A := V0;
  B := V1;
  C := V2;
  SortVerticesYX(A, B, C);

  W := Min(Fb.Width, Zb.Width);
  H := Min(Fb.Height, Zb.Height);
  YStart := Max(0, Ceil(Double(A.Y) - 0.5));
  YEnd := Min(H - 1, Ceil(Double(C.Y) - 0.5) - 1);

  For Y := YStart To YEnd Do
    Begin
      SY := Double(Y) + 0.5;
      InterpEdge(A, C, SY, XL, InvZL);
      If SY < Double(B.Y) Then
        InterpEdge(A, B, SY, XR, InvZR)
      Else
        InterpEdge(B, C, SY, XR, InvZR);

      If XL > XR Then
        Begin
          Tmp := XL;
          XL := XR;
          XR := Tmp;
          Tmp := InvZL;
          InvZL := InvZR;
          InvZR := Tmp;
        End;

      XStart := Max(0, Ceil(XL - 0.5));
      XEnd := Min(W - 1, Ceil(XR - 0.5) - 1);
      If XStart > XEnd Then
        Continue;

      SpanW := XR - XL;
      If SpanW > 1e-12 Then
        DInvZDX := (InvZR - InvZL) / SpanW
      Else
        DInvZDX := 0.0;

      CurInvZ := InvZL + DInvZDX * ((Double(XStart) + 0.5) - XL);
      RowOffset := Y * Fb.Width;
      For X := XStart To XEnd Do
        Begin
          If ZbTestAndSet(Zb, X, Y, Single(CurInvZ)) Then
            Fb.Pixels[RowOffset + X] := Color;
          CurInvZ := CurInvZ + DInvZDX;
        End;
    End;
End;

End.
