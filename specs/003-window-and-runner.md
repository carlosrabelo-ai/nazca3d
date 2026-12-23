# 003 — Window and runner

- Status: `done`
- Depends on: `001`, `002`

## Goal

Add the full CLI option parser, module registry, minimal SDL2 `ARGB8888` window/blit layer, and headless/interactive runner so any registered module can execute interactively in a window or deterministically to a P6 PPM file.

## Invariants

From [000-constitution.md](000-constitution.md):

- SDL2 is imported strictly by `nazca3d/src/sdl2_min.pas` and `nazca3d/src/window.pas`. No domain unit or module imports SDL2.
- Zero SDL2 2D drawing primitives (`SDL_RenderDraw*`, `SDL_RenderFill*`) and zero hardware 3D APIs (OpenGL/Vulkan/DirectX) may be bound or called.
- `SDL_PIXELFORMAT_ARGB8888 = $16362004`; framebuffer texture pitch is `Fb.Width * 4`.
- Resolution bounds: `Width in [64..3840]`, `Height in [64..2160]`, default `640 x 480`.
- Headless mode runs with fixed deterministic time step `dt = 1.0 / 60.0` per frame and never calls `SDL_Init`.
- Exact error strings written to `StdErr` with exit code `1`.

## Behavior

### CLI Option Parser (`nazca3d/src/cli.pas`)

```pascal
type
  TCliMode = (cmRun, cmHelp, cmVersion, cmList);

  TCliOptions = record
    Mode: TCliMode;
    ModuleQuery: String;     { empty = default module }
    Width: Integer;          { default 640 }
    Height: Integer;         { default 480 }
    Headless: Boolean;       { default False }
    Frames: Integer;         { 0 = unlimited in interactive; becomes 1 in headless if omitted }
    FramesSet: Boolean;
    DumpPath: String;        { empty = no dump }
  end;

function ParseCliArgs(const Args: array of String; out Opts: TCliOptions; out ErrMsg: String): Boolean;
procedure PrintCliHelp;
```

Parsing rules and exact errors:

- `--help` / `-h` sets `Mode := cmHelp` (short-circuits cleanly).
- `--version` / `-v` sets `Mode := cmVersion`.
- `--list` sets `Mode := cmList`.
- `--module` / `-m <val>`: sets `ModuleQuery := val`.
- `--width` / `-w <val>`: parses strict base-10 integer.
- `--height` / `-H <val>`: parses strict base-10 integer.
- `--headless`: sets `Headless := True`.
- `--frames <val>`: parses strict base-10 integer; if `< 1`, returns `False` with `Error: invalid frame count: <val> (expected >= 1)`.
- `--dump <path>`: sets `DumpPath := path`.
- Missing value after a flag expecting one: `Error: missing value for <flag>`.
- Non-integer value for `--width`, `--height`, or `--frames`: `Error: invalid integer for <flag>: <val>`.
- Out-of-bounds resolution after parsing all args: `Error: invalid resolution: <W>x<H> (expected 64..3840 x 64..2160)`.
- A single positional argument (`<name|id>`) sets `ModuleQuery` when `--module` / `-m` has not already been provided; any extra positional argument or unknown flag returns `Error: unknown option: <arg>`.
- If `Headless` is `True` and `FramesSet` is `False`, set `Frames := 1`.

### Module Registry (`nazca3d/src/module_api.pas`)

```pascal
type
  TInputState = record
    KeyW, KeyA, KeyS, KeyD: Boolean;
    KeyLeft, KeyRight, KeyUp, KeyDown: Boolean;
  end;

  TModuleState = record
    TimeSec: Double;
    Dt: Double;
    FrameIndex: Integer;
    Paused: Boolean;
    AltMode: Boolean;
    SubMode: Boolean;
    Input: TInputState;
  end;

  TModuleRenderProc = procedure(var Fb: TFramebuffer; var State: TModuleState);

  TModuleDesc = record
    Id: Integer;         { 0 = testcard, 1..10 = tutorial modules }
    Name: String;        { e.g. '01_wireframe' }
    Title: String;       { human-readable title }
    Summary: String;     { one-line description }
    Render: TModuleRenderProc;
  end;

procedure RegisterModule(const Desc: TModuleDesc);
procedure UnregisterModuleById(Id: Integer);
function GetModuleCount: Integer;
function GetModuleByIndex(Idx: Integer): TModuleDesc;
function FindModuleByNameOrId(const Query: String; out Idx: Integer): Boolean;
function GetDefaultModuleIndex: Integer;
```

