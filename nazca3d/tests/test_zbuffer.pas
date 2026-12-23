
Unit test_zbuffer;

{$MODE OBJFPC}{$H+}

Interface

Procedure TestZBufferSuite;

Implementation

Uses 
framebuffer,
mod_05_zbuffer,
module_api,
raster_z,
test_harness,
zbuffer;

Procedure TestZBufferBasics;

Var 
  Zb: TZBuffer;
Begin
  ZbInit(Zb, 16, 12);
  Try
    CheckIntEq(Zb.Width, 16, 'ZbInit sets Width');
    CheckIntEq(Zb.Height, 12, 'ZbInit sets Height');
    CheckIntEq(Length(Zb.InvZ), 192, 'ZbInit allocates InvZ buffer');
    CheckFloatNear(Zb.InvZ[0], 0.0, 1e-6, 'ZbInit clears InvZ[0] to 0');

    Check(Not ZbTestAndSet(Zb, -1, 0, 1.0), 'OOB X=-1 rejected');
    Check(Not ZbTestAndSet(Zb, 16, 0, 1.0), 'OOB X=16 rejected');
    Check(Not ZbTestAndSet(Zb, 0, -1, 1.0), 'OOB Y=-1 rejected');
    Check(Not ZbTestAndSet(Zb, 0, 12, 1.0), 'OOB Y=12 rejected');

    Check(ZbTestAndSet(Zb, 4, 5, 0.25), 'First write passes depth test');
    CheckFloatNear(Zb.InvZ[5 * 16 + 4], 0.25, 1e-6, 'Stored InvZ = 0.25');

    Check(Not ZbTestAndSet(Zb, 4, 5, 0.1), 'Farther write rejected');
    Check(Not ZbTestAndSet(Zb, 4, 5, 0.25), 'Equal write rejected');
    CheckFloatNear(Zb.InvZ[5 * 16 + 4], 0.25, 1e-6, 'InvZ unchanged');

    Check(ZbTestAndSet(Zb, 4, 5, 0.5), 'Closer write accepted');
    CheckFloatNear(Zb.InvZ[5 * 16 + 4], 0.5, 1e-6, 'Stored InvZ = 0.5');

    ZbClear(Zb);
    CheckFloatNear(Zb.InvZ[5 * 16 + 4], 0.0, 1e-6, 'ZbClear resets InvZ');
    Check(ZbTestAndSet(Zb, 4, 5, 0.1), 'Write passes after ZbClear');
  Finally
    ZbFree(Zb);
End;

CheckIntEq(Zb.Width, 0, 'ZbFree resets Width');
CheckIntEq(Zb.Height, 0, 'ZbFree resets Height');
CheckIntEq(Length(Zb.InvZ), 0, 'ZbFree clears InvZ array');
End;

Procedure TestZBufferGrayscale;

Var 
  Zb: TZBuffer;
  Fb: TFramebuffer;
  EmptyPx, FarPx, MidPx, NearPx, ClampPx: TColor32;
Begin
  ZbInit(Zb, 16, 16);
  FbInit(Fb, 16, 16);
  Try
    ZbTestAndSet(Zb, 1, 1, 1.0 / 9.0);
    ZbTestAndSet(Zb, 2, 1, 1.0 / 3.0);
    ZbTestAndSet(Zb, 3, 1, 1.0);
    ZbTestAndSet(Zb, 4, 1, 2.0);

    ZbToGrayscale(Zb, 1.0, 9.0, Fb);

    EmptyPx := FbGetPixel(Fb, 0, 1);
    FarPx := FbGetPixel(Fb, 1, 1);
    MidPx := FbGetPixel(Fb, 2, 1);
    NearPx := FbGetPixel(Fb, 3, 1);
    ClampPx := FbGetPixel(Fb, 4, 1);

    CheckColorEq(EmptyPx, ColorRGB(0, 0, 0), 'Empty InvZ renders black');
    CheckColorEq(FarPx, ColorRGB(0, 0, 0), 'ZFar pixel renders black');
    CheckIntEq(ColorR(MidPx), ColorG(MidPx), 'Mid pixel R = G');
    CheckIntEq(ColorG(MidPx), ColorB(MidPx), 'Mid pixel G = B');
    Check(ColorR(MidPx) > ColorR(FarPx), 'Mid brighter than far');
    Check(ColorR(MidPx) < ColorR(NearPx), 'Mid darker than near');
    CheckColorEq(NearPx, ColorRGB(255, 255, 255), 'ZNear renders white');
    CheckColorEq(ClampPx, ColorRGB(255, 255, 255), 'InvZ > near clamps');
  Finally
    FbFree(Fb);
    ZbFree(Zb);
