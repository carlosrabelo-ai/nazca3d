# Tutorial Modules

Step-by-step reference for the 10 progressive software rendering modules in `nazca3d`. See [ARCHITECTURE.md](ARCHITECTURE.md) for shared conventions and [README.md](../README.md) for interactive controls.

## 01_wireframe

- **Units**: `math3d.pas`, `raster2d.pas`, `mesh.pas`, `mod_01_wireframe.pas`
- **Technique**: 4x4 column-vector model/view transforms, left-handed perspective projection, Bresenham integer line drawing, and Cohen-Sutherland 2D line clipping with outcodes (`OUT_LEFT`, `OUT_RIGHT`, `OUT_TOP`, `OUT_BOTTOM`).
- **Tradeoff**: Fast edge-only rendering with no hidden-surface removal or solid fill.
- **`T` Toggle**: Switches between full-viewport clipping and an inset clipping rectangle so clipped segments stay visibly bounded.
- **Headless Command**:

```bash
./target/debug/nazca3d --headless --module 01_wireframe --frames 25 --dump target/01_wireframe.ppm
```

## 02_backface_culling

- **Units**: `clip3d.pas`, `mod_02_backface_culling.pas`
- **Technique**: Face normal via `Vec3Normalize(Vec3Cross(V1 - V0, V2 - V0))`, back-face culling when `Vec3Dot(N, V0) >= 0`, and Sutherland-Hodgman 3D near-plane clipping against `Z >= 0.2`.
- **Tradeoff**: Eliminates roughly half of closed-mesh triangles before rasterization and prevents behind-camera projection inversion, though front faces remain unsorted.
- **`T` Toggle**: Enables or disables back-face culling while preserving near-plane clipping.
- **Headless Command**:

```bash
./target/debug/nazca3d --headless --module 02_backface_culling --frames 25 --dump target/02_backface_culling.ppm
```

## 03_painters_algo

- **Units**: `sort_depth.pas`, `raster_simple.pas`, `mod_03_painters_algo.pas`
- **Technique**: Average-Z calculation per triangle (`(z0 + z1 + z2) / 3`), descending QuickSort back-to-front ordering, and basic scanline solid fill.
- **Tradeoff**: Simple occlusion for separated convex objects, but fails on intersecting polygons and cyclic overlaps where no global draw order exists.
- **`T` Toggle**: Switches between orbiting multi-cube occlusion and a 3-triangle cyclic-overlap failure demonstration.
- **Headless Command**:

```bash
./target/debug/nazca3d --headless --module 03_painters_algo --frames 25 --dump target/03_painters_algo.ppm
```

## 04_flat_shading

- **Units**: `lighting.pas`, `raster_flat.pas`, `mod_04_flat_shading.pas`
- **Technique**: Top-Left-rule scanline rasterizer in `Double` precision using half-open spans `[Ceil(v - 0.5), Ceil(w - 0.5))` at pixel centers `(x + 0.5, y + 0.5)`, paired with Lambertian diffuse directional lighting `I = Clamp01(Ambient + max(0, dot(N, L)) * Diffuse)`.
- **Tradeoff**: Guarantees zero cracks and zero double-writes between adjacent triangles, though curved surfaces appear faceted because lighting is constant per face.
- **`T` Toggle**: Overlays white triangle facet edges via `DrawLine`.
- **Headless Command**:

```bash
./target/debug/nazca3d --headless --module 04_flat_shading --frames 25 --dump target/04_flat_shading.ppm
```

## 05_zbuffer

- **Units**: `zbuffer.pas`, `raster_z.pas`, `mod_05_zbuffer.pas`
- **Technique**: Per-pixel inverse-depth buffer storing `InvZ = 1 / viewZ` cleared to `0.0`. Linear scanline interpolation of `1/z` with sub-pixel pre-stepping yields exact hyperbolic depth. Triangles are drawn unsorted.
- **Tradeoff**: Eliminates sorting overhead and solves interpenetrating geometry and cyclic overlap at the cost of extra memory (`Width * Height * 4` bytes) and per-pixel depth comparisons.
- **`T` Toggle**: Switches between shaded color output and direct grayscale depth visualization (`ZbToGrayscale`).
- **Headless Command**:

```bash
./target/debug/nazca3d --headless --module 05_zbuffer --frames 25 --dump target/05_zbuffer.ppm
```

## 06_gouraud_shading

