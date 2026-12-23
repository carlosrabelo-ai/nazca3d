
Unit test_fixed16;

{$MODE OBJFPC}{$H+}

Interface

Procedure TestFixed16Suite;

Implementation

Uses 
fixed16,
framebuffer,
math3d,
mod_10_fixed_point,
module_api,
raster_fixed,
raster_z,
test_harness,
texture,
zbuffer;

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

Procedure TestFixedRasterizers;

Var 
  FbFix, FbFlt: TFramebuffer;
  ZbFix: TZBufferFix;
  ZbFlt: TZBuffer;
  Tex: TTexture;
  V0, V1, V2, N0, N1, N2: TScreenVertexFix;
  F0, F1, F2: TScreenVertex;
  Bg, Red, Blue: TColor32;
  I, FixCnt, FltCnt, NonBgTex: Integer;
  DiffRatio: Double;
Begin
  Bg := ColorRGB(0, 0, 0);
  Red := ColorRGB(240, 40, 40);
  Blue := ColorRGB(40, 90, 240);

  V0.X := 10;
  V0.Y := 10;
  V0.InvZ := FloatToFix(0.2);
  V0.U := 0;
  V0.V := 0;
  V1.X := 90;
  V1.Y := 20;
  V1.InvZ := FloatToFix(0.2);
  V1.U := FIXED_ONE;
  V1.V := 0;
  V2.X := 40;
  V2.Y := 90;
  V2.InvZ := FloatToFix(0.2);
  V2.U := 0;
  V2.V := FIXED_ONE;

  F0 := Default(TScreenVertex);
  F0.X := 10.0;
  F0.Y := 10.0;
  F0.InvZ := 0.2;
  F1 := Default(TScreenVertex);
  F1.X := 90.0;
  F1.Y := 20.0;
  F1.InvZ := 0.2;
  F2 := Default(TScreenVertex);
  F2.X := 40.0;
  F2.Y := 90.0;
  F2.InvZ := 0.2;

  Tex := TexCreateCheckerboard(32, 8, Red, Blue);
  FbInit(FbFix, 100, 100);
  FbInit(FbFlt, 100, 100);
  ZbFixInit(ZbFix, 100, 100);
  ZbInit(ZbFlt, 100, 100);
  Try
    FbClear(FbFix, Bg);
    FbClear(FbFlt, Bg);
    FillTriangleFlatFixZ(FbFix, ZbFix, V0, V1, V2, Blue);
    FillTriangleFlatZ(FbFlt, ZbFlt, F0, F1, F2, Blue);

    FixCnt := 0;
    FltCnt := 0;
    For I := 0 To High(FbFix.Pixels) Do
      Begin
        If FbFix.Pixels[I] <> Bg Then
          Inc(FixCnt);
        If FbFlt.Pixels[I] <> Bg Then
          Inc(FltCnt);
      End;
    Check(FixCnt > 1000, 'Fixed rasterizer fills > 1000 pixels');
    DiffRatio := Abs(FixCnt - FltCnt) / FltCnt;
    Check(DiffRatio <= 0.05, 'Fixed vs float pixel count within 5%');

    N0 := V0;
    N0.X := 30;
    N0.Y := 30;
    N0.InvZ := FloatToFix(0.5);
    N1 := V1;
    N1.X := 65;
    N1.Y := 30;
    N1.InvZ := FloatToFix(0.5);
    N2 := V2;
    N2.X := 45;
    N2.Y := 65;
    N2.InvZ := FloatToFix(0.5);
    FillTriangleFlatFixZ(FbFix, ZbFix, N0, N1, N2, Red);
    CheckColorEq(
                 FbGetPixel(FbFix, 45, 42), Red, 'Near fixed tri occludes far blue'
    );

    FbClear(FbFix, Bg);
    ZbFixClear(ZbFix);
    FillTriangleTexAffineFixZ(FbFix, ZbFix, V0, V1, V2, Tex);
    NonBgTex := 0;
    For I := 0 To High(FbFix.Pixels) Do
      If FbFix.Pixels[I] <> Bg Then
        Inc(NonBgTex);
    Check(NonBgTex > 1000, 'Fixed textured tri fills > 1000 pixels');
  Finally
    ZbFree(ZbFlt);
    ZbFixFree(ZbFix);
    FbFree(FbFlt);
    FbFree(FbFix);
    TexFree(Tex);
End;
End;

Procedure TestFixedPerspVsAffine;

Var 
  FbP, FbA: TFramebuffer;
  ZbP, ZbA: TZBufferFix;
  Tex: TTexture;
  Red, Blue: TColor32;
  V0, V1, V2, V3: TScreenVertexFix;
  X, Y: Integer;
