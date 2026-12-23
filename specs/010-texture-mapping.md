# 010 — 07 Texture mapping

- Status: `implementing`
- Depends on: `008`

## Goal

Implement in-memory `ARGB8888` textures, nearest-neighbor UV sampling, affine (PS1-style) and perspective-correct (Quake-style) textured Z-buffered rasterizers, and expose both in the `07_texture_mapping` tutorial module.

## Invariants

From [000-constitution.md](000-constitution.md):

- Textures store row-major `ARGB8888` `TColor32` pixels (`Pixels: array of TColor32`, length `Width * Height`).
- Nearest-neighbor sampling wraps UV coordinates modulo `1.0` (`u := U - Floor(U)`) so negative and `> 1.0` UVs repeat cleanly without out-of-bounds access.
- Affine texture mapping interpolates `(U, V)` linearly in screen space (exhibiting PS1-style warping under foreshortening).
- Perspective-correct texture mapping interpolates `(U * InvZ, V * InvZ, InvZ)` linearly in screen space and divides `u = uz / invZ`, `v = vz / invZ` per pixel (eliminating warping).
- Zero SDL2 imports in `texture.pas`, `raster_tex.pas`, or `mod_07_texture_mapping.pas`.

## Behavior

### Texture Storage, Procedural Generators & PPM Loader (`nazca3d/src/texture.pas`)

```pascal
type
  TTexture = record
    Width: Integer;
    Height: Integer;
    Pixels: array of TColor32;
  end;

procedure TexInit(out Tex: TTexture; Width, Height: Integer);
procedure TexFree(var Tex: TTexture);
function TexCreateCheckerboard(Size, CellSize: Integer; C1, C2: TColor32): TTexture;
function TexCreateBrick(Size: Integer): TTexture;
function TexCreateUVGrid(Size: Integer): TTexture;
function TexLoadPPM(const Path: String; out Tex: TTexture; out ErrMsg: String): Boolean;
function TexSampleNearest(const Tex: TTexture; U, V: Single): TColor32; inline;
```

- `TexCreateCheckerboard(Size, CellSize, C1, C2)`: alternates `C1` and `C2` when `((x div CellSize) + (y div CellSize)) and 1 = 0`.
- `TexCreateBrick(Size)`: procedural red-brown brick pattern with light-gray mortar lines and subtle deterministic per-brick tonal variation (reused by `012` raycaster).
- `TexCreateUVGrid(Size)`: dark grid with bright cyan/amber borders and quadrant colors so affine warping bends lines visibly.
- `TexLoadPPM`: loads binary P6 PPM files (skips `#` comment lines in header, expects `maxval = 255`); returns `False` with `ErrMsg := 'Error: failed to load PPM file: ' + Path` on error.
- `TexSampleNearest`: returns `0` if empty; wraps `fu := U - Floor(U)`, `fv := V - Floor(V)`, computes `tx := Trunc(fu * Tex.Width) mod Tex.Width`, `ty := Trunc(fv * Tex.Height) mod Tex.Height`, returns `Tex.Pixels[ty * Tex.Width + tx]`.

### Textured Z-Buffered Rasterizers (`nazca3d/src/raster_tex.pas`)

```pascal
procedure FillTriangleTexAffineZ(
  var Fb: TFramebuffer;
  var Zb: TZBuffer;
  const V0, V1, V2: TScreenVertex;
  const Tex: TTexture
);

procedure FillTriangleTexPerspZ(
  var Fb: TFramebuffer;
  var Zb: TZBuffer;
  const V0, V1, V2: TScreenVertex;
  const Tex: TTexture
);
```

- Both use Top-Left half-open scanline bounds (`Ceil(v - 0.5)` .. `Ceil(w - 0.5) - 1`) and `1/z` Z-buffer testing (`ZbTestAndSet`).
- `FillTriangleTexAffineZ`: interpolates `InvZ`, `U`, `V` linearly across edges and spans; samples `TexSampleNearest(Tex, u, v)`.
- `FillTriangleTexPerspZ`: pre-multiplies `uz = U * InvZ`, `vz = V * InvZ` at each vertex; interpolates `InvZ`, `uz`, `vz` linearly across edges and spans; guards `invZ > 1e-8`, computes `u := uz / invZ`, `v := vz / invZ`, and samples `TexSampleNearest(Tex, u, v)`.

