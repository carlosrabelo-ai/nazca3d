
Unit test_fixed16;

{$MODE OBJFPC}{$H+}

Interface

Procedure TestFixed16Suite;

Implementation

Uses 
fixed16,
math3d,
test_harness;

Procedure TestScalarOps;

Var 
  A, B, R, Zero: TFixed16;
  Tol: Double;
Begin
  Tol := 2.0 / FIXED_ONE;
  Zero := 0;
  CheckIntEq(IntToFix(3), 3 * FIXED_ONE, 'IntToFix(3)');
  CheckIntEq(FixToInt(IntToFix(-4)), -4, 'FixToInt(-4)');
  CheckIntEq(FixAdd(IntToFix(2), IntToFix(5)), IntToFix(7), 'FixAdd');
  CheckIntEq(FixSub(IntToFix(5), IntToFix(8)), IntToFix(-3), 'FixSub');

  A := FloatToFix(3.25);
  B := FloatToFix(-1.5);
  R := FixMul(A, B);
  CheckFloatNear(FixToFloat(R), -4.875, Tol, 'FixMul 3.25 * -1.5');

  A := FloatToFix(1.75);
  B := FloatToFix(0.6);
  R := FixMul(A, B);
  CheckFloatNear(FixToFloat(R), 1.05, Tol, 'FixMul 1.75 * 0.6');

  R := FixDiv(FloatToFix(7.0), FloatToFix(2.0));
  CheckFloatNear(FixToFloat(R), 3.5, Tol, 'FixDiv 7 / 2');

  R := FixDiv(FloatToFix(-5.5), FloatToFix(2.5));
  CheckFloatNear(FixToFloat(R), -2.2, Tol, 'FixDiv -5.5 / 2.5');

  CheckIntEq(FixDiv(FIXED_ONE, Zero), High(LongInt), 'FixDiv + / 0');
  CheckIntEq(FixDiv(-FIXED_ONE, Zero), Low(LongInt), 'FixDiv - / 0');

  CheckIntEq(FixSqrt(0), 0, 'FixSqrt(0) = 0');
  CheckIntEq(FixSqrt(-100), 0, 'FixSqrt(neg) = 0');
  CheckFloatNear(
                 FixToFloat(FixSqrt(IntToFix(4))), 2.0, 4.0 / FIXED_ONE, 'FixSqrt(4)'
  );
  CheckFloatNear(
                 FixToFloat(FixSqrt(IntToFix(9))), 3.0, 4.0 / FIXED_ONE, 'FixSqrt(9)'
  );
  CheckFloatNear(
                 FixToFloat(FixSqrt(IntToFix(2))),
  1.41421356,
  4.0 / FIXED_ONE,
  'FixSqrt(2)'
  );
End;

Procedure TestTrigLUT;

Var 
  I, BadPyth: Integer;
  S, C, SumSq: TFixed16;
Begin
  CheckIntEq(FixSin(0), 0, 'FixSin(0) = 0');
  CheckIntEq(FixCos(0), FIXED_ONE, 'FixCos(0) = 1');
  CheckIntEq(FixSin(256), FIXED_ONE, 'FixSin(90 deg) = 1');
  CheckIntEq(FixCos(256), 0, 'FixCos(90 deg) = 0');
  CheckIntEq(FixSin(512), 0, 'FixSin(180 deg) = 0');
  CheckIntEq(FixCos(512), -FIXED_ONE, 'FixCos(180 deg) = -1');
  CheckIntEq(FixSin(768), -FIXED_ONE, 'FixSin(270 deg) = -1');
  CheckIntEq(FixCos(768), 0, 'FixCos(270 deg) = 0');

  BadPyth := 0;
  For I := 0 To TRIG_TABLE_SIZE - 1 Do
    Begin
      S := FixSin(I);
      C := FixCos(I);
      SumSq := FixAdd(FixMul(S, S), FixMul(C, C));
      If Abs(SumSq - FIXED_ONE) > 16 Then
        Inc(BadPyth);
    End;
  CheckIntEq(BadPyth, 0, 'sin^2 + cos^2 = 1 +- 16 across LUT');
End;

Procedure TestVecAndMatOps;

Var 
  A, B, C, PFix: TVec3Fix;
  PFlt: TVec3;
  MFix: TMat4Fix;
  MFlt: TMat4;
Begin
  A := Vec3Fix(IntToFix(1), IntToFix(2), IntToFix(3));
  B := Vec3Fix(IntToFix(4), IntToFix(5), IntToFix(6));
  C := Vec3FixAdd(A, B);
  CheckIntEq(C.X, IntToFix(5), 'Vec3FixAdd X');
  CheckIntEq(C.Z, IntToFix(9), 'Vec3FixAdd Z');
  CheckIntEq(Vec3FixDot(A, B), IntToFix(32), 'Vec3FixDot = 32');

  C := Vec3FixCross(
       Vec3Fix(FIXED_ONE, 0, 0), Vec3Fix(0, FIXED_ONE, 0)
       );
  CheckIntEq(C.Z, FIXED_ONE, 'Vec3FixCross X x Y = Z');

  MFix := Mat4FixRotY(256);
  PFix := Mat4FixMulPoint(MFix, Vec3Fix(0, 0, FIXED_ONE));
  MFlt := Mat4RotY(Pi / 2.0);
  PFlt := Mat4MulPoint(MFlt, Vec3(0.0, 0.0, 1.0));
  CheckFloatNear(FixToFloat(PFix.X), PFlt.X, 1e-3, 'RotY(256) X matches');
  CheckFloatNear(FixToFloat(PFix.Y), PFlt.Y, 1e-3, 'RotY(256) Y matches');
  CheckFloatNear(FixToFloat(PFix.Z), PFlt.Z, 1e-3, 'RotY(256) Z matches');

  MFix := Mat4FixMul(
          Mat4FixTranslate(IntToFix(2), IntToFix(-1), IntToFix(5)),
          Mat4FixRotX(128)
          );
  MFlt := Mat4Mul(
          Mat4Translate(2.0, -1.0, 5.0),
          Mat4RotX(Pi / 4.0)
          );
  PFix := Mat4FixMulPoint(MFix, Vec3Fix(0, FIXED_ONE, FIXED_ONE));
  PFlt := Mat4MulPoint(MFlt, Vec3(0.0, 1.0, 1.0));
  CheckFloatNear(FixToFloat(PFix.X), PFlt.X, 1e-3, 'T*RotX X matches');
  CheckFloatNear(FixToFloat(PFix.Y), PFlt.Y, 1e-3, 'T*RotX Y matches');
  CheckFloatNear(FixToFloat(PFix.Z), PFlt.Z, 1e-3, 'T*RotX Z matches');
End;

Procedure TestFixed16Suite;
Begin
  RunTestGroup('fixed16');
  TestScalarOps;
  TestTrigLUT;
  TestVecAndMatOps;
End;

End.
