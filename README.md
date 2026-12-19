# Agent Instruction Layers

Project-agnostic agent instructions maintained as root `*.md` files and bundled by `build.sh` into a directory of platform-specific agent instruction layers under `dist/`.

## Usage

### Building

```sh
./build.sh                 # Build all platforms
./build.sh claude gemini   # Build only Claude and Gemini
./build.sh help            # Show usage and exit (also accepts -h, --help)
```

`help`, `-h`, and `--help` reject extra arguments and exit without building or modifying `dist/`.

### Installing

Build `dist/` first with `./build.sh`, then run `./install.sh` to invoke one or more platform installers under `dist/<platform>-agent-instruction-layer/install.sh`:

```sh
./install.sh claude global                              # Install Claude globally
./install.sh claude gemini workspace /path/to/project   # Install Claude and Gemini into a project
./install.sh all global                                 # Install all platforms globally
./install.sh help                                       # Show usage and exit (also accepts -h, --help)
```

## How `build.sh` works

1. Validates every requested platform name (defaults to `cursor claude gemini chatgpt`).
2. Checks that at least one non-empty source `*.md` file exists in the project root, excluding `README.md` (case-insensitive), before modifying `dist/`.
3. For each requested platform:
   - Removes and recreates `dist/<platform>-agent-instruction-layer/`.
   - Copies `templates/<platform>/README.md` and `templates/<platform>/install.sh` into it, marking `install.sh` executable.
   - Concatenates all non-empty regular root `*.md` files (excluding `README.md`, case-insensitive) in alphabetical order, separated by `---`, into the platform's entry file.
   - Ensures each file ends with a trailing newline so `---` is never parsed as a Setext heading.

Directories, empty `*.md` files, and non-Markdown files are ignored.

## Platforms & output

| Platform | Tool | Output directory | Entry file |
| --- | --- | --- | --- |
| `cursor` | Cursor | `dist/cursor-agent-instruction-layer/` | `AGENTS.md` |
| `claude` | Claude Code | `dist/claude-agent-instruction-layer/` | `CLAUDE.md` |
| `gemini` | Google Antigravity | `dist/gemini-agent-instruction-layer/` | `AGENTS.md` |
| `chatgpt` | ChatGPT / Codex | `dist/chatgpt-agent-instruction-layer/` | `AGENTS.md` |

Each generated layer directory also includes its own `README.md` and `install.sh`. `dist/` is gitignored and regenerated on every build.

## Customising

- Add, edit, or remove root `*.md` files and re-run `./build.sh` to update the generated instruction layers (`README.md` is automatically excluded).
- Edit platform documentation or installers under `templates/<platform>/` rather than inside `dist/`.

## Tests

```sh
./tests/build_test.sh          # Run the build.sh test suite
./tests/build_test.sh help     # Show usage and exit (also accepts -h, --help)
./tests/install_test.sh        # Run the install.sh test suite
./tests/install_test.sh help   # Show usage and exit (also accepts -h, --help)
```

Tests run `build.sh`, root `install.sh`, and the platform installers in isolated temporary directories.
