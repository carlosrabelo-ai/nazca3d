
Unit raster_gouraud;

{$MODE OBJFPC}{$H+}

Interface

Uses 
framebuffer,
raster_z,
zbuffer;

Procedure FillTriangleGouraudZ(
                               Var Fb: TFramebuffer;
                               Var Zb: TZBuffer;
                               Const V0, V1, V2: TScreenVertex
);

Implementation

Uses 
Math;

Type 
  TEdgeState = Record
    X: Double;
    InvZ: Double;
    R: Double;
    G: Double;
    B: Double;
  End;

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
                     out E: TEdgeState
);

Var 
  DY, T: Double;
Begin
  DY := Double(P1.Y) - Double(P0.Y);
  If Abs(DY) < 1e-12 Then
    Begin
      E.X := Double(P0.X);
      E.InvZ := Double(P0.InvZ);
      E.R := Double(P0.R);
      E.G := Double(P0.G);
      E.B := Double(P0.B);
      Exit;
    End;
  T := (SY - Double(P0.Y)) / DY;
  E.X := Double(P0.X) + (Double(P1.X) - Double(P0.X)) * T;
  E.InvZ := Double(P0.InvZ) + (Double(P1.InvZ) - Double(P0.InvZ)) * T;
  E.R := Double(P0.R) + (Double(P1.R) - Double(P0.R)) * T;
  E.G := Double(P0.G) + (Double(P1.G) - Double(P0.G)) * T;
  E.B := Double(P0.B) + (Double(P1.B) - Double(P0.B)) * T;
End;

Function ClampByteD(V: Double): Byte;

Var 
  I: Integer;
Begin
  I := Round(V);
  If I < 0 Then
    Result := 0
  Else If I > 255 Then
         Result := 255
  Else
    Result := Byte(I);
End;

Procedure FillTriangleGouraudZ(
                               Var Fb: TFramebuffer;
                               Var Zb: TZBuffer;
                               Const V0, V1, V2: TScreenVertex
);

Var 
  A, B, C: TScreenVertex;
  EL, ER, TmpE: TEdgeState;
  W, H, YStart, YEnd, Y, XStart, XEnd, X, RowOffset: Integer;
  SY, SpanW, InvSpan, PreX: Double;
  DInvZ, DR, DG, DB: Double;
  CurInvZ, CurR, CurG, CurB: Double;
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
      InterpEdge(A, C, SY, EL);
      If SY < Double(B.Y) Then
        InterpEdge(A, B, SY, ER)
      Else
        InterpEdge(B, C, SY, ER);

      If EL.X > ER.X Then
        Begin
          TmpE := EL;
          EL := ER;
          ER := TmpE;
        End;

      XStart := Max(0, Ceil(EL.X - 0.5));
      XEnd := Min(W - 1, Ceil(ER.X - 0.5) - 1);
      If XStart > XEnd Then
        Continue;

      SpanW := ER.X - EL.X;
      If SpanW > 1e-12 Then
        Begin
          InvSpan := 1.0 / SpanW;
          DInvZ := (ER.InvZ - EL.InvZ) * InvSpan;
          DR := (ER.R - EL.R) * InvSpan;
          DG := (ER.G - EL.G) * InvSpan;
          DB := (ER.B - EL.B) * InvSpan;
        End
      Else
        Begin
          DInvZ := 0.0;
          DR := 0.0;
          DG := 0.0;
          DB := 0.0;
        End;

      PreX := (Double(XStart) + 0.5) - EL.X;
      CurInvZ := EL.InvZ + DInvZ * PreX;
      CurR := EL.R + DR * PreX;
      CurG := EL.G + DG * PreX;
      CurB := EL.B + DB * PreX;

      RowOffset := Y * Fb.Width;
      For X := XStart To XEnd Do
        Begin
          If ZbTestAndSet(Zb, X, Y, Single(CurInvZ)) Then
            Fb.Pixels[RowOffset + X] := ColorRGB(
                                        ClampByteD(CurR),
                                        ClampByteD(CurG),
                                        ClampByteD(CurB)
                                        );
          CurInvZ := CurInvZ + DInvZ;
          CurR := CurR + DR;
          CurG := CurG + DG;
          CurB := CurB + DB;
        End;
    End;
End;

End.