- Built-in module registered in `initialization`: `Id = 0`, `Name = '00_testcard'`, `Title = 'Test Card'`, `Summary = 'Diagnostic ARGB8888 gradient framebuffer'`, calling `FbRenderTestCard`.
- `FindModuleByNameOrId` matches case-insensitively on `Name`, or exact numeric string of `Id` (e.g. `'1'` matches `Id = 1`, `'01'` matches `Id = 1`, `'10'` matches `Id = 10`, `'0'` matches `Id = 0`).
- `GetDefaultModuleIndex` returns the index of `01_wireframe` if registered; otherwise returns the index of the first module with `Id >= 1`; otherwise returns the index of `00_testcard`.
- Re-registering an existing `Name` or `Id` replaces the entry in place so registry size stays bounded.

### Minimal SDL2 Binding (`nazca3d/src/sdl2_min.pas`)

Links dynamically against `SDL2` (`{$LINKLIB SDL2}` / `cdecl; external 'SDL2'`).

Constants:
- `SDL_INIT_VIDEO = $00000020`
- `SDL_WINDOWPOS_CENTERED = $2FFF0000`
- `SDL_WINDOW_SHOWN = $00000004`
- `SDL_RENDERER_ACCELERATED = $00000002`
- `SDL_RENDERER_PRESENTVSYNC = $00000004`
- `SDL_RENDERER_SOFTWARE = $00000001`
- `SDL_PIXELFORMAT_ARGB8888 = $16362004`
- `SDL_TEXTUREACCESS_STREAMING = 1`
- `SDL_QUITEV = $100` (renamed from C `SDL_QUIT` because Pascal is case-insensitive and collides with `SDL_Quit`)
- `SDL_KEYDOWN = $300`
- `SDL_KEYUP = $301`
- Keycodes (`TSDLKeycode = LongInt`): `SDLK_RETURN = 13`, `SDLK_ESCAPE = 27`, `SDLK_SPACE = 32`, `SDLK_a = 97`, `SDLK_d = 100`, `SDLK_p = 112`, `SDLK_q = 113`, `SDLK_s = 115`, `SDLK_t = 116`, `SDLK_w = 119`, `SDLK_F12 = $40000045`, `SDLK_RIGHT = $4000004F`, `SDLK_LEFT = $40000050`, `SDLK_DOWN = $40000051`, `SDLK_UP = $40000052`.

Event struct (`x86_64` ABI compatible, exact 56-byte union):
- `TSDLKeysym = record Scancode: LongInt; Sym: LongInt; Mod_: Word; Unused: LongWord; end;`
- `TSDLKeyboardEvent = record Type_: LongWord; Timestamp: LongWord; WindowID: LongWord; State: Byte; Repeat_: Byte; Padding2: Byte; Padding3: Byte; Keysym: TSDLKeysym; end;`
- `TSDLEvent = record case Integer of 0: (Type_: LongWord); 1: (Key: TSDLKeyboardEvent); 2: (Padding: array[0..55] of Byte); end;`

Allowed imported functions (no others):
- `SDL_Init`, `SDL_Quit`, `SDL_GetError`
- `SDL_CreateWindow`, `SDL_DestroyWindow`, `SDL_SetWindowTitle`
- `SDL_CreateRenderer`, `SDL_DestroyRenderer`
- `SDL_CreateTexture`, `SDL_DestroyTexture`, `SDL_UpdateTexture`
- `SDL_RenderCopy`, `SDL_RenderPresent`
- `SDL_PollEvent`, `SDL_GetTicks`, `SDL_Delay`

### Window Wrapper (`nazca3d/src/window.pas`)

- `TWindow` holds opaque SDL window, renderer, and streaming `ARGB8888` texture pointers plus `Width`, `Height`.
- `WinOpen(out Win: TWindow; Width, Height: Integer; const Title: String; out ErrMsg: String): Boolean`: initializes `SDL_INIT_VIDEO`, creates centered window, tries `SDL_RENDERER_ACCELERATED or SDL_RENDERER_PRESENTVSYNC` and falls back to `SDL_RENDERER_SOFTWARE` if accelerated creation returns `nil`, creates `SDL_PIXELFORMAT_ARGB8888` streaming texture. On any failure cleans up and sets `ErrMsg := 'Error: SDL2 initialization failed: ' + String(SDL_GetError)`.
- `WinPresent(var Win: TWindow; const Fb: TFramebuffer)`: calls `SDL_UpdateTexture(Win.Tex, nil, @Fb.Pixels[0], Fb.Width * 4)`, `SDL_RenderCopy(Win.Renderer, Win.Tex, nil, nil)`, `SDL_RenderPresent(Win.Renderer)`.
- `WinSetTitle(var Win: TWindow; const Title: String)`.
- `WinClose(var Win: TWindow)`: destroys texture, renderer, window, and calls `SDL_Quit`.

