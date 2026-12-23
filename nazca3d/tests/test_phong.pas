
Unit test_phong;

{$MODE OBJFPC}{$H+}

Interface

Procedure TestPhongSuite;

Implementation

Uses 
framebuffer,
lighting,
math3d,
test_harness;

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

Procedure TestPhongSuite;
Begin
  RunTestGroup('phong');
  TestShadePhong;
End;

End.
