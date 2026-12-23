
Unit raster_phong;

{$MODE OBJFPC}{$H+}

Interface

Uses 
framebuffer,
lighting,
math3d,
raster_z,
zbuffer;

Procedure FillTrianglePhongZ(
                             Var Fb: TFramebuffer;
                             Var Zb: TZBuffer;
                             Const V0, V1, V2: TScreenVertex;
                             Const CamPos: TVec3;
                             Const Light: TDirectionalLight;
                             Const Mat: TPhongMaterial
);

Implementation

Uses 
Math;

Type 
  TPhongEdge = Record
    X: Double;
    InvZ: Double;
    NXZ, NYZ, NZZ: Double;
    WXZ, WYZ, WZZ: Double;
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

Procedure InterpEdgePhong(
                          Const P0, P1: TScreenVertex;
                          SY: Double;
                          out E: TPhongEdge
);

Var 
  DY, T, IZ0, IZ1: Double;
  NX0, NY0, NZ0, NX1, NY1, NZ1: Double;
  WX0, WY0, WZ0, WX1, WY1, WZ1: Double;
Begin
  IZ0 := Double(P0.InvZ);
  IZ1 := Double(P1.InvZ);
  NX0 := Double(P0.NX) * IZ0;
  NY0 := Double(P0.NY) * IZ0;
  NZ0 := Double(P0.NZ) * IZ0;
  NX1 := Double(P1.NX) * IZ1;
  NY1 := Double(P1.NY) * IZ1;
  NZ1 := Double(P1.NZ) * IZ1;
  WX0 := Double(P0.WX) * IZ0;
  WY0 := Double(P0.WY) * IZ0;
  WZ0 := Double(P0.WZ) * IZ0;
  WX1 := Double(P1.WX) * IZ1;
  WY1 := Double(P1.WY) * IZ1;
  WZ1 := Double(P1.WZ) * IZ1;

  DY := Double(P1.Y) - Double(P0.Y);
  If Abs(DY) < 1e-12 Then
    Begin
      E.X := Double(P0.X);
      E.InvZ := IZ0;
      E.NXZ := NX0;
      E.NYZ := NY0;
      E.NZZ := NZ0;
      E.WXZ := WX0;
      E.WYZ := WY0;
      E.WZZ := WZ0;
      Exit;
    End;

  T := (SY - Double(P0.Y)) / DY;
  E.X := Double(P0.X) + (Double(P1.X) - Double(P0.X)) * T;
  E.InvZ := IZ0 + (IZ1 - IZ0) * T;
  E.NXZ := NX0 + (NX1 - NX0) * T;
  E.NYZ := NY0 + (NY1 - NY0) * T;
  E.NZZ := NZ0 + (NZ1 - NZ0) * T;
  E.WXZ := WX0 + (WX1 - WX0) * T;
  E.WYZ := WY0 + (WY1 - WY0) * T;
  E.WZZ := WZ0 + (WZ1 - WZ0) * T;
End;

Procedure FillTrianglePhongZ(
                             Var Fb: TFramebuffer;
                             Var Zb: TZBuffer;
                             Const V0, V1, V2: TScreenVertex;
                             Const CamPos: TVec3;
                             Const Light: TDirectionalLight;
                             Const Mat: TPhongMaterial
);

Var 
  A, B, C: TScreenVertex;
  EL, ER, TmpE: TPhongEdge;
  W, H, YStart, YEnd, Y, XStart, XEnd, X, RowOffset: Integer;
  SY, SpanW, InvSpan, PreX, RecipZ: Double;
  DIZ, DNX, DNY, DNZ, DWX, DWY, DWZ: Double;
  CIZ, CNX, CNY, CNZ, CWX, CWY, CWZ: Double;
  Pos, Nrm: TVec3;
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
      InterpEdgePhong(A, C, SY, EL);
      If SY < Double(B.Y) Then
        InterpEdgePhong(A, B, SY, ER)
      Else
        InterpEdgePhong(B, C, SY, ER);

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
          DIZ := (ER.InvZ - EL.InvZ) * InvSpan;
          DNX := (ER.NXZ - EL.NXZ) * InvSpan;
          DNY := (ER.NYZ - EL.NYZ) * InvSpan;
          DNZ := (ER.NZZ - EL.NZZ) * InvSpan;
          DWX := (ER.WXZ - EL.WXZ) * InvSpan;
          DWY := (ER.WYZ - EL.WYZ) * InvSpan;
          DWZ := (ER.WZZ - EL.WZZ) * InvSpan;
        End
      Else
        Begin
          DIZ := 0.0;
          DNX := 0.0;
          DNY := 0.0;
          DNZ := 0.0;
          DWX := 0.0;
          DWY := 0.0;
          DWZ := 0.0;
        End;

      PreX := (Double(XStart) + 0.5) - EL.X;
      CIZ := EL.InvZ + DIZ * PreX;
      CNX := EL.NXZ + DNX * PreX;
      CNY := EL.NYZ + DNY * PreX;
      CNZ := EL.NZZ + DNZ * PreX;
      CWX := EL.WXZ + DWX * PreX;
      CWY := EL.WYZ + DWY * PreX;
      CWZ := EL.WZZ + DWZ * PreX;

      RowOffset := Y * Fb.Width;
      For X := XStart To XEnd Do
        Begin
          If (CIZ > 1e-8) And ZbTestAndSet(Zb, X, Y, Single(CIZ)) Then
            Begin
              RecipZ := 1.0 / CIZ;
              Pos := Vec3(
                     Single(CWX * RecipZ),
                     Single(CWY * RecipZ),
                     Single(CWZ * RecipZ)
                     );
              Nrm := Vec3(
                     Single(CNX * RecipZ),
                     Single(CNY * RecipZ),
                     Single(CNZ * RecipZ)
                     );
              Fb.Pixels[RowOffset + X] := ShadePhong(Pos, Nrm, CamPos, Light, Mat);
            End;
          CIZ := CIZ + DIZ;
          CNX := CNX + DNX;
          CNY := CNY + DNY;
          CNZ := CNZ + DNZ;
          CWX := CWX + DWX;
          CWY := CWY + DWY;
          CWZ := CWZ + DWZ;
        End;
    End;
End;

End.
