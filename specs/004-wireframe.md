# 004 — 01 Wireframe

- Status: `implementing`
- Depends on: `002`, `003`

## Goal

Implement 3D vector/4x4 matrix math, perspective projection, Bresenham line drawing, Cohen-Sutherland 2D clipping, mesh primitives/OBJ loading, and the runnable `01_wireframe` tutorial module.

## Invariants

From [000-constitution.md](000-constitution.md):

- Left-handed world/view space (`+X` right, `+Y` up, `+Z` forward); column-vector matrices `M[row, col]` (`v' = M * v`).
- `Mat4Perspective` maps `z = ZNear -> ndc.z = 0`, `z = ZFar -> ndc.z = 1`, `clip.w = z`.
- Viewport transform: `sx = (ndc.x + 1.0) * 0.5 * W`, `sy = (1.0 - ndc.y) * 0.5 * H`.
- Cube and pyramid triangles use clockwise (CW) front-face winding when viewed from outside.
- `mod_01_wireframe.pas` registers `Id = 1`, `Name = '01_wireframe'`; once linked, `GetDefaultModuleIndex` selects `01_wireframe`.
- Zero SDL2 imports in `math3d.pas`, `raster2d.pas`, `mesh.pas`, or `mod_01_wireframe.pas`.

## Behavior

### 3D Math (`nazca3d/src/math3d.pas`)

```pascal
type
  TVec2 = record X, Y: Single; end;
  TVec3 = record X, Y, Z: Single; end;
  TVec4 = record X, Y, Z, W: Single; end;
  TMat4 = array[0..3, 0..3] of Single; { M[row, col] }

function Vec3(X, Y, Z: Single): TVec3; inline;
function Vec4(X, Y, Z, W: Single): TVec4; inline;
function Vec3Add(const A, B: TVec3): TVec3; inline;
function Vec3Sub(const A, B: TVec3): TVec3; inline;
function Vec3Scale(const A: TVec3; S: Single): TVec3; inline;
function Vec3Dot(const A, B: TVec3): Single; inline;
function Vec3Cross(const A, B: TVec3): TVec3; inline;
function Vec3Len(const A: TVec3): Single; inline;
function Vec3Normalize(const A: TVec3): TVec3;

function Mat4Identity: TMat4;
function Mat4Mul(const A, B: TMat4): TMat4;
function Mat4MulVec4(const M: TMat4; const V: TVec4): TVec4;
function Mat4MulPoint(const M: TMat4; const V: TVec3): TVec3;
function Mat4MulDir(const M: TMat4; const V: TVec3): TVec3;
function Mat4Translate(TX, TY, TZ: Single): TMat4;
function Mat4Scale(SX, SY, SZ: Single): TMat4;
function Mat4RotX(AngleRad: Single): TMat4;
function Mat4RotY(AngleRad: Single): TMat4;
function Mat4RotZ(AngleRad: Single): TMat4;
function Mat4Perspective(FovYRad, Aspect, ZNear, ZFar: Single): TMat4;
function ProjectToScreen(const ViewPos: TVec3; const Proj: TMat4; Width, Height: Integer; out Screen: TVec2; out InvZ: Single): Boolean;
```

- `Vec3Normalize` returns `(0, 0, 0)` when `Vec3Len(A) <= 1e-8`.
- `Mat4RotX/Y/Z` implement standard left-handed rotations matching the column-vector convention (`Mat4RotY(a)` maps `(0, 0, 1)` to `(Sin(a), 0, Cos(a))` and `(1, 0, 0)` to `(Cos(a), 0, -Sin(a))`).
- `Mat4Perspective` matches the exact formula in [000-constitution.md](000-constitution.md).
- `ProjectToScreen` multiplies `Proj * Vec4(ViewPos.X, ViewPos.Y, ViewPos.Z, 1.0)`. If `clip.W <= 1e-6`, returns `False`; otherwise computes `InvZ := 1.0 / clip.W`, NDC coordinates, viewport `(sx, sy)`, and returns `True`.

