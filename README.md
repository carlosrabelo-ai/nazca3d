# nazca3d

Pure CPU software 3D rendering engine in Free Pascal rebuilding classic graphics techniques over an ARGB8888 RAM framebuffer.

## Installation

Build from source (requires Free Pascal `>= 3.2.2`, GNU Make, and `libsdl2-dev`):

```bash
git clone https://github.com/username/nazca3d.git
cd nazca3d
make build-linux
./target/release/nazca3d
```

## Development

```bash
make build        # Debug build into target/debug/nazca3d
make run          # Run the debug binary
make build-linux  # Release build into target/release/nazca3d
make test         # Compile and run unit tests
make quality      # Format, lint, and test
```

## License

This project is licensed under the MIT License — see [LICENSE](LICENSE) for details.
