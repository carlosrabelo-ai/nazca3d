
Unit mod_10_fixed_point;

{$MODE OBJFPC}{$H+}

Interface

Uses 
framebuffer,
module_api;

Procedure RegisterFixedPointModule;
Procedure RenderFixedPoint(Var Fb: TFramebuffer; Var State: TModuleState);

Implementation

Uses 
fixed16,
raster_fixed,
texture;

Type 
  TFixTri = Record
    I0, I1, I2: Integer;
    U0, V0, U1, V1, U2, V2: TFixed16;
    Color: TColor32;
  End;

Var 
  CubeVerts: array[0..7] Of TVec3Fix;
  CubeTris: array[0..11] Of TFixTri;
  ChkTex: TTexture;
  AssetsReady: Boolean = False;
  DepthBufFix: TZBufferFix;
  DepthReady: Boolean = False;
  AnimTick: Integer = 0;
  LastFrame: Integer = -1;

Procedure SetTri(
                 Idx, A, B, C: Integer;
                 UA, VA, UB, VB, UC, VC: TFixed16;
                 Col: TColor32
);
Begin
  CubeTris[Idx].I0 := A;
  CubeTris[Idx].I1 := B;
  CubeTris[Idx].I2 := C;
  CubeTris[Idx].U0 := UA;
  CubeTris[Idx].V0 := VA;
  CubeTris[Idx].U1 := UB;
  CubeTris[Idx].V1 := VB;
  CubeTris[Idx].U2 := UC;
  CubeTris[Idx].V2 := VC;
  CubeTris[Idx].Color := Col;
End;

Procedure EnsureAssets;

Var 
  O, N: TFixed16;
  CFront, CBack, CLeft, CRight, CTop, CBot: TColor32;
Begin
  If Not AssetsReady Then
    Begin
      O := FIXED_ONE;
      N := -FIXED_ONE;
      CubeVerts[0] := Vec3Fix(N, N, N);
      CubeVerts[1] := Vec3Fix(O, N, N);
      CubeVerts[2] := Vec3Fix(O, O, N);
      CubeVerts[3] := Vec3Fix(N, O, N);
      CubeVerts[4] := Vec3Fix(N, N, O);
      CubeVerts[5] := Vec3Fix(O, N, O);
      CubeVerts[6] := Vec3Fix(O, O, O);
      CubeVerts[7] := Vec3Fix(N, O, O);

      CFront := ColorRGB(220, 95, 85);
      CBack := ColorRGB(85, 195, 110);
      CLeft := ColorRGB(85, 145, 235);
      CRight := ColorRGB(235, 185, 70);
      CTop := ColorRGB(185, 105, 225);
      CBot := ColorRGB(75, 200, 205);

    { Front (z=-1) }
      SetTri(0, 0, 3, 2, 0, O, 0, 0, O, 0, CFront);
      SetTri(1, 0, 2, 1, 0, O, O, 0, O, O, CFront);
    { Back (z=+1) }
      SetTri(2, 5, 6, 7, 0, O, 0, 0, O, 0, CBack);
      SetTri(3, 5, 7, 4, 0, O, O, 0, O, O, CBack);
    { Left (x=-1) }
      SetTri(4, 4, 7, 3, 0, O, 0, 0, O, 0, CLeft);
      SetTri(5, 4, 3, 0, 0, O, O, 0, O, O, CLeft);
    { Right (x=+1) }
      SetTri(6, 1, 2, 6, 0, O, 0, 0, O, 0, CRight);
      SetTri(7, 1, 6, 5, 0, O, O, 0, O, O, CRight);
    { Top (y=+1) }
      SetTri(8, 3, 7, 6, 0, O, 0, 0, O, 0, CTop);
      SetTri(9, 3, 6, 2, 0, O, O, 0, O, O, CTop);
    { Bottom (y=-1) }
      SetTri(10, 4, 0, 1, 0, O, 0, 0, O, 0, CBot);
      SetTri(11, 4, 1, 5, 0, O, O, 0, O, O, CBot);

      ChkTex := TexCreateCheckerboard(
                64, 8, ColorRGB(240, 240, 245), ColorRGB(50, 95, 175)
                );
      AssetsReady := True;
    End;
End;

Procedure EnsureDepthBuf(Width, Height: Integer);
Begin
  If (Not DepthReady) Or
     (DepthBufFix.Width <> Width) Or
     (DepthBufFix.Height <> Height) Then
    Begin
      If DepthReady Then
        ZbFixFree(DepthBufFix);
      ZbFixInit(DepthBufFix, Width, Height);
      DepthReady := True;
    End
  Else
    ZbFixClear(DepthBufFix);
End;

Function ScaleByteFix(Ch: Byte; Intensity: TFixed16): Byte;

Var 
  Val: LongInt;
Begin
  Val := FixToInt(Ch * Intensity);
  If Val < 0 Then
    Result := 0
  Else If Val > 255 Then
         Result := 255
  Else
    Result := Byte(Val);
End;

Procedure RenderFixedPoint(Var Fb: TFramebuffer; Var State: TModuleState);

Var 
  ModelMat: TMat4Fix;
  Transformed: array[0..7] Of TVec3Fix;
  ProjX, ProjY: array[0..7] Of Integer;
  ProjIZ: array[0..7] Of TFixed16;
  I, HalfW, HalfH, ScalePx, AngY, AngX: Integer;
  T: TFixTri;
  V0, V1, V2, E1, E2, Norm, LightDir: TVec3Fix;
  NLen, DotNL, Intensity, InvZ: TFixed16;
  SV0, SV1, SV2: TScreenVertexFix;
  Shaded: TColor32;
