# 008 — 05 Z-buffer

- Status: `implementing`
- Depends on: `007`

## Goal

Implement a per-pixel inverse-depth (`1/z`) Z-buffer with hyperbolic scanline interpolation and expose it in the `05_zbuffer` tutorial module solving intersecting geometry and cyclic overlap without sorting.

## Invariants

From [000-constitution.md](000-constitution.md):

- Depth is stored as `InvZ = 1.0 / z` (`Single`), cleared to `0.0` (representing `z = +infinity`).
- Because `1/z` varies linearly in screen space under perspective projection, interpolating `InvZ` linearly across scanlines produces exact hyperbolic interpolation of `z`.
- A pixel passes the depth test iff `InvZVal > Zb.InvZ[y * Width + x]`.
- All Z-buffered rasterizers use the Top-Left scanline convention established in `007`.
- Zero SDL2 imports in `zbuffer.pas`, `raster_z.pas`, or `mod_05_zbuffer.pas`.

## Behavior

### Inverse-Depth Z-Buffer (`nazca3d/src/zbuffer.pas`)

```pascal
type
  TZBuffer = record
    Width: Integer;
    Height: Integer;
    InvZ: array of Single;
  end;

procedure ZbInit(out Zb: TZBuffer; Width, Height: Integer);
procedure ZbFree(var Zb: TZBuffer);
procedure ZbClear(var Zb: TZBuffer);
function ZbTestAndSet(var Zb: TZBuffer; X, Y: Integer; InvZVal: Single): Boolean; inline;
procedure ZbToGrayscale(const Zb: TZBuffer; ZNear, ZFar: Single; var Fb: TFramebuffer);
```

- `ZbInit` allocates `Width * Height` entries and calls `ZbClear` (fills all entries with `0.0`).
- `ZbFree` resets `Width := 0`, `Height := 0`, `InvZ := nil`.
- `ZbTestAndSet` returns `False` when out of bounds; otherwise checks `InvZVal > Zb.InvZ[idx]`, updates `Zb.InvZ[idx] := InvZVal`, and returns `True`.
- `ZbToGrayscale` maps `InvZ` to `[0..255]` linearly between `1/ZFar` (black `0`) and `1/ZNear` (white `255`), writing `ColorRGB(v, v, v)` (empty pixels with `InvZ <= 0` write black).

### Shared Screen Vertex & Flat `1/z` Rasterizer (`nazca3d/src/raster_z.pas`)

```pascal
type
  TScreenVertex = record
    X, Y: Single;     { screen coordinates }
    InvZ: Single;     { 1 / viewZ }
    R, G, B: Single;  { vertex color [0..255] for Gouraud (009) }
    U, V: Single;     { texture coordinates for Texture Mapping (010) }
    NX, NY, NZ: Single; { normal for Phong (011) }
    WX, WY, WZ: Single; { world/view position for Phong (011) }
  end;

procedure FillTriangleFlatZ(
  var Fb: TFramebuffer;
  var Zb: TZBuffer;
  const V0, V1, V2: TScreenVertex;
  Color: TColor32
);
```

- Uses the exact Top-Left half-open scanline bounds from `007` (`Ceil(v - 0.5)` .. `Ceil(w - 0.5) - 1`, sampling at `y + 0.5` and `x + 0.5`).
- Interpolates `InvZ` linearly along the left and right edges of each scanline, then linearly across `x` from `xL` to `xR` with sub-pixel pre-stepping `invZ := invZL + dInvZdx * ((x + 0.5) - xL)`.
- Writes `Fb.Pixels[idx] := Color` only when `ZbTestAndSet(Zb, x, y, invZ)` returns `True`.
- Never sorts triangles before drawing.

### Module 05 (`nazca3d/src/mod_05_zbuffer.pas`)

- Registered in `initialization` with `Id = 5`, `Name = '05_zbuffer'`, `Title = 'Z-Buffer (1/z Depth)'`, `Summary = 'Per-pixel inverse-depth buffer and hyperbolic interpolation'`.
- Clears framebuffer to `ColorRGB(12, 16, 24)` and Z-buffer to `0.0`.
- Renders two **interpenetrating** Lambertian-lit rotating cubes plus the **3-triangle cyclic overlap** from `006` in arbitrary unsorted order, producing crisp per-pixel intersection seams and resolving the cyclic overlap cleanly.
- When `State.AltMode` (`T` key) is `True`: calls `ZbToGrayscale(Zb, 1.0, 9.0, Fb)` to visualize the depth buffer directly.

## Acceptance

- `nazca3d/tests/test_zbuffer.pas` (`TestZBufferSuite`):
  - Order independence: drawing far blue (`z = 8`) then near red (`z = 3`), and near red then far blue, both yield identical red pixel at the overlap center.
  - Hyperbolic `1/z` accuracy: rasterizes a sharply tilted triangle with `z0 = 1.0` (`invZ = 1.0`) at `x = 10` and `z1 = 9.0` (`invZ = 1/9`) at `x = 90`; asserts midpoint (`x = 50`) stores `InvZ ≈ (1.0 + 1/9) / 2 = 0.5556` (within `0.01`), proving hyperbolic `z = 1.8` rather than wrong linear `z = 5.0` (`0.2`).
  - Intersecting triangles: two crossing triangles rendered in either order agree 100% on every pixel's winning color.
  - `ZbToGrayscale` produces brighter values for nearer pixels than farther pixels.
  - Headless render of `05_zbuffer` succeeds in both color mode and grayscale depth mode (`AltMode = True`).
- `make quality` exits `0`.
- Human checkpoint: `./target/debug/nazca3d --headless --module 05_zbuffer --frames 25 --dump target/05_zbuffer.ppm` exits `0` and produces a valid `640x480` P6 PPM.

## Out of scope

- Smooth vertex normals and Gouraud shading (`009`).
- Texture mapping (`010`).
- Per-pixel Phong shading (`011`).

## Tasks

Check a box only in the change that implements that task. One change implements one task and stops. Set this spec to `done` in [INDEX.md](INDEX.md) only when every box is checked. Prefer one git commit per task. Keep each task atomic — do not join independent deliverables with "and".

- [x] 008.1 Implement `zbuffer.pas` and unit tests — add `TZBuffer`, `ZbInit`, `ZbFree`, `ZbClear`, `ZbTestAndSet`, `ZbToGrayscale`, and tests in `test_zbuffer.pas`.
- [ ] 008.2 Implement `raster_z.pas` (`TScreenVertex`, `FillTriangleFlatZ`) — add Top-Left `1/z` hyperbolic interpolation and order-independence/midpoint tests in `test_zbuffer.pas`.
- [ ] 008.3 Implement `mod_05_zbuffer.pas` and wire registration — render intersecting cubes and cyclic overlap unsorted with `T` toggling grayscale depth view; add headless render test.
