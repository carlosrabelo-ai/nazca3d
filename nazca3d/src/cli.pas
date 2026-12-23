
Unit cli;

{$MODE OBJFPC}{$H+}

Interface

Const 
  DEFAULT_WIDTH = 640;
  DEFAULT_HEIGHT = 480;
  MIN_WIDTH = 64;
  MAX_WIDTH = 3840;
  MIN_HEIGHT = 64;
  MAX_HEIGHT = 2160;

Type 
  TCliMode = (cmRun, cmHelp, cmVersion, cmList);

  TCliOptions = Record
    Mode: TCliMode;
    ModuleQuery: String;
    Width: Integer;
    Height: Integer;
    Headless: Boolean;
    Frames: Integer;
    FramesSet: Boolean;
    DumpPath: String;
  End;

Function ParseCliArgs(
                      Const Args: Array Of String;
                      out Opts: TCliOptions;
                      out ErrMsg: String
): Boolean;
Procedure PrintCliHelp;

Implementation

Uses 
SysUtils;

Function ParseStrictInt(Const S: String; out Value: Integer): Boolean;

Var 
  I, StartIdx: Integer;
  Acc: Int64;
  Neg: Boolean;
Begin
  Result := False;
  Value := 0;
  If Length(S) = 0 Then
    Exit;

  StartIdx := 1;
  Neg := False;
  If S[1] = '-' Then
    Begin
      Neg := True;
      StartIdx := 2;
    End
  Else If S[1] = '+' Then
         StartIdx := 2;

  If StartIdx > Length(S) Then
    Exit;

  Acc := 0;
  For I := StartIdx To Length(S) Do
    Begin
      If (S[I] < '0') Or (S[I] > '9') Then
        Exit;
      Acc := Acc * 10 + (Ord(S[I]) - Ord('0'));
      If Acc > Int64(High(Integer)) + 1 Then
        Exit;
    End;

  If Neg Then
    Acc := -Acc;
  If (Acc < Low(Integer)) Or (Acc > High(Integer)) Then
    Exit;

  Value := Integer(Acc);
  Result := True;
End;

Function ParseCliArgs(
                      Const Args: Array Of String;
                      out Opts: TCliOptions;
                      out ErrMsg: String
): Boolean;

Var 
  I, Val: Integer;
  Arg, NextArg: String;
Begin
  Opts.Mode := cmRun;
  Opts.ModuleQuery := '';
  Opts.Width := DEFAULT_WIDTH;
  Opts.Height := DEFAULT_HEIGHT;
  Opts.Headless := False;
  Opts.Frames := 0;
  Opts.FramesSet := False;
  Opts.DumpPath := '';
  ErrMsg := '';
  Result := False;

  I := Low(Args);
  While I <= High(Args) Do
    Begin
      Arg := Args[I];
      If (Arg = '--help') Or (Arg = '-h') Then
        Begin
          Opts.Mode := cmHelp;
          Result := True;
          Exit;
        End
      Else If (Arg = '--version') Or (Arg = '-v') Then
             Begin
               Opts.Mode := cmVersion;
               Result := True;
               Exit;
             End
      Else If Arg = '--list' Then
             Begin
               Opts.Mode := cmList;
               Result := True;
               Exit;
             End
      Else If Arg = '--headless' Then
             Begin
               Opts.Headless := True;
             End
      Else If (Arg = '--module') Or (Arg = '-m') Then
             Begin
               If I >= High(Args) Then
                 Begin
                   ErrMsg := 'Error: missing value for ' + Arg;
                   Exit;
                 End;
               Inc(I);
               Opts.ModuleQuery := Args[I];
             End
      Else If (Arg = '--width') Or (Arg = '-w') Then
             Begin
               If I >= High(Args) Then
                 Begin
                   ErrMsg := 'Error: missing value for ' + Arg;
                   Exit;
                 End;
               Inc(I);
               NextArg := Args[I];
               If Not ParseStrictInt(NextArg, Val) Then
                 Begin
                   ErrMsg := 'Error: invalid integer for ' + Arg + ': ' + NextArg;
                   Exit;
                 End;
               Opts.Width := Val;
             End
      Else If (Arg = '--height') Or (Arg = '-H') Then
             Begin
               If I >= High(Args) Then
                 Begin
                   ErrMsg := 'Error: missing value for ' + Arg;
                   Exit;
                 End;
               Inc(I);
               NextArg := Args[I];
               If Not ParseStrictInt(NextArg, Val) Then
                 Begin
                   ErrMsg := 'Error: invalid integer for ' + Arg + ': ' + NextArg;
                   Exit;
                 End;
               Opts.Height := Val;
             End
      Else If Arg = '--frames' Then
             Begin
               If I >= High(Args) Then
                 Begin
                   ErrMsg := 'Error: missing value for ' + Arg;
                   Exit;
                 End;
               Inc(I);
               NextArg := Args[I];
               If Not ParseStrictInt(NextArg, Val) Then
                 Begin
                   ErrMsg := 'Error: invalid integer for ' + Arg + ': ' + NextArg;
                   Exit;
                 End;
               If Val < 1 Then
                 Begin
                   ErrMsg := 'Error: invalid frame count: ' + NextArg + ' (expected >= 1)';
                   Exit;
                 End;
               Opts.Frames := Val;
               Opts.FramesSet := True;
             End
      Else If Arg = '--dump' Then
             Begin
               If I >= High(Args) Then
                 Begin
                   ErrMsg := 'Error: missing value for ' + Arg;
                   Exit;
                 End;
               Inc(I);
               Opts.DumpPath := Args[I];
             End
      Else If (Length(Arg) > 0) And (Arg[1] <> '-') And
              (Opts.ModuleQuery = '') Then
             Begin
               Opts.ModuleQuery := Arg;
             End
      Else
        Begin
          ErrMsg := 'Error: unknown option: ' + Arg;
          Exit;
        End;
      Inc(I);
    End;

  If (Opts.Width < MIN_WIDTH) Or (Opts.Width > MAX_WIDTH) Or
     (Opts.Height < MIN_HEIGHT) Or (Opts.Height > MAX_HEIGHT) Then
    Begin
      ErrMsg := 'Error: invalid resolution: ' + IntToStr(Opts.Width) + 'x' +
                IntToStr(Opts.Height) + ' (expected 64..3840 x 64..2160)';
      Exit;
    End;

  If Opts.Headless And (Not Opts.FramesSet) Then
    Opts.Frames := 1;

  Result := True;
End;

Procedure PrintCliHelp;
Begin
  WriteLn('nazca3d - software 3D rendering engine');
  WriteLn;
  WriteLn('Usage:');
  WriteLn('  nazca3d [module] [options]');
  WriteLn;
  WriteLn('Options:');
  WriteLn('  -h, --help                 Show this help message and exit');
  WriteLn('  -v, --version              Show version and exit');
  WriteLn('      --list                 List registered modules and exit');
  WriteLn('  -m, --module <name|id>     Select module by name or numeric ID');
  WriteLn('  -w, --width <N>            Framebuffer width (64..3840, default 640)');
  WriteLn('  -H, --height <N>           Framebuffer height (64..2160, default 480)');
  WriteLn('      --headless             Run without opening an SDL2 window');
  WriteLn('      --frames <N>           Number of frames to render (>= 1)');
  WriteLn('      --dump <path.ppm>      Write final rendered frame as binary P6 PPM');
End;

End.
