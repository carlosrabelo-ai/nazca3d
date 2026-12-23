# 002 — Test infrastructure

- Status: `implementing`
- Depends on: `001`

## Goal

Provide the canonical root and component Makefiles, all 10 executable `.make/*.sh` automation scripts, and the standalone Free Pascal unit test harness gated by `make quality`.

## Invariants

From [000-constitution.md](000-constitution.md):

- Both `Makefile` and `nazca3d/Makefile` start with `MAKEFLAGS += --no-print-directory`, blank line, `.DEFAULT_GOAL := help`, blank line, and one alphabetical `.PHONY` declaration.
- Neither `Makefile` invokes `fpc` or `ptop` directly; root delegates with `$(MAKE) -C nazca3d <target>`, component delegates with `../.make/<script>.sh`.
- No target aliases (`deb`, `format`, `tests`, `all`) and no `build-windows` target.
- `make build` is debug (`-g -gl -O-` → `target/debug/nazca3d`, units in `target/units/`); `make build-linux` is release (`-O2 -Xs` → `target/release/nazca3d`, units in `target/units/release/`).
- `make quality` runs `fmt.sh`, then `lint.sh` (`-Sehw`), then `test.sh`, stopping on the first failure (`set -euo pipefail`).
- Packaging (`package`, `.deb`), installation (`install`, `uninstall`, `install-system`, `uninstall-system`), and Windows cross-compilation (`build-windows`) targets are intentionally omitted for this project per `.skeleton.yaml` (`install: false`, `package: false`, `install_system: false`, `windows: false`).
- `nazca3d/tests/test_main.pas` never compiles `main.pas`; it uses `-Fu"$ROOT_DIR/src"`.

## Behavior

### Canonical Makefiles (`Makefile` and `nazca3d/Makefile`)

Shared `.PHONY` list (alphabetical):

```makefile
.PHONY: build build-linux check clean fmt help lint quality run setup test
```

Targets with `## ` descriptions:

- `help`: Show available targets (component uses `grep -hE '^[a-zA-Z_-]+:.*## ' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*## "} {printf "  %-17s %s\n", $$1, $$2}'`).
- `setup`: Check that `fpc` (and optional `ptop` notice) is on `PATH`.
- `build`: Debug build into `target/debug/nazca3d`.
- `build-linux`: Release build for Linux into `target/release/nazca3d`.
- `run`: Run the debug program (`target/debug/nazca3d`, forwarding `ARGS` if provided or direct exec).
- `test`: Compile and run `nazca3d/tests/test_main.pas`.
- `check`: Compile `src/main.pas` with `-Sew` (warnings as errors) into `target/units/`.
- `lint`: Compile `src/main.pas` with `-Sehw` (warnings and hints as errors) into `target/units/`.
- `fmt`: Format `*.pas`, `*.pp`, `*.inc`, `*.lpr` under `nazca3d/src` and `nazca3d/tests` using `ptop`.
- `quality`: Run `fmt` + `lint` + `test`.
- `clean`: Remove `target/`.

### Automation Scripts (`.make/*.sh`, all `chmod +x`)

Every script begins with `#!/usr/bin/env bash` and `set -euo pipefail`, defaults `FPC="${FPC:-fpc}"`, `PTOP="${PTOP:-ptop}"`, `BINARY_NAME="${BINARY_NAME:-nazca3d}"`, `REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"`, `ROOT_DIR="$REPO_ROOT/nazca3d"`, `TARGET_DIR="${TARGET_DIR:-$REPO_ROOT/target}"`:

