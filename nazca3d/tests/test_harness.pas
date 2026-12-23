
Unit test_harness;

{$MODE OBJFPC}{$H+}

Interface

Uses 
framebuffer;

Procedure RunTestGroup(Const Name: String);
Procedure Check(Cond: Boolean; Const Msg: String);
Procedure CheckIntEq(Actual, Expected: Int64; Const Msg: String);
Procedure CheckFloatNear(Actual, Expected, Eps: Double; Const Msg: String);
Procedure CheckColorEq(Actual, Expected: TColor32; Const Msg: String);
Procedure ReportSummary;

Implementation

Uses 
SysUtils;

Var 
  PassedCount: Integer = 0;
  FailedCount: Integer = 0;

Procedure RunTestGroup(Const Name: String);
Begin
  WriteLn('[group] ', Name);
End;

Procedure Check(Cond: Boolean; Const Msg: String);
Begin
  If Cond Then
    Inc(PassedCount)
  Else
    Begin
      Inc(FailedCount);
      WriteLn('FAIL: ', Msg);
    End;
End;

Procedure CheckIntEq(Actual, Expected: Int64; Const Msg: String);
Begin
  If Actual = Expected Then
    Inc(PassedCount)
  Else
    Begin
      Inc(FailedCount);
      WriteLn('FAIL: ', Msg, ' (actual=', Actual, ', expected=', Expected, ')');
    End;
End;

Procedure CheckFloatNear(Actual, Expected, Eps: Double; Const Msg: String);
Begin
  If Abs(Actual - Expected) <= Eps Then
    Inc(PassedCount)
  Else
    Begin
      Inc(FailedCount);
      WriteLn('FAIL: ', Msg, ' (actual=', FormatFloat('0.######', Actual),
      ', expected=', FormatFloat('0.######', Expected),
      ', eps=', FormatFloat('0.######', Eps), ')');
    End;
End;

Procedure CheckColorEq(Actual, Expected: TColor32; Const Msg: String);
Begin
  If Actual = Expected Then
    Inc(PassedCount)
  Else
    Begin
      Inc(FailedCount);
      WriteLn('FAIL: ', Msg, ' (actual=$', IntToHex(Actual, 8),
      ', expected=$', IntToHex(Expected, 8), ')');
    End;
End;

Procedure ReportSummary;
Begin
  WriteLn(PassedCount, ' passed, ', FailedCount, ' failed');
  If FailedCount > 0 Then
    Halt(1);
End;

End.
