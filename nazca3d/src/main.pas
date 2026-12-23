
Program nazca3d;

{$MODE OBJFPC}{$H+}

Uses 
framebuffer,
ppm,
SysUtils;

Const 
  APP_VERSION = 'nazca3d 0.1.0';
  DEFAULT_WIDTH = 640;
  DEFAULT_HEIGHT = 480;

Procedure PrintUsage;
Begin
  WriteLn('nazca3d - software 3D rendering engine');
  WriteLn;
  WriteLn('Usage:');
  WriteLn('  nazca3d [options]');
  WriteLn;
  WriteLn('Options:');
  WriteLn('  -h, --help         Show this help message and exit');
  WriteLn('  -v, --version      Show version and exit');
  WriteLn('      --dump <path>  Render test card (640x480) to a P6 PPM file');
End;

Procedure RunBootstrap;

Var 
  I: Integer;
  Arg, DumpPath, ErrMsg: String;
  DoDump: Boolean;
  Fb: TFramebuffer;
Begin
  If ParamCount = 0 Then
    Begin
      WriteLn(APP_VERSION, ' - run with --help for usage');
      Exit;
    End;

  DoDump := False;
  DumpPath := '';
  I := 1;
  While I <= ParamCount Do
    Begin
      Arg := ParamStr(I);
      If (Arg = '--help') Or (Arg = '-h') Then
        Begin
          PrintUsage;
          Exit;
        End
      Else If (Arg = '--version') Or (Arg = '-v') Then
             Begin
               WriteLn(APP_VERSION);
               Exit;
             End
      Else If Arg = '--dump' Then
             Begin
               If I >= ParamCount Then
                 Begin
                   WriteLn(StdErr, 'Error: missing value for --dump');
                   Halt(1);
                 End;
               Inc(I);
               DumpPath := ParamStr(I);
               DoDump := True;
             End
      Else
        Begin
          WriteLn(StdErr, 'Error: unknown option: ', Arg);
          Halt(1);
        End;
      Inc(I);
    End;

  If DoDump Then
    Begin
      FbInit(Fb, DEFAULT_WIDTH, DEFAULT_HEIGHT);
      Try
        FbRenderTestCard(Fb);
        If Not PpmWriteFile(Fb, DumpPath, ErrMsg) Then
          Begin
            WriteLn(StdErr, ErrMsg);
            Halt(1);
          End;
      Finally
        FbFree(Fb);
    End;
End;
End;

Begin
  RunBootstrap;
End.
