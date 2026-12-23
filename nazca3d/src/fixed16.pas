
Unit fixed16;

{$MODE OBJFPC}{$H+}

Interface

Const 
  FIXED_SHIFT = 16;
  FIXED_ONE = 1 shl FIXED_SHIFT;
  FIXED_HALF = 1 shl (FIXED_SHIFT - 1);
  TRIG_TABLE_SIZE = 1024;

Type 
  TFixed16 = LongInt;

  TVec3Fix = Record
    X, Y, Z: TFixed16;
  End;

  TMat4Fix = array[0..3, 0..3] Of TFixed16;

Function IntToFix(V: LongInt): TFixed16;
inline;
Function FixToInt(V: TFixed16): LongInt;
inline;
Function FloatToFix(V: Double): TFixed16;
inline;
Function FixToFloat(V: TFixed16): Double;
inline;
Function FixAdd(A, B: TFixed16): TFixed16;
inline;
Function FixSub(A, B: TFixed16): TFixed16;
inline;
Function FixMul(A, B: TFixed16): TFixed16;
inline;
Function FixDiv(A, B: TFixed16): TFixed16;
inline;
Function FixSqrt(V: TFixed16): TFixed16;

Function FixSin(AngleIdx: Integer): TFixed16;
inline;
Function FixCos(AngleIdx: Integer): TFixed16;
inline;

Function Vec3Fix(X, Y, Z: TFixed16): TVec3Fix;
inline;
Function Vec3FixAdd(Const A, B: TVec3Fix): TVec3Fix;
inline;
Function Vec3FixSub(Const A, B: TVec3Fix): TVec3Fix;
inline;
Function Vec3FixDot(Const A, B: TVec3Fix): TFixed16;
inline;
Function Vec3FixCross(Const A, B: TVec3Fix): TVec3Fix;
inline;

Function Mat4FixIdentity: TMat4Fix;
Function Mat4FixMul(Const A, B: TMat4Fix): TMat4Fix;
Function Mat4FixMulPoint(Const M: TMat4Fix; Const V: TVec3Fix): TVec3Fix;
Function Mat4FixTranslate(TX, TY, TZ: TFixed16): TMat4Fix;
Function Mat4FixRotX(AngleIdx: Integer): TMat4Fix;
Function Mat4FixRotY(AngleIdx: Integer): TMat4Fix;
Function Mat4FixRotZ(AngleIdx: Integer): TMat4Fix;

Implementation

Var 
  TrigSinLUT: array[0..TRIG_TABLE_SIZE - 1] Of TFixed16;

Function IntToFix(V: LongInt): TFixed16;
inline;
Begin
  Result := TFixed16(V shl FIXED_SHIFT);
End;

Function FixToInt(V: TFixed16): LongInt;
inline;
Begin
  Result := SarLongint(V, FIXED_SHIFT);
End;

Function FloatToFix(V: Double): TFixed16;
inline;
Begin
  Result := TFixed16(Round(V * FIXED_ONE));
End;

Function FixToFloat(V: TFixed16): Double;
inline;
Begin
  Result := V / Double(FIXED_ONE);
End;

Function FixAdd(A, B: TFixed16): TFixed16;
inline;
Begin
  Result := A + B;
End;

Function FixSub(A, B: TFixed16): TFixed16;
inline;
Begin
  Result := A - B;
End;

Function FixMul(A, B: TFixed16): TFixed16;
inline;
Begin
  Result := TFixed16(SarInt64(Int64(A) * Int64(B), FIXED_SHIFT));
End;

Function FixDiv(A, B: TFixed16): TFixed16;
inline;
Begin
  If B = 0 Then
    Begin
      If A >= 0 Then
        Exit(High(LongInt))
      Else
        Exit(Low(LongInt));
    End;
  Result := TFixed16((Int64(A) shl FIXED_SHIFT) Div Int64(B));
End;

Function FixSqrt(V: TFixed16): TFixed16;

Var 
  N, Res, Bit: QWord;
Begin
  If V <= 0 Then
    Exit(0);
  N := QWord(LongWord(V)) shl FIXED_SHIFT;
  Res := 0;
  Bit := QWord(1) shl 46;
  While Bit > N Do
    Bit := Bit shr 2;
  While Bit <> 0 Do
    Begin
      If N >= Res + Bit Then
        Begin
          N := N - (Res + Bit);
          Res := (Res shr 1) + Bit;
        End
      Else
        Res := Res shr 1;
      Bit := Bit shr 2;
    End;
  Result := TFixed16(Res);
End;

Function FixSin(AngleIdx: Integer): TFixed16;
inline;
Begin
  Result := TrigSinLUT[AngleIdx And (TRIG_TABLE_SIZE - 1)];
End;

Function FixCos(AngleIdx: Integer): TFixed16;
inline;
Begin
  Result := TrigSinLUT[
            (AngleIdx + (TRIG_TABLE_SIZE Div 4)) And (TRIG_TABLE_SIZE - 1)
            ];
End;

