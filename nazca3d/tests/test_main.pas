
Program test_main;

{$MODE OBJFPC}{$H+}

Uses 
test_cli,
test_framebuffer,
test_harness,
test_math3d,
test_module_api;

Begin
  TestFramebufferSuite;
  TestCliSuite;
  TestModuleApiSuite;
  TestMath3dSuite;
  ReportSummary;
End.