### Runner & Program Entry (`nazca3d/src/runner.pas`, `nazca3d/src/main.pas`)

- `RunHeadless(const Opts: TCliOptions; ModIdx: Integer): Integer`:
  - Initializes framebuffer (`Opts.Width x Opts.Height`), runs `Opts.Frames` iterations with fixed `Dt := 1.0 / 60.0`, advancing `TimeSec := TimeSec + Dt` and `FrameIndex := i` on each call to `Desc.Render(Fb, State)`.
  - If `Opts.DumpPath <> ''`, writes final frame via `PpmWriteFile`; on error prints `ErrMsg` to `StdErr` and returns `1`.
  - Returns `0`.
- `RunInteractive(const Opts: TCliOptions; ModIdx: Integer): Integer`:
  - Opens SDL2 window titled `nazca3d - <Name>`.
  - Handles keyboard controls from `000-constitution.md`: `Space` → toggle `Paused`, `T` → toggle `AltMode`, `P` → toggle `SubMode`, `WASD`/Arrows → update `Input` state, `F12` → dump `nazca3d_<module>.ppm`, `ESC`/`Q`/`SDL_QUITEV` → exit `0`. Module selection happens exclusively via CLI (`<name|id>` or `-m`/`--module <name|id>`).
  - If `Opts.FramesSet` and rendered frames reach `Opts.Frames`, optionally dumps `Opts.DumpPath` and exits `0`.
  - Updates window title ~once per second with `nazca3d - <Name> | <FPS> FPS`.
- `main.pas`: collects `ParamStr(1..ParamCount)`, calls `ParseCliArgs`, dispatches `cmHelp`, `cmVersion`, `cmList` (prints `<id>\t<name>\t<title>` sorted by `Id`), resolves module (printing `Error: unknown module: <query>` and exiting `1` if missing), and calls `RunHeadless` or `RunInteractive`.

## Acceptance

- `nazca3d/tests/test_cli.pas` (`TestCliSuite`): tests defaults, short/long flags, valid/invalid resolution bounds, missing flag values, invalid integers, invalid `--frames 0`, unknown option, and exact error string matching.
- `nazca3d/tests/test_module_api.pas` (`TestModuleApiSuite`): tests `00_testcard` presence, registration, replacement by name/id, lookup by numeric ID and name (case-insensitive), and `GetDefaultModuleIndex`.
- `make quality` exits `0` (includes zero hints/warnings across `sdl2_min.pas`, `window.pas`, `cli.pas`, `module_api.pas`, `runner.pas`).
- Human checkpoint: `./target/debug/nazca3d --list` prints `0	00_testcard	Test Card` and exits `0`.
- Human checkpoint: `./target/debug/nazca3d --headless --module 00_testcard --frames 2 --dump target/test_runner.ppm` exits `0` and writes a valid `640x480` P6 PPM.
- Human checkpoint (with display): `./target/debug/nazca3d --module 00_testcard` opens an SDL2 window showing the gradient test card and exits `0` on `ESC` or `Q`.

## Out of scope

- 3D math, wireframe, rasterization, and tutorial modules `01_wireframe`..`10_fixed_point` (`004`..`013`).
- Full documentation (`014`).

## Tasks

Check a box only in the change that implements that task. One change implements one task and stops. Set this spec to `done` in [INDEX.md](INDEX.md) only when every box is checked. Prefer one git commit per task. Keep each task atomic — do not join independent deliverables with "and".

- [x] 003.1 Implement `cli.pas` and `test_cli.pas` — add `TCliOptions`, `ParseCliArgs`, `PrintCliHelp`, exact error strings, and register `TestCliSuite` in `test_main.pas`.
- [x] 003.2 Implement `module_api.pas` and `test_module_api.pas` — add `TModuleDesc`, registry procedures, built-in `00_testcard`, and register `TestModuleApiSuite` in `test_main.pas`.
- [x] 003.3 Implement `nazca3d/src/sdl2_min.pas` — add minimal C ABI bindings strictly for window/events/timing/blit with no drawing primitives; verify clean `-Sehw` compile.
- [x] 003.4 Implement `nazca3d/src/window.pas` — wrap SDL2 init, software-fallback renderer, streaming `ARGB8888` texture blit, title update, and teardown; verify clean `-Sehw` compile.
- [x] 003.5 Implement `runner.pas` and wire `main.pas` — support `--list`, `--module`, `--width`, `--height`, `--headless`, `--frames`, `--dump`, and interactive loop; verify `--list` and `--headless --dump` checkpoints pass.