1. `setup.sh`: verifies `fpc` exists on `PATH` (exits `1` with `fpc not found on PATH` if missing) and prints `fpc <version>`.
2. `build.sh`: compiles `$ROOT_DIR/src/main.pas` with `-Mobjfpc -Sc -g -gl -O- -FU"$TARGET_DIR/units" -o"$TARGET_DIR/debug/$BINARY_NAME"`.
3. `build-linux.sh`: compiles `$ROOT_DIR/src/main.pas` with `-Mobjfpc -Sc -O2 -Xs -FU"$TARGET_DIR/units/release" -o"$TARGET_DIR/release/$BINARY_NAME"`.
4. `run.sh`: verifies `-x "$TARGET_DIR/debug/$BINARY_NAME"` (else prints `Binary not found: ...` and `Run 'make build' first.` to `StdErr` and exits `1`) and runs `exec "$BIN" "$@"`.
5. `test.sh`: compiles `$ROOT_DIR/tests/test_main.pas` with `-Mobjfpc -Sc -FU"$TARGET_DIR/units" -Fu"$ROOT_DIR/src" -Fu"$ROOT_DIR/tests" -o"$TARGET_DIR/test/${BINARY_NAME}-tests"`, prints `Running tests...`, and runs `exec "$TEST_BIN" "$@"`.
6. `check.sh`: compiles `$ROOT_DIR/src/main.pas` with `-Mobjfpc -Sc -Sew -FU"$TARGET_DIR/units" -o"$TARGET_DIR/units/$BINARY_NAME"`.
7. `lint.sh`: compiles `$ROOT_DIR/src/main.pas` with `-Mobjfpc -Sc -Sehw -FU"$TARGET_DIR/units" -o"$TARGET_DIR/units/$BINARY_NAME"`.
8. `fmt.sh`: verifies `ptop` on `PATH` (exits `1` with `ptop not found on PATH` if missing); formats every `*.pas`, `*.pp`, `*.inc`, `*.lpr` under `$ROOT_DIR/src` and `$ROOT_DIR/tests` via temp file + `mv`.
9. `quality.sh`: executes `fmt.sh`, `lint.sh`, and `test.sh` sequentially.
10. `clean.sh`: executes `rm -rf "$TARGET_DIR"`.

### Free Pascal Test Harness (`nazca3d/tests/`)

- `test_harness.pas`:
  - `Check(Cond: Boolean; const Msg: String)` — increments passed counter if `True`, else increments failed counter and prints `FAIL: <Msg>`.
  - `CheckIntEq(Actual, Expected: Int64; const Msg: String)` — prints actual vs expected on mismatch.
  - `CheckFloatNear(Actual, Expected, Eps: Double; const Msg: String)` — checks `Abs(Actual - Expected) <= Eps`.
  - `CheckColorEq(Actual, Expected: TColor32; const Msg: String)` — prints hex `$AARRGGBB` actual vs expected on mismatch.
  - `RunTestGroup(const Name: String)` — prints `[group] <Name>`.
  - `ReportSummary`: prints `<passed> passed, <failed> failed` and calls `Halt(1)` if `failed > 0`.
- `test_framebuffer.pas`:
  - `TestFramebufferSuite`: tests `ColorARGB`/`ColorRGB` pack/unpack round-trip, `FbInit`/`FbFree`/`FbClear`, bounds-checked `FbPutPixel`/`FbGetPixel` (negative and `>= Width/Height`), `FbRenderTestCard` corner pixel determinism, and `PpmWriteFile` header + exact byte length (`Length(Header) + W * H * 3`) + invalid path error string.
- `test_main.pas`:
  - `program test_main;` calls `TestFramebufferSuite` and `ReportSummary`. Later specs (`003`..`013`) append their `Test*Suite` calls here.

## Acceptance

- `make` (no args) displays the sorted help table containing all 11 targets (`build` through `test`).
- `make setup` prints `fpc 3.2.2` (or installed `>= 3.2.2` version) and exits `0`.
- `make build` produces `target/debug/nazca3d`; `make build-linux` produces `target/release/nazca3d`.
- `make check`, `make lint`, `make test`, and `make quality` all exit `0`.
- `make clean` removes `target/`.
- Running `make test` after temporarily breaking an assertion exits non-zero and prints `FAIL:`.

## Out of scope

- Debian packaging and install/uninstall targets (intentionally omitted by constitution `000`).
- CLI parser, module registry, SDL2 bindings, and interactive runner (`003`).
- Tutorial rendering modules (`004`..`013`).
- Expanded README and `docs/` documentation (`014`).

## Tasks

Check a box only in the change that implements that task. One change implements one task and stops. Set this spec to `done` in [INDEX.md](INDEX.md) only when every box is checked. Prefer one git commit per task. Keep each task atomic — do not join independent deliverables with "and".

- [x] 002.1 Add root `Makefile` and `nazca3d/Makefile` — create both canonical Makefiles with opening lines, single alphabetical `.PHONY`, `grep+awk` help, and no aliases or `build-windows`.
- [ ] 002.2 Add build/run/clean scripts — create executable `.make/setup.sh`, `.make/build.sh`, `.make/build-linux.sh`, `.make/run.sh`, and `.make/clean.sh`; verify `make setup`, `make build`, `make build-linux`, and `make clean`.
- [ ] 002.3 Add quality scripts and Pascal test harness — create `.make/check.sh`, `.make/lint.sh`, `.make/fmt.sh`, `.make/test.sh`, `.make/quality.sh`, plus `nazca3d/tests/test_harness.pas`, `test_framebuffer.pas`, and `test_main.pas`; verify `make quality` passes.
