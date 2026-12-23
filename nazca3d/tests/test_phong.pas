
Unit test_phong;

{$MODE OBJFPC}{$H+}

Interface

Procedure TestPhongSuite;

Implementation

Uses 
framebuffer,
lighting,
math3d,
mod_08_phong_shading,
module_api,
raster_gouraud,
raster_phong,
raster_z,
test_harness,
zbuffer;

Procedure TestShadePhong;

Var 
  Light: TDirectionalLight;
  Mat, M8, M32, M128: TPhongMaterial;
  PeakCol, OffCol, DarkCol, C8, C32, C128: TColor32;
  Pos, CamPos, Normal, OffNormal: TVec3;
Begin
  Pos := Vec3(0.0, 0.0, 0.0);
  CamPos := Vec3(0.0, 0.0, -5.0);
  Normal := Vec3(0.0, 0.0, -1.0);
  Light := MakeDirectionalLight(
           Vec3(0.0, 0.0, -1.0), 0.14, 0.72, ColorRGB(255, 255, 255)
           );
  Mat := MakePhongMaterial(
         ColorRGB(100, 120, 200), ColorRGB(255, 255, 255), 0.1, 0.5, 0.8, 32.0
         );

  PeakCol := ShadePhong(Pos, Normal, CamPos, Light, Mat);
  OffNormal := Vec3Normalize(Vec3(0.32, 0.0, -1.0));
  OffCol := ShadePhong(Pos, OffNormal, CamPos, Light, Mat);
  Check(ColorR(PeakCol) > ColorR(OffCol), 'Specular peak brighter than off');

  DarkCol := ShadePhong(Pos, Vec3(0.0, 0.0, 1.0), CamPos, Light, Mat);
  CheckColorEq(
               DarkCol, ColorRGB(10, 12, 20), 'Dark side yields exact Ka * BaseColor'
  );

  M8 := MakePhongMaterial(
        ColorRGB(0, 0, 0), ColorRGB(255, 255, 255), 0.0, 0.0, 1.0, 8.0
        );
  M32 := M8;
  M32.Shininess := 32.0;
  M128 := M8;
  M128.Shininess := 128.0;

  { Half-angle offset gives RdotV ~ 0.90: 110 > 9 > 0 }
  OffNormal := Vec3Normalize(Vec3(0.22361, 0.0, -0.97468));
  C8 := ShadePhong(Pos, OffNormal, CamPos, Light, M8);
  C32 := ShadePhong(Pos, OffNormal, CamPos, Light, M32);
  C128 := ShadePhong(Pos, OffNormal, CamPos, Light, M128);
  Check(ColorR(C8) > ColorR(C32), 'Shininess 8 brighter than 32 off-peak');
  Check(ColorR(C32) > ColorR(C128), 'Shininess 32 brighter than 128 off-peak');
End;

Procedure SetCornerColor(
                         Var SV: TScreenVertex;
                         Const CamPos: TVec3;
                         Const Light: TDirectionalLight;
                         Const Mat: TPhongMaterial
);

Var 
  C: TColor32;
Begin
  C := ShadePhong(
       Vec3(SV.WX, SV.WY, SV.WZ),
       Vec3(SV.NX, SV.NY, SV.NZ),
       CamPos, Light, Mat
       );
  SV.R := ColorR(C);
  SV.G := ColorG(C);
  SV.B := ColorB(C);
End;

Procedure TestCentroidHighlightVsGouraud;

Var 
  FbP, FbG: TFramebuffer;
  ZbP, ZbG: TZBuffer;
  V0, V1, V2: TScreenVertex;
  CamPos: TVec3;
  Light: TDirectionalLight;
  Mat: TPhongMaterial;
  N0, N1, N2: TVec3;
  CP, CG: TColor32;
