# Módulos Tutoriais

Referência passo a passo dos 10 módulos progressivos de renderização por software do `nazca3d`. Consulte [ARCHITECTURE-PT.md](ARCHITECTURE-PT.md) para as convenções compartilhadas e [README-PT.md](../README-PT.md) para os controles interativos.

## 01_wireframe

- **Units**: `math3d.pas`, `raster2d.pas`, `mesh.pas`, `mod_01_wireframe.pas`
- **Técnica**: Transformações *model/view* 4x4 com vetor-coluna, projeção perspectiva *left-handed*, desenho inteiro de linhas Bresenham e *clipping* 2D Cohen-Sutherland com *outcodes* (`OUT_LEFT`, `OUT_RIGHT`, `OUT_TOP`, `OUT_BOTTOM`).
- **Compromisso**: Renderização rápida apenas de arestas, sem remoção de superfícies ocultas nem preenchimento sólido.
- **Alternância `T`**: Alterna entre *clipping* na janela inteira e um retângulo de *clipping* interno para visualizar segmentos recortados.
- **Comando Headless**:

```bash
./target/debug/nazca3d --headless --module 01_wireframe --frames 25 --dump target/01_wireframe.ppm
```

## 02_backface_culling

- **Units**: `clip3d.pas`, `mod_02_backface_culling.pas`
- **Técnica**: Normal da face via `Vec3Normalize(Vec3Cross(V1 - V0, V2 - V0))`, descarte de faces traseiras quando `Vec3Dot(N, V0) >= 0` e *clipping* 3D Sutherland-Hodgman contra o plano próximo `Z >= 0.2`.
- **Compromisso**: Elimina aproximadamente metade dos triângulos de malhas fechadas antes da rasterização e evita inversão de projeção atrás da câmera, mas ainda não ordena faces frontais.
- **Alternância `T`**: Ativa ou desativa o *back-face culling* mantendo o *near-plane clipping*.
- **Comando Headless**:

```bash
./target/debug/nazca3d --headless --module 02_backface_culling --frames 25 --dump target/02_backface_culling.ppm
```

## 03_painters_algo

- **Units**: `sort_depth.pas`, `raster_simple.pas`, `mod_03_painters_algo.pas`
- **Técnica**: Cálculo de profundidade média por triângulo (`(z0 + z1 + z2) / 3`), ordenação QuickSort decrescente (*back-to-front*) e preenchimento sólido básico por *scanline*.
- **Compromisso**: Oclusão simples para objetos convexos separados, mas falha em polígonos que se interceptam e sobreposições cíclicas onde não existe ordem global válida.
- **Alternância `T`**: Alterna entre múltiplos cubos em órbita e uma demonstração de falha por sobreposição cíclica de 3 triângulos.
- **Comando Headless**:

```bash
./target/debug/nazca3d --headless --module 03_painters_algo --frames 25 --dump target/03_painters_algo.ppm
```

## 04_flat_shading

- **Units**: `lighting.pas`, `raster_flat.pas`, `mod_04_flat_shading.pas`
- **Técnica**: Rasterizador por *scanline* com regra Top-Left em precisão `Double` usando intervalos semiabertos `[Ceil(v - 0.5), Ceil(w - 0.5))` nos centros de pixel `(x + 0.5, y + 0.5)`, combinado com iluminação difusa direcional Lambertiana `I = Clamp01(Ambient + max(0, dot(N, L)) * Diffuse)`.
- **Compromisso**: Garante zero frestas e zero sobreposições entre triângulos adjacentes, porém superfícies curvas ficam facetadas porque a luz é constante por face.
- **Alternância `T`**: Sobrepõe arestas brancas das facetas via `DrawLine`.
- **Comando Headless**:

```bash
./target/debug/nazca3d --headless --module 04_flat_shading --frames 25 --dump target/04_flat_shading.ppm
```

## 05_zbuffer

- **Units**: `zbuffer.pas`, `raster_z.pas`, `mod_05_zbuffer.pas`
- **Técnica**: Buffer de profundidade inversa por pixel armazenando `InvZ = 1 / viewZ` limpo em `0.0`. A interpolação linear por *scanline* de `1/z` com *pre-stepping* subpixel produz profundidade hiperbólica exata. Os triângulos são desenhados sem ordenação.
- **Compromisso**: Elimina o custo de ordenação e resolve geometria interpenetrante e sobreposição cíclica ao custo de memória extra (`Width * Height * 4` bytes) e testes por pixel.
- **Alternância `T`**: Alterna entre saída colorida sombreada e visualização direta de profundidade em escala de cinza (`ZbToGrayscale`).
- **Comando Headless**:

```bash
./target/debug/nazca3d --headless --module 05_zbuffer --frames 25 --dump target/05_zbuffer.ppm
```

## 06_gouraud_shading

