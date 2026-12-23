
Unit window;

{$MODE OBJFPC}{$H+}

Interface

Uses 
framebuffer,
sdl2_min;

Type 
  TWindow = Record
    Win: PSDL_Window;
    Renderer: PSDL_Renderer;
    Tex: PSDL_Texture;
    Width: Integer;
    Height: Integer;
    Initialized: Boolean;
  End;

Function WinOpen(
                 out W: TWindow;
                 Width, Height: Integer;
                 Const Title: String;
                 out ErrMsg: String
): Boolean;
Procedure WinPresent(Var W: TWindow; Const Fb: TFramebuffer);
Procedure WinSetTitle(Var W: TWindow; Const Title: String);
Function WinPollEvent(out Ev: TSDLEvent): Boolean;
Function WinGetTicks: LongWord;
Procedure WinDelay(Ms: LongWord);
Procedure WinClose(Var W: TWindow);

Implementation

Function WinOpen(
                 out W: TWindow;
                 Width, Height: Integer;
                 Const Title: String;
                 out ErrMsg: String
): Boolean;

Var 
  CTitle: AnsiString;
Begin
  W.Win := Nil;
  W.Renderer := Nil;
  W.Tex := Nil;
  W.Width := 0;
  W.Height := 0;
  W.Initialized := False;
  ErrMsg := '';
  Result := False;

  If SDL_Init(SDL_INIT_VIDEO) <> 0 Then
    Begin
      ErrMsg := 'Error: SDL2 initialization failed: ' + String(SDL_GetError);
      Exit;
    End;
  W.Initialized := True;

  CTitle := AnsiString(Title);
  W.Win := SDL_CreateWindow(
           PAnsiChar(CTitle),
           LongInt(SDL_WINDOWPOS_CENTERED),
           LongInt(SDL_WINDOWPOS_CENTERED),
           Width,
           Height,
           SDL_WINDOW_SHOWN
           );
  If W.Win = Nil Then
    Begin
      ErrMsg := 'Error: SDL2 initialization failed: ' + String(SDL_GetError);
      WinClose(W);
      Exit;
    End;

  W.Renderer := SDL_CreateRenderer(
                W.Win,
                -1,
                SDL_RENDERER_ACCELERATED Or SDL_RENDERER_PRESENTVSYNC
                );
  If W.Renderer = Nil Then
    W.Renderer := SDL_CreateRenderer(W.Win, -1, SDL_RENDERER_SOFTWARE);
  If W.Renderer = Nil Then
    Begin
      ErrMsg := 'Error: SDL2 initialization failed: ' + String(SDL_GetError);
      WinClose(W);
      Exit;
    End;

  W.Tex := SDL_CreateTexture(
           W.Renderer,
           SDL_PIXELFORMAT_ARGB8888,
           SDL_TEXTUREACCESS_STREAMING,
           Width,
           Height
           );
  If W.Tex = Nil Then
    Begin
      ErrMsg := 'Error: SDL2 initialization failed: ' + String(SDL_GetError);
      WinClose(W);
      Exit;
    End;

  W.Width := Width;
  W.Height := Height;
  Result := True;
End;

Procedure WinPresent(Var W: TWindow; Const Fb: TFramebuffer);
Begin
  If (W.Renderer = Nil) Or (W.Tex = Nil) Then
    Exit;
  If (Fb.Width <= 0) Or (Fb.Height <= 0) Or
     (Length(Fb.Pixels) < Fb.Width * Fb.Height) Then
    Exit;

  SDL_UpdateTexture(W.Tex, Nil, @Fb.Pixels[0], Fb.Width * 4);
  SDL_RenderCopy(W.Renderer, W.Tex, Nil, Nil);
  SDL_RenderPresent(W.Renderer);
End;

Procedure WinSetTitle(Var W: TWindow; Const Title: String);

Var 
  CTitle: AnsiString;
Begin
  If W.Win = Nil Then
    Exit;
  CTitle := AnsiString(Title);
  SDL_SetWindowTitle(W.Win, PAnsiChar(CTitle));
End;

Function WinPollEvent(out Ev: TSDLEvent): Boolean;
Begin
  Ev := Default(TSDLEvent);
  Result := SDL_PollEvent(@Ev) <> 0;
End;

Function WinGetTicks: LongWord;
Begin
  Result := SDL_GetTicks;
End;

Procedure WinDelay(Ms: LongWord);
Begin
  SDL_Delay(Ms);
End;

Procedure WinClose(Var W: TWindow);
Begin
  If W.Tex <> Nil Then
    Begin
      SDL_DestroyTexture(W.Tex);
      W.Tex := Nil;
    End;
  If W.Renderer <> Nil Then
    Begin
      SDL_DestroyRenderer(W.Renderer);
      W.Renderer := Nil;
    End;
  If W.Win <> Nil Then
    Begin
      SDL_DestroyWindow(W.Win);
      W.Win := Nil;
    End;
  If W.Initialized Then
    Begin
      SDL_Quit;
      W.Initialized := False;
    End;
  W.Width := 0;
  W.Height := 0;
End;

End.
