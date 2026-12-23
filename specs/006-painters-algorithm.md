# 006 — 03 Painter's algorithm

- Status: `implementing`
- Depends on: `005`

## Goal

Implement back-to-front triangle depth sorting via QuickSort, basic solid triangle filling, and the `03_painters_algo` tutorial module demonstrating both correct occlusion sorting and its cyclic-overlap failure mode.

## Invariants

From [000-constitution.md](000-constitution.md):

- Sorting orders triangles strictly descending by average view-space depth (`AvgZ = (V0.Pos.Z + V1.Pos.Z + V2.Pos.Z) / 3.0`) so farthest triangles draw first and nearest triangles overdraw them.
- Uses an explicit QuickSort implementation (no external sorting library).
- Back-face culling and near-plane clipping from `005` run before sorting.
- Zero SDL2 imports in `sort_depth.pas`, `raster_simple.pas`, or `mod_03_painters_algo.pas`.

## Behavior

### QuickSort Depth Sorter (`nazca3d/src/sort_depth.pas`)

```pascal
type
  TSortedTri = record
    Tri: TClipTri;
    AvgZ: Single;
    Color: TColor32;
  end;

function ComputeAvgZ(const Tri: TClipTri): Single; inline;
procedure QuickSortTrianglesBackToFront(var Arr: array of TSortedTri; LowIdx, HighIdx: Integer);
procedure SortTrianglesBackToFront(var Arr: array of TSortedTri; Count: Integer);
```

- `ComputeAvgZ` returns `(Tri[0].Pos.Z + Tri[1].Pos.Z + Tri[2].Pos.Z) / 3.0`.
- `QuickSortTrianglesBackToFront` uses Hoare partitioning with middle pivot `Pivot := Arr[LowIdx + ((HighIdx - LowIdx) div 2)].AvgZ`, ordering descending (`Arr[i].AvgZ > Pivot` advances `i`; `Arr[j].AvgZ < Pivot` decrements `j`). Safely returns immediately when `LowIdx >= HighIdx`.
- `SortTrianglesBackToFront(Arr, Count)` sorts `0 .. Count - 1` (no-op when `Count <= 1`).

### Basic Scanline Triangle Filler (`nazca3d/src/raster_simple.pas`)

```pascal
procedure FillTriangleFlatSimple(var Fb: TFramebuffer; const V0, V1, V2: TVec2; Color: TColor32);
```

- Sorts the 3 vertices by `Y` ascending (`V0.Y <= V1.Y <= V2.Y`).
- Splits into flat-bottom and flat-top spans and writes horizontal scanlines clipped to `[0..Fb.Width-1] x [0..Fb.Height-1]`.
- Guards degenerate zero-height spans (`dy = 0`) against division by zero.
- Formal Top-Left crack-free / overlap-free fill rules are introduced in `007` (`raster_flat.pas`).

### Module 03 (`nazca3d/src/mod_03_painters_algo.pas`)

- Registered in `initialization` with `Id = 3`, `Name = '03_painters_algo'`, `Title = 'Painter''s Algorithm (QuickSort)'`, `Summary = 'Back-to-front depth sorting and its cyclic-overlap failure mode'`.
- Clears framebuffer to `ColorRGB(14, 16, 26)`.
- When `State.AltMode` (`T` key) is `False` (default): renders 3 orbiting solid colored cubes at distinct depths, culled, near-clipped, QuickSorted back-to-front, and filled with `FillTriangleFlatSimple`.
- When `State.AltMode` (`T` key) is `True`: renders the classic **3-triangle cyclic overlap** (3 elongated CW triangles A, B, C arranged symmetrically around `(0, 0, 4.0)` such that each triangle overlaps in front of the next in a cycle `A > B > C > A`), demonstrating visually that no global per-triangle sort order can resolve cyclic occlusion.
- Expose `BuildCyclicOverlapTriangles(AngleRad: Single; out Tris: array of TClipTri)` so tests can inspect the exact geometry.

## Acceptance

- `nazca3d/tests/test_painters.pas` (`TestPaintersSuite`):
  - QuickSort produces monotonically non-increasing `AvgZ` on random, already-sorted, reverse-sorted, all-equal, single-element, and empty arrays.
  - Painter's occlusion pixel check: drawing a far blue triangle (`z = 8`) and a near red triangle (`z = 3`) after `SortTrianglesBackToFront` leaves the overlapping center pixel equal to red regardless of input order.
  - `BuildCyclicOverlapTriangles` produces 3 triangles with finite coordinates and non-zero screen area.
  - Headless render of `03_painters_algo` succeeds in both `AltMode = False` (multi-cube) and `AltMode = True` (cyclic overlap), producing non-background pixels.
- `make quality` exits `0`.
- Human checkpoint: `./target/debug/nazca3d --headless --module 03_painters_algo --frames 20 --dump target/03_painters_algo.ppm` exits `0` and produces a valid `640x480` P6 PPM.

## Out of scope

- Top-Left crack-free rasterization and Lambertian lighting (`007`).
- Per-pixel Z-buffer solving cyclic overlaps (`008`).

## Tasks

Check a box only in the change that implements that task. One change implements one task and stops. Set this spec to `done` in [INDEX.md](INDEX.md) only when every box is checked. Prefer one git commit per task. Keep each task atomic — do not join independent deliverables with "and".

- [x] 006.1 Implement `sort_depth.pas` and QuickSort tests — add `TSortedTri`, `ComputeAvgZ`, `QuickSortTrianglesBackToFront`, `SortTrianglesBackToFront`, and unit tests in `test_painters.pas`.
- [ ] 006.2 Implement `raster_simple.pas` and occlusion test — add `FillTriangleFlatSimple` with degenerate guards and verify near-over-far occlusion in `test_painters.pas`.
- [ ] 006.3 Implement `mod_03_painters_algo.pas` and wire registration — render multi-cube sorted scene and `T`-toggled cyclic-overlap scene with `BuildCyclicOverlapTriangles` tested in `test_painters.pas`.
