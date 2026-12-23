# 013 — 10 Fixed point

- Status: `done`
- Depends on: `008`, `010`

## Goal

Implement FPU-free `16.16` signed fixed-point arithmetic, lookup-table trigonometry, 3D transforms, and a pure-integer Z-buffered flat and textured triangle rasterizer in the runnable `10_fixed_point` tutorial module.

## Invariants

From [000-constitution.md](000-constitution.md):

- `TFixed16 = LongInt` uses 16 signed integer bits and 16 fractional bits (`FIXED_SHIFT = 16`, `FIXED_ONE = 65536`, `FIXED_HALF = 32768`).
- Multiplication widens to `Int64` before arithmetic right-shifting (`SarInt64(Int64(A) * Int64(B), 16)`).
- Division widens `A` to `Int64` shifted left by 16 and guards `B = 0` against division-by-zero crash.
- Zero `Single`/`Double` operations may appear inside `FixMul`, `FixDiv`, `FixSqrt`, `FixSin`, `FixCos`, `Mat4Fix*`, `FillTriangleFlatFixZ`, or `FillTriangleTexAffineFixZ` (float is allowed only in `FloatToFix`, `FixToFloat`, and one-time trig table initialization).
- Zero SDL2 imports in `fixed16.pas`, `raster_fixed.pas`, or `mod_10_fixed_point.pas`.

## Behavior

### Fixed-Point `16.16` Math (`nazca3d/src/fixed16.pas`)

```pascal
const
  FIXED_SHIFT = 16;
  FIXED_ONE   = 1 shl FIXED_SHIFT;     { 65536 }
  FIXED_HALF  = 1 shl (FIXED_SHIFT - 1); { 32768 }
  TRIG_TABLE_SIZE = 1024;

type
  TFixed16 = LongInt;

  TVec3Fix = record
    X, Y, Z: TFixed16;
  end;

  TMat4Fix = array[0..3, 0..3] of TFixed16;

function IntToFix(V: LongInt): TFixed16; inline;
function FixToInt(V: TFixed16): LongInt; inline;
function FloatToFix(V: Double): TFixed16; inline;
function FixToFloat(V: TFixed16): Double; inline;
function FixAdd(A, B: TFixed16): TFixed16; inline;
function FixSub(A, B: TFixed16): TFixed16; inline;
function FixMul(A, B: TFixed16): TFixed16; inline;
function FixDiv(A, B: TFixed16): TFixed16; inline;
function FixSqrt(V: TFixed16): TFixed16;

function FixSin(AngleIdx: Integer): TFixed16; inline;
function FixCos(AngleIdx: Integer): TFixed16; inline;

function Vec3Fix(X, Y, Z: TFixed16): TVec3Fix; inline;
function Vec3FixAdd(const A, B: TVec3Fix): TVec3Fix; inline;
function Vec3FixSub(const A, B: TVec3Fix): TVec3Fix; inline;
function Vec3FixDot(const A, B: TVec3Fix): TFixed16; inline;
function Vec3FixCross(const A, B: TVec3Fix): TVec3Fix; inline;

function Mat4FixIdentity: TMat4Fix;
function Mat4FixMul(const A, B: TMat4Fix): TMat4Fix;
function Mat4FixMulPoint(const M: TMat4Fix; const V: TVec3Fix): TVec3Fix;
function Mat4FixTranslate(TX, TY, TZ: TFixed16): TMat4Fix;
function Mat4FixRotX(AngleIdx: Integer): TMat4Fix;
function Mat4FixRotY(AngleIdx: Integer): TMat4Fix;
function Mat4FixRotZ(AngleIdx: Integer): TMat4Fix;
```

- `FixMul(A, B)`: returns `TFixed16(SarInt64(Int64(A) * Int64(B), FIXED_SHIFT))`.
- `FixDiv(A, B)`: if `B = 0`, returns `High(LongInt)` when `A >= 0` else `Low(LongInt)`; otherwise returns `TFixed16((Int64(A) shl FIXED_SHIFT) div Int64(B))`.
- `FixSqrt(V)`: returns `0` for `V <= 0`; computes integer square root of `UInt64(V) shl 16` via bit-by-bit digit algorithm (zero FPU).
- `TrigSinLUT: array[0..1023] of TFixed16` initialized once in `initialization` (`Round(Sin(i * 2.0 * Pi / 1024.0) * FIXED_ONE)`).
- `FixSin(AngleIdx)`: returns `TrigSinLUT[AngleIdx and (TRIG_TABLE_SIZE - 1)]`.
- `FixCos(AngleIdx)`: returns `TrigSinLUT[(AngleIdx + TRIG_TABLE_SIZE div 4) and (TRIG_TABLE_SIZE - 1)]`.
- `Mat4FixRotX/Y/Z` match the exact left-handed rotation signs of `math3d.pas` using `FixSin`/`FixCos`.

### FPU-Free Fixed-Point Rasterizers (`nazca3d/src/raster_fixed.pas`)

