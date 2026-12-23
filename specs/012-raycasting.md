# 012 — 09 Raycasting

- Status: `implementing`
- Depends on: `003`, `010`

## Goal

Implement a Wolfenstein 3D-style 2.5D grid raycaster using the Digital Differential Analysis (DDA) algorithm with fisheye-free perpendicular distance, textured walls, and interactive navigation in the `09_raycasting` tutorial module.

## Invariants

From [000-constitution.md](000-constitution.md):

- Grid maps store cell value `0` for empty space and `1..4` for solid wall material IDs.
- Out-of-bounds cell queries return solid wall `1` so rays always terminate safely.
- Uses **perpendicular wall distance** (`sideDist - deltaDist`) rather than Euclidean distance to prevent fisheye distortion.
- `RayCamMove` prevents the camera from entering any solid wall cell or coming closer than `WALL_PAD = 0.2`.
- Zero SDL2 imports in `raycaster.pas` or `mod_09_raycasting.pas`.

## Behavior

### Grid Map, Camera, DDA & Renderer (`nazca3d/src/raycaster.pas`)

```pascal
type
  TGridMap = record
    Width: Integer;
    Height: Integer;
    Cells: array of Byte; { 0 = empty, 1..4 = wall material }
  end;

  TRayCamera = record
    PosX, PosY: Double;
    DirX, DirY: Double;
    PlaneX, PlaneY: Double; { perpendicular camera plane, length 0.66 (~66 deg FOV) }
  end;

  TRayHit = record
    Hit: Boolean;
    MapX, MapY: Integer;
    WallType: Byte;
    Side: Integer;          { 0 = X-side (NS wall), 1 = Y-side (EW wall) }
    PerpWallDist: Double;
    WallX: Double;          { exact hit offset in [0, 1) }
  end;

function MapCreateDefault16x16: TGridMap;
function MapGetCell(const Map: TGridMap; X, Y: Integer): Byte;
procedure RayCamInit(out Cam: TRayCamera; PosX, PosY, DirX, DirY, PlaneLen: Double);
procedure RayCamRotate(var Cam: TRayCamera; AngleRad: Double);
procedure RayCamMove(var Cam: TRayCamera; const Map: TGridMap; ForwardDist, StrafeDist: Double);
function CastRayDDA(const Map: TGridMap; const Cam: TRayCamera; CameraX: Double): TRayHit;
procedure RenderRaycaster(
  var Fb: TFramebuffer;
  const Map: TGridMap;
  const Cam: TRayCamera;
  const Textures: array of TTexture;
  ShowMinimap: Boolean
);
```

- `MapCreateDefault16x16`: returns a `16 x 16` enclosed dungeon with outer border walls (`1`), interior stone/brick pillars (`2`, `3`), and corridors (`4`) with open spawn area around `(2.5, 2.5)` facing `(+1, 0)`.
- `MapGetCell`: returns `1` if `X < 0`, `X >= Width`, `Y < 0`, or `Y >= Height`; otherwise `Cells[Y * Width + X]`.
- `RayCamInit`: normalizes `(DirX, DirY)` and sets perpendicular camera plane `PlaneX := -DirY * PlaneLen`, `PlaneY := DirX * PlaneLen`.
- `RayCamRotate`: applies a 2D rotation matrix simultaneously to `(DirX, DirY)` and `(PlaneX, PlaneY)`.
- `RayCamMove`: computes desired `(dx, dy)` from forward (`Dir`) and strafe (`Plane` normalized) displacements; tests X and Y axes **independently** with padding radius `0.2` against `MapGetCell = 0` so the player slides cleanly along walls and never clips inside.
- `CastRayDDA(Map, Cam, CameraX)` (`CameraX in [-1..+1]`):
  - `rayDirX := Cam.DirX + Cam.PlaneX * CameraX`, `rayDirY := Cam.DirY + Cam.PlaneY * CameraX`.
  - `mapX := Floor(Cam.PosX)`, `mapY := Floor(Cam.PosY)`.
  - `deltaDistX := 1e30` if `Abs(rayDirX) < 1e-12` else `Abs(1.0 / rayDirX)` (same for `Y`).
  - Computes `stepX`, `stepY`, `sideDistX`, `sideDistY`.
  - Loops (max `Map.Width + Map.Height + 16` steps): advances smaller `sideDist` axis by `deltaDist`, updates `mapX`/`mapY` and `side` (`0` for X step, `1` for Y step), stops when `MapGetCell(Map, mapX, mapY) > 0`.
  - Computes `perpWallDist := sideDistX - deltaDistX` (when `side = 0`) or `sideDistY - deltaDistY` (when `side = 1`), clamped `>= 1e-4`.
  - Computes `wallX := Cam.PosY + perpWallDist * rayDirY` (if `side = 0`) else `Cam.PosX + perpWallDist * rayDirX`, then `wallX := wallX - Floor(wallX)`.