- **Units**: `mesh.pas`, `lighting.pas`, `raster_gouraud.pas`, `mod_06_gouraud_shading.pas`
- **Técnica**: Normais suavizadas por vértice ponderadas por área, malhas procedurais de esfera UV e toro, avaliação Lambertiana em ponto flutuante (`ShadeLambertRGB`) nos vértices e interpolação linear RGB em *scanlines* Top-Left com Z-buffer.
- **Compromisso**: Aparência difusa suave em superfícies curvas com baixo custo por pixel, mas perde brilhos especulares nítidos situados no interior dos triângulos.
- **Alternância `T`**: Alterna entre sombreamento Gouraud suavizado e sombreamento Flat sobre as mesmas malhas de esfera e toro.
- **Comando Headless**:

```bash
./target/debug/nazca3d --headless --module 06_gouraud_shading --frames 25 --dump target/06_gouraud_shading.ppm
```

## 07_texture_mapping

- **Units**: `texture.pas`, `raster_tex.pas`, `mod_07_texture_mapping.pas`
- **Técnica**: Texturas `ARGB8888` *row-major* com geradores procedurais (xadrez, tijolo, grade UV), leitor binário P6 PPM e amostragem *nearest-neighbor* com repetição (*wrap*). Compara interpolação afim (`U, V`) com correção de perspectiva (`U * InvZ, V * InvZ`, dividida por `InvZ` por pixel).
- **Compromisso**: O mapeamento afim evita divisão por pixel (estilo PS1), mas distorce visivelmente sob escorço acentuado; a correção de perspectiva (estilo Quake) mantém linhas retas ao custo de duas divisões por pixel.
- **Alternância `T`**: Alterna entre correção de perspectiva (padrão) e mapeamento afim.
- **Comando Headless**:

```bash
./target/debug/nazca3d --headless --module 07_texture_mapping --frames 20 --dump target/07_texture_mapping.ppm
```

## 08_phong_shading

- **Units**: `lighting.pas`, `raster_phong.pas`, `mod_08_phong_shading.pas`
- **Técnica**: Interpolação com correção de perspectiva das normais e posições de vértice (`N * InvZ`, `WorldPos * InvZ`, divididas por `InvZ` e renormalizadas por pixel), avaliando reflexão ambiente, difusa e especular de Phong `R = 2 * dot(N, L) * N - L`, `spec = pow(max(0, dot(R, V)), Shininess)`.
- **Compromisso**: Produz brilhos especulares nítidos e suaves mesmo em triângulos grossos, com maior custo computacional por pixel do que Gouraud.
- **Alternância `T`**: Alterna entre sombreamento Phong por pixel (padrão) e Gouraud com iluminação Phong por vértice.
- **Comando Headless**:

```bash
./target/debug/nazca3d --headless --module 08_phong_shading --frames 25 --dump target/08_phong_shading.ppm
```

## 09_raycasting

- **Units**: `raycaster.pas`, `mod_09_raycasting.pas`
- **Técnica**: Raycasting 2.5D em grade utilizando Digital Differential Analysis (DDA). Avança pelas fronteiras da grade usando `deltaDist` e `sideDist`, calcula distância perpendicular sem distorção *fisheye* (`sideDist - deltaDist`), renderiza tiras verticais texturizadas com escurecimento de 50% nas faces `Side = 1` e oferece movimento deslizante com margem de colisão (`WALL_PAD = 0.2`).
- **Compromisso**: Renderização rápida para labirintos ortogonais internos sem projeção de polígonos 3D nem Z-buffer, limitada a paredes verticais em grade 2D uniforme.
- **Alternância `T`**: Ativa ou desativa a sobreposição do minimapa 2D no canto superior esquerdo (padrão ligado).
- **Comando Headless**:

```bash
./target/debug/nazca3d --headless --module 09_raycasting --frames 15 --dump target/09_raycasting.ppm
```

## 10_fixed_point

- **Units**: `fixed16.pas`, `raster_fixed.pas`, `mod_10_fixed_point.pas`
- **Técnica**: Matemática inteira pura em ponto fixo `16.16` com sinal (`FIXED_ONE = 65536`), multiplicação/divisão expandidas para `Int64`, raiz quadrada inteira bit a bit `FixSqrt`, *LUT* seno/cosseno de 1024 entradas, matrizes 4x4 fixas, `TZBufferFix` e rasterizadores plano e texturizado afim sem FPU.
- **Compromisso**: Elimina todas as instruções de ponto flutuante do laço de renderização (otimização clássica pré-FPU), com menor faixa/precisão; pressionar `P` alterna entre correção de perspectiva `16.16` e texturização afim estilo PS1.
- **Alternância `T`**: Alterna entre faces texturizadas em ponto fixo (padrão; `P` alterna perspectiva vs afim) e faces sombreadas Lambertianas inteiras.
- **Comando Headless**:

```bash
./target/debug/nazca3d --headless --module 10_fixed_point --frames 25 --dump target/10_fixed_point.ppm
```
