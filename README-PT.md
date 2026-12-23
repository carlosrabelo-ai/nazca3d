# nazca3d

Motor de renderização 3D por software (CPU-only) em Free Pascal que reconstrói técnicas clássicas da computação gráfica sobre um framebuffer linear ARGB8888 em RAM.

## Instalação

Compile a partir do código-fonte (requer Free Pascal `>= 3.2.2`, GNU Make e `libsdl2-dev`):

```bash
git clone https://github.com/username/nazca3d.git
cd nazca3d
make build-linux
./target/release/nazca3d
```

## Desenvolvimento

```bash
make build        # Build de debug em target/debug/nazca3d
make run          # Executa o binário de debug
make build-linux  # Build de release em target/release/nazca3d
make test         # Compila e executa os testes unitários
make quality      # Formata, verifica lint e testa
```

## Licença

Este projeto está licenciado sob a Licença MIT — veja [LICENSE](LICENSE) para detalhes.
