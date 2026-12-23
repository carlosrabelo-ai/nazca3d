
Unit test_flat;

{$MODE OBJFPC}{$H+}

Interface

Procedure TestFlatSuite;

Implementation

Uses 
framebuffer,
lighting,
math3d,
mod_04_flat_shading,
module_api,
raster_flat,
test_harness;

Const 
  CovW = 64;
  CovH = 64;

Type 
  TCovBuf = array[0..CovW * CovH - 1] Of Integer;

Procedure TestLambertLighting;

Var 
  Light, BrightLight, RedLight: TDirectionalLight;
  Base, C: TColor32;
Begin
  Light := MakeDirectionalLight(
           Vec3(0.0, 0.0, -5.0), 0.2, 0.8, ColorRGB(255, 255, 255)
           );
  CheckFloatNear(Vec3Len(Light.Dir), 1.0, 1e-5, 'Light dir normalized');
  CheckFloatNear(Light.Dir.Z, -1.0, 1e-5, 'Light dir Z = -1');

  Base := ColorRGB(200, 100, 50);

  C := ShadeLambert(Vec3(0.0, 0.0, -1.0), Light, Base);
  CheckColorEq(C, Base, 'dot = 1 gives full ambient + diffuse');

  C := ShadeLambert(Vec3(1.0, 0.0, 0.0), Light, Base);
  CheckColorEq(C, ColorRGB(40, 20, 10), 'dot = 0 gives ambient floor');

  C := ShadeLambert(Vec3(0.0, 0.0, 1.0), Light, Base);
  CheckColorEq(C, ColorRGB(40, 20, 10), 'dot < 0 gives ambient floor');

  C := ShadeLambert(Vec3(0.0, 0.8660254, -0.5), Light, Base);
  CheckIntEq(ColorR(C), 120, 'dot = 0.5 gives intensity 0.6 (R=120)');
  CheckIntEq(ColorG(C), 60, 'dot = 0.5 gives intensity 0.6 (G=60)');
  CheckIntEq(ColorB(C), 30, 'dot = 0.5 gives intensity 0.6 (B=30)');

  BrightLight := MakeDirectionalLight(
                 Vec3(0.0, 0.0, -1.0), 0.5, 2.0, ColorRGB(255, 255, 255)
                 );
  C := ShadeLambert(Vec3(0.0, 0.0, -1.0), BrightLight, Base);
  CheckColorEq(C, Base, 'Intensity > 1 clamps cleanly to 1.0');

  RedLight := MakeDirectionalLight(
              Vec3(0.0, 0.0, -1.0), 0.0, 1.0, ColorRGB(255, 0, 0)
              );
  C := ShadeLambert(Vec3(0.0, 0.0, -1.0), RedLight, Base);
  CheckColorEq(C, ColorRGB(200, 0, 0), 'Light color tints output channels');
End;

Procedure TestEdge2DSign;

Var 
  A, B, C: TVec2;
Begin
  A := Vec2(0.0, 0.0);
  B := Vec2(10.0, 0.0);
  C := Vec2(10.0, 10.0);
  Check(Edge2D(A, B, C) > 0.0, 'CW triangle Y-down has positive Edge2D');
  Check(Edge2D(A, C, B) < 0.0, 'CCW triangle Y-down has negative Edge2D');
  CheckFloatNear(
                 Edge2D(Vec2(0.0, 0.0), Vec2(5.0, 5.0), Vec2(10.0, 10.0)),
  0.0,
  1e-6,
  'Collinear points have zero Edge2D'
  );
End;

Procedure CheckCovRect(
                       Const Cov: TCovBuf;
                       Const Name: String;
                       XMin, XMax, YMin, YMax: Integer
);

Var 
  X, Y, Cracks, Overdraws, OutsideHits: Integer;
  Inside: Boolean;
Begin
  Cracks := 0;
  Overdraws := 0;
  OutsideHits := 0;
  For Y := 0 To CovH - 1 Do
    For X := 0 To CovW - 1 Do
      Begin
        Inside := (X >= XMin) And (X <= XMax) And (Y >= YMin) And (Y <= YMax);
        If Inside Then
          Begin
            If Cov[Y * CovW + X] = 0 Then
              Inc(Cracks)
            Else If Cov[Y * CovW + X] > 1 Then
                   Inc(Overdraws);
          End
        Else If Cov[Y * CovW + X] <> 0 Then
               Inc(OutsideHits);
      End;

  CheckIntEq(Cracks, 0, Name + ' has zero cracks');
  CheckIntEq(Overdraws, 0, Name + ' has zero double-writes');
  CheckIntEq(OutsideHits, 0, Name + ' has zero outside hits');
End;

Procedure TestQuadCoverage(
                           Const Name: String;
                           Const V0, V1, V2, V3: TVec2;
                           XMin, XMax, YMin, YMax: Integer
);

Var 
  Cov: TCovBuf;
Begin
  Cov := Default(TCovBuf);
  FillTriangleTopLeftCoverage(Cov, CovW, CovH, V0, V1, V2);
  FillTriangleTopLeftCoverage(Cov, CovW, CovH, V0, V2, V3);
  CheckCovRect(Cov, Name, XMin, XMax, YMin, YMax);
End;

Procedure TestFanCoverage;

Var 
  Cov: TCovBuf;
  TL, TR, BR, BL, M: TVec2;
