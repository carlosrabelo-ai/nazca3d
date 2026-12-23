program nazca3d;

{$MODE OBJFPC}{$H+}

uses
  framebuffer,
  ppm,
  SysUtils;

const
  APP_VERSION = 'nazca3d 0.1.0';
  DEFAULT_WIDTH = 640;
  DEFAULT_HEIGHT = 480;

procedure PrintUsage;
begin
  WriteLn('nazca3d - software 3D rendering engine');
  WriteLn;
  WriteLn('Usage:');
  WriteLn('  nazca3d [options]');
  WriteLn;
  WriteLn('Options:');
  WriteLn('  -h, --help         Show this help message and exit');
  WriteLn('  -v, --version      Show version and exit');
  WriteLn('      --dump <path>  Render test card (640x480) to a P6 PPM file');
end;

procedure RunBootstrap;
var
  I: Integer;
  Arg, DumpPath, ErrMsg: String;
  DoDump: Boolean;
  Fb: TFramebuffer;
begin
  if ParamCount = 0 then
  begin
    WriteLn(APP_VERSION, ' - run with --help for usage');
    Exit;
  end;

  DoDump := False;
  DumpPath := '';
  I := 1;
  while I <= ParamCount do
  begin
    Arg := ParamStr(I);
    if (Arg = '--help') or (Arg = '-h') then
    begin
      PrintUsage;
      Exit;
    end
    else if (Arg = '--version') or (Arg = '-v') then
    begin
      WriteLn(APP_VERSION);
      Exit;
    end
    else if Arg = '--dump' then
    begin
      if I >= ParamCount then
      begin
        WriteLn(StdErr, 'Error: missing value for --dump');
        Halt(1);
      end;
      Inc(I);
      DumpPath := ParamStr(I);
      DoDump := True;
    end
    else
    begin
      WriteLn(StdErr, 'Error: unknown option: ', Arg);
      Halt(1);
    end;
    Inc(I);
  end;

  if DoDump then
  begin
    FbInit(Fb, DEFAULT_WIDTH, DEFAULT_HEIGHT);
    try
      FbRenderTestCard(Fb);
      if not PpmWriteFile(Fb, DumpPath, ErrMsg) then
      begin
        WriteLn(StdErr, ErrMsg);
        Halt(1);
      end;
    finally
      FbFree(Fb);
    end;
  end;
end;

begin
  RunBootstrap;
end.
