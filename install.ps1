# Fuse Altium library tool: installer for Windows (PowerShell, as yourself).
#   irm https://raw.githubusercontent.com/Mohit4Fuse/fuse-altium-library-install/main/install.ps1 | iex
# Safe to re-run: it installs what is missing, updates the rest, then runs `lib doctor`.
# Contains no library content and no keys: the library and the team Mouser key come from the private repo after login.
$ErrorActionPreference = 'Stop'
$Repo = 'Mohit4Fuse/fuse-altium-library'
$Dest = if ($env:FUSE_LIB_DIR) { $env:FUSE_LIB_DIR } else { Join-Path $HOME 'Fuse\Component_Library' }   # not under OneDrive
function Step($m) { Write-Host "`n==> $m" -ForegroundColor Cyan }
function Have($c) { [bool](Get-Command $c -ErrorAction SilentlyContinue) }
function RefreshPath { $env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User') + ";$HOME\.local\bin" }

Step 'git and GitHub CLI (winget)'
$wg = '--exact','--source','winget','--accept-package-agreements','--accept-source-agreements','--silent'
if (-not (Have git)) { winget install --id Git.Git @wg }
if (-not (Have gh))  { winget install --id GitHub.cli @wg }
RefreshPath

Step 'GitHub login (opens the browser)'
gh auth status -h github.com *> $null
if ($LASTEXITCODE -ne 0) { gh auth login -h github.com -p https -w }
gh auth setup-git
gh repo view $Repo *> $null
if ($LASTEXITCODE -ne 0) {
  Write-Host "No access to $Repo yet. Ask the librarian for an invite, accept it at https://github.com/$Repo/invitations, then run this again."
  return
}

Step "Library -> $Dest"
if (Test-Path (Join-Path $Dest '.git')) { git -C $Dest pull --ff-only }
else { New-Item -ItemType Directory -Force (Split-Path $Dest) | Out-Null; gh repo clone $Repo $Dest }

Step 'uv and Python packages'
if (-not (Have uv)) { powershell -ExecutionPolicy ByPass -c 'irm https://astral.sh/uv/install.ps1 | iex' }
RefreshPath
Push-Location $Dest; uv sync; Pop-Location

Step 'Claude Code'
if (-not (Have claude)) { powershell -ExecutionPolicy ByPass -c 'irm https://claude.ai/install.ps1 | iex' }
RefreshPath
$st = (claude auth status 2>$null) -join ''
if ($st -notmatch '"loggedIn":\s*true') { claude auth login }

Step 'Team Mouser key'
$Key = Join-Path $HOME '.mouser_key'
if (-not (Test-Path $Key) -or (Get-Item $Key).Length -eq 0) {
  $k = gh variable get MOUSER_API_KEY -R $Repo
  [IO.File]::WriteAllText($Key, $k.Trim())
  Write-Host 'saved to ~\.mouser_key (not shown)'
}

Step 'lib command'
$Bin = Join-Path $HOME '.local\bin'
New-Item -ItemType Directory -Force $Bin | Out-Null
Set-Content (Join-Path $Bin 'lib.cmd') "@echo off`r`nuv run -q --project `"$Dest`" python -I `"$Dest\_tools\lib.py`" %*" -Encoding ASCII
$up = [Environment]::GetEnvironmentVariable('Path','User')
if ($up -notlike "*$Bin*") { [Environment]::SetEnvironmentVariable('Path', "$up;$Bin", 'User') }
RefreshPath

Step 'Altium'
lib setup

Step 'Check'
lib doctor
Write-Host @"

Done. Open a new terminal, then:
  lib doctor --full      slow checks (Notion standard, Mouser, an Altium round-trip)
  lib new <MPN>          make a library part (Claude follows the strict process)
One-time: connect Notion at claude.ai > Settings > Connectors (the library standard lives there).
"@
