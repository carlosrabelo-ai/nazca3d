# 009 — 06 Gouraud shading

- Status: `implementing`
- Depends on: `008`

## Goal

Compute smooth per-vertex normals, add procedural UV-sphere and torus meshes, and implement Z-buffered Gouraud RGB interpolation in the runnable `06_gouraud_shading` tutorial module.

## Invariants

From [000-constitution.md](000-constitution.md):

- All procedural sphere and torus triangles use CW front-face winding when viewed from outside in left-handed space.
- Smooth vertex normals are unit-length vectors (`|N| = 1.0`).
- Gouraud shading evaluates lighting **once per vertex**, then linearly (bilinearly in scanline/span form) interpolates `(R, G, B)` across triangle pixels using the Top-Left rule and `1/z` Z-buffer.
- Zero SDL2 imports in `mesh.pas`, `lighting.pas`, `raster_gouraud.pas`, or `mod_06_gouraud_shading.pas`.

## Behavior

### Smooth Normals & Curved Meshes (`nazca3d/src/mesh.pas`)

Extend `mesh.pas` with:

```pascal
procedure MeshComputeVertexNormals(var M: TMesh);
function MeshCreateSphere(Stacks, Slices: Integer): TMesh;
function MeshCreateTorus(MajorSegs, MinorSegs: Integer; MajorR, MinorR: Single): TMesh;
```

- `MeshComputeVertexNormals`: resets every `Vertices[i].Normal` to `(0, 0, 0)`, accumulates unnormalized face cross product `Cross(V1 - V0, V2 - V0)` into each triangle's 3 vertices (area-weighted), and normalizes each vertex normal via `Vec3Normalize`.
- `MeshCreateSphere(Stacks, Slices)`: clamps `Stacks >= 4`, `Slices >= 6`, radius `1.0` centered at origin. Generates `(Stacks + 1) * (Slices + 1)` vertices with spherical coordinates, analytical outward normal `= Pos`, texture coordinates `(u = slice / Slices, v = stack / Stacks)`, and CW outward triangles.
- `MeshCreateTorus(MajorSegs, MinorSegs, MajorR, MinorR)`: clamps `MajorSegs >= 8`, `MinorSegs >= 6`. Generates `(MajorSegs + 1) * (MinorSegs + 1)` vertices with exact outward tube normals, UVs in `[0..1]`, and CW outward triangles.

### Per-Vertex Float Lighting (`nazca3d/src/lighting.pas`)

Extend `lighting.pas` with:

```pascal
procedure ShadeLambertRGB(
  const Normal: TVec3;
  const Light: TDirectionalLight;
  BaseColor: TColor32;
  out R, G, B: Single
);
```

- Computes the same Lambertian formula as `ShadeLambert`, returning floating-point `R`, `G`, `B` in `[0.0 .. 255.0]` without premature integer rounding so Gouraud gradients remain smooth.

### Gouraud Scanline Rasterizer (`nazca3d/src/raster_gouraud.pas`)

```pascal
procedure FillTriangleGouraudZ(
  var Fb: TFramebuffer;
  var Zb: TZBuffer;
  const V0, V1, V2: TScreenVertex
);
```

- Uses exact Top-Left half-open scanline bounds (`Ceil(v - 0.5)` .. `Ceil(w - 0.5) - 1`, sampling at `y + 0.5`, `x + 0.5`).
- Simultaneously interpolates `InvZ`, `R`, `G`, and `B` along the active left and right edges, then steps linearly across `x` with sub-pixel pre-stepping `((x + 0.5) - xL)`.
- Writes pixel only when `ZbTestAndSet(Zb, x, y, invZ)` returns `True`.
- Clamps `R`, `G`, `B` to `[0..255]` and packs with `ColorRGB(Byte(Round(r)), Byte(Round(g)), Byte(Round(b)))`.

### Module 06 (`nazca3d/src/mod_06_gouraud_shading.pas`)

- Registered in `initialization` with `Id = 6`, `Name = '06_gouraud_shading'`, `Title = 'Gouraud Shading'`, `Summary = 'Smooth per-vertex normals and bilinear RGB interpolation'`.
- Clears framebuffer to `ColorRGB(12, 16, 26)` and Z-buffer to `0.0`.
- Renders a rotating sphere (`Stacks = 14, Slices = 20`) on the left and a rotating torus (`MajorSegs = 20, MinorSegs = 12, MajorR = 0.85, MinorR = 0.32`) on the right.
- When `State.AltMode` (`T` key) is `False` (default): renders smooth Gouraud shading via `FillTriangleGouraudZ`.
- When `State.AltMode` (`T` key) is `True`: renders flat shading (`FillTriangleFlatZ`) on the exact same geometry for direct visual comparison.

## Acceptance

- `nazca3d/tests/test_gouraud.pas` (`TestGouraudSuite`):
  - `MeshCreateSphere(12, 16)` produces unit-length outward radial normals (`|N| = 1 ± 1e-4`, `Dot(N, Pos) > 0.99`) and finite UVs in `[0..1]`.
  - `MeshCreateTorus(16, 12, 1.0, 0.3)` produces unit-length normals and non-zero CW triangles.
  - `MeshComputeVertexNormals` on a 2-triangle bent quad averages both incident face normals at shared vertices.
  - `FillTriangleGouraudZ`: triangle with red `(255,0,0)`, green `(0,255,0)`, blue `(0,0,255)` vertices produces smoothly varying RGB channels across an interior horizontal scanline (midpoint strictly intermediate, not equal to any corner).
  - Z-buffer occlusion: near triangle still occludes far Gouraud triangle.
  - Headless render of `06_gouraud_shading` succeeds in both Gouraud and Flat comparison modes and produces distinct pixel outputs (`diffCount > 0`).
- `make quality` exits `0`.
- Human checkpoint: `./target/debug/nazca3d --headless --module 06_gouraud_shading --frames 25 --dump target/06_gouraud_shading.ppm` exits `0` and produces a valid `640x480` P6 PPM.

## Out of scope

- UV texture mapping (`010`).
- Per-pixel normal interpolation and specular Phong lighting (`011`).

## Tasks

Check a box only in the change that implements that task. One change implements one task and stops. Set this spec to `done` in [INDEX.md](INDEX.md) only when every box is checked. Prefer one git commit per task. Keep each task atomic — do not join independent deliverables with "and".

- [x] 009.1 Add `MeshComputeVertexNormals`, `MeshCreateSphere`, and `MeshCreateTorus` to `mesh.pas` — include unit tests verifying CW winding and unit-length outward normals in `test_gouraud.pas`.
- [x] 009.2 Add `ShadeLambertRGB` to `lighting.pas` — return float `[0..255]` channels and test boundary dot products in `test_gouraud.pas`.
- [ ] 009.3 Implement `raster_gouraud.pas` (`FillTriangleGouraudZ`) — Top-Left Z-buffered RGB interpolation with smooth-gradient and occlusion tests in `test_gouraud.pas`.
- [ ] 009.4 Implement `mod_06_gouraud_shading.pas` and wire registration — render sphere and torus with `T` toggling Gouraud vs Flat shading; add headless diff test.
