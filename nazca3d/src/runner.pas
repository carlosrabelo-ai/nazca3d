
Unit runner;

{$MODE OBJFPC}{$H+}

Interface

Uses 
cli;

Const 
  APP_VERSION = 'nazca3d 0.1.0';

Procedure PrintModuleList;
Function RunHeadless(Const Opts: TCliOptions; ModIdx: Integer): Integer;
Function RunInteractive(Const Opts: TCliOptions; ModIdx: Integer): Integer;
Function RunApp(Const Args: Array Of String): Integer;

Implementation

Uses 
framebuffer,
module_api,
ppm,
sdl2_min,
SysUtils,
window;

Procedure PrintModuleList;

Var 
  I: Integer;
  Desc: TModuleDesc;
Begin
  For I := 0 To GetModuleCount - 1 Do
    Begin
      Desc := GetModuleByIndex(I);
      WriteLn(Desc.Id, #9, Desc.Name, #9, Desc.Title);
    End;
End;

Procedure ResetState(out State: TModuleState);
Begin
  State := Default(TModuleState);
  State.Dt := 1.0 / 60.0;
End;

Function RunHeadless(Const Opts: TCliOptions; ModIdx: Integer): Integer;

Var 
  Fb: TFramebuffer;
  State: TModuleState;
  Desc: TModuleDesc;
  I: Integer;
  ErrMsg: String;
Begin
  Result := 0;
  Desc := GetModuleByIndex(ModIdx);
  ResetState(State);
  FbInit(Fb, Opts.Width, Opts.Height);
  Try
    For I := 0 To Opts.Frames - 1 Do
      Begin
        State.FrameIndex := I;
        State.TimeSec := State.TimeSec + State.Dt;
        Desc.Render(Fb, State);
      End;
    If Opts.DumpPath <> '' Then
      Begin
        If Not PpmWriteFile(Fb, Opts.DumpPath, ErrMsg) Then
          Begin
            WriteLn(StdErr, ErrMsg);
            Result := 1;
          End;
      End;
  Finally
    FbFree(Fb);
End;
End;

Procedure UpdateInputKey(Var Input: TInputState; Key: TSDLKeycode; Down: Boolean);
Begin
  Case Key Of 
    SDLK_w: Input.KeyW := Down;
    SDLK_a: Input.KeyA := Down;
    SDLK_s: Input.KeyS := Down;
    SDLK_d: Input.KeyD := Down;
    SDLK_LEFT: Input.KeyLeft := Down;
    SDLK_RIGHT: Input.KeyRight := Down;
    SDLK_UP: Input.KeyUp := Down;
    SDLK_DOWN: Input.KeyDown := Down;
  End;
End;

Procedure SelectModuleByKey(
                            Key: TSDLKeycode;
                            Var ModIdx: Integer;
                            Var State: TModuleState;
                            Var Win: TWindow
);

Var 
  TargetId, FoundIdx: Integer;
  Desc: TModuleDesc;
Begin
  If (Key >= SDLK_1) And (Key <= SDLK_9) Then
    TargetId := Key - SDLK_0
  Else If Key = SDLK_0 Then
         TargetId := 10
  Else
    Exit;

  If FindModuleByNameOrId(IntToStr(TargetId), FoundIdx) Then
    Begin
      ModIdx := FoundIdx;
      State.AltMode := False;
      Desc := GetModuleByIndex(ModIdx);
      WinSetTitle(Win, 'nazca3d - ' + Desc.Name);
    End;
End;

Function RunInteractive(Const Opts: TCliOptions; ModIdx: Integer): Integer;

Var 
  Win: TWindow;
  Fb: TFramebuffer;
  State: TModuleState;
  Desc: TModuleDesc;
  Ev: TSDLEvent;
  Running, IsDown: Boolean;
  ErrMsg, DumpFile: String;
  LastTick, CurTick, FpsStartTick, FpsFrames, ElapsedMs: LongWord;
  FrameCount, Count, FpsVal: Integer;
Begin
  Result := 0;
  Desc := GetModuleByIndex(ModIdx);
  If Not WinOpen(Win, Opts.Width, Opts.Height,
     'nazca3d - ' + Desc.Name, ErrMsg) Then
    Begin
      WriteLn(StdErr, ErrMsg);
      Result := 1;
      Exit;
    End;

  ResetState(State);
  FbInit(Fb, Opts.Width, Opts.Height);
  Try
    Running := True;
    LastTick := WinGetTicks;
    FpsStartTick := LastTick;
    FpsFrames := 0;
    FrameCount := 0;

    While Running Do
      Begin
        While WinPollEvent(Ev) Do
          Begin
            If Ev.Type_ = SDL_QUITEV Then
              Running := False
            Else If (Ev.Type_ = SDL_KEYDOWN) Or (Ev.Type_ = SDL_KEYUP) Then
                   Begin
                     IsDown := Ev.Type_ = SDL_KEYDOWN;
                     UpdateInputKey(State.Input, Ev.Key.Keysym.Sym, IsDown);
                     If IsDown And (Ev.Key.Repeat_ = 0) Then
                       Begin
                         Case Ev.Key.Keysym.Sym Of 
                           SDLK_ESCAPE, SDLK_q:
                                                Running := False;
                           SDLK_SPACE:
                                       State.Paused := Not State.Paused;
                           SDLK_t:
                                   State.AltMode := Not State.AltMode;
                           SDLK_LEFTBRACKET:
                                             Begin
                                               Count := GetModuleCount;
                                               If Count > 0 Then
                                                 Begin
                                                   ModIdx := (ModIdx + Count - 1) Mod Count;
                                                   State.AltMode := False;
                                                   Desc := GetModuleByIndex(ModIdx);
                                                   WinSetTitle(Win, 'nazca3d - ' + Desc.Name);
                                                 End;
                                             End;
                           SDLK_RIGHTBRACKET:
                                              Begin
                                                Count := GetModuleCount;
                                                If Count > 0 Then
                                                  Begin
                                                    ModIdx := (ModIdx + 1) Mod Count;
                                                    State.AltMode := False;
                                                    Desc := GetModuleByIndex(ModIdx);
                                                    WinSetTitle(Win, 'nazca3d - ' + Desc.Name);
                                                  End;
                                              End;
                           SDLK_F12:
                                     Begin
                                       Desc := GetModuleByIndex(ModIdx);
                                       DumpFile := 'nazca3d_' + Desc.Name + '.ppm';
                                       If Not PpmWriteFile(Fb, DumpFile, ErrMsg) Then
                                         WriteLn(StdErr, ErrMsg);
                                     End;
                           SDLK_0..SDLK_9:
                                           Begin
                                             SelectModuleByKey(Ev.Key.Keysym.Sym, ModIdx, State, Win
                                             );
                                             Desc := GetModuleByIndex(ModIdx);
                                           End;
                         End;
                       End;
                   End;
          End;

        If Not Running Then
          Break;

        CurTick := WinGetTicks;
        ElapsedMs := CurTick - LastTick;
        LastTick := CurTick;
        If ElapsedMs > 100 Then
          ElapsedMs := 100;
        State.Dt := ElapsedMs / 1000.0;
        If Not State.Paused Then
          State.TimeSec := State.TimeSec + State.Dt;
        State.FrameIndex := FrameCount;

        Desc := GetModuleByIndex(ModIdx);
        Desc.Render(Fb, State);
        WinPresent(Win, Fb);

        Inc(FrameCount);
        Inc(FpsFrames);
        If CurTick - FpsStartTick >= 1000 Then
          Begin
            FpsVal := Integer((FpsFrames * 1000) Div (CurTick - FpsStartTick));
            WinSetTitle(Win, 'nazca3d - ' + Desc.Name + ' | ' +
                        IntToStr(FpsVal) + ' FPS');
            FpsStartTick := CurTick;
            FpsFrames := 0;
          End;

        If Opts.FramesSet And (FrameCount >= Opts.Frames) Then
          Running := False;
      End;

    If Opts.DumpPath <> '' Then
      Begin
        If Not PpmWriteFile(Fb, Opts.DumpPath, ErrMsg) Then
          Begin
            WriteLn(StdErr, ErrMsg);
            Result := 1;
          End;
      End;
  Finally
    FbFree(Fb);
    WinClose(Win);
End;
End;

Function RunApp(Const Args: Array Of String): Integer;

Var 
  Opts: TCliOptions;
  ErrMsg: String;
  ModIdx: Integer;
Begin
  Result := 0;
  If Not ParseCliArgs(Args, Opts, ErrMsg) Then
    Begin
      WriteLn(StdErr, ErrMsg);
      Result := 1;
      Exit;
    End;

  Case Opts.Mode Of 
    cmHelp:
            PrintCliHelp;
    cmVersion:
               WriteLn(APP_VERSION);
    cmList:
            PrintModuleList;
    cmRun:
           Begin
             If Opts.ModuleQuery = '' Then
               ModIdx := GetDefaultModuleIndex
             Else If Not FindModuleByNameOrId(Opts.ModuleQuery, ModIdx) Then
                    Begin
                      WriteLn(StdErr, 'Error: unknown module: ', Opts.ModuleQuery);
                      Result := 1;
                      Exit;
                    End;

             If ModIdx < 0 Then
               Begin
                 WriteLn(StdErr, 'Error: unknown module: ', Opts.ModuleQuery);
                 Result := 1;
                 Exit;
               End;

             If Opts.Headless Then
               Result := RunHeadless(Opts, ModIdx)
             Else
               Result := RunInteractive(Opts, ModIdx);
           End;
  End;
End;

End.
