# BEFORE ZERO RTX 5090 Edition

Copy this entire folder to the Windows PC with the RTX 5090 and 64 GB of RAM.
Install Docker Desktop in Linux container mode with its WSL 2 backend,
the NVIDIA driver, Godot 4.7.2, Python 3.12 x64, and Git for Windows.

If you cloned this branch, run `./tools/build_launcher.ps1` once to build the launcher.

Double-click `BEFORE  ZERO.exe`. If Godot is installed somewhere the
launcher does not detect, supply its path in PowerShell.

```powershell
& '.\BEFORE  ZERO.exe' -GodotExe 'C:\Path\To\Godot.exe'
```

The first launch sets up Python, builds the backend image, downloads the
Ollama models and installs OpenJev. It needs an internet connection.
Docker Desktop must have access to the NVIDIA GPU.

- New cities default to 1,280 × 1,280 metres.
- A new scenario defaults to 800 agents, with 60 using the three shared Ollama models.
- Ollama uses the NVIDIA GPU with three parallel requests per model and a 20 GB backend VRAM monitoring budget.
- OpenJev uses its existing CPU backend.

This edition keeps its Godot saves and Ollama volume under its own names.
The standard and RTX 5090 editions use the same local service ports, so run
one edition at a time if both are on the same PC.