- `RenderRaycaster`:
  - Draws solid ceiling gradient (top half, dark indigo/slate) and floor gradient (bottom half, warm charcoal/brown).
  - For each screen column `x` from `0` to `Fb.Width - 1`:
    - `cameraX := 2.0 * x / Fb.Width - 1.0`, casts `hit := CastRayDDA(Map, Cam, cameraX)`.
    - `lineHeight := Trunc(Fb.Height / hit.PerpWallDist)`.
    - `drawStart := Max(0, -lineHeight div 2 + Fb.Height div 2)`, `drawEnd := Min(Fb.Height - 1, lineHeight div 2 + Fb.Height div 2)`.
    - Selects wall texture `Textures[(hit.WallType - 1) mod Length(Textures)]`, samples column `u := hit.WallX`, vertically maps `v` from `0` to `1` across unclipped `lineHeight`.
    - When `hit.Side = 1`, darkens sampled color by 50%: `((c shr 1) and $007F7F7F) or $FF000000`.
  - When `ShowMinimap` is `True`: draws a compact top-left 2D grid overlay (`cellSize = 5` pixels), colored wall squares, player dot, and forward direction line via `DrawLine` (from `raster2d.pas`).

### Module 09 (`nazca3d/src/mod_09_raycasting.pas`)

- Registered in `initialization` with `Id = 9`, `Name = '09_raycasting'`, `Title = 'Raycasting 2.5D (DDA)'`, `Summary = 'Wolfenstein 3D-style grid raycasting with textured walls'`.
- Lazily builds 4 procedural wall textures on first render: brick (`TexCreateBrick(64)`), checkerboard (`TexCreateCheckerboard(64, 8, ...)`), UV grid (`TexCreateUVGrid(64)`), and tinted brick variant.
- Interactive controls: `W`/`S` forward/back (`speed = 3.0 * Dt`), `A`/`D` strafe, `Left`/`Right` rotate (`rotSpeed = 2.0 * Dt`).
- When no movement/rotation keys are held (including headless mode), applies a gentle deterministic viewing sweep around the spawn position so headless multi-frame dumps animate smoothly.
- `State.AltMode` (`T` key) toggles the 2D minimap overlay (default `True` so the relation between 2D grid and 2.5D columns is immediately clear).

## Acceptance

- `nazca3d/tests/test_raycasting.pas` (`TestRaycastingSuite`):
  - Exact distance: in a simple empty room with a solid wall at `x = 6`, camera at `(2.5, 2.5)` looking along `(+1, 0)` returns `Hit = True`, `Side = 0`, `MapX = 6`, `PerpWallDist = 3.5 ± 1e-4`.
  - Side detection: looking along `(0, +1)` returns `Side = 1`.
  - Fisheye invariance: facing a flat perpendicular wall at `x = 6`, `CastRayDDA` returns identical `PerpWallDist` (`3.5 ± 1e-3`) across `CameraX = -0.9, -0.5, 0.0, 0.5, 0.9`.
  - Wall collision: `RayCamMove` attempting to walk `10.0` units straight toward a wall stops before entering the wall cell (`MapGetCell(Map, Floor(Cam.PosX), Floor(Cam.PosY)) = 0`).
  - Headless render of `09_raycasting` produces distinct colors in ceiling (`y = 4`), wall center (`y = H div 2`), and floor (`y = H - 5`), and toggles pixel output cleanly with `AltMode` (minimap on/off).
- `make quality` exits `0`.
- Human checkpoint: `./target/debug/nazca3d --headless --module 09_raycasting --frames 15 --dump target/09_raycasting.ppm` exits `0` and produces a valid `640x480` P6 PPM.

## Out of scope

- Floor/ceiling affine casting (textured floors/ceilings) and sprite billboarding.
- Fixed-point arithmetic (`013`).

## Tasks

Check a box only in the change that implements that task. One change implements one task and stops. Set this spec to `done` in [INDEX.md](INDEX.md) only when every box is checked. Prefer one git commit per task. Keep each task atomic — do not join independent deliverables with "and".

- [x] 012.1 Implement `TGridMap` and `TRayCamera` in `raycaster.pas` — add `MapCreateDefault16x16`, `MapGetCell`, `RayCamInit`, `RayCamRotate`, `RayCamMove` with collision tests in `test_raycasting.pas`.
- [x] 012.2 Implement `CastRayDDA` in `raycaster.pas` — add DDA loop with perpendicular distance and zero-rayDir guards; add distance, side, and fisheye-invariance tests in `test_raycasting.pas`.
- [x] 012.3 Implement `RenderRaycaster` in `raycaster.pas` — draw ceiling/floor, textured wall strips with side-1 darkening, and optional 2D minimap overlay; add pixel-region tests.
- [ ] 012.4 Implement `mod_09_raycasting.pas` and wire registration — wire WASD/arrow controls, deterministic idle sweep, and `T` minimap toggle; add headless render test.