### 2D Clipping & Bresenham Line Drawing (`nazca3d/src/raster2d.pas`)

```pascal
const
  OUT_INSIDE = 0;
  OUT_LEFT   = 1;
  OUT_RIGHT  = 2;
  OUT_BOTTOM = 4;
  OUT_TOP    = 8;

function ClipLine2D(var X0, Y0, X1, Y1: Single; XMin, YMin, XMax, YMax: Single): Boolean;
procedure DrawLineClipped(var Fb: TFramebuffer; X0, Y0, X1, Y1: Integer; ClipMinX, ClipMinY, ClipMaxX, ClipMaxY: Integer; Color: TColor32);
procedure DrawLine(var Fb: TFramebuffer; X0, Y0, X1, Y1: Integer; Color: TColor32);
procedure DrawRectOutline(var Fb: TFramebuffer; X0, Y0, X1, Y1: Integer; Color: TColor32);
```

- `ClipLine2D` implements Cohen-Sutherland 4-bit outcodes against `[XMin..XMax] x [YMin..YMax]` (where `YMin` is top / `OUT_TOP` for `y < YMin` and `OUT_BOTTOM` for `y > YMax`):
  - Trivial accept when `(c0 or c1) = 0` → returns `True`.
  - Trivial reject when `(c0 and c1) <> 0` → returns `False`.
  - Subdivides the outside endpoint against the crossed boundary edge until accepted or rejected (guards against `dx = 0` / `dy = 0`).
- `DrawLineClipped` calls `ClipLine2D` with `Single` bounds `[ClipMinX..ClipMaxX] x [ClipMinY..ClipMaxY]`, rounds clipped endpoints with `Round`, and runs integer Bresenham line rasterization across all 8 octants (horizontal, vertical, diagonal, positive/negative slopes, reversed endpoints).
- `DrawLine` delegates to `DrawLineClipped` with `0, 0, Fb.Width - 1, Fb.Height - 1`.

### Mesh Representation & Loaders (`nazca3d/src/mesh.pas`)

```pascal
type
  TVertex = record
    Pos: TVec3;
    Normal: TVec3;
    U, V: Single;
    Color: TColor32;
  end;

  TTriangle = record
    I0, I1, I2: Integer;
    Color: TColor32;
  end;

  TMesh = record
    Vertices: array of TVertex;
    Triangles: array of TTriangle;
  end;

function MeshCreateCube: TMesh;
function MeshCreatePyramid: TMesh;
function MeshLoadOBJ(const Path: String; out Mesh: TMesh; out ErrMsg: String): Boolean;
```

- `MeshCreateCube`: unit cube centered at origin (`[-1..+1]^3`), 24 vertices (4 per face for clean UVs and normals) or 8 shared vertices (24 vertices preferred so UVs/normals stay clean across later modules `009`, `010`, `013`), 12 CW front-facing triangles, distinct vibrant per-face colors (front red, back cyan, left green, right yellow, top blue, bottom magenta).
- `MeshCreatePyramid`: base at `y = -1` (`[-1..1]` in X/Z), apex at `(0, +1, 0)`, 6 CW front-facing triangles (4 side faces + 2 base triangles).
- `MeshLoadOBJ`: parses ASCII Wavefront `.obj` lines (`v x y z`, `vt u v`, `vn nx ny nz`, `f ...` supporting `v`, `v/vt`, `v//vn`, and `v/vt/vn` indices including negative relative indices). Fan-triangulates quads and n-gons into CW triangles. On open/parse failure returns `False` with `ErrMsg := 'Error: failed to load OBJ file: ' + Path`.

### Module 01 (`nazca3d/src/mod_01_wireframe.pas`)

