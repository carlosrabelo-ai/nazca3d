
Unit math3d;

{$MODE OBJFPC}{$H+}

Interface

Type 
  TVec2 = Record
    X: Single;
    Y: Single;
  End;

  TVec3 = Record
    X: Single;
    Y: Single;
    Z: Single;
  End;

  TVec4 = Record
    X: Single;
    Y: Single;
    Z: Single;
    W: Single;
  End;

  TMat4 = array[0..3, 0..3] Of Single;

Function Vec2(X, Y: Single): TVec2;
inline;
Function Vec3(X, Y, Z: Single): TVec3;
inline;
Function Vec4(X, Y, Z, W: Single): TVec4;
inline;
Function Vec3Add(Const A, B: TVec3): TVec3;
inline;
Function Vec3Sub(Const A, B: TVec3): TVec3;
inline;
Function Vec3Scale(Const A: TVec3; S: Single): TVec3;
inline;
Function Vec3Dot(Const A, B: TVec3): Single;
inline;
Function Vec3Cross(Const A, B: TVec3): TVec3;
inline;
Function Vec3Len(Const A: TVec3): Single;
inline;
Function Vec3Normalize(Const A: TVec3): TVec3;

Function Mat4Identity: TMat4;
Function Mat4Mul(Const A, B: TMat4): TMat4;
Function Mat4MulVec4(Const M: TMat4; Const V: TVec4): TVec4;
Function Mat4MulPoint(Const M: TMat4; Const V: TVec3): TVec3;
Function Mat4MulDir(Const M: TMat4; Const V: TVec3): TVec3;
Function Mat4Translate(TX, TY, TZ: Single): TMat4;
Function Mat4Scale(SX, SY, SZ: Single): TMat4;
Function Mat4RotX(AngleRad: Single): TMat4;
Function Mat4RotY(AngleRad: Single): TMat4;
Function Mat4RotZ(AngleRad: Single): TMat4;
Function Mat4Perspective(
                         FovYRad, Aspect, ZNear, ZFar: Single
): TMat4;
Function ProjectToScreen(
                         Const ViewPos: TVec3;
                         Const Proj: TMat4;
                         Width, Height: Integer;
                         out Screen: TVec2;
                         out InvZ: Single
): Boolean;

Implementation

Uses 
Math;

Function Vec2(X, Y: Single): TVec2;
inline;
Begin
  Result.X := X;
  Result.Y := Y;
End;

Function Vec3(X, Y, Z: Single): TVec3;
inline;
Begin
  Result.X := X;
  Result.Y := Y;
  Result.Z := Z;
End;

Function Vec4(X, Y, Z, W: Single): TVec4;
inline;
Begin
  Result.X := X;
  Result.Y := Y;
  Result.Z := Z;
  Result.W := W;
End;

Function Vec3Add(Const A, B: TVec3): TVec3;
inline;
Begin
  Result.X := A.X + B.X;
  Result.Y := A.Y + B.Y;
  Result.Z := A.Z + B.Z;
End;

Function Vec3Sub(Const A, B: TVec3): TVec3;
inline;
Begin
  Result.X := A.X - B.X;
  Result.Y := A.Y - B.Y;
  Result.Z := A.Z - B.Z;
End;

Function Vec3Scale(Const A: TVec3; S: Single): TVec3;
inline;
Begin
  Result.X := A.X * S;
  Result.Y := A.Y * S;
  Result.Z := A.Z * S;
End;

Function Vec3Dot(Const A, B: TVec3): Single;
inline;
Begin
  Result := A.X * B.X + A.Y * B.Y + A.Z * B.Z;
End;

Function Vec3Cross(Const A, B: TVec3): TVec3;
inline;
Begin
  Result.X := A.Y * B.Z - A.Z * B.Y;
  Result.Y := A.Z * B.X - A.X * B.Z;
  Result.Z := A.X * B.Y - A.Y * B.X;
End;

Function Vec3Len(Const A: TVec3): Single;
inline;
Begin
  Result := Sqrt(A.X * A.X + A.Y * A.Y + A.Z * A.Z);
End;

Function Vec3Normalize(Const A: TVec3): TVec3;

Var 
  L, InvL: Single;
Begin
  L := Vec3Len(A);
  If L <= 1e-8 Then
    Begin
      Result.X := 0.0;
      Result.Y := 0.0;
      Result.Z := 0.0;
      Exit;
    End;
  InvL := 1.0 / L;
  Result.X := A.X * InvL;
  Result.Y := A.Y * InvL;
  Result.Z := A.Z * InvL;
End;

Function Mat4Zero: TMat4;

Var 
  R, C: Integer;
Begin
  For R := 0 To 3 Do
    For C := 0 To 3 Do
      Result[R, C] := 0.0;
End;

Function Mat4Identity: TMat4;
Begin
  Result := Mat4Zero;
  Result[0, 0] := 1.0;
  Result[1, 1] := 1.0;
  Result[2, 2] := 1.0;
  Result[3, 3] := 1.0;
End;

