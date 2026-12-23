
Unit test_texture;

{$MODE OBJFPC}{$H+}

Interface

Procedure TestTextureSuite;

Implementation

Uses 
framebuffer,
mod_07_texture_mapping,
module_api,
ppm,
raster_tex,
raster_z,
SysUtils,
test_harness,
texture,
zbuffer;

Procedure TestCheckerAndProcedural;

Var 
  Chk, Brick, Grid: TTexture;
  C1, C2: TColor32;
Begin
  C1 := ColorRGB(240, 240, 240);
  C2 := ColorRGB(30, 40, 60);
  Chk := TexCreateCheckerboard(32, 8, C1, C2);
  Brick := TexCreateBrick(32);
  Grid := TexCreateUVGrid(32);
  Try
    CheckColorEq(Chk.Pixels[0], C1, 'Checker (0,0) = C1');
    CheckColorEq(Chk.Pixels[8], C2, 'Checker (8,0) = C2');
    CheckColorEq(Chk.Pixels[8 * 32], C2, 'Checker (0,8) = C2');
    CheckColorEq(Chk.Pixels[8 * 32 + 8], C1, 'Checker (8,8) = C1');

    CheckIntEq(Brick.Width, 32, 'Brick width = 32');
    Check(Brick.Pixels[0] <> Brick.Pixels[32 + 1], 'Brick mortar != fill');

    CheckIntEq(Grid.Width, 32, 'UV grid width = 32');
    Check(Grid.Pixels[0] <> Grid.Pixels[10 * 32 + 10], 'UV border != cell');
  Finally
    TexFree(Grid);
    TexFree(Brick);
    TexFree(Chk);
End;
End;

Procedure TestWrapSampling;

Var 
  Tex: TTexture;
  ColA, ColB, ColC, ColD: TColor32;
Begin
  ColA := ColorRGB(255, 0, 0);
  ColB := ColorRGB(0, 255, 0);
  ColC := ColorRGB(0, 0, 255);
  ColD := ColorRGB(255, 255, 0);

  TexInit(Tex, 4, 4);
  Try
    Tex.Pixels[0] := ColA;
    Tex.Pixels[1] := ColB;
    Tex.Pixels[2] := ColC;
    Tex.Pixels[3] := ColD;

    CheckColorEq(
                 TexSampleNearest(Tex, 0.1, 0.1), ColA, 'Sample (0.1,0.1) = ColA'
    );
    CheckColorEq(
                 TexSampleNearest(Tex, 1.3, 0.1), ColB, 'Wrap 1.3 -> 0.3 = ColB'
    );
    CheckColorEq(
                 TexSampleNearest(Tex, -0.2, 0.1), ColD, 'Wrap -0.2 -> 0.8 = ColD'
    );
    CheckColorEq(
                 TexSampleNearest(Tex, 0.6, 2.1), ColC, 'Wrap (0.6,2.1) = ColC'
    );
  Finally
    TexFree(Tex);
End;

Tex.Width := 0;
Tex.Height := 0;
Tex.Pixels := Nil;
CheckIntEq(Integer(TexSampleNearest(Tex, 0.5, 0.5)), 0, 'Empty tex = 0');
End;

Procedure TestPPMRoundTrip;

Var 
  Fb: TFramebuffer;
  Tex: TTexture;
  ErrMsg, TmpPath: String;
  I, Mismatches: Integer;
Begin
  TmpPath := '/tmp/nazca3d_test_roundtrip.ppm';
  FbInit(Fb, 8, 6);
  Tex.Width := 0;
  Tex.Height := 0;
  Tex.Pixels := Nil;
  Try
    FbRenderTestCard(Fb);
    Check(PpmWriteFile(Fb, TmpPath, ErrMsg), 'Write roundtrip PPM');
    Check(TexLoadPPM(TmpPath, Tex, ErrMsg), 'Load roundtrip PPM');
    CheckIntEq(Tex.Width, 8, 'Loaded PPM width = 8');
    CheckIntEq(Tex.Height, 6, 'Loaded PPM height = 6');

    Mismatches := 0;
    If Length(Tex.Pixels) = Length(Fb.Pixels) Then
      Begin
        For I := 0 To High(Fb.Pixels) Do
          If Fb.Pixels[I] <> Tex.Pixels[I] Then
            Inc(Mismatches);
      End
    Else
      Mismatches := Length(Fb.Pixels);
    CheckIntEq(Mismatches, 0, 'PPM round-trip preserves exact pixels');

    Check(
          Not TexLoadPPM('/tmp/nazca3d_missing.ppm', Tex, ErrMsg),
    'Missing PPM returns False'
    );
  Finally
    If FileExists(TmpPath) Then
      DeleteFile(TmpPath);
    TexFree(Tex);
    FbFree(Fb);
End;
End;

Procedure TestAffineTexRaster;

Var 
  Fb: TFramebuffer;
  Zb: TZBuffer;
  Tex: TTexture;
  Red, Blue: TColor32;
  V0, V1, V2, V3: TScreenVertex;
