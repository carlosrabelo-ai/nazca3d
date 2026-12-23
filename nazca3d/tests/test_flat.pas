
Unit test_flat;

{$MODE OBJFPC}{$H+}

Interface

Procedure TestFlatSuite;

Implementation

Uses 
framebuffer,
lighting,
math3d,
test_harness;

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

Procedure TestFlatSuite;
Begin
  RunTestGroup('flat');
  TestLambertLighting;
End;

End.
