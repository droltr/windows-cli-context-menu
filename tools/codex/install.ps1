# SPDX-License-Identifier: GPL-3.0-or-later
# Codex CLI: observational Test, explicit Install.
param([ValidateSet('Test', 'Install')][string]$Action = 'Test')

. "$PSScriptRoot\..\shared\command-path.ps1"
. "$PSScriptRoot\..\shared\installer-runner.ps1"
$config = Get-ToolConfiguration 'codex'

function Test-Installed {
    return [bool](Resolve-ToolExecutable $config)
}

function Complete-Install {
    . "$PSScriptRoot\..\shared\icon-converter.ps1"
    Export-ToolIcon -Executable (Resolve-ToolExecutable $config) -Destination (Join-Path $PSScriptRoot 'icon.ico') | Out-Host
    exit 0
}

if ($Action -eq 'Test') {
    if (Test-Installed) { exit 0 }
    exit 1
}
if (Test-Installed) { Complete-Install }

$method = Invoke-WingetInstall -PackageId $config.WingetId
Update-SessionPath
if ($method -and (Test-Installed)) { Complete-Install }

# npm is optional; never install it as a dependency.
if (Get-Command npm -CommandType Application -ErrorAction SilentlyContinue) {
    $method = Invoke-NpmInstall -PackageName '@openai/codex'
    Update-SessionPath
    if ($method -and (Test-Installed)) { Complete-Install }
}

Write-Host "  Manual install: $($config.OfficialUrl)" -ForegroundColor Cyan
exit 1
