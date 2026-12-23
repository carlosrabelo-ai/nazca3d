# nazca3d

Motor de renderização 3D por software (CPU-only) escrito do zero em Free Pascal com 10 módulos tutoriais progressivos sobre um *framebuffer* linear `ARGB8888` em RAM.

## Destaques

- Renderização 3D pura em CPU diretamente sobre um *framebuffer* linear `ARGB8888` em RAM, sem APIs gráficas aceleradas por hardware
- Dez módulos tutoriais progressivos que vão de linhas em *wireframe* até rasterização em ponto fixo `16.16` sem FPU
- Isolamento estrito da SDL2 limitado à criação de janela e *blit* do *framebuffer* em `sdl2_min.pas` e `window.pas`
- Modo *headless* com exportação binária P6 PPM para testes automatizados e capturas reproduzíveis
- Rasterização por *scanline* com regra Top-Left, Z-buffer hiperbólico `1/z`, texturização com correção de perspectiva e iluminação especular de Phong
- Raycasting 2.5D em grade estilo Wolfenstein 3D (DDA) com distância perpendicular sem distorção *fisheye* e minimapa 2D alternável
- Aritmética de ponto fixo `16.16` sem FPU, trigonometria por tabela (*LUT*) e rasterizador inteiro por *scanline*
- Estrutura rigorosa de qualidade em Free Pascal com formatação `ptop`, *lint* `-Sehw` e suítes de testes unitários e de integração

## Visão Geral

`nazca3d` reconstrói passo a passo as técnicas históricas da computação gráfica 3D em Free Pascal sem OpenGL, Vulkan, DirectX ou primitivas de desenho da SDL2. Cada pixel é calculado na CPU dentro de um buffer linear `ARGB8888` em memória RAM e exibido via *blit* em uma janela SDL2 ou exportado diretamente como imagem binária P6 PPM. Consulte [docs/ARCHITECTURE-PT.md](docs/ARCHITECTURE-PT.md) e [docs/MODULES-PT.md](docs/MODULES-PT.md) para detalhes do *pipeline* e guias de cada módulo.

## Pré-requisitos

- **Free Pascal Compiler (`fpc >= 3.2.2`)** — compila o motor e a suíte de testes
- **`ptop`** — formatador de código Free Pascal usado por `make fmt` (incluído nos utilitários do FPC)
- **`libsdl2-dev`** — biblioteca usada exclusivamente para criação de janela e *blit* do *framebuffer* em RAM
- **GNU `make`** — orquestra os alvos de compilação, verificação, *lint*, formatação, testes e execução

## Instalação

### Compilando a partir do código-fonte

`nazca3d` é compilado localmente a partir do código-fonte, sem alvos de instalação no sistema ou empacotamento:

```bash
git clone https://github.com/carlosrabelo/nazca3d.git
cd nazca3d
make build-linux
```

O binário otimizado de *release* é gravado em `./target/release/nazca3d`. Para desenvolvimento com símbolos de depuração, execute `make build`, que gera `./target/debug/nazca3d`.

## Início Rápido

```bash
make build
./target/debug/nazca3d --list
./target/debug/nazca3d --headless --module 08_phong_shading --frames 25 --dump target/08_phong_shading.ppm
```

## Uso

### Flags de CLI

| Flag | Descrição |
| --- | --- |
| `-h`, `--help` | Exibe esta mensagem de ajuda e sai |
| `-v`, `--version` | Exibe a versão (`nazca3d 0.1.0`) e sai |
| `--list` | Lista os módulos registrados e sai |
| `-m`, `--module <name\|id>` | Seleciona o módulo por nome ou ID numérico (também aceito como argumento posicional único) |
| `-w`, `--width <N>` | Largura do *framebuffer* (`64..3840`, padrão `640`) |
| `-H`, `--height <N>` | Altura do *framebuffer* (`64..2160`, padrão `480`) |
| `--headless` | Renderiza sem abrir janela SDL2 |
| `--frames <N>` | Quantidade de quadros a renderizar (`>= 1`) |
| `--dump <path.ppm>` | Grava o quadro final renderizado como P6 PPM binário |

### Módulos Tutoriais

