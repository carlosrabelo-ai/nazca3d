# Arquitetura

Visão técnica do *pipeline* de renderização por software (CPU-only) do `nazca3d`, layout de memória, convenções matemáticas e arquitetura de módulos.

## Pipeline de Renderização

Cada módulo tutorial renderiza diretamente sobre um *framebuffer* linear `ARGB8888` em memória RAM gerenciado por `framebuffer.pas`:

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

## Layout de Memória do Framebuffer

- Tipo de pixel: `TColor32 = LongWord` (inteiro sem sinal de `32 bits`).
- Empacotamento de canais (`ARGB8888`): `($AA shl 24) or ($RR shl 16) or ($GG shl 8) or $BB`.
- Armazenamento linear *row-major*: `Pixels[Y * Width + X]` com tamanho `Width * Height`.
- Coordenadas de tela: `(0, 0)` no canto superior esquerdo, `+X` para a direita, `+Y` para baixo; centros de pixel em `(x + 0.5, y + 0.5)`.
- Leituras fora dos limites retornam `0`; escritas fora dos limites são ignoradas silenciosamente.

## Sistema de Coordenadas e Convenções Matemáticas

- **Orientação (*handedness*)**: Espaço de mundo e visão *left-handed* (`+X` direita, `+Y` cima, `+Z` à frente afastando-se da câmera).
- **Layout de matriz**: Vetor-coluna `TMat4 = array[0..3, 0..3] of Single` indexado como `M[row, col]`, composto da direita para a esquerda (`M * V`).
- **Sentido das faces frontais (*winding*)**: Horário (CW) visto de fora.
- **Normal da face**: `N = Vec3Normalize(Vec3Cross(V1 - V0, V2 - V0))`, apontando para fora em triângulos CW no espaço *left-handed*.
- **Back-face culling**: Um triângulo é descartado quando `Vec3Dot(N, V0) >= 0.0` (vetor da origem até `V0`).
- **Near-plane clipping**: Sutherland-Hodgman recorta triângulos contra `Z >= ZNear` (`0.2`), interpolando atributos e produzindo 0, 1 ou 2 triângulos.
- **Projeção perspectiva** (`Mat4Perspective`):
  - `f = 1 / Tan(FovY / 2)`
  - `M[0,0] = f / Aspect`, `M[1,1] = f`
  - `M[2,2] = ZFar / (ZFar - ZNear)`, `M[2,3] = -(ZNear * ZFar) / (ZFar - ZNear)`
  - `M[3,2] = 1.0`
  - Mapeamento para tela: `InvZ = 1 / Clip.W`, `Screen.X = (NDC.X + 1) * 0.5 * W`, `Screen.Y = (1 - NDC.Y) * 0.5 * H`.

## Rasterização e Buffer de Profundidade

- **Regra Top-Left**: Os intervalos verticais e horizontais de *scanline* usam intervalos inteiros semiabertos `[Ceil(v - 0.5), Ceil(w - 0.5))` avaliados em `Double` nos centros de pixel `(x + 0.5, y + 0.5)`, garantindo zero frestas e zero sobreposições entre triângulos adjacentes que compartilham uma aresta.
- **Z-Buffer de Profundidade Inversa (`1/z`)**: `TZBuffer` armazena `InvZ = 1.0 / viewZ` inicializado em `0.0` (`z = +infinity`). Como `1/z` varia linearmente em espaço de tela sob projeção perspectiva, a interpolação linear por *scanline* produz profundidade hiperbólica exata. Um fragmento passa se e somente se `InvZ > Zb.InvZ[idx]`.
- **Interpolação com Correção de Perspectiva**: Os rasterizadores texturizado (`raster_tex.pas`) e Phong (`raster_phong.pas`) interpolam linearmente `Attr * InvZ` e `InvZ`, dividindo por `InvZ` a cada pixel aprovado.

## Formato de Ponto Fixo 16.16

- `TFixed16 = LongInt`: 16 bits inteiros com sinal e 16 bits fracionários (`FIXED_SHIFT = 16`, `FIXED_ONE = 65536`, `FIXED_HALF = 32768`).
- A multiplicação expande para `Int64` antes do deslocamento aritmético à direita: `SarInt64(Int64(A) * Int64(B), 16)`.
- A divisão desloca o dividendo 16 bits à esquerda e satura em `High(LongInt)`/`Low(LongInt)` para divisor zero.
- A raiz quadrada (`FixSqrt`) usa algoritmo inteiro bit a bit em `QWord` sem qualquer operação de FPU.
- A trigonometria (`FixSin`, `FixCos`) lê uma tabela `TrigSinLUT` de 1024 entradas inicializada uma única vez na partida.

## Isolamento da SDL2 e Registro de Módulos

- `sdl2_min.pas` fornece bindings mínimos e autocontidos da ABI C da `libSDL2` (`SDL_Init`, criação de janela/renderer/textura streaming, polling de eventos e *blit*).
- `window.pas` encapsula `sdl2_min.pas` para abrir a janela e copiar `TFramebuffer.Pixels` (`SDL_PIXELFORMAT_ARGB8888`).
- Nenhuma unit do motor, rasterizador, matemática ou módulo tutorial importa `sdl2_min` ou `window`.
- `module_api.pas` expõe um registro plano (`TModuleDesc`) ordenado por ID numérico. `main.pas` registra explicitamente todos os 10 módulos tutoriais (`01_wireframe` .. `10_fixed_point`) junto com o módulo diagnóstico `00_testcard`.
- `runner.pas` conduz tanto o modo `--headless` (`Dt = 1/60s` fixo e exportação P6 PPM opcional) quanto o modo interativo SDL2.

Veja [README-PT.md](../README-PT.md) e [MODULES-PT.md](MODULES-PT.md) para uso e explicações detalhadas de cada módulo.