Begin
  EnsureAssets;

  FbClear(Fb, ColorRGB(14, 18, 28));
  If (Fb.Width <= 0) Or (Fb.Height <= 0) Then
    Exit;

  EnsureDepthBuf(Fb.Width, Fb.Height);

  If LastFrame < 0 Then
    Begin
      AnimTick := State.FrameIndex;
      LastFrame := State.FrameIndex;
    End
  Else If Not State.Paused Then
         Begin
           If State.FrameIndex >= LastFrame Then
             Inc(AnimTick, State.FrameIndex - LastFrame)
           Else
             AnimTick := State.FrameIndex;
           LastFrame := State.FrameIndex;
         End
  Else
    LastFrame := State.FrameIndex;

  AngY := (AnimTick * 6 + 96) And (TRIG_TABLE_SIZE - 1);
  AngX := (AnimTick * 4 + 64) And (TRIG_TABLE_SIZE - 1);
  ModelMat := Mat4FixMul(
              Mat4FixTranslate(0, 0, IntToFix(4)),
              Mat4FixMul(Mat4FixRotY(AngY), Mat4FixRotX(AngX))
              );

  HalfW := Fb.Width Div 2;
  HalfH := Fb.Height Div 2;
  If Fb.Width < Fb.Height Then
    ScalePx := Fb.Width * 3 Div 5
  Else
    ScalePx := Fb.Height * 3 Div 5;

  For I := 0 To 7 Do
    Begin
      Transformed[I] := Mat4FixMulPoint(ModelMat, CubeVerts[I]);
      If Transformed[I].Z > FIXED_HALF Then
        Begin
          InvZ := FixDiv(FIXED_ONE, Transformed[I].Z);
          ProjIZ[I] := InvZ;
          ProjX[I] := HalfW +
                      FixToInt(FixMul(Transformed[I].X, InvZ) * ScalePx +
                      FIXED_HALF);
          ProjY[I] := HalfH -
                      FixToInt(FixMul(Transformed[I].Y, InvZ) * ScalePx +
                      FIXED_HALF);
        End
      Else
        Begin
          ProjIZ[I] := 0;
          ProjX[I] := HalfW;
          ProjY[I] := HalfH;
        End;
    End;

  LightDir := Vec3Fix(-26214, 45875, -39321);
  NLen := FixSqrt(Vec3FixDot(LightDir, LightDir));
  If NLen > 0 Then
    Begin
      LightDir.X := FixDiv(LightDir.X, NLen);
      LightDir.Y := FixDiv(LightDir.Y, NLen);
      LightDir.Z := FixDiv(LightDir.Z, NLen);
    End;

  For I := 0 To 11 Do
    Begin
      T := CubeTris[I];
      V0 := Transformed[T.I0];
      V1 := Transformed[T.I1];
      V2 := Transformed[T.I2];
      E1 := Vec3FixSub(V1, V0);
      E2 := Vec3FixSub(V2, V0);
      Norm := Vec3FixCross(E1, E2);
      If Vec3FixDot(Norm, V0) >= 0 Then
        Continue;

      SV0.X := ProjX[T.I0];
      SV0.Y := ProjY[T.I0];
      SV0.InvZ := ProjIZ[T.I0];
      SV0.U := T.U0;
      SV0.V := T.V0;

      SV1.X := ProjX[T.I1];
      SV1.Y := ProjY[T.I1];
      SV1.InvZ := ProjIZ[T.I1];
      SV1.U := T.U1;
      SV1.V := T.V1;

      SV2.X := ProjX[T.I2];
      SV2.Y := ProjY[T.I2];
      SV2.InvZ := ProjIZ[T.I2];
      SV2.U := T.U2;
      SV2.V := T.V2;

      If State.AltMode Then
        Begin
          NLen := FixSqrt(Vec3FixDot(Norm, Norm));
          If NLen > 0 Then
            Begin
              Norm.X := FixDiv(Norm.X, NLen);
              Norm.Y := FixDiv(Norm.Y, NLen);
              Norm.Z := FixDiv(Norm.Z, NLen);
            End;
          DotNL := Vec3FixDot(Norm, LightDir);
          If DotNL < 0 Then
            DotNL := 0;
          Intensity := 13107 + FixMul(52429, DotNL);
          If Intensity > FIXED_ONE Then
            Intensity := FIXED_ONE;
          Shaded := ColorRGB(
                    ScaleByteFix(ColorR(T.Color), Intensity),
                    ScaleByteFix(ColorG(T.Color), Intensity),
                    ScaleByteFix(ColorB(T.Color), Intensity)
                    );
          FillTriangleFlatFixZ(Fb, DepthBufFix, SV0, SV1, SV2, Shaded);
        End
      Else If State.SubMode Then
             FillTriangleTexAffineFixZ(Fb, DepthBufFix, SV0, SV1, SV2, ChkTex)
      Else
        FillTriangleTexPerspFixZ(Fb, DepthBufFix, SV0, SV1, SV2, ChkTex);
    End;
End;

Procedure RegisterFixedPointModule;

Var 
  Desc: TModuleDesc;
Begin
  Desc.Id := 10;
  Desc.Name := '10_fixed_point';
  Desc.Title := 'Fixed-Point 16.16 (No FPU)';
  Desc.Summary := 'Classic FPU-free 16.16 integer 3D pipeline and rasterizer';
  Desc.Render := @RenderFixedPoint;
  RegisterModule(Desc);
End;

initialization
RegisterFixedPointModule;

finalization
If DepthReady Then
  ZbFixFree(DepthBufFix);
If AssetsReady Then
  TexFree(ChkTex);

End.
