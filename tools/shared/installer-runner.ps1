# SPDX-License-Identifier: GPL-3.0-or-later
# Runners report method outcomes; plugins validate resolution afterwards.
function Invoke-WingetInstall {
    param([Parameter(Mandatory=$true)][string]$PackageId)
    if (-not (Get-Command winget -CommandType Application -ErrorAction SilentlyContinue)) { return $false }
    try {
        & winget install --id $PackageId -e --source winget --silent --accept-package-agreements --accept-source-agreements 2>&1 | Out-Host
        # -1978335189 = 0x8A15002B: no applicable update. Accept only when
        # the caller subsequently validates that the tool is resolvable.
        return ($LASTEXITCODE -eq 0 -or $LASTEXITCODE -eq -1978335189)
    }
    catch { Write-Host "  [WARN] winget: $_" -ForegroundColor Yellow; return $false }
}

function Invoke-NpmInstall {
    param([Parameter(Mandatory=$true)][string]$PackageName)
    if (-not (Get-Command npm -CommandType Application -ErrorAction SilentlyContinue)) { return $false }
    try {
        & npm install -g $PackageName 2>&1 | Out-Host
        return ($LASTEXITCODE -eq 0)
    }
    catch { Write-Host "  [WARN] npm: $_" -ForegroundColor Yellow; return $false }
}

function Invoke-PowerShellInstall {
    param(
        [Parameter(Mandatory=$true)][string]$ScriptCommand,
        [Parameter(Mandatory=$true)][hashtable]$Configuration
    )
    try {
        # Only trusted installer source is encoded here; no Explorer/user paths.
        $source = '$ErrorActionPreference = ''Stop''; ' + $ScriptCommand
        $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($source))
        $hostPath = Get-PreferredPowerShell
        & $hostPath -NoProfile -NonInteractive -ExecutionPolicy Bypass -EncodedCommand $encoded 2>&1 | Out-Host
        Update-SessionPath
        # Script-only installers may never set a native exit code. Resolution
        # in the parent process is the success criterion, never LASTEXITCODE.
        return [bool](Resolve-ToolExecutable $Configuration)
    }
    catch { Write-Host "  [WARN] PowerShell installer: $_" -ForegroundColor Yellow; return $false }
}
