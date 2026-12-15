# M.A.D

A modern take on Scorched Earth / Tank Wars: turn-based artillery on carvable terrain, stylized 3D with comic-book flair, real experimental tech vs alien weapons. Built in **Godot 4.8**.

Status: pre-production (grey-box prototype in progress).

## Getting started
1. Install [Godot 4.8 stable](https://godotengine.org/download) (standard build, not .NET).
2. Install [Git LFS](https://git-lfs.com) and run `git lfs install` once.
3. Clone, then open `project.godot` in Godot.

## Running tests
Tests use [GdUnit4](https://github.com/godot-gdunit-labs/gdUnit4) (vendored in `addons/gdUnit4`). CI runs them on every PR. Locally on Windows (PowerShell), pointing at your Godot **console** exe:
```powershell
cd "C:\Users\rtsii\Desktop\M.A.D"
& "C:\Tools\Godot\Godot_v4.8-stable_win64_console.exe" --headless --path . -s -d res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://tests --ignoreHeadlessMode -c
```
Exit code 0 = all passed. An HTML report lands in `reports/` (git-ignored). Or use the GdUnit4 panel inside the editor.

## Docs
- [Game design](docs/GDD.md)
- [Roadmap](docs/ROADMAP.md)
- [Decisions](docs/decisions.md)
- [How we work (for AI sessions and humans)](CLAUDE.md) · [Workflow](docs/workflow.md) · [Working with Rob](docs/working-with-rob.md) · [Hand-checks](docs/hand-checks.md)