Begin
  Cov := Default(TCovBuf);
  TL := Vec2(10.0, 10.0);
  TR := Vec2(50.0, 10.0);
  BR := Vec2(50.0, 50.0);
  BL := Vec2(10.0, 50.0);
  M := Vec2(31.7, 32.3);

  FillTriangleTopLeftCoverage(Cov, CovW, CovH, TL, TR, M);
  FillTriangleTopLeftCoverage(Cov, CovW, CovH, TR, BR, M);
  FillTriangleTopLeftCoverage(Cov, CovW, CovH, BR, BL, M);
  FillTriangleTopLeftCoverage(Cov, CovW, CovH, BL, TL, M);
  CheckCovRect(Cov, 'Fractional 4-tri fan', 10, 49, 10, 49);
End;

Procedure TestFillParity;

Var 
  Fb: TFramebuffer;
  Cov: TCovBuf;
  V0, V1, V2: TVec2;
  Bg, Fg: TColor32;
  X, Y, Mismatches: Integer;
Begin
  Cov := Default(TCovBuf);
  Bg := ColorRGB(0, 0, 0);
  Fg := ColorRGB(12, 200, 90);
  V0 := Vec2(12.3, 8.7);
  V1 := Vec2(51.4, 21.2);
  V2 := Vec2(23.8, 54.6);

  FbInit(Fb, CovW, CovH);
  Try
    FbClear(Fb, Bg);
    FillTriangleTopLeft(Fb, V0, V1, V2, Fg);
    FillTriangleTopLeftCoverage(Cov, CovW, CovH, V0, V1, V2);

    Mismatches := 0;
    For Y := 0 To CovH - 1 Do
      For X := 0 To CovW - 1 Do
        Begin
          If (Cov[Y * CovW + X] > 0) And (FbGetPixel(Fb, X, Y) <> Fg) Then
            Inc(Mismatches);
          If (Cov[Y * CovW + X] = 0) And (FbGetPixel(Fb, X, Y) <> Bg) Then
            Inc(Mismatches);
        End;
    CheckIntEq(Mismatches, 0, 'FillTriangleTopLeft matches coverage');
  Finally
    FbFree(Fb);
End;
End;

Procedure TestFlatShadingModule;

Type 
  TColorBuf = array[0..63] Of TColor32;

Var 
  Idx, IdIdx, I, J: Integer;
  FbFill, FbWire: TFramebuffer;
  State: TModuleState;
  BgCol, EdgeCol, Px: TColor32;
  NonBg, UniqueCount, DiffCount, WireHits: Integer;
  Unique: TColorBuf;
  Seen: Boolean;
Begin
  RegisterFlatShadingModule;
  Check(
        FindModuleByNameOrId('04_flat_shading', Idx),
  '04_flat_shading found by name'
  );
  Check(
        FindModuleByNameOrId('4', IdIdx),
  '04_flat_shading found by id'
  );
  CheckIntEq(IdIdx, Idx, 'Name and id lookup match');

  BgCol := ColorRGB(14, 18, 28);
  EdgeCol := ColorRGB(240, 244, 255);
  Unique := Default(TColorBuf);
  FbInit(FbFill, 320, 240);
  FbInit(FbWire, 320, 240);
  Try
    State := Default(TModuleState);
    State.TimeSec := 0.5;
    State.AltMode := False;
    RenderFlatShading(FbFill, State);

    State.AltMode := True;
    RenderFlatShading(FbWire, State);

    NonBg := 0;
    UniqueCount := 0;
    DiffCount := 0;
    WireHits := 0;
    For I := 0 To High(FbFill.Pixels) Do
      Begin
        Px := FbFill.Pixels[I];
        If Px <> BgCol Then
          Begin
            Inc(NonBg);
            Seen := False;
            For J := 0 To UniqueCount - 1 Do
              If Unique[J] = Px Then
                Begin
                  Seen := True;
                  Break;
                End;
            If (Not Seen) And (UniqueCount <= High(Unique)) Then
              Begin
                Unique[UniqueCount] := Px;
                Inc(UniqueCount);
              End;
          End;
        If FbWire.Pixels[I] <> Px Then
          Inc(DiffCount);
        If FbWire.Pixels[I] = EdgeCol Then
          Inc(WireHits);
      End;

    Check(NonBg > 1000, 'Flat shading renders > 1000 pixels');
    Check(UniqueCount >= 4, 'Flat shading renders >= 4 distinct colors');
    Check(DiffCount > 0, 'AltMode wireframe overlay changes output');
    Check(WireHits > 50, 'AltMode draws > 50 edge overlay pixels');
  Finally
    FbFree(FbFill);
    FbFree(FbWire);
End;
End;

Procedure TestFlatSuite;
Begin
  RunTestGroup('flat');
  TestLambertLighting;
  TestEdge2DSign;
  TestQuadCoverage(
                   'Integer quad',
                   Vec2(10.0, 10.0),
  Vec2(50.0, 10.0),
  Vec2(50.0, 50.0),
  Vec2(10.0, 50.0),
  10, 49, 10, 49
  );
  TestQuadCoverage(
                   'Fractional quad',
                   Vec2(10.25, 10.25),
  Vec2(49.75, 10.25),
  Vec2(49.75, 49.75),
  Vec2(10.25, 49.75),
  10, 49, 10, 49
  );
  TestFanCoverage;
  TestFillParity;
  TestFlatShadingModule;
End;

End.