Function Vec3Fix(X, Y, Z: TFixed16): TVec3Fix;
inline;
Begin
  Result.X := X;
  Result.Y := Y;
  Result.Z := Z;
End;

Function Vec3FixAdd(Const A, B: TVec3Fix): TVec3Fix;
inline;
Begin
  Result.X := A.X + B.X;
  Result.Y := A.Y + B.Y;
  Result.Z := A.Z + B.Z;
End;

Function Vec3FixSub(Const A, B: TVec3Fix): TVec3Fix;
inline;
Begin
  Result.X := A.X - B.X;
  Result.Y := A.Y - B.Y;
  Result.Z := A.Z - B.Z;
End;

Function Vec3FixDot(Const A, B: TVec3Fix): TFixed16;
inline;
Begin
  Result := FixAdd(FixAdd(FixMul(A.X, B.X), FixMul(A.Y, B.Y)),
            FixMul(A.Z, B.Z));
End;

Function Vec3FixCross(Const A, B: TVec3Fix): TVec3Fix;
inline;
Begin
  Result.X := FixSub(FixMul(A.Y, B.Z), FixMul(A.Z, B.Y));
  Result.Y := FixSub(FixMul(A.Z, B.X), FixMul(A.X, B.Z));
  Result.Z := FixSub(FixMul(A.X, B.Y), FixMul(A.Y, B.X));
End;

Function Mat4FixZero: TMat4Fix;

Var 
  R, C: Integer;
Begin
  For R := 0 To 3 Do
    For C := 0 To 3 Do
      Result[R, C] := 0;
End;

Function Mat4FixIdentity: TMat4Fix;
Begin
  Result := Mat4FixZero;
  Result[0, 0] := FIXED_ONE;
  Result[1, 1] := FIXED_ONE;
  Result[2, 2] := FIXED_ONE;
  Result[3, 3] := FIXED_ONE;
End;

Function Mat4FixMul(Const A, B: TMat4Fix): TMat4Fix;

Var 
  R, C, K: Integer;
  Sum: TFixed16;
Begin
  For R := 0 To 3 Do
    For C := 0 To 3 Do
      Begin
        Sum := 0;
        For K := 0 To 3 Do
          Sum := FixAdd(Sum, FixMul(A[R, K], B[K, C]));
        Result[R, C] := Sum;
      End;
End;

Function Mat4FixMulPoint(Const M: TMat4Fix; Const V: TVec3Fix): TVec3Fix;
Begin
  Result.X := 
              FixAdd(
              FixAdd(FixMul(M[0, 0], V.X), FixMul(M[0, 1], V.Y)),
              FixAdd(FixMul(M[0, 2], V.Z), M[0, 3])
              );
  Result.Y := 
              FixAdd(
              FixAdd(FixMul(M[1, 0], V.X), FixMul(M[1, 1], V.Y)),
              FixAdd(FixMul(M[1, 2], V.Z), M[1, 3])
              );
  Result.Z := 
              FixAdd(
              FixAdd(FixMul(M[2, 0], V.X), FixMul(M[2, 1], V.Y)),
              FixAdd(FixMul(M[2, 2], V.Z), M[2, 3])
              );
End;

Function Mat4FixTranslate(TX, TY, TZ: TFixed16): TMat4Fix;
Begin
  Result := Mat4FixIdentity;
  Result[0, 3] := TX;
  Result[1, 3] := TY;
  Result[2, 3] := TZ;
End;

Function Mat4FixRotX(AngleIdx: Integer): TMat4Fix;

Var 
  C, S: TFixed16;
Begin
  C := FixCos(AngleIdx);
  S := FixSin(AngleIdx);
  Result := Mat4FixIdentity;
  Result[1, 1] := C;
  Result[1, 2] := -S;
  Result[2, 1] := S;
  Result[2, 2] := C;
End;

Function Mat4FixRotY(AngleIdx: Integer): TMat4Fix;

Var 
  C, S: TFixed16;
Begin
  C := FixCos(AngleIdx);
  S := FixSin(AngleIdx);
  Result := Mat4FixIdentity;
  Result[0, 0] := C;
  Result[0, 2] := S;
  Result[2, 0] := -S;
  Result[2, 2] := C;
End;

Function Mat4FixRotZ(AngleIdx: Integer): TMat4Fix;

Var 
  C, S: TFixed16;
Begin
  C := FixCos(AngleIdx);
  S := FixSin(AngleIdx);
  Result := Mat4FixIdentity;
  Result[0, 0] := C;
  Result[0, 1] := -S;
  Result[1, 0] := S;
  Result[1, 1] := C;
End;

Procedure InitTrigLUT;

Var 
  I: Integer;
Begin
  For I := 0 To TRIG_TABLE_SIZE - 1 Do
    TrigSinLUT[I] := TFixed16(
                     Round(Sin(I * 2.0 * Pi / TRIG_TABLE_SIZE) * FIXED_ONE)
                     );
End;

initialization
InitTrigLUT;

End.
