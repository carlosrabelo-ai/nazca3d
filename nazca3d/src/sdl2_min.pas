
Unit sdl2_min;

{$MODE OBJFPC}{$H+}
{$PACKRECORDS C}

Interface

Const 
  SDL2_LIB = 'SDL2';

  SDL_INIT_VIDEO = $00000020;

  SDL_WINDOWPOS_CENTERED = $2FFF0000;
  SDL_WINDOW_SHOWN = $00000004;

  SDL_RENDERER_SOFTWARE = $00000001;
  SDL_RENDERER_ACCELERATED = $00000002;
  SDL_RENDERER_PRESENTVSYNC = $00000004;

  SDL_PIXELFORMAT_ARGB8888 = $16362004;
  SDL_TEXTUREACCESS_STREAMING = 1;

  SDL_QUITEV = $100;
  SDL_KEYDOWN = $300;
  SDL_KEYUP = $301;

  SDLK_RETURN = 13;
  SDLK_ESCAPE = 27;
  SDLK_SPACE = 32;
  SDLK_0 = 48;
  SDLK_1 = 49;
  SDLK_2 = 50;
  SDLK_3 = 51;
  SDLK_4 = 52;
  SDLK_5 = 53;
  SDLK_6 = 54;
  SDLK_7 = 55;
  SDLK_8 = 56;
  SDLK_9 = 57;
  SDLK_LEFTBRACKET = 91;
  SDLK_RIGHTBRACKET = 93;
  SDLK_a = 97;
  SDLK_d = 100;
  SDLK_q = 113;
  SDLK_s = 115;
  SDLK_t = 116;
  SDLK_w = 119;
  SDLK_F12 = $40000045;
  SDLK_RIGHT = $4000004F;
  SDLK_LEFT = $40000050;
  SDLK_DOWN = $40000051;
  SDLK_UP = $40000052;

Type 
  TSDLKeycode = LongInt;
  PSDL_Window = Pointer;
  PSDL_Renderer = Pointer;
  PSDL_Texture = Pointer;

  TSDLKeysym = Record
    Scancode: LongInt;
    Sym: TSDLKeycode;
    Mod_: Word;
    Unused: LongWord;
  End;

  TSDLKeyboardEvent = Record
    Type_: LongWord;
    Timestamp: LongWord;
    WindowID: LongWord;
    State: Byte;
    Repeat_: Byte;
    Padding2: Byte;
    Padding3: Byte;
    Keysym: TSDLKeysym;
  End;

  TSDLEvent = Record
    Case Integer Of 
      0: (Type_: LongWord);
      1: (Key: TSDLKeyboardEvent);
      2: (Padding: Array[0..55] Of Byte);
  End;
  PSDL_Event = ^TSDLEvent;

Function SDL_Init(Flags: LongWord): LongInt;
cdecl;
external SDL2_LIB;
Procedure SDL_Quit;
cdecl;
external SDL2_LIB;
Function SDL_GetError: PAnsiChar;
cdecl;
external SDL2_LIB;

Function SDL_CreateWindow(
                          Title: PAnsiChar;
                          X, Y, W, H: LongInt;
                          Flags: LongWord
): PSDL_Window;
cdecl;
external SDL2_LIB;
Procedure SDL_DestroyWindow(Window: PSDL_Window);
cdecl;
external SDL2_LIB;
Procedure SDL_SetWindowTitle(Window: PSDL_Window; Title: PAnsiChar);
cdecl;
external SDL2_LIB;

Function SDL_CreateRenderer(
                            Window: PSDL_Window;
                            Index: LongInt;
                            Flags: LongWord
): PSDL_Renderer;
cdecl;
external SDL2_LIB;
Procedure SDL_DestroyRenderer(Renderer: PSDL_Renderer);
cdecl;
external SDL2_LIB;

Function SDL_CreateTexture(
                           Renderer: PSDL_Renderer;
                           Format: LongWord;
                           Access, W, H: LongInt
): PSDL_Texture;
cdecl;
external SDL2_LIB;
Procedure SDL_DestroyTexture(Texture: PSDL_Texture);
cdecl;
external SDL2_LIB;
Function SDL_UpdateTexture(
                           Texture: PSDL_Texture;
                           Rect: Pointer;
                           Pixels: Pointer;
                           Pitch: LongInt
): LongInt;
cdecl;
external SDL2_LIB;

Function SDL_RenderCopy(
                        Renderer: PSDL_Renderer;
                        Texture: PSDL_Texture;
                        SrcRect, DstRect: Pointer
): LongInt;
cdecl;
external SDL2_LIB;
Procedure SDL_RenderPresent(Renderer: PSDL_Renderer);
cdecl;
external SDL2_LIB;

Function SDL_PollEvent(Event: PSDL_Event): LongInt;
cdecl;
external SDL2_LIB;
Function SDL_GetTicks: LongWord;
cdecl;
external SDL2_LIB;
Procedure SDL_Delay(Ms: LongWord);
cdecl;
external SDL2_LIB;

Implementation

End.