Begin
  Red := ColorRGB(240, 30, 30);
  Blue := ColorRGB(30, 60, 240);
  Tex := TexCreateCheckerboard(4, 2, Red, Blue);
  FbInit(Fb, 64, 64);
  ZbInit(Zb, 64, 64);
  Try
    FbClear(Fb, ColorRGB(0, 0, 0));
    V0 := Default(TScreenVertex);
    V0.X := 10.0;
    V0.Y := 10.0;
    V0.InvZ := 0.25;
    V0.U := 0.0;
    V0.V := 0.0;
    V1 := V0;
    V1.X := 50.0;
    V1.U := 1.0;
    V2 := V0;
    V2.X := 50.0;
    V2.Y := 50.0;
    V2.U := 1.0;
    V2.V := 1.0;
    V3 := V0;
    V3.Y := 50.0;
    V3.V := 1.0;

    FillTriangleTexAffineZ(Fb, Zb, V0, V1, V2, Tex);
    FillTriangleTexAffineZ(Fb, Zb, V0, V2, V3, Tex);
    CheckColorEq(FbGetPixel(Fb, 15, 15), Red, 'Affine TL cell is red');
    CheckColorEq(FbGetPixel(Fb, 45, 15), Blue, 'Affine TR cell is blue');
    CheckColorEq(FbGetPixel(Fb, 45, 45), Red, 'Affine BR cell is red');
  Finally
    ZbFree(Zb);
    FbFree(Fb);
    TexFree(Tex);
End;
End;

Procedure TestPerspVsAffine;

Var 
  FbP, FbA: TFramebuffer;
  ZbP, ZbA: TZBuffer;
  Tex: TTexture;
  Red, Blue: TColor32;
  V0, V1, V2, V3: TScreenVertex;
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
  ZbInit(ZbP, 128, 64);
  ZbInit(ZbA, 128, 64);
  Try
    FbClear(FbP, ColorRGB(0, 0, 0));
    FbClear(FbA, ColorRGB(0, 0, 0));

    V0 := Default(TScreenVertex);
    V0.X := 10.0;
    V0.Y := 10.0;
    V0.InvZ := 1.0;
    V0.U := 0.0;
    V0.V := 0.0;

    V1 := Default(TScreenVertex);
    V1.X := 90.0;
    V1.Y := 10.0;
    V1.InvZ := 1.0 / 9.0;
    V1.U := 1.0;
    V1.V := 0.0;

    V2 := V1;
    V2.Y := 50.0;
    V2.V := 1.0;

    V3 := V0;
    V3.Y := 50.0;
    V3.V := 1.0;

    FillTriangleTexPerspZ(FbP, ZbP, V0, V1, V2, Tex);
    FillTriangleTexPerspZ(FbP, ZbP, V0, V2, V3, Tex);

    FillTriangleTexAffineZ(FbA, ZbA, V0, V1, V2, Tex);
    FillTriangleTexAffineZ(FbA, ZbA, V0, V2, V3, Tex);

    CheckColorEq(
                 FbGetPixel(FbP, 52, 30), Red, 'Persp midpoint x=52 samples red'
    );
    CheckColorEq(
                 FbGetPixel(FbA, 52, 30), Blue, 'Affine midpoint x=52 samples blue'
    );
  Finally
    ZbFree(ZbA);
    ZbFree(ZbP);
    FbFree(FbA);
    FbFree(FbP);
    TexFree(Tex);
End;
End;

Procedure TestTextureModule;

Var 
  Idx, IdIdx, I, NonBg, DiffCount: Integer;
  FbPersp, FbAffine: TFramebuffer;
  State: TModuleState;
  BgCol: TColor32;
Begin
  RegisterTextureMappingModule;
  Check(
        FindModuleByNameOrId('07_texture_mapping', Idx),
  '07_texture_mapping found by name'
  );
  Check(
        FindModuleByNameOrId('7', IdIdx),
  '07_texture_mapping found by id'
  );
  CheckIntEq(IdIdx, Idx, 'Name and id lookup match');

  BgCol := ColorRGB(14, 18, 28);
  FbInit(FbPersp, 320, 240);
  FbInit(FbAffine, 320, 240);
  Try
    State := Default(TModuleState);
    State.TimeSec := 0.4;
    State.AltMode := False;
    RenderTextureMapping(FbPersp, State);

    State.AltMode := True;
    RenderTextureMapping(FbAffine, State);

    NonBg := 0;
    DiffCount := 0;
    For I := 0 To High(FbPersp.Pixels) Do
      Begin
        If FbPersp.Pixels[I] <> BgCol Then
          Inc(NonBg);
        If FbPersp.Pixels[I] <> FbAffine.Pixels[I] Then
          Inc(DiffCount);
      End;

    Check(NonBg > 2000, 'Texture mapping renders > 2000 pixels');
    Check(DiffCount > 500, 'Persp and Affine produce distinct outputs');
  Finally
    FbFree(FbAffine);
    FbFree(FbPersp);
End;
End;

Procedure TestTextureSuite;
Begin
  RunTestGroup('texture');
  TestCheckerAndProcedural;
  TestWrapSampling;
  TestPPMRoundTrip;
  TestAffineTexRaster;
  TestPerspVsAffine;
  TestTextureModule;
End;

End.
