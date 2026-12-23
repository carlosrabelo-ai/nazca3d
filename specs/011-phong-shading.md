# 011 — 08 Phong shading

- Status: `implementing`
- Depends on: `009`

## Goal

Implement per-pixel perspective-correct normal interpolation and Phong ambient, diffuse, and specular reflection in the runnable `08_phong_shading` tutorial module.

## Invariants

From [000-constitution.md](000-constitution.md):

- Surface normals are interpolated perspective-correctly (`N * InvZ`, `WorldPos * InvZ`, divided by `InvZ`) and **re-normalized per pixel** before lighting evaluation.
- Specular reflection term is `0.0` whenever `Dot(N, L) <= 0.0`.
- All output RGB channels are clamped to `[0..255]`.
- Zero SDL2 imports in `lighting.pas`, `raster_phong.pas`, or `mod_08_phong_shading.pas`.

## Behavior

### Phong Material & Shader (`nazca3d/src/lighting.pas`)

Extend `lighting.pas` with:

```pascal
type
  TPhongMaterial = record
    BaseColor: TColor32;
    SpecularColor: TColor32;
    Ka: Single;         { ambient weight, e.g. 0.14 }
    Kd: Single;         { diffuse weight, e.g. 0.72 }
    Ks: Single;         { specular weight, e.g. 0.65 }
    Shininess: Single;  { exponent, e.g. 32.0 }
  end;

function MakePhongMaterial(
  BaseColor, SpecularColor: TColor32;
  Ka, Kd, Ks, Shininess: Single
): TPhongMaterial;

function ShadePhong(
  const WorldPos, Normal, CamPos: TVec3;
  const Light: TDirectionalLight;
  const Mat: TPhongMaterial
): TColor32;
```

Exact Phong lighting formula:

- `N := Vec3Normalize(Normal)`
- `L := Light.Dir` (normalized, pointing toward light)
- `V := Vec3Normalize(Vec3Sub(CamPos, WorldPos))`
- `ndotl := Vec3Dot(N, L)`
- If `ndotl <= 0.0`:
  - `diff := 0.0`, `spec := 0.0`
- Else:
  - `diff := ndotl`
  - `R := Vec3Sub(Vec3Scale(N, 2.0 * ndotl), L)` (reflected light vector)
  - `rdotv := Vec3Dot(Vec3Normalize(R), V)`
  - If `rdotv > 0.0` then `spec := Power(rdotv, Mat.Shininess)` else `spec := 0.0`
- Per channel (`r`, `g`, `b`):
  - `outC := Mat.Ka * baseC + Mat.Kd * diff * baseC * (lightC / 255.0) + Mat.Ks * spec * specC * (lightC / 255.0)`
  - Clamp to `[0..255]`, round, pack with `ColorRGB`.

### Phong Scanline Rasterizer (`nazca3d/src/raster_phong.pas`)

```pascal
procedure FillTrianglePhongZ(
  var Fb: TFramebuffer;
  var Zb: TZBuffer;
  const V0, V1, V2: TScreenVertex;
  const CamPos: TVec3;
  const Light: TDirectionalLight;
  const Mat: TPhongMaterial
);
```

- Uses Top-Left half-open scanline bounds (`Ceil(v - 0.5)` .. `Ceil(w - 0.5) - 1`) and `1/z` Z-buffer (`ZbTestAndSet`).
- At each vertex pre-multiplies `(NX, NY, NZ) * InvZ` and `(WX, WY, WZ) * InvZ`.
- Interpolates `InvZ`, `nxz, nyz, nzz`, and `wxz, wyz, wzz` linearly across edges and spans with sub-pixel pre-stepping.
- Per passing pixel (with `invZ > 1e-8`): recovers `pos := Vec3(wxz/invZ, wyz/invZ, wzz/invZ)` and `nrm := Vec3(nxz/invZ, nyz/invZ, nzz/invZ)`, calls `ShadePhong(pos, nrm, CamPos, Light, Mat)`, and writes the pixel.

### Module 08 (`nazca3d/src/mod_08_phong_shading.pas`)

- Registered in `initialization` with `Id = 8`, `Name = '08_phong_shading'`, `Title = 'Phong Shading (Per-Pixel Specular)'`, `Summary = 'Perspective-correct normal interpolation and specular highlights'`.
- Clears framebuffer to `ColorRGB(10, 14, 22)` and Z-buffer to `0.0`.
- Renders a rotating coarse glossy sphere (`Stacks = 8, Slices = 12`) and torus (`MajorSegs = 14, MinorSegs = 8`) with `Shininess = 48.0`, `Ks = 0.85` so a crisp specular highlight drifts smoothly across triangle interiors.
- When `State.AltMode` (`T` key) is `False` (default): renders per-pixel Phong via `FillTrianglePhongZ`.
- When `State.AltMode` (`T` key) is `True`: renders per-vertex Gouraud (`FillTriangleGouraudZ` using `ShadePhong` evaluated at vertices) so the user can toggle and immediately see Gouraud lose interior specular highlights.

## Acceptance

- `nazca3d/tests/test_phong.pas` (`TestPhongSuite`):
  - `ShadePhong`: specular peak is maximum when reflection vector `R` aligns with view vector `V`.
  - `ShadePhong`: `ndotl <= 0` yields zero diffuse and zero specular (exact `Ka * BaseColor`).
  - `ShadePhong`: increasing `Shininess` (`8 -> 32 -> 128`) strictly decreases off-peak specular intensity (`rdotv = 0.8`).
  - Interior highlight test: a single large triangle with tilted corner normals pointing away from the specular peak at corners, but interpolated normal passing through the peak at the triangle centroid, produces a strictly brighter center pixel under `FillTrianglePhongZ` than under `FillTriangleGouraudZ`.
  - Headless render of `08_phong_shading` differs between Phong (`AltMode = False`) and Gouraud (`AltMode = True`).
- `make quality` exits `0`.
- Human checkpoint: `./target/debug/nazca3d --headless --module 08_phong_shading --frames 25 --dump target/08_phong_shading.ppm` exits `0` and produces a valid `640x480` P6 PPM.

## Out of scope

- Normal/bump mapping and shadow mapping.
- 2.5D raycasting (`012`) and fixed-point arithmetic (`013`).

## Tasks

Check a box only in the change that implements that task. One change implements one task and stops. Set this spec to `done` in [INDEX.md](INDEX.md) only when every box is checked. Prefer one git commit per task. Keep each task atomic — do not join independent deliverables with "and".

- [x] 011.1 Add `TPhongMaterial`, `MakePhongMaterial`, and `ShadePhong` to `lighting.pas` — include specular-peak, dark-side, and shininess-monotonicity tests in `test_phong.pas`.
- [ ] 011.2 Implement `raster_phong.pas` (`FillTrianglePhongZ`) — add perspective-correct per-pixel normal interpolation and the centroid specular highlight test vs Gouraud.
- [ ] 011.3 Implement `mod_08_phong_shading.pas` and wire registration — render coarse glossy sphere and torus with `T` toggling Phong vs Gouraud; add headless diff test.
