# Architecture

Technical overview of the `nazca3d` pure-CPU software rendering pipeline, memory layout, mathematical conventions, and module architecture.

## Rendering Pipeline

Every tutorial module renders directly into a linear `ARGB8888` RAM framebuffer managed by `framebuffer.pas`:

```mermaid
flowchart LR
  M["Mesh (mesh.pas)"] --> MV["Model / View (math3d.pas)"]
  MV --> BFC["Back-Face Cull (clip3d.pas)"]
  BFC --> NPC["Near-Plane Clip (clip3d.pas)"]
  NPC --> PRJ["Perspective Project (math3d.pas)"]
  PRJ --> VP["Viewport Map (0..W, 0..H)"]
  VP --> RST["Rasterizer (Line / Flat / Z / Gouraud / Tex / Phong / Fixed16)"]
  RST --> FB["ARGB8888 RAM Framebuffer (framebuffer.pas)"]
  FB --> SDL["SDL2 Texture Blit (window.pas)"]
  FB --> PPM["Binary P6 PPM Dump (ppm.pas)"]
```

## Framebuffer Memory Layout

- Pixel type: `TColor32 = LongWord` (`32-bit` unsigned integer).
- Channel packing (`ARGB8888`): `($AA shl 24) or ($RR shl 16) or ($GG shl 8) or $BB`.
- Row-major linear storage: `Pixels[Y * Width + X]` with length `Width * Height`.
- Screen coordinates: `(0, 0)` at top-left, `+X` right, `+Y` down; pixel centers lie at `(x + 0.5, y + 0.5)`.
- Out-of-bounds reads return `0`; out-of-bounds writes are silently ignored.

## Coordinate System and Math Conventions

- **Handedness**: Left-handed world and view space (`+X` right, `+Y` up, `+Z` forward away from camera).
- **Matrix layout**: Column-vector `TMat4 = array[0..3, 0..3] of Single` indexed as `M[row, col]`, composed right-to-left (`M * V`).
- **Front-face winding**: Clockwise (CW) viewed from outside.
- **Face normal**: `N = Vec3Normalize(Vec3Cross(V1 - V0, V2 - V0))`, pointing outward for CW triangles in left-handed space.
- **Back-face culling**: A triangle is culled when `Vec3Dot(N, V0) >= 0.0` (view vector from origin to `V0`).
- **Near-plane clipping**: Sutherland-Hodgman clips triangles against `Z >= ZNear` (`0.2`), interpolating attributes and producing 0, 1, or 2 triangles.
- **Perspective projection** (`Mat4Perspective`):
  - `f = 1 / Tan(FovY / 2)`
  - `M[0,0] = f / Aspect`, `M[1,1] = f`
  - `M[2,2] = ZFar / (ZFar - ZNear)`, `M[2,3] = -(ZNear * ZFar) / (ZFar - ZNear)`
  - `M[3,2] = 1.0`
  - Screen mapping: `InvZ = 1 / Clip.W`, `Screen.X = (NDC.X + 1) * 0.5 * W`, `Screen.Y = (1 - NDC.Y) * 0.5 * H`.

## Rasterization and Depth Buffering

- **Top-Left Fill Rule**: Vertical and horizontal scanline spans use half-open integer intervals `[Ceil(v - 0.5), Ceil(w - 0.5))` evaluated in `Double` at pixel centers `(x + 0.5, y + 0.5)`, guaranteeing zero cracks and zero double-writes between adjacent triangles sharing an edge.
- **Inverse-Depth Z-Buffer (`1/z`)**: `TZBuffer` stores `InvZ = 1.0 / viewZ` cleared to `0.0` (`z = +infinity`). Because `1/z` varies linearly in screen space under perspective projection, linear scanline interpolation yields exact hyperbolic depth. A fragment passes iff `InvZ > Zb.InvZ[idx]`.
- **Perspective-Correct Attribute Interpolation**: Textured (`raster_tex.pas`) and Phong (`raster_phong.pas`) rasterizers linearly interpolate `Attr * InvZ` and `InvZ`, dividing by `InvZ` per passing pixel.

## Fixed-Point 16.16 Format

- `TFixed16 = LongInt`: 16 signed integer bits and 16 fractional bits (`FIXED_SHIFT = 16`, `FIXED_ONE = 65536`, `FIXED_HALF = 32768`).
- Multiplication widens to `Int64` before arithmetic right-shifting: `SarInt64(Int64(A) * Int64(B), 16)`.
- Division widens the dividend left by 16 bits and saturates to `High(LongInt)`/`Low(LongInt)` on zero divisor.
- Square root (`FixSqrt`) uses a pure `QWord` bit-by-bit integer algorithm with zero FPU operations.
- Trigonometry (`FixSin`, `FixCos`) reads a 1024-entry `TrigSinLUT` initialized once at startup.

## SDL2 Isolation and Module Registry

- `sdl2_min.pas` provides minimal self-contained C ABI bindings to `libSDL2` (`SDL_Init`, window/renderer/streaming texture creation, event polling, and blit).
- `window.pas` wraps `sdl2_min.pas` to open a window and blit `TFramebuffer.Pixels` (`SDL_PIXELFORMAT_ARGB8888`).
- Zero engine units, rasterizers, math units, or tutorial modules import `sdl2_min` or `window`.
- `module_api.pas` exposes a flat registry (`TModuleDesc`) sorted by numeric ID. `main.pas` explicitly registers all 10 tutorial modules (`01_wireframe` .. `10_fixed_point`) alongside the built-in `00_testcard` diagnostic module.
- `runner.pas` drives both `--headless` (fixed `Dt = 1/60s`, optional P6 PPM export) and interactive SDL2 execution modes.

See [README.md](../README.md) and [MODULES.md](MODULES.md) for usage and module-by-module explanations.
