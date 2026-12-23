# 001 — Foundation

- Status: `implementing`
- Depends on: `000`

## Goal

Bootstrap the canonical Free Pascal repository (`.gitignore`, `.skeleton.yaml`, `LICENSE`, bilingual `README.md` / `README-PT.md` stubs) and build a minimal `nazca3d` executable that allocates a linear `ARGB8888` RAM framebuffer, renders a deterministic RGB gradient test card, and exports a binary P6 PPM image.

## Invariants

From [000-constitution.md](000-constitution.md):

- All Pascal sources live under `nazca3d/src/` and begin with `{$MODE OBJFPC}{$H+}`.
- Build output lives exclusively under git-ignored `target/`; no `bin/.gitkeep` or compiled artifacts are committed.
- `TColor32 = LongWord` encodes `$AARRGGBB`; `Pixels` is row-major of length `Width * Height`, pitch `Width * 4`.
- Root `.skeleton.yaml` disables `install`, `package`, `install_system`, and `windows` (`false` for all four keys).
- Root `LICENSE`, `README.md` stub, and `README-PT.md` stub are mandatory from the first foundation tasks (not deferred to `014`).
- `.gitignore` uses 76-character `====` banners in exact order `SECRETS`, `PASCAL`, `EDITORS`, `OS`, ignores `target/`, `*.ppu`, `*.o`, `*.or`, never ignores `*.pas`, `*.pp`, `*.inc`, `*.lpr`, and contains no AI/agent tooling ignores.
- No SDL2, OpenGL, Vulkan, or DirectX imports in `001`.

## Behavior

### Canonical `.gitignore`, `.skeleton.yaml`, and `LICENSE`

Create `.gitignore` at the repository root with exact content:

```gitignore
# ============================================================================
# SECRETS
# ============================================================================

# Directories
# (none - secrets are typically files)

# Files
.env
.env.*
!.env.example
*.key
*.pem
credentials.json

# ============================================================================
# PASCAL
# ============================================================================

# Directories
target/

# Files
*.ppu
*.o
*.or

# ============================================================================
# EDITORS
# ============================================================================

# Directories
.vscode/
.idea/

# Files
*.swp
*.swo
*~

# ============================================================================
# OS
# ============================================================================

# Files
.DS_Store
Thumbs.db
```

Create `.skeleton.yaml` at the repository root with exact content:

```yaml
install: false
package: false
install_system: false
windows: false
```

Create root `LICENSE` containing the MIT License text.

### Bilingual README Stubs (Bootstrap Stub Mode)

Create `README.md` (English) and `README-PT.md` (Brazilian Portuguese) with matching section structure:

- `README.md` headings: `# nazca3d`, `## Installation`, `## Development`, `## License`.
  - One-line description under `# nazca3d`: `Pure CPU software 3D rendering engine in Free Pascal rebuilding classic graphics techniques over an ARGB8888 RAM framebuffer.`
  - Minimal `make build` / `make run` / `make build-linux` / `make test` / `make quality` snippets and link to `[LICENSE](LICENSE)`.
- `README-PT.md` headings: `# nazca3d`, `## Instalação`, `## Desenvolvimento`, `## Licença`.
  - Matching Portuguese translation with identical code blocks, commands, and link to `[LICENSE](LICENSE)`.
- Deep `## Highlights`, `## Usage`, and `docs/` guides stay out of scope until `014`.

### Linear Framebuffer (`nazca3d/src/framebuffer.pas`)

```pascal
unit framebuffer;

{$MODE OBJFPC}{$H+}

interface

type
  TColor32 = LongWord;

  TFramebuffer = record
    Width: Integer;
    Height: Integer;
    Pixels: array of TColor32;
  end;

function ColorARGB(A, R, G, B: Byte): TColor32; inline;
function ColorRGB(R, G, B: Byte): TColor32; inline;
function ColorA(C: TColor32): Byte; inline;
function ColorR(C: TColor32): Byte; inline;
function ColorG(C: TColor32): Byte; inline;
function ColorB(C: TColor32): Byte; inline;

procedure FbInit(out Fb: TFramebuffer; Width, Height: Integer);
procedure FbFree(var Fb: TFramebuffer);
procedure FbClear(var Fb: TFramebuffer; Color: TColor32);
procedure FbPutPixel(var Fb: TFramebuffer; X, Y: Integer; Color: TColor32); inline;
function FbGetPixel(const Fb: TFramebuffer; X, Y: Integer): TColor32; inline;
procedure FbRenderTestCard(var Fb: TFramebuffer);
```

- `ColorARGB` returns `(LongWord(A) shl 24) or (LongWord(R) shl 16) or (LongWord(G) shl 8) or LongWord(B)`.
- `ColorRGB` calls `ColorARGB($FF, R, G, B)`.
- `FbInit` sets `Width` and `Height`, allocates `SetLength(Fb.Pixels, Width * Height)` when both are `> 0`, and clears to `ColorRGB(0, 0, 0)` (if `Width <= 0` or `Height <= 0`, sets both to `0` and `Pixels := nil`).
- `FbFree` resets `Width := 0`, `Height := 0`, `Pixels := nil`.
- `FbClear` fills every element of `Fb.Pixels` with `Color` (no-op if empty).
- `FbPutPixel` writes `Fb.Pixels[Y * Fb.Width + X] := Color` when `0 <= X < Fb.Width` and `0 <= Y < Fb.Height`; otherwise silent no-op.
- `FbGetPixel` returns `Fb.Pixels[Y * Fb.Width + X]` when in bounds; otherwise returns `0`.
- `FbRenderTestCard` fills every pixel `(x, y)` with a deterministic gradient:
  - `R := Byte((x * 255) div Max(1, Fb.Width - 1))`
  - `G := Byte((y * 255) div Max(1, Fb.Height - 1))`
  - `B := Byte(((x xor y) and $FF))`
  - `ColorRGB(R, G, B)`