End;
End;

Function MakeSV(X, Y, InvZ: Single): TScreenVertex;
Begin
  Result := Default(TScreenVertex);
  Result.X := X;
  Result.Y := Y;
  Result.InvZ := InvZ;
End;

Procedure TestOrderIndependence;

Var 
  Fb1, Fb2: TFramebuffer;
  Zb1, Zb2: TZBuffer;
  Bg, Red, Blue: TColor32;
  F0, F1, F2, N0, N1, N2: TScreenVertex;
Begin
  Bg := ColorRGB(0, 0, 0);
  Red := ColorRGB(255, 0, 0);
  Blue := ColorRGB(0, 0, 255);

  F0 := MakeSV(10.0, 10.0, 1.0 / 8.0);
  F1 := MakeSV(54.0, 10.0, 1.0 / 8.0);
  F2 := MakeSV(32.0, 54.0, 1.0 / 8.0);

  N0 := MakeSV(10.0, 16.0, 1.0 / 3.0);
  N1 := MakeSV(54.0, 16.0, 1.0 / 3.0);
  N2 := MakeSV(32.0, 58.0, 1.0 / 3.0);

  FbInit(Fb1, 64, 64);
  FbInit(Fb2, 64, 64);
  ZbInit(Zb1, 64, 64);
  ZbInit(Zb2, 64, 64);
  Try
    FbClear(Fb1, Bg);
    FillTriangleFlatZ(
                      Fb1, Zb1,
                      MakeSV(5.0, 5.0, 1.0),
    MakeSV(25.0, 5.0, 1.0),
    MakeSV(45.0, 5.0, 1.0),
    Red
    );
    CheckColorEq(FbGetPixel(Fb1, 20, 5), Bg, 'Degenerate tri ignored');

    FillTriangleFlatZ(Fb1, Zb1, F0, F1, F2, Blue);
    FillTriangleFlatZ(Fb1, Zb1, N0, N1, N2, Red);

    FbClear(Fb2, Bg);
    FillTriangleFlatZ(Fb2, Zb2, N0, N1, N2, Red);
    FillTriangleFlatZ(Fb2, Zb2, F0, F1, F2, Blue);

    CheckColorEq(FbGetPixel(Fb1, 32, 32), Red, 'Far then near yields red');
    CheckColorEq(FbGetPixel(Fb2, 32, 32), Red, 'Near then far yields red');
  Finally
    ZbFree(Zb2);
    ZbFree(Zb1);
    FbFree(Fb2);
    FbFree(Fb1);
End;
End;

Procedure TestHyperbolicInvZMidpoint;

Var 
  Fb: TFramebuffer;
  Zb: TZBuffer;
  V0, V1, V2: TScreenVertex;
  MidInvZ, Expected: Single;
Begin
  FbInit(Fb, 128, 64);
  ZbInit(Zb, 128, 64);
  Try
    FbClear(Fb, ColorRGB(0, 0, 0));
    V0 := MakeSV(10.0, 10.0, 1.0);
    V1 := MakeSV(90.0, 25.5, 1.0 / 9.0);
    V2 := MakeSV(10.0, 41.0, 1.0);
    FillTriangleFlatZ(Fb, Zb, V0, V1, V2, ColorRGB(200, 200, 200));

    MidInvZ := Zb.InvZ[25 * 128 + 50];
    Expected := (1.0 + 1.0 / 9.0) * 0.5;
    CheckFloatNear(MidInvZ, Expected, 0.01, 'Hyperbolic midpoint InvZ');
    Check(MidInvZ > 0.5, 'Hyperbolic 1/z > wrong linear 1/5 (0.2)');
  Finally
    ZbFree(Zb);
    FbFree(Fb);
End;
End;

Procedure TestIntersectingTriangles;

Var 
  Fb1, Fb2: TFramebuffer;
  Zb1, Zb2: TZBuffer;
  Bg, Red, Blue: TColor32;
  R0, R1, R2, B0, B1, B2: TScreenVertex;
  I, RedCount, BlueCount, Mismatches: Integer;
