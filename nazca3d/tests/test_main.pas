
Program test_main;

{$MODE OBJFPC}{$H+}

Uses 
test_cli,
test_framebuffer,
test_harness,
test_module_api;

Begin
  TestFramebufferSuite;
  TestCliSuite;
  TestModuleApiSuite;
  ReportSummary;
End.
