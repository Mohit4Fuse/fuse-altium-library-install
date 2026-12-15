# Fuse Altium library tool: installer

Installs the Fuse Altium library tool (private repo `Mohit4Fuse/fuse-altium-library`) with everything it needs:
git, GitHub CLI, uv + Python 3.12 and packages (olefile, pymupdf, CadQuery), Claude Code, the `lib` command,
the team Mouser key and the Altium settings for this machine. Then it runs `lib doctor`.

You need: an invite to the private repo (ask the librarian), a Claude account, and Altium Designer
(on Windows, or in a Parallels VM on a Mac).

**macOS** (Terminal):

    curl -fsSL https://raw.githubusercontent.com/Mohit4Fuse/fuse-altium-library-install/main/install.sh | bash

**Windows** (PowerShell):

    irm https://raw.githubusercontent.com/Mohit4Fuse/fuse-altium-library-install/main/install.ps1 | iex

Re-run the same line at any time to repair or update. This repo holds only these two scripts: no library
content and no keys.
