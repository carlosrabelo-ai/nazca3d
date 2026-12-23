
Program test_main;

{$MODE OBJFPC}{$H+}

Uses 
test_cli,
test_framebuffer,
test_harness,
test_math3d,
test_mesh,
test_module_api,
test_raster2d,
test_wireframe;

Begin
  TestFramebufferSuite;
  TestCliSuite;
  TestModuleApiSuite;
  TestMath3dSuite;
  TestRaster2dSuite;
  TestMeshSuite;
  TestWireframeSuite;
  ReportSummary;
End.