| ID | Nome | Técnica |
| --- | --- | --- |
| `0` | `00_testcard` | *Framebuffer* diagnóstico em gradiente `ARGB8888` |
| `1` | `01_wireframe` | Projeção perspectiva, matrizes 4x4, linhas Bresenham e *clipping* 2D Cohen-Sutherland |
| `2` | `02_backface_culling` | Normais por produto vetorial/escalar, *back-face culling* e *clipping* near-plane Sutherland-Hodgman |
| `3` | `03_painters_algo` | Ordenação de profundidade *back-to-front* (QuickSort) e demonstração de sobreposição cíclica |
| `4` | `04_flat_shading` | Rasterizador por *scanline* (regra Top-Left) e iluminação difusa Lambertiana |
| `5` | `05_zbuffer` | Buffer de profundidade inversa (`1/z`) por pixel e interpolação hiperbólica |
| `6` | `06_gouraud_shading` | Normais suavizadas por vértice, malhas de esfera/toro UV e interpolação bilinear RGB |
| `7` | `07_texture_mapping` | Texturas procedurais/PPM, UV afim (estilo PS1) vs correção de perspectiva (estilo Quake) |
| `8` | `08_phong_shading` | Interpolação de normais com correção de perspectiva e reflexão especular de Phong por pixel |
| `9` | `09_raycasting` | Raycasting 2.5D em grade (DDA), distância sem *fisheye*, paredes texturizadas e minimapa 2D |
| `10` | `10_fixed_point` | Matemática de ponto fixo `16.16` sem FPU, *LUT* trigonométrica e rasterizador Z-buffer inteiro |

### Atalhos de Teclado Interativos

| Tecla | Ação |
| --- | --- |
| `T` | Alterna o modo comparativo do módulo (*overlay* wireframe, profundidade, afim/perspectiva, minimapa etc.) |
| `P` | Alterna correção de perspectiva vs mapeamento afim em `10_fixed_point` |
| `Space` | Pausa / retoma a animação |
| `W`/`A`/`S`/`D`, Setas | Move/desloca/gira a câmera em `09_raycasting` |
| `F12` | Exporta o quadro atual para `nazca3d_<module>.ppm` |
| `ESC` / `Q` | Sai |

### Exemplos

```bash
# Abre a janela interativa iniciando no sombreamento de Phong (ID posicional, flag ou make run)
./target/debug/nazca3d 8
./target/debug/nazca3d --module 08_phong_shading
make run 8

# Renderiza 20 quadros headless de mapeamento de textura em 800x600
./target/debug/nazca3d --headless --module 07_texture_mapping --width 800 --height 600 --frames 20 --dump target/tex.ppm

# Exporta o cubo em ponto fixo sem FPU
./target/debug/nazca3d --headless --module 10_fixed_point --frames 25 --dump target/fixed.ppm
```

## Estrutura do Projeto

```text
nazca3d/
├── src/          # Units do motor e os 10 módulos tutoriais progressivos (mod_01..mod_10)
└── tests/        # Suítes de testes unitários e de integração em Free Pascal (test_main.pas)
docs/             # Guias bilíngues de arquitetura e dos módulos tutoriais
specs/            # Especificações de design e checklists de tarefas (000..014)
target/           # Artefatos de build (target/debug/, target/release/, target/test/, ignorado no git)
.make/            # Scripts shell que suportam os alvos do Makefile
.skeleton.yaml    # Flags de recursos do esqueleto do projeto
Makefile          # Makefile orquestrador na raiz
```

## Desenvolvimento

```bash
make setup        # Verifica dependências de desenvolvimento fpc, ptop e SDL2
make build        # Compilação debug em target/debug/nazca3d
make build-linux  # Compilação release em target/release/nazca3d
make run          # Executa o build debug (ex.: make run 5 ou make run ARGS="...")
make test         # Compila e executa a suíte de testes Free Pascal
make check        # Verificação estrita de compilação (-Sew)
make lint         # Verificação estrita de lint (-Sehw)
make fmt          # Formata fontes Pascal com ptop
make quality      # Formata, faz lint e executa todos os testes
make clean        # Remove os artefatos em target/
```

## Licença

Este projeto está licenciado sob a Licença MIT — veja [LICENSE](LICENSE) para mais detalhes.
