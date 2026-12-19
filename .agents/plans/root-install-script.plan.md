# Root install script for built platform instruction layers

## Goal

Add a root `install.sh` script that invokes one or more platform installers under `dist/<platform>-agent-instruction-layer/install.sh` in `global` or `workspace` mode, failing cleanly if requested platforms have not been built yet.

## Scope

In scope:

- `install.sh` at the project root — argument parsing, pre-flight validation, and delegation to built platform installers.
- `tests/install_test.sh` — POSIX `sh` unit test suite covering happy and sad paths in isolated temp directories.
- `README.md` — document `./install.sh` usage and `./tests/install_test.sh`.
- `.agents/plans/root-install-script.plan.md` — this plan.

Out of scope:

- Changes to `build.sh`, `templates/*`, or root rule `*.md` files.
- Automatically running `./build.sh` when `dist/` is missing.

## Steps

1. Write this plan file in `.agents/plans/root-install-script.plan.md`.
2. Create executable `install.sh` at the project root.
3. Create executable `tests/install_test.sh` covering single/multiple/`all` platforms, deduplication, `help`, invalid arguments, missing builds, and non-executable installers.
4. Update `README.md` with `./install.sh` usage and `./tests/install_test.sh`.
5. Run `sh -n` on `install.sh` and `tests/install_test.sh`, and run `./install.sh help`. Leave running unit tests to Luke.

## Files touched

- `.agents/plans/root-install-script.plan.md` (new)
- `install.sh` (new)
- `tests/install_test.sh` (new)
- `README.md`

## Verification

- `sh -n install.sh tests/install_test.sh` exits 0 with no output.
- `./install.sh help` prints usage and exits 0.
- Unit tests in `tests/install_test.sh` (run manually by Luke).
