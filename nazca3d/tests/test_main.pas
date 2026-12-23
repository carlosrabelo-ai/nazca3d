
Program test_main;

{$MODE OBJFPC}{$H+}

Uses 
test_cli,
test_framebuffer,
test_harness;

Begin
  TestFramebufferSuite;
  TestCliSuite;
  ReportSummary;
End.
