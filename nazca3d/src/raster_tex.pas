
Unit raster_tex;

{$MODE OBJFPC}{$H+}

Interface

Uses 
framebuffer,
raster_z,
texture,
zbuffer;

Procedure FillTriangleTexAffineZ(
                                 Var Fb: TFramebuffer;
                                 Var Zb: TZBuffer;
                                 Const V0, V1, V2: TScreenVertex;
                                 Const Tex: TTexture
);

Procedure FillTriangleTexPerspZ(
                                Var Fb: TFramebuffer;
                                Var Zb: TZBuffer;
                                Const V0, V1, V2: TScreenVertex;
                                Const Tex: TTexture
);

Implementation

Uses 
Math;

Type 
  TTexEdge = Record
    X: Double;
    InvZ: Double;
    U: Double;
    V: Double;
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

Procedure InterpEdgeAffine(
                           Const P0, P1: TScreenVertex;
                           SY: Double;
                           out E: TTexEdge
);

Var 
  DY, T: Double;
Begin
  DY := Double(P1.Y) - Double(P0.Y);
  If Abs(DY) < 1e-12 Then
    Begin
      E.X := Double(P0.X);
      E.InvZ := Double(P0.InvZ);
      E.U := Double(P0.U);
      E.V := Double(P0.V);
      Exit;
    End;
  T := (SY - Double(P0.Y)) / DY;
  E.X := Double(P0.X) + (Double(P1.X) - Double(P0.X)) * T;
  E.InvZ := Double(P0.InvZ) + (Double(P1.InvZ) - Double(P0.InvZ)) * T;
  E.U := Double(P0.U) + (Double(P1.U) - Double(P0.U)) * T;
  E.V := Double(P0.V) + (Double(P1.V) - Double(P0.V)) * T;
End;

Procedure InterpEdgePersp(
                          Const P0, P1: TScreenVertex;
                          SY: Double;
                          out E: TTexEdge
);

Var 
  DY, T, IZ0, IZ1, UZ0, UZ1, VZ0, VZ1: Double;
Begin
  IZ0 := Double(P0.InvZ);
  IZ1 := Double(P1.InvZ);
  UZ0 := Double(P0.U) * IZ0;
  UZ1 := Double(P1.U) * IZ1;
  VZ0 := Double(P0.V) * IZ0;
  VZ1 := Double(P1.V) * IZ1;
  DY := Double(P1.Y) - Double(P0.Y);
  If Abs(DY) < 1e-12 Then
    Begin
      E.X := Double(P0.X);
      E.InvZ := IZ0;
      E.U := UZ0;
      E.V := VZ0;
      Exit;
    End;
  T := (SY - Double(P0.Y)) / DY;
  E.X := Double(P0.X) + (Double(P1.X) - Double(P0.X)) * T;
  E.InvZ := IZ0 + (IZ1 - IZ0) * T;
  E.U := UZ0 + (UZ1 - UZ0) * T;
  E.V := VZ0 + (VZ1 - VZ0) * T;
End;

Procedure FillTriangleTexAffineZ(
                                 Var Fb: TFramebuffer;
                                 Var Zb: TZBuffer;
                                 Const V0, V1, V2: TScreenVertex;
                                 Const Tex: TTexture
);

Var 
  A, B, C: TScreenVertex;
  EL, ER, TmpE: TTexEdge;
  W, H, YStart, YEnd, Y, XStart, XEnd, X, RowOffset: Integer;
  SY, SpanW, InvSpan, PreX: Double;
  DInvZ, DU, DV, CurInvZ, CurU, CurV: Double;
Begin
  If (Fb.Width <= 0) Or (Fb.Height <= 0) Or
     (Zb.Width <= 0) Or (Zb.Height <= 0) Or
     (Tex.Width <= 0) Or (Tex.Height <= 0) Then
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
      InterpEdgeAffine(A, C, SY, EL);
      If SY < Double(B.Y) Then
        InterpEdgeAffine(A, B, SY, ER)
      Else
        InterpEdgeAffine(B, C, SY, ER);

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
          DU := (ER.U - EL.U) * InvSpan;
          DV := (ER.V - EL.V) * InvSpan;
        End
      Else
        Begin
          DInvZ := 0.0;
          DU := 0.0;
          DV := 0.0;
        End;

      PreX := (Double(XStart) + 0.5) - EL.X;
      CurInvZ := EL.InvZ + DInvZ * PreX;
      CurU := EL.U + DU * PreX;
      CurV := EL.V + DV * PreX;

      RowOffset := Y * Fb.Width;
      For X := XStart To XEnd Do
        Begin
          If ZbTestAndSet(Zb, X, Y, Single(CurInvZ)) Then
            Fb.Pixels[RowOffset + X] := TexSampleNearest(
                                        Tex, Single(CurU), Single(CurV)
                                        );
          CurInvZ := CurInvZ + DInvZ;
          CurU := CurU + DU;
          CurV := CurV + DV;
        End;
    End;
End;

Procedure FillTriangleTexPerspZ(
                                Var Fb: TFramebuffer;
                                Var Zb: TZBuffer;
                                Const V0, V1, V2: TScreenVertex;
                                Const Tex: TTexture
);

Var 
  A, B, C: TScreenVertex;
  EL, ER, TmpE: TTexEdge;
  W, H, YStart, YEnd, Y, XStart, XEnd, X, RowOffset: Integer;
  SY, SpanW, InvSpan, PreX: Double;
  DInvZ, DUZ, DVZ, CurInvZ, CurUZ, CurVZ, U, V: Double;
Begin
  If (Fb.Width <= 0) Or (Fb.Height <= 0) Or
     (Zb.Width <= 0) Or (Zb.Height <= 0) Or
     (Tex.Width <= 0) Or (Tex.Height <= 0) Then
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
      InterpEdgePersp(A, C, SY, EL);
      If SY < Double(B.Y) Then
        InterpEdgePersp(A, B, SY, ER)
      Else
        InterpEdgePersp(B, C, SY, ER);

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
          DUZ := (ER.U - EL.U) * InvSpan;
          DVZ := (ER.V - EL.V) * InvSpan;
        End
      Else
        Begin
          DInvZ := 0.0;
          DUZ := 0.0;
          DVZ := 0.0;
        End;

      PreX := (Double(XStart) + 0.5) - EL.X;
      CurInvZ := EL.InvZ + DInvZ * PreX;
      CurUZ := EL.U + DUZ * PreX;
      CurVZ := EL.V + DVZ * PreX;

      RowOffset := Y * Fb.Width;
      For X := XStart To XEnd Do
        Begin
          If (CurInvZ > 1e-8) And ZbTestAndSet(Zb, X, Y, Single(CurInvZ)) Then
            Begin
              U := CurUZ / CurInvZ;
              V := CurVZ / CurInvZ;
              Fb.Pixels[RowOffset + X] := TexSampleNearest(
                                          Tex, Single(U), Single(V)
                                          );
            End;
          CurInvZ := CurInvZ + DInvZ;
          CurUZ := CurUZ + DUZ;
          CurVZ := CurVZ + DVZ;
        End;
    End;
End;

End.