Begin
  Bg := ColorRGB(0, 0, 0);
  Red := ColorRGB(240, 40, 40);
  Blue := ColorRGB(40, 90, 240);

  R0 := MakeSV(10.0, 10.0, 0.5);
  R1 := MakeSV(70.0, 10.0, 0.125);
  R2 := MakeSV(10.0, 54.0, 0.5);

  B0 := MakeSV(10.0, 10.0, 0.125);
  B1 := MakeSV(70.0, 10.0, 0.5);
  B2 := MakeSV(70.0, 54.0, 0.5);

  FbInit(Fb1, 80, 64);
  FbInit(Fb2, 80, 64);
  ZbInit(Zb1, 80, 64);
  ZbInit(Zb2, 80, 64);
  Try
    FbClear(Fb1, Bg);
    FillTriangleFlatZ(Fb1, Zb1, R0, R1, R2, Red);
    FillTriangleFlatZ(Fb1, Zb1, B0, B1, B2, Blue);

    FbClear(Fb2, Bg);
    FillTriangleFlatZ(Fb2, Zb2, B0, B1, B2, Blue);
    FillTriangleFlatZ(Fb2, Zb2, R0, R1, R2, Red);

    RedCount := 0;
    BlueCount := 0;
    Mismatches := 0;
    For I := 0 To High(Fb1.Pixels) Do
      Begin
        If Fb1.Pixels[I] = Red Then
          Inc(RedCount)
        Else If Fb1.Pixels[I] = Blue Then
               Inc(BlueCount);
        If Fb1.Pixels[I] <> Fb2.Pixels[I] Then
          Inc(Mismatches);
      End;

    Check(RedCount > 100, 'Intersecting scene shows > 100 red pixels');
    Check(BlueCount > 100, 'Intersecting scene shows > 100 blue pixels');
    CheckIntEq(Mismatches, 0, 'Intersecting tris identical in any order');
  Finally
    ZbFree(Zb2);
    ZbFree(Zb1);
    FbFree(Fb2);
    FbFree(Fb1);
End;
End;

Procedure TestZBufferModule;

Var 
  Idx, IdIdx, I: Integer;
  FbCol, FbDepth: TFramebuffer;
  State: TModuleState;
  BgCol, Black, DPx: TColor32;
  NonBgCol, NonBlackDepth, NonGrayCount, DiffCount: Integer;
Begin
  RegisterZBufferModule;
  Check(
        FindModuleByNameOrId('05_zbuffer', Idx),
  '05_zbuffer found by name'
  );
  Check(
        FindModuleByNameOrId('5', IdIdx),
  '05_zbuffer found by id'
  );
  CheckIntEq(IdIdx, Idx, 'Name and id lookup match');

  BgCol := ColorRGB(12, 16, 24);
  Black := ColorRGB(0, 0, 0);
  FbInit(FbCol, 320, 240);
  FbInit(FbDepth, 320, 240);
  Try
    State := Default(TModuleState);
    State.TimeSec := 0.5;
    State.AltMode := False;
    RenderZBuffer(FbCol, State);

    State.AltMode := True;
    RenderZBuffer(FbDepth, State);

    NonBgCol := 0;
    NonBlackDepth := 0;
    NonGrayCount := 0;
    DiffCount := 0;
    For I := 0 To High(FbCol.Pixels) Do
      Begin
        If FbCol.Pixels[I] <> BgCol Then
          Inc(NonBgCol);
        DPx := FbDepth.Pixels[I];
        If DPx <> Black Then
          Inc(NonBlackDepth);
        If (ColorR(DPx) <> ColorG(DPx)) Or (ColorG(DPx) <> ColorB(DPx)) Then
          Inc(NonGrayCount);
        If FbCol.Pixels[I] <> DPx Then
          Inc(DiffCount);
      End;

    Check(NonBgCol > 1000, 'Z-buffer color mode renders > 1000 pixels');
    Check(NonBlackDepth > 1000, 'Depth grayscale renders > 1000 pixels');
    CheckIntEq(NonGrayCount, 0, 'Depth view contains only grayscale');
    Check(DiffCount > 0, 'AltMode switches color and grayscale depth');
  Finally
    FbFree(FbDepth);
    FbFree(FbCol);
End;
End;

Procedure TestZBufferSuite;
Begin
  RunTestGroup('zbuffer');
  TestZBufferBasics;
  TestZBufferGrayscale;
  TestOrderIndependence;
  TestHyperbolicInvZMidpoint;
  TestIntersectingTriangles;
  TestZBufferModule;
End;

End.
