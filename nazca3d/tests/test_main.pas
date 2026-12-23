
Program test_main;

{$MODE OBJFPC}{$H+}

Uses 
test_cli,
test_clip3d,
test_fixed16,
test_flat,
test_framebuffer,
test_gouraud,
test_harness,
test_math3d,
test_mesh,
test_module_api,
test_painters,
test_phong,
test_raster2d,
test_raycasting,
test_texture,
test_wireframe,
test_zbuffer;

Begin
  TestFramebufferSuite;
  TestCliSuite;
  TestModuleApiSuite;
  TestMath3dSuite;
  TestRaster2dSuite;
  TestMeshSuite;
  TestWireframeSuite;
  TestClip3dSuite;
  TestPaintersSuite;
  TestFlatSuite;
  TestZBufferSuite;
  TestGouraudSuite;
  TestTextureSuite;
  TestPhongSuite;
  TestRaycastingSuite;
  TestFixed16Suite;
  ReportSummary;
End.