### Binary P6 PPM Exporter (`nazca3d/src/ppm.pas`)

```pascal
unit ppm;

{$MODE OBJFPC}{$H+}

interface

uses
  framebuffer;

function PpmWriteFile(const Fb: TFramebuffer; const Path: String; out ErrMsg: String): Boolean;
```

- Writes binary PPM magic header `P6` + `#10` + `<Width> <Height>` + `#10` + `255` + `#10` (ASCII).
- Follows immediately with `Width * Height * 3` raw bytes in row-major order (`ColorR`, `ColorG`, `ColorB` per pixel).
- If `Fb.Width <= 0`, `Fb.Height <= 0`, `Length(Fb.Pixels) < Fb.Width * Fb.Height`, or file creation/write fails, sets `ErrMsg := 'Error: failed to write PPM file: ' + Path` and returns `False`.
- Otherwise closes the file, sets `ErrMsg := ''`, and returns `True`.

### Thin Bootstrap Program (`nazca3d/src/main.pas`)

- `program nazca3d;` using `framebuffer`, `ppm`, and `SysUtils`.
- Supports:
  - `--help` / `-h`: prints usage summary and exits `0`.
  - `--version` / `-v`: prints `nazca3d 0.1.0` and exits `0`.
  - `--dump <path.ppm>`: allocates a `640 x 480` framebuffer, calls `FbRenderTestCard`, writes `<path.ppm>` via `PpmWriteFile`, exits `0` on success or prints `ErrMsg` to `StdErr` and exits `1` on failure.
  - Missing value after `--dump`: prints `Error: missing value for --dump` to `StdErr` and exits `1`.
  - Unknown option: prints `Error: unknown option: <arg>` to `StdErr` and exits `1`.
  - No arguments: prints a one-line status message and usage hint and exits `0`.

## Acceptance

- `.skeleton.yaml` exists at the repository root with `install: false`, `package: false`, `install_system: false`, and `windows: false`.
- `git check-ignore -v nazca3d/src/main.pas` produces no output (empty stdout); `git check-ignore target/ foo.ppu foo.o foo.or` matches all four entries.
- `diff <(grep "^[#]" README.md) <(grep "^[#]" README-PT.md)` — after translating heading names, both files have exactly 4 headings (`#`, `##`, `##`, `##`) in identical order.
- Compiling `fpc -Mobjfpc -Sc -Sew -FUtarget/units -otarget/debug/nazca3d nazca3d/src/main.pas` succeeds with zero warnings.
- Human checkpoint: `./target/debug/nazca3d --version` prints `nazca3d 0.1.0` (exit `0`).
- Human checkpoint: `./target/debug/nazca3d --dump target/testcard.ppm` exits `0` and produces a file starting with `P6\n640 480\n255\n` followed by exactly `921600` (`640 * 480 * 3`) raw RGB bytes.
- `./target/debug/nazca3d --dump /nonexistent_dir/out.ppm` prints `Error: failed to write PPM file: /nonexistent_dir/out.ppm` to `StdErr` and exits `1`.

## Out of scope

- Makefiles, `.make/*.sh` automation, and Pascal unit test runner (`002`).
- Full CLI option parser, module registry, SDL2 bindings, and interactive window loop (`003`).
- Any 3D math, line/triangle rasterization, or tutorial modules (`004`..`013`).
- Full bilingual README narrative and `docs/` guides (`014`).

## Tasks

Check a box only in the change that implements that task. One change implements one task and stops. Set this spec to `done` in [INDEX.md](INDEX.md) only when every box is checked. Prefer one git commit per task. Keep each task atomic — do not join independent deliverables with "and".

- [x] 001.1 Add root `.gitignore`, `.skeleton.yaml`, and `LICENSE` — create the bannered `.gitignore` (`SECRETS`, `PASCAL`, `EDITORS`, `OS`), `.skeleton.yaml` (all four capability flags `false`), and MIT `LICENSE`; verify with `git check-ignore` on source vs `target/`/`*.ppu`.
- [x] 001.2 Add bilingual README stubs — create `README.md` and `README-PT.md` in Bootstrap Stub Mode with matching 4-heading structure and verify headings count/order match.
- [x] 001.3 Implement `nazca3d/src/framebuffer.pas` — add `TColor32`, `TFramebuffer`, color pack/unpack helpers, init/free/clear/put/get, and `FbRenderTestCard`; verify clean compile with `fpc -Mobjfpc -Sc -Sew`.
- [ ] 001.4 Implement `nazca3d/src/ppm.pas` — add binary P6 `PpmWriteFile` with exact error formatting; verify clean compile with `fpc -Mobjfpc -Sc -Sew`.
- [ ] 001.5 Implement bootstrap `nazca3d/src/main.pas` — support `--help`, `--version`, and `--dump <path.ppm>`; verify `--version` prints `nazca3d 0.1.0` and `--dump` writes a valid `640x480` P6 PPM file.
