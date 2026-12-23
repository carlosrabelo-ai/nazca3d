# 007 — 04 Flat shading

- Status: `implementing`
- Depends on: `005`, `006`

## Goal

Implement a Top-Left-rule scanline triangle rasterizer and Lambertian diffuse directional lighting in the runnable `04_flat_shading` tutorial module.

## Invariants

From [000-constitution.md](000-constitution.md):

- Pixel centers lie at `(x + 0.5, y + 0.5)` with `+Y` downward.
- Under the **Top-Left fill rule**, two adjacent triangles sharing an edge write every interior pixel exactly once — zero cracks (gaps) and zero double-writes (overdraw).
- Lambertian lighting clamps intensity into `[0.0, 1.0]` and each output RGB channel into `[0..255]`.
- Zero SDL2 imports in `lighting.pas`, `raster_flat.pas`, or `mod_04_flat_shading.pas`.

## Behavior

### Lambertian Directional Lighting (`nazca3d/src/lighting.pas`)

```pascal
type
  TDirectionalLight = record
    Dir: TVec3;       { normalized vector pointing TOWARD the light source }
    Ambient: Single;  { e.g. 0.18 }
    Diffuse: Single;  { e.g. 0.82 }
    Color: TColor32;  { light tint, default white }
  end;

function MakeDirectionalLight(const DirToLight: TVec3; Ambient, Diffuse: Single; Color: TColor32): TDirectionalLight;
function ShadeLambert(const Normal: TVec3; const Light: TDirectionalLight; BaseColor: TColor32): TColor32;
```

- `MakeDirectionalLight` normalizes `DirToLight` and stores `Ambient`, `Diffuse`, `Color`.
- `ShadeLambert`:
  - `ndotl := Vec3Dot(Vec3Normalize(Normal), Light.Dir)`.
  - If `ndotl < 0.0`, `ndotl := 0.0`.
  - `intensity := Light.Ambient + ndotl * Light.Diffuse`; clamp to `[0.0, 1.0]`.
  - Per channel: `outC := Round(baseC * (lightC / 255.0) * intensity)`, clamped to `[0..255]`.
  - Returns `ColorRGB(outR, outG, outB)`.

### Top-Left-Rule Scanline Rasterizer (`nazca3d/src/raster_flat.pas`)

```pascal
function Edge2D(const A, B, C: TVec2): Single; inline;
procedure FillTriangleTopLeft(var Fb: TFramebuffer; const V0, V1, V2: TVec2; Color: TColor32);
procedure FillTriangleTopLeftCoverage(var Coverage: array of Integer; Width, Height: Integer; const V0, V1, V2: TVec2);
```

Exact Top-Left scanline convention (Y-down screen space, pixel centers at `(x + 0.5, y + 0.5)`):

1. Compute signed area `area := Edge2D(V0, V1, V2)`. If `Abs(area) < 1e-6`, return (degenerate).
2. Sort vertices by `(Y, X)` ascending (`A`, `B`, `C`).
3. Using `Ceil(val - 0.5)` for half-open interval starts and `Ceil(val - 0.5) - 1` for half-open ends (top-left rule in Y-down coordinates):
   - Vertical span: `yStart := Max(0, Ceil(A.Y - 0.5))`, `yEnd := Min(Height - 1, Ceil(C.Y - 0.5) - 1)`.
   - For each scanline `y` from `yStart` to `yEnd`, sample at `sy := y + 0.5`:
     - Interpolate `x` along the long edge `A -> C` and whichever short edge (`A -> B` when `sy < B.Y`, else `B -> C`) spans `sy`.
     - Ensure `xL <= xR`.
     - Horizontal span: `xStart := Max(0, Ceil(xL - 0.5))`, `xEnd := Min(Width - 1, Ceil(xR - 0.5) - 1)`.
     - Write every pixel `(x, y)` for `x := xStart to xEnd` (empty loop if `xStart > xEnd`).
- Because every vertical and horizontal span uses the half-open interval `[ceil(v - 0.5), ceil(w - 0.5))`, every pixel center strictly on a shared top or left edge belongs to the lower/right triangle exclusively, guaranteeing **zero cracks and zero overlap** between adjacent triangles sharing an edge.
- `FillTriangleTopLeftCoverage` executes the exact same span math, incrementing `Coverage[y * Width + x]` so unit tests can assert every pixel in a quad has coverage count `= 1`.

### Module 04 (`nazca3d/src/mod_04_flat_shading.pas`)

- Registered in `initialization` with `Id = 4`, `Name = '04_flat_shading'`, `Title = 'Flat Shading (Top-Left Scanline)'`, `Summary = 'Top-Left-rule scanline rasterization and Lambertian diffuse lighting'`.
- Clears framebuffer to `ColorRGB(14, 18, 28)`.
- Renders a rotating cube and pyramid lit by a normalized directional light pointing toward `(-0.4, 0.7, -0.6)` (in view space, toward the camera/upper-left, so front-facing normals with `N.z < 0` receive strong illumination).
- Sorts triangles back-to-front via `sort_depth.pas`, computes one flat color per face via `ShadeLambert`, and fills with `FillTriangleTopLeft`.
- When `State.AltMode` (`T` key) is `True`, overlays thin white facet edges via `DrawLine`.

## Acceptance

- `nazca3d/tests/test_flat.pas` (`TestFlatSuite`):
  - `ShadeLambert`: `dot = 1` produces full ambient+diffuse, `dot = 0` and `dot < 0` produce exact ambient floor, and intensity clamps at `1.0`.
  - Top-Left seam test: rasterizes a 2-triangle quad `[(10,10), (50,10), (50,50)]` and `[(10,10), (50,50), (10,50)]` (including non-integer fractional vertices like `(10.25, 10.25)`) into a `Coverage` array and asserts **every** interior pixel has `Coverage = 1` (0 cracks, 0 double-writes) and outside pixels have `Coverage = 0`.
  - Headless render of `04_flat_shading` produces multiple distinct shaded color values (not flat unlit).
- `make quality` exits `0`.
- Human checkpoint: `./target/debug/nazca3d --headless --module 04_flat_shading --frames 25 --dump target/04_flat_shading.ppm` exits `0` and produces a valid `640x480` P6 PPM.

## Out of scope

- Per-pixel Z-buffer depth testing (`008`).
- Smooth vertex normals and Gouraud shading (`009`).
- Texture mapping (`010`) and Phong specular shading (`011`).

## Tasks

Check a box only in the change that implements that task. One change implements one task and stops. Set this spec to `done` in [INDEX.md](INDEX.md) only when every box is checked. Prefer one git commit per task. Keep each task atomic — do not join independent deliverables with "and".

- [x] 007.1 Implement `lighting.pas` (Lambertian) and tests — add `TDirectionalLight`, `MakeDirectionalLight`, `ShadeLambert`, and lighting unit tests in `test_flat.pas`.
- [ ] 007.2 Implement `raster_flat.pas` (Top-Left rule) and seam test — add `Edge2D`, `FillTriangleTopLeft`, `FillTriangleTopLeftCoverage`, and verify zero cracks / zero double-writes across integer and fractional shared edges.
- [ ] 007.3 Implement `mod_04_flat_shading.pas` and wire registration — render Lambertian flat-shaded cube and pyramid with `T` toggling wireframe overlay; add headless render test in `test_flat.pas`.