```pascal
type
  TZBufferFix = record
    Width: Integer;
    Height: Integer;
    InvZ: array of TFixed16;
  end;

  TScreenVertexFix = record
    X, Y: Integer;
    InvZ: TFixed16;
    U, V: TFixed16;
  end;

procedure ZbFixInit(out Zb: TZBufferFix; Width, Height: Integer);
procedure ZbFixFree(var Zb: TZBufferFix);
procedure ZbFixClear(var Zb: TZBufferFix);
function ZbFixTestAndSet(var Zb: TZBufferFix; X, Y: Integer; InvZVal: TFixed16): Boolean; inline;

procedure FillTriangleFlatFixZ(
  var Fb: TFramebuffer;
  var Zb: TZBufferFix;
  const V0, V1, V2: TScreenVertexFix;
  Color: TColor32
);

procedure FillTriangleTexAffineFixZ(
  var Fb: TFramebuffer;
  var Zb: TZBufferFix;
  const V0, V1, V2: TScreenVertexFix;
  const Tex: TTexture
);

procedure FillTriangleTexPerspFixZ(
  var Fb: TFramebuffer;
  var Zb: TZBufferFix;
  const V0, V1, V2: TScreenVertexFix;
  const Tex: TTexture
);
```

- Uses purely integer scanline stepping (`x`, `invZ`, `u`, `v` and their per-row / per-pixel deltas all in `TFixed16`, zero `Single`/`Double` arithmetic).
- Sorts vertices by `Y` ascending, splits at `V1.Y`, clips `Y` to `[0..Fb.Height-1]` and `X` to `[0..Fb.Width-1]`, guards `dy = 0` and `dx = 0`.
- `FillTriangleTexAffineFixZ` wraps texture indices via `((FixToInt(u * Tex.Width)) mod Tex.Width + Tex.Width) mod Tex.Width` (or bitmask when power-of-two) and writes `Tex.Pixels[ty * Tex.Width + tx]` when `ZbFixTestAndSet` succeeds.

### Module 10 (`nazca3d/src/mod_10_fixed_point.pas`)

- Registered in `initialization` with `Id = 10`, `Name = '10_fixed_point'`, `Title = 'Fixed-Point 16.16 (No FPU)'`, `Summary = 'Classic FPU-free 16.16 integer 3D pipeline and rasterizer'`.
- Clears framebuffer to `ColorRGB(14, 18, 28)` and `TZBufferFix` to `0`.
- Transforms cube vertices strictly via `Mat4FixTranslate * Mat4FixRotY * Mat4FixRotX`, culls back-faces via `Vec3FixDot(Vec3FixCross(...), v0) >= 0`, projects with `FixDiv`, and computes integer Lambertian intensity using `Vec3FixDot` — **zero FPU inside the frame render loop**.
- When `State.AltMode` (`T` key) is `False` (default): renders textured faces with `TexCreateCheckerboard(64, 8, ...)` — using `FillTriangleTexPerspFixZ` when `State.SubMode` (`P` key) is `False` (default, perspective-correct `16.16`) and `FillTriangleTexAffineFixZ` when `State.SubMode` is `True` (PS1-style affine).
- When `State.AltMode` (`T` key) is `True`: renders flat fixed-point lit faces via `FillTriangleFlatFixZ`.

## Acceptance

- `nazca3d/tests/test_fixed16.pas` (`TestFixed16Suite`):
  - `FixMul` and `FixDiv` agree with `Double` reference on positive, negative, and fractional values within `2 LSB` (`2 / 65536 ≈ 3.1e-5`).
  - `FixDiv(FIXED_ONE, 0)` returns `High(LongInt)` and `FixDiv(-FIXED_ONE, 0)` returns `Low(LongInt)` without raising an exception.
  - `FixSqrt` of `4.0`, `9.0`, `2.0`, and `0.0` matches exact roots within `4 LSB`.
  - `FixSin`/`FixCos` quadrant identities (`0`, `256`, `512`, `768`) and Pythagorean identity `FixMul(s, s) + FixMul(c, c) = FIXED_ONE ± 16` across all 1024 entries.
  - `Mat4FixRotY(256)` transforms `(0, 0, FIXED_ONE)` within `1e-3` of float `Mat4RotY(Pi / 2)`.
  - `FillTriangleFlatFixZ` and `FillTriangleTexAffineFixZ` produce non-empty Z-buffered pixels with near-over-far occlusion matching float `FillTriangleFlatZ` pixel count within `<= 5%` on a test triangle.
  - Headless render of `10_fixed_point` succeeds in both textured (`AltMode = False`) and flat-lit (`AltMode = True`) modes and outputs distinct frames.
- `make quality` exits `0`.
- Human checkpoint: `./target/debug/nazca3d --headless --module 10_fixed_point --frames 25 --dump target/10_fixed_point.ppm` exits `0` and produces a valid `640x480` P6 PPM.

## Out of scope

- Full documentation (`014`).

## Tasks

Check a box only in the change that implements that task. One change implements one task and stops. Set this spec to `done` in [INDEX.md](INDEX.md) only when every box is checked. Prefer one git commit per task. Keep each task atomic — do not join independent deliverables with "and".

- [x] 013.1 Implement scalar and trig LUT ops in `fixed16.pas` — add `TFixed16`, conversions, `FixAdd/Sub/Mul/Div/Sqrt`, `FixSin/Cos`, and tests in `test_fixed16.pas`.
- [x] 013.2 Implement 3D vector and matrix ops in `fixed16.pas` — add `TVec3Fix`, `TMat4Fix`, `Vec3Fix*`, `Mat4Fix*`, and float-comparison tests in `test_fixed16.pas`.
- [x] 013.3 Implement `raster_fixed.pas` (FPU-free Z-buffer and rasterizers) — add `TZBufferFix`, `FillTriangleFlatFixZ`, `FillTriangleTexAffineFixZ`, and occlusion/pixel-count tests.
- [x] 013.4 Implement `mod_10_fixed_point.pas` and wire registration — render pure `16.16` cube with `T` toggling textured vs flat-lit mode; add headless diff test.