Function Mat4Mul(Const A, B: TMat4): TMat4;

Var 
  R, C, K: Integer;
  Sum: Single;
Begin
  For R := 0 To 3 Do
    For C := 0 To 3 Do
      Begin
        Sum := 0.0;
        For K := 0 To 3 Do
          Sum := Sum + A[R, K] * B[K, C];
        Result[R, C] := Sum;
      End;
End;

Function Mat4MulVec4(Const M: TMat4; Const V: TVec4): TVec4;
Begin
  Result.X := M[0, 0] * V.X + M[0, 1] * V.Y + M[0, 2] * V.Z + M[0, 3] * V.W;
  Result.Y := M[1, 0] * V.X + M[1, 1] * V.Y + M[1, 2] * V.Z + M[1, 3] * V.W;
  Result.Z := M[2, 0] * V.X + M[2, 1] * V.Y + M[2, 2] * V.Z + M[2, 3] * V.W;
  Result.W := M[3, 0] * V.X + M[3, 1] * V.Y + M[3, 2] * V.Z + M[3, 3] * V.W;
End;

Function Mat4MulPoint(Const M: TMat4; Const V: TVec3): TVec3;
Begin
  Result.X := M[0, 0] * V.X + M[0, 1] * V.Y + M[0, 2] * V.Z + M[0, 3];
  Result.Y := M[1, 0] * V.X + M[1, 1] * V.Y + M[1, 2] * V.Z + M[1, 3];
  Result.Z := M[2, 0] * V.X + M[2, 1] * V.Y + M[2, 2] * V.Z + M[2, 3];
End;

Function Mat4MulDir(Const M: TMat4; Const V: TVec3): TVec3;
Begin
  Result.X := M[0, 0] * V.X + M[0, 1] * V.Y + M[0, 2] * V.Z;
  Result.Y := M[1, 0] * V.X + M[1, 1] * V.Y + M[1, 2] * V.Z;
  Result.Z := M[2, 0] * V.X + M[2, 1] * V.Y + M[2, 2] * V.Z;
End;

Function Mat4Translate(TX, TY, TZ: Single): TMat4;
Begin
  Result := Mat4Identity;
  Result[0, 3] := TX;
  Result[1, 3] := TY;
  Result[2, 3] := TZ;
End;

Function Mat4Scale(SX, SY, SZ: Single): TMat4;
Begin
  Result := Mat4Identity;
  Result[0, 0] := SX;
  Result[1, 1] := SY;
  Result[2, 2] := SZ;
End;

Function Mat4RotX(AngleRad: Single): TMat4;

Var 
  C, S: Single;
Begin
  C := Cos(AngleRad);
  S := Sin(AngleRad);
  Result := Mat4Identity;
  Result[1, 1] := C;
  Result[1, 2] := -S;
  Result[2, 1] := S;
  Result[2, 2] := C;
End;

Function Mat4RotY(AngleRad: Single): TMat4;

Var 
  C, S: Single;
Begin
  C := Cos(AngleRad);
  S := Sin(AngleRad);
  Result := Mat4Identity;
  Result[0, 0] := C;
  Result[0, 2] := S;
  Result[2, 0] := -S;
  Result[2, 2] := C;
End;

Function Mat4RotZ(AngleRad: Single): TMat4;

Var 
  C, S: Single;
Begin
  C := Cos(AngleRad);
  S := Sin(AngleRad);
  Result := Mat4Identity;
  Result[0, 0] := C;
  Result[0, 1] := -S;
  Result[1, 0] := S;
  Result[1, 1] := C;
End;

Function Mat4Perspective(
                         FovYRad, Aspect, ZNear, ZFar: Single
): TMat4;

Var 
  F: Single;
Begin
  F := 1.0 / Tan(FovYRad * 0.5);
  Result := Mat4Zero;
  Result[0, 0] := F / Aspect;
  Result[1, 1] := F;
  Result[2, 2] := ZFar / (ZFar - ZNear);
  Result[2, 3] := -(ZNear * ZFar) / (ZFar - ZNear);
  Result[3, 2] := 1.0;
End;

Function ProjectToScreen(
                         Const ViewPos: TVec3;
                         Const Proj: TMat4;
                         Width, Height: Integer;
                         out Screen: TVec2;
                         out InvZ: Single
): Boolean;

Var 
  Clip: TVec4;
  NdcX, NdcY: Single;
Begin
  Screen.X := 0.0;
  Screen.Y := 0.0;
  InvZ := 0.0;
  Result := False;

  Clip := Mat4MulVec4(Proj, Vec4(ViewPos.X, ViewPos.Y, ViewPos.Z, 1.0));
  If Clip.W <= 1e-6 Then
    Exit;

  InvZ := 1.0 / Clip.W;
  NdcX := Clip.X * InvZ;
  NdcY := Clip.Y * InvZ;
  Screen.X := (NdcX + 1.0) * 0.5 * Width;
  Screen.Y := (1.0 - NdcY) * 0.5 * Height;
  Result := True;
End;

End.