- **Units**: `mesh.pas`, `lighting.pas`, `raster_gouraud.pas`, `mod_06_gouraud_shading.pas`
- **Technique**: Area-weighted smooth per-vertex normals, procedural UV sphere and torus meshes, floating-point Lambertian evaluation (`ShadeLambertRGB`) at vertices, and linear RGB interpolation across Top-Left Z-buffered scanlines.
- **Tradeoff**: Smooth diffuse appearance across curved surfaces with low per-pixel cost, but misses sharp specular highlights located inside triangle interiors.
- **`T` Toggle**: Switches between smooth Gouraud shading and flat shading on the same sphere and torus meshes.
- **Headless Command**:

```bash
./target/debug/nazca3d --headless --module 06_gouraud_shading --frames 25 --dump target/06_gouraud_shading.ppm
```

## 07_texture_mapping

- **Units**: `texture.pas`, `raster_tex.pas`, `mod_07_texture_mapping.pas`
- **Technique**: Row-major `ARGB8888` textures with procedural generators (checkerboard, brick, UV grid), binary P6 PPM loading, and wrapped nearest-neighbor sampling. Compares affine interpolation (`U, V`) against perspective-correct interpolation (`U * InvZ, V * InvZ`, divided by `InvZ` per pixel).
- **Tradeoff**: Affine mapping avoids per-pixel division (PS1-style) but visibly warps under steep foreshortening; perspective correction (Quake-style) preserves straight lines at the cost of two divisions per pixel.
- **`T` Toggle**: Switches between perspective-correct (default) and affine texture mapping.
- **Headless Command**:

```bash
./target/debug/nazca3d --headless --module 07_texture_mapping --frames 20 --dump target/07_texture_mapping.ppm
```

## 08_phong_shading

- **Units**: `lighting.pas`, `raster_phong.pas`, `mod_08_phong_shading.pas`
- **Technique**: Perspective-correct interpolation of vertex normals and positions (`N * InvZ`, `WorldPos * InvZ`, divided by `InvZ` and re-normalized per pixel), evaluating Phong ambient, diffuse, and specular reflection `R = 2 * dot(N, L) * N - L`, `spec = pow(max(0, dot(R, V)), Shininess)`.
- **Tradeoff**: Produces crisp, smoothly moving specular highlights even across coarse triangles, at higher per-pixel computation cost than Gouraud.
- **`T` Toggle**: Switches between per-pixel Phong shading (default) and per-vertex Gouraud Phong shading.
- **Headless Command**:

```bash
./target/debug/nazca3d --headless --module 08_phong_shading --frames 25 --dump target/08_phong_shading.ppm
```

## 09_raycasting

- **Units**: `raycaster.pas`, `mod_09_raycasting.pas`
- **Technique**: 2.5D grid raycasting using Digital Differential Analysis (DDA). Advances along grid boundaries using `deltaDist` and `sideDist`, computes fisheye-free perpendicular distance (`sideDist - deltaDist`), renders textured vertical wall strips with 50% darkening on `Side = 1` faces, and supports collision-padded (`WALL_PAD = 0.2`) sliding movement.
- **Tradeoff**: Fast rendering for indoor orthogonal mazes without needing 3D polygon projection or a Z-buffer, limited to vertical walls on a uniform 2D grid.
- **`T` Toggle**: Toggles the top-left 2D minimap overlay (default on).
- **Headless Command**:

```bash
./target/debug/nazca3d --headless --module 09_raycasting --frames 15 --dump target/09_raycasting.ppm
```

## 10_fixed_point

- **Units**: `fixed16.pas`, `raster_fixed.pas`, `mod_10_fixed_point.pas`
- **Technique**: Pure integer `16.16` signed fixed-point math (`FIXED_ONE = 65536`), `Int64`-widened multiply/divide, bit-by-bit integer `FixSqrt`, 1024-entry sine/cosine LUT, fixed-point 4x4 matrices, `TZBufferFix`, and FPU-free flat and affine-textured triangle rasterizers.
- **Tradeoff**: Eliminates all floating-point instructions from the frame render loop (classic pre-FPU console/PC optimization), with reduced range/precision; pressing `P` toggles between perspective-correct `16.16` and PS1-style affine texturing.
- **`T` Toggle**: Switches between textured fixed-point faces (default; `P` toggles perspective-correct vs affine) and integer Lambertian flat-lit faces.
- **Headless Command**:

```bash
./target/debug/nazca3d --headless --module 10_fixed_point --frames 25 --dump target/10_fixed_point.ppm
```
