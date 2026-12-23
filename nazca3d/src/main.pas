
Program nazca3d;

{$MODE OBJFPC}{$H+}

Uses 
mod_01_wireframe,
runner;

Var 
  Args: array Of String;
  I, Code: Integer;
Begin
  RegisterWireframeModule;
  Args := Nil;
  SetLength(Args, ParamCount);
  For I := 1 To ParamCount Do
    Args[I - 1] := ParamStr(I);

  Code := RunApp(Args);
  If Code <> 0 Then
    Halt(Code);
End.
