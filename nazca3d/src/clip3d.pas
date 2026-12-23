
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

End.
