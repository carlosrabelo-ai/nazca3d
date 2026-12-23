# 005 — 02 Back-face culling

- Status: `implementing`
- Depends on: `004`

## Goal

Implement cross/dot back-face culling and 3D near-plane Sutherland-Hodgman triangle clipping and expose them in the runnable `02_backface_culling` tutorial module.

## Invariants

From [000-constitution.md](000-constitution.md):

- Front-facing triangles use CW vertex order `(v0 -> v1 -> v2)` in left-handed space.
- Outward face normal: `N = Normalize(Cross(v1 - v0, v2 - v0))`.
- View-space back-face test: visible iff `Dot(N, v0) < 0.0`; culled iff `Dot(N, v0) >= 0.0`.
- Near-plane clipping clips against `z >= ZNear` (default `ZNear = 0.1`), producing 0, 1, or 2 CW triangles with interpolated attributes.
- Zero SDL2 imports in `clip3d.pas` or `mod_02_backface_culling.pas`.

## Behavior

### 3D Clipping & Back-Face Culling (`nazca3d/src/clip3d.pas`)

```pascal
type
  TClipVertex = record
    Pos: TVec3;       { view-space position }
    WorldPos: TVec3;  { world-space position (used by 011 Phong) }
    Normal: TVec3;    { interpolated/face normal }
    U, V: Single;     { texture coordinates }
    Color: TColor32;  { vertex/face color }
    InvZ: Single;     { populated after projection }
  end;

  TClipTri = array[0..2] of TClipVertex;

function FaceNormal(const V0, V1, V2: TVec3): TVec3;
function IsBackface(const V0, V1, V2: TVec3): Boolean;
function LerpClipVertex(const A, B: TClipVertex; T: Single): TClipVertex;
procedure ClipTriangleNearPlane(
  const Tri: TClipTri;
  ZNear: Single;
  out OutTris: array of TClipTri;
  out OutCount: Integer
);
```

- `FaceNormal`: returns `Vec3Normalize(Vec3Cross(Vec3Sub(V1, V0), Vec3Sub(V2, V0)))`.
- `IsBackface`: computes `N := Vec3Cross(Vec3Sub(V1, V0), Vec3Sub(V2, V0))` and returns `Vec3Dot(N, V0) >= 0.0` (skips `Sqrt` since only the sign matters).
- `LerpClipVertex`: linearly interpolates `Pos`, `WorldPos`, `Normal`, `U`, `V`, and RGB channels of `Color` (with `A = $FF`) at parameter `T in [0..1]`.
- `ClipTriangleNearPlane`: runs Sutherland-Hodgman polygon clipping against half-space `P.Pos.Z >= ZNear`:
  - Iterates over the 3 directed edges `(Prev -> Curr)` of `Tri`:
    - `PrevIn := Prev.Pos.Z >= ZNear`, `CurrIn := Curr.Pos.Z >= ZNear`.
    - If `PrevIn` and `CurrIn`: emit `Curr`.
    - If `PrevIn` and not `CurrIn`: emit intersection `LerpClipVertex(Prev, Curr, t)`.
    - If not `PrevIn` and `CurrIn`: emit intersection `LerpClipVertex(Prev, Curr, t)`, then emit `Curr`.
    - Where `t := (ZNear - Prev.Pos.Z) / (Curr.Pos.Z - Prev.Pos.Z)`.
  - Resulting polygon vertex count `n`:
    - `n < 3`: `OutCount := 0`.
    - `n = 3`: `OutCount := 1`, emit `(poly[0], poly[1], poly[2])`.
    - `n = 4`: `OutCount := 2`, emit `(poly[0], poly[1], poly[2])` and `(poly[0], poly[2], poly[3])`.
  - Guards `Length(OutTris)` (writes at most `Length(OutTris)` triangles).

### Module 02 (`nazca3d/src/mod_02_backface_culling.pas`)

- Registered in `initialization` with `Id = 2`, `Name = '02_backface_culling'`, `Title = 'Back-Face Culling & Near Clip'`, `Summary = 'Cross/dot culling and Sutherland-Hodgman near-plane 3D clipping'`.
- Clears framebuffer to `ColorRGB(16, 20, 32)`.
- Renders a rotating cube whose Z center oscillates via `Z := 2.4 + 1.5 * Sin(TimeSec * 0.7)` so its front corner crosses `z = ZNear = 0.5` periodically (demonstrating clean near-plane clipping with zero behind-camera explosion).
- When `State.AltMode` (`T` key) is `False` (default): back-face culling ON — draws only front-facing triangles in bright emerald `ColorRGB(90, 235, 145)` after near-plane clipping.
- When `State.AltMode` (`T` key) is `True`: back-face culling OFF — draws all triangles (front in emerald, back-faces in muted red `ColorRGB(185, 70, 70)`).

## Acceptance

- `nazca3d/tests/test_clip3d.pas` (`TestClip3dSuite`):
  - `FaceNormal` of a front CW quad at `z = 5` yields `(0, 0, -1)`.
  - `IsBackface` returns `False` for CW front-facing triangle, `True` for reversed CCW back-facing triangle, and `True` for edge-on triangle.
  - `ClipTriangleNearPlane`: 3 vertices in front → `OutCount = 1` unchanged; 3 vertices behind → `OutCount = 0`; 1 vertex behind → `OutCount = 2` with all emitted `Pos.Z >= ZNear - 1e-5` and interpolated `U, V` matching linear ratio; 2 vertices behind → `OutCount = 1` with exact `ZNear` intersection vertices.
  - Headless module check: rendering `02_backface_culling` at `AltMode = False` produces strictly fewer lit wireframe pixels than `AltMode = True` and draws without crashing when a cube vertex crosses `z < ZNear`.
- `make quality` exits `0`.
- Human checkpoint: `./target/debug/nazca3d --headless --module 02_backface_culling --frames 45 --dump target/02_backface_culling.ppm` exits `0` and writes a valid `640x480` P6 PPM.

## Out of scope

- Depth sorting (`006`) and filled triangle rasterization (`006`..`008`).
- Z-buffer, shading, textures, raycasting, and fixed-point (`007`..`013`).

## Tasks

Check a box only in the change that implements that task. One change implements one task and stops. Set this spec to `done` in [INDEX.md](INDEX.md) only when every box is checked. Prefer one git commit per task. Keep each task atomic — do not join independent deliverables with "and".

- [x] 005.1 Implement `FaceNormal` and `IsBackface` in `clip3d.pas` — define `TClipVertex`, `TClipTri`, normal/culling functions, and unit tests in `test_clip3d.pas`.
- [ ] 005.2 Implement `LerpClipVertex` and `ClipTriangleNearPlane` — add Sutherland-Hodgman near-plane clipping (0/1/2 output triangles) and tests covering all 4 vertex-count cases plus attribute interpolation.
- [ ] 005.3 Implement `mod_02_backface_culling.pas` and wire registration — oscillating near-plane cube with `T` toggling culling on/off; add headless pixel-count comparison test in `test_clip3d.pas`.