### Module 07 (`nazca3d/src/mod_07_texture_mapping.pas`)

- Registered in `initialization` with `Id = 7`, `Name = '07_texture_mapping'`, `Title = 'Texture Mapping (Affine vs Persp)'`, `Summary = 'UV texture mapping: PS1-style affine vs Quake-style perspective-correct'`.
- Clears framebuffer to `ColorRGB(14, 18, 28)` and Z-buffer to `0.0`.
- Renders a steeply tilted checkerboard ground quad extending from `z = 1.6` to `z = 11.0` plus a rotating textured cube using `TexCreateUVGrid(128)` / `TexCreateCheckerboard(128, 16, ...)`.
- When `State.AltMode` (`T` key) is `False` (default): renders perspective-correct (Quake-style) via `FillTriangleTexPerspZ`.
- When `State.AltMode` (`T` key) is `True`: renders affine (PS1-style) via `FillTriangleTexAffineZ`, making diagonal triangle seam warping clearly visible on the tilted plane.

## Acceptance

- `nazca3d/tests/test_texture.pas` (`TestTextureSuite`):
  - `TexCreateCheckerboard` produces exact alternating colors at cell boundaries.
  - `TexSampleNearest` wraps `-0.25 -> 0.75` and `1.25 -> 0.25` without out-of-bounds crash.
  - `PpmWriteFile` → `TexLoadPPM` round-trip preserves exact pixel colors.
  - Perspective-vs-affine accuracy test: constructs a foreshortened quad whose left edge is at `z = 1.0` (`U = 0`) and right edge is at `z = 9.0` (`U = 1`); renders a 2-color left/right split texture (`U < 0.5` red, `U >= 0.5` blue) and verifies the true screen midpoint pixel matches the hyperbolic perspective coordinate (`u = 0.1818`, red) under `FillTriangleTexPerspZ` while `FillTriangleTexAffineZ` samples `u ≈ 0.5` (different color or skewed seam).
  - Headless render of `07_texture_mapping` produces distinct outputs between `AltMode = False` (perspective-correct) and `AltMode = True` (affine).
- `make quality` exits `0`.
- Human checkpoint: `./target/debug/nazca3d --headless --module 07_texture_mapping --frames 20 --dump target/07_texture_mapping.ppm` exits `0` and produces a valid `640x480` P6 PPM.

## Out of scope

- Bilinear/trilinear mipmap filtering.
- Per-pixel Phong specular lighting (`011`).
- 2.5D raycasting (`012`) and fixed-point rasterization (`013`).

## Tasks

Check a box only in the change that implements that task. One change implements one task and stops. Set this spec to `done` in [INDEX.md](INDEX.md) only when every box is checked. Prefer one git commit per task. Keep each task atomic — do not join independent deliverables with "and".

- [x] 010.1 Implement `texture.pas` and tests — add `TTexture`, `TexCreateCheckerboard`, `TexCreateBrick`, `TexCreateUVGrid`, `TexLoadPPM`, `TexSampleNearest`, and round-trip/wrap tests in `test_texture.pas`.
- [ ] 010.2 Implement `FillTriangleTexAffineZ` in `raster_tex.pas` — add Top-Left Z-buffered affine UV rasterizer and unit test in `test_texture.pas`.
- [ ] 010.3 Implement `FillTriangleTexPerspZ` in `raster_tex.pas` — add `1/z` perspective-correct UV interpolation and the affine-vs-perspective foreshortened quad test in `test_texture.pas`.
- [ ] 010.4 Implement `mod_07_texture_mapping.pas` and wire registration — render tilted plane and rotating cube with `T` toggling Perspective-Correct vs Affine; add headless diff test.