Begin
  Red := ColorRGB(255, 0, 0);
  Blue := ColorRGB(0, 0, 255);
  TexInit(Tex, 64, 4);
  For Y := 0 To 3 Do
    For X := 0 To 63 Do
      If X < 32 Then
        Tex.Pixels[Y * 64 + X] := Red
      Else
        Tex.Pixels[Y * 64 + X] := Blue;

  FbInit(FbP, 128, 64);
  FbInit(FbA, 128, 64);
  ZbFixInit(ZbP, 128, 64);
  ZbFixInit(ZbA, 128, 64);
  Try
    FbClear(FbP, ColorRGB(0, 0, 0));
    FbClear(FbA, ColorRGB(0, 0, 0));

    V0.X := 10;
    V0.Y := 10;
    V0.InvZ := FIXED_ONE;
    V0.U := 0;
    V0.V := 0;

    V1.X := 90;
    V1.Y := 10;
    V1.InvZ := FixDiv(FIXED_ONE, IntToFix(9));
    V1.U := FIXED_ONE;
    V1.V := 0;

    V2 := V1;
    V2.Y := 50;
    V2.V := FIXED_ONE;

    V3 := V0;
    V3.Y := 50;
    V3.V := FIXED_ONE;

    FillTriangleTexPerspFixZ(FbP, ZbP, V0, V1, V2, Tex);
    FillTriangleTexPerspFixZ(FbP, ZbP, V0, V2, V3, Tex);

    FillTriangleTexAffineFixZ(FbA, ZbA, V0, V1, V2, Tex);
    FillTriangleTexAffineFixZ(FbA, ZbA, V0, V2, V3, Tex);

    CheckColorEq(
                 FbGetPixel(FbP, 52, 30), Red, 'Fixed persp midpoint x=52 is red'
    );
    CheckColorEq(
                 FbGetPixel(FbA, 52, 30), Blue, 'Fixed affine midpoint x=52 is blue'
    );
  Finally
    ZbFixFree(ZbA);
    ZbFixFree(ZbP);
    FbFree(FbA);
    FbFree(FbP);
    TexFree(Tex);
End;
End;

Procedure TestFixedPointModule;

Var 
  Idx, IdIdx, I, NonBg, DiffCount, PauseDiff, PerspDiff: Integer;
  FbTex, FbAff, FbFlat, FbPaused: TFramebuffer;
  State: TModuleState;
  BgCol: TColor32;
Begin
  RegisterFixedPointModule;
  Check(
        FindModuleByNameOrId('10_fixed_point', Idx),
  '10_fixed_point found by name'
  );
  Check(
        FindModuleByNameOrId('10', IdIdx),
  '10_fixed_point found by id'
  );
  CheckIntEq(IdIdx, Idx, 'Name and id lookup match');

  BgCol := ColorRGB(14, 18, 28);
  FbInit(FbTex, 320, 240);
  FbInit(FbAff, 320, 240);
  FbInit(FbFlat, 320, 240);
  FbInit(FbPaused, 320, 240);
  Try
    State := Default(TModuleState);
    State.FrameIndex := 25;
    State.AltMode := False;
    State.SubMode := False;
    State.Paused := False;
    RenderFixedPoint(FbTex, State);

    State.FrameIndex := 40;
    State.Paused := True;
    RenderFixedPoint(FbPaused, State);

    State.FrameIndex := 25;
    State.Paused := False;
    State.SubMode := True;
    RenderFixedPoint(FbAff, State);

    State.SubMode := False;
    State.AltMode := True;
    RenderFixedPoint(FbFlat, State);

    NonBg := 0;
    DiffCount := 0;
    PauseDiff := 0;
    PerspDiff := 0;
    For I := 0 To High(FbTex.Pixels) Do
      Begin
        If FbTex.Pixels[I] <> BgCol Then
          Inc(NonBg);
        If FbTex.Pixels[I] <> FbFlat.Pixels[I] Then
          Inc(DiffCount);
        If FbTex.Pixels[I] <> FbPaused.Pixels[I] Then
          Inc(PauseDiff);
        If FbTex.Pixels[I] <> FbAff.Pixels[I] Then
          Inc(PerspDiff);
      End;

    Check(NonBg > 2000, 'Fixed-point renders > 2000 pixels');
    Check(DiffCount > 500, 'Textured and flat-lit modes differ');
    Check(PerspDiff > 200, 'Fixed persp and affine modes differ');
    CheckIntEq(PauseDiff, 0, 'Paused state freezes animation');
  Finally
    FbFree(FbPaused);
    FbFree(FbFlat);
    FbFree(FbAff);
    FbFree(FbTex);
End;
End;

Procedure TestFixed16Suite;
Begin
  RunTestGroup('fixed16');
  TestScalarOps;
  TestTrigLUT;
  TestVecAndMatOps;
  TestFixedRasterizers;
  TestFixedPerspVsAffine;
  TestFixedPointModule;
End;

End.