- Registered in `initialization` with `Id = 1`, `Name = '01_wireframe'`, `Title = 'Wireframe & 2D Clipping'`, `Summary = 'Perspective projection, 4x4 matrices, Bresenham, Cohen-Sutherland 2D clip'`.
- Also wired into `runner.pas` / `main.pas` unit `uses` list so registration executes at startup.
- Clears framebuffer to dark slate `ColorRGB(14, 18, 28)`.
- Transforms `MeshCreateCube` with `Mat4Translate(0, 0, 4.0) * Mat4RotY(TimeSec * 0.9) * Mat4RotX(TimeSec * 0.55)`.
- Projects all 3 vertices of each triangle (skipping edges with any endpoint behind `z <= 0.1`), drawing triangle edges in cyan/white via `DrawLineClipped`.
- When `State.AltMode` (`T` key) is `False`: clips against full framebuffer `[0..W-1] x [0..H-1]`.
- When `State.AltMode` (`T` key) is `True`: draws a bright amber inset clip box `[W div 4 .. 3*W div 4] x [H div 4 .. 3*H div 4]` and clips all cube edges against that inset box so Cohen-Sutherland 2D clipping is visually obvious.

## Acceptance

- `nazca3d/tests/test_math3d.pas` (`TestMath3dSuite`): verifies `Vec3Add/Sub/Dot/Cross/Normalize`, `Mat4Identity`, `Mat4Mul` associativity, `Mat4RotY(Pi/2)` mapping `(0,0,1) -> (1,0,0)`, `Mat4Perspective` mapping `(0,0,zNear) -> ndc.z=0` and `(0,0,zFar) -> ndc.z=1`, and `ProjectToScreen` rejecting `z <= 0`.
- `nazca3d/tests/test_raster2d.pas` (`TestRaster2dSuite`): verifies `ClipLine2D` trivial accept, trivial reject, partial clipping against all 4 boundaries, diagonal crossing both corners, and `DrawLine` covering endpoints and exact pixel counts in all 8 octants without writing outside bounds.
- `nazca3d/tests/test_mesh.pas` (`TestMeshSuite`): verifies `MeshCreateCube` has 12 triangles with positive outward CW normals from origin, `MeshCreatePyramid` has 6 triangles, and `MeshLoadOBJ` parses a temp OBJ file with `v`, `vt`, `vn`, and a quad `f` into 2 triangles.
- `make quality` exits `0`.
- Human checkpoint: `./target/debug/nazca3d --list` includes `1	01_wireframe	Wireframe & 2D Clipping`.
- Human checkpoint: `./target/debug/nazca3d --headless --module 01_wireframe --frames 15 --dump target/01_wireframe.ppm` exits `0` and produces non-background wireframe pixels (checked by an integration test asserting `> 500` pixels differ from `ColorRGB(14, 18, 28)`).

## Out of scope

- Back-face culling and 3D near-plane clipping (`005`).
- Depth sorting (`006`) and filled triangle rasterization (`006`..`008`).
- Lighting, Z-buffer, textures, raycasting, and fixed-point math (`007`..`013`).

## Tasks

Check a box only in the change that implements that task. One change implements one task and stops. Set this spec to `done` in [INDEX.md](INDEX.md) only when every box is checked. Prefer one git commit per task. Keep each task atomic — do not join independent deliverables with "and".

- [x] 004.1 Implement `math3d.pas` and `test_math3d.pas` — add vector/matrix math, `Mat4Perspective`, and `ProjectToScreen`; register `TestMath3dSuite` in `test_main.pas`.
- [x] 004.2 Implement `raster2d.pas` and `test_raster2d.pas` — add Cohen-Sutherland `ClipLine2D`, Bresenham `DrawLine`/`DrawLineClipped`, and `DrawRectOutline`; register `TestRaster2dSuite`.
- [x] 004.3 Implement `mesh.pas` and `test_mesh.pas` — add `TVertex`, `TTriangle`, `TMesh`, `MeshCreateCube`, `MeshCreatePyramid`, and `MeshLoadOBJ`; register `TestMeshSuite`.
- [x] 004.4 Implement `mod_01_wireframe.pas` and wire registration — render the rotating wireframe cube with `T` toggling the Cohen-Sutherland inset clip rectangle; link in `main.pas`.
- [ ] 004.5 Add `01_wireframe` headless render integration test — verify `01_wireframe` renders visible wireframe pixels in both full-screen and inset-clip modes via `test_main.pas`.