Begin
  CamPos := Vec3(0.0, 0.0, -5.0);
  Light := MakeDirectionalLight(
           Vec3(0.0, 0.0, -1.0), 0.1, 0.3, ColorRGB(255, 255, 255)
           );
  Mat := MakePhongMaterial(
         ColorRGB(80, 100, 140), ColorRGB(255, 255, 255), 0.1, 0.25, 0.95, 64.0
         );

  N0 := Vec3Normalize(Vec3(0.0, 0.9, -0.45));
  N1 := Vec3Normalize(Vec3(0.8, -0.45, -0.45));
  N2 := Vec3Normalize(Vec3(-0.8, -0.45, -0.45));

  V0 := Default(TScreenVertex);
  V0.X := 64.0;
  V0.Y := 10.0;
  V0.InvZ := 0.25;
  V0.NX := N0.X;
  V0.NY := N0.Y;
  V0.NZ := N0.Z;
  SetCornerColor(V0, CamPos, Light, Mat);

  V1 := Default(TScreenVertex);
  V1.X := 118.0;
  V1.Y := 104.0;
  V1.InvZ := 0.25;
  V1.NX := N1.X;
  V1.NY := N1.Y;
  V1.NZ := N1.Z;
  SetCornerColor(V1, CamPos, Light, Mat);

  V2 := Default(TScreenVertex);
  V2.X := 10.0;
  V2.Y := 104.0;
  V2.InvZ := 0.25;
  V2.NX := N2.X;
  V2.NY := N2.Y;
  V2.NZ := N2.Z;
  SetCornerColor(V2, CamPos, Light, Mat);

  FbInit(FbP, 128, 128);
  FbInit(FbG, 128, 128);
  ZbInit(ZbP, 128, 128);
  ZbInit(ZbG, 128, 128);
  Try
    FbClear(FbP, ColorRGB(0, 0, 0));
    FbClear(FbG, ColorRGB(0, 0, 0));
    FillTrianglePhongZ(FbP, ZbP, V0, V1, V2, CamPos, Light, Mat);
    FillTriangleGouraudZ(FbG, ZbG, V0, V1, V2);

    CP := FbGetPixel(FbP, 64, 72);
    CG := FbGetPixel(FbG, 64, 72);
    Check(
          ColorR(CP) > ColorR(CG) + 100,
    'Phong captures centroid specular peak missed by Gouraud'
    );
  Finally
    ZbFree(ZbG);
    ZbFree(ZbP);
    FbFree(FbG);
    FbFree(FbP);
End;
End;

Procedure TestPhongModule;

Var 
  Idx, IdIdx, I, NonBg, DiffCount: Integer;
  FbPhong, FbGouraud: TFramebuffer;
  State: TModuleState;
  BgCol: TColor32;
Begin
  RegisterPhongModule;
  Check(
        FindModuleByNameOrId('08_phong_shading', Idx),
  '08_phong_shading found by name'
  );
  Check(
        FindModuleByNameOrId('8', IdIdx),
  '08_phong_shading found by id'
  );
  CheckIntEq(IdIdx, Idx, 'Name and id lookup match');

  BgCol := ColorRGB(10, 14, 22);
  FbInit(FbPhong, 320, 240);
  FbInit(FbGouraud, 320, 240);
  Try
    State := Default(TModuleState);
    State.TimeSec := 0.5;
    State.AltMode := False;
    RenderPhong(FbPhong, State);

    State.AltMode := True;
    RenderPhong(FbGouraud, State);

    NonBg := 0;
    DiffCount := 0;
    For I := 0 To High(FbPhong.Pixels) Do
      Begin
        If FbPhong.Pixels[I] <> BgCol Then
          Inc(NonBg);
        If FbPhong.Pixels[I] <> FbGouraud.Pixels[I] Then
          Inc(DiffCount);
      End;

    Check(NonBg > 2000, 'Phong renders > 2000 pixels');
    Check(DiffCount > 500, 'Phong differs from Gouraud mode');
  Finally
    FbFree(FbGouraud);
    FbFree(FbPhong);
End;
End;

Procedure TestPhongSuite;
Begin
  RunTestGroup('phong');
  TestShadePhong;
  TestCentroidHighlightVsGouraud;
  TestPhongModule;
End;

End.
