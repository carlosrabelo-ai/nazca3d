
Unit clip3d;

{$MODE OBJFPC}{$H+}

Interface

Uses 
framebuffer,
math3d;

Type 
  TClipVertex = Record
    Pos: TVec3;
    WorldPos: TVec3;
    Normal: TVec3;
    U: Single;
    V: Single;
    Color: TColor32;
    InvZ: Single;
  End;

  TClipTri = array[0..2] Of TClipVertex;

Function FaceNormal(Const V0, V1, V2: TVec3): TVec3;
Function IsBackface(Const V0, V1, V2: TVec3): Boolean;
Function LerpClipVertex(
                        Const A, B: TClipVertex;
                        T: Single
): TClipVertex;
Procedure ClipTriangleNearPlane(
                                Const Tri: TClipTri;
                                ZNear: Single;
                                out OutTris: Array Of TClipTri;
                                out OutCount: Integer
);

Implementation

Function FaceNormal(Const V0, V1, V2: TVec3): TVec3;
Begin
  Result := Vec3Normalize(Vec3Cross(Vec3Sub(V1, V0), Vec3Sub(V2, V0)));
End;

Function IsBackface(Const V0, V1, V2: TVec3): Boolean;

Var 
  N: TVec3;
Begin
  N := Vec3Cross(Vec3Sub(V1, V0), Vec3Sub(V2, V0));
  Result := Vec3Dot(N, V0) >= 0.0;
End;

Function ClampByte(V: Single): Byte;

Var 
  R: Integer;
Begin
  R := Round(V);
  If R < 0 Then
    Result := 0
  Else If R > 255 Then
         Result := 255
  Else
    Result := Byte(R);
End;

Function LerpVec3(Const A, B: TVec3; T: Single): TVec3;
Begin
  Result.X := A.X + (B.X - A.X) * T;
  Result.Y := A.Y + (B.Y - A.Y) * T;
  Result.Z := A.Z + (B.Z - A.Z) * T;
End;

Function LerpClipVertex(
                        Const A, B: TClipVertex;
                        T: Single
): TClipVertex;

Var 
  R, G, Bl: Byte;
Begin
  Result.Pos := LerpVec3(A.Pos, B.Pos, T);
  Result.WorldPos := LerpVec3(A.WorldPos, B.WorldPos, T);
  Result.Normal := LerpVec3(A.Normal, B.Normal, T);
  Result.U := A.U + (B.U - A.U) * T;
  Result.V := A.V + (B.V - A.V) * T;
  Result.InvZ := A.InvZ + (B.InvZ - A.InvZ) * T;
  R := ClampByte(ColorR(A.Color) + (ColorR(B.Color) - ColorR(A.Color)) * T);
  G := ClampByte(ColorG(A.Color) + (ColorG(B.Color) - ColorG(A.Color)) * T);
  Bl := ClampByte(ColorB(A.Color) + (ColorB(B.Color) - ColorB(A.Color)) * T);
  Result.Color := ColorRGB(R, G, Bl);
End;

Procedure ClipTriangleNearPlane(
                                Const Tri: TClipTri;
                                ZNear: Single;
                                out OutTris: Array Of TClipTri;
                                out OutCount: Integer
);

Var 
  Poly: array[0..5] Of TClipVertex;
  PolyCount, I, MaxOut: Integer;
  Prev, Curr: TClipVertex;
  PrevIn, CurrIn: Boolean;
  Denom, T: Single;
Begin
  OutCount := 0;
  MaxOut := Length(OutTris);
  If MaxOut <= 0 Then
    Exit;

  PolyCount := 0;
  Prev := Tri[2];
  PrevIn := Prev.Pos.Z >= ZNear;
  For I := 0 To 2 Do
    Begin
      Curr := Tri[I];
      CurrIn := Curr.Pos.Z >= ZNear;
      If PrevIn And CurrIn Then
        Begin
          Poly[PolyCount] := Curr;
          Inc(PolyCount);
        End
      Else If PrevIn And (Not CurrIn) Then
             Begin
               Denom := Curr.Pos.Z - Prev.Pos.Z;
               If Abs(Denom) > 1e-8 Then
                 T := (ZNear - Prev.Pos.Z) / Denom
               Else
                 T := 0.0;
               Poly[PolyCount] := LerpClipVertex(Prev, Curr, T);
               Inc(PolyCount);
             End
      Else If (Not PrevIn) And CurrIn Then
             Begin
               Denom := Curr.Pos.Z - Prev.Pos.Z;
               If Abs(Denom) > 1e-8 Then
                 T := (ZNear - Prev.Pos.Z) / Denom
               Else
                 T := 0.0;
               Poly[PolyCount] := LerpClipVertex(Prev, Curr, T);
               Inc(PolyCount);
               Poly[PolyCount] := Curr;
               Inc(PolyCount);
             End;
      Prev := Curr;
      PrevIn := CurrIn;
    End;

  If PolyCount < 3 Then
    Exit;

  For I := 1 To PolyCount - 2 Do
    Begin
      If OutCount >= MaxOut Then
        Break;
      OutTris[OutCount][0] := Poly[0];
      OutTris[OutCount][1] := Poly[I];
      OutTris[OutCount][2] := Poly[I + 1];
      Inc(OutCount);
    End;
End;

End.
