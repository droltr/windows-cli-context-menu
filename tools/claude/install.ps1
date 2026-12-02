# SPDX-License-Identifier: GPL-3.0-or-later
# Claude Code: observational Test, explicit Install.
param([ValidateSet('Test', 'Install')][string]$Action = 'Test')

. "$PSScriptRoot\..\shared\command-path.ps1"
. "$PSScriptRoot\..\shared\installer-runner.ps1"
$config = Get-ToolConfiguration 'claude'

function Test-Installed {
    $exe = Resolve-ToolExecutable $config
    if (-not $exe) { return $false }
    try {
        $version = & $exe --version 2>&1
        return ($LASTEXITCODE -eq 0 -and [bool]($version -match '\(Claude Code\)'))
    }
    catch { return $false }
}

function Complete-Install {
    Repair-ToolUserPath $config
    exit 0
}

if ($Action -eq 'Test') {
    if (Test-Installed) { exit 0 }
    exit 1
}
if (Test-Installed) { Complete-Install }

if (Invoke-PowerShellInstall -ScriptCommand 'irm https://claude.ai/install.ps1 | iex' -Configuration $config) {
    if (Test-Installed) { Complete-Install }
}

$method = Invoke-WingetInstall -PackageId $config.WingetId
Update-SessionPath
if ($method -and (Test-Installed)) { Complete-Install }

Write-Host "  Manual install: $($config.OfficialUrl)" -ForegroundColor Cyan
exit 1
