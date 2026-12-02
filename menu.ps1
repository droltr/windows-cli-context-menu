# SPDX-License-Identifier: GPL-3.0-or-later
$ErrorActionPreference = 'Stop'
$scriptDir = $PSScriptRoot
$lastActionExitCode = 0

function Show-Menu {
    Clear-Host
    Write-Host ''
    Write-Host '============================================================' -ForegroundColor Cyan
    Write-Host '    AI Cli Tools - Context Menu Manager' -ForegroundColor Cyan
    Write-Host '    Created by https://github.com/droltr' -ForegroundColor Cyan
    Write-Host '============================================================' -ForegroundColor Cyan
    Write-Host ''
    $installed = Test-Path -LiteralPath 'HKCU:\Software\Classes\Directory\Background\shell\AI_Menu'
    if ($installed) { Write-Host '[OK] Current-user menu is installed' -ForegroundColor Green }
    else { Write-Host '[!] Current-user menu is not installed yet' -ForegroundColor Yellow }
    Write-Host ''
    Write-Host '  [1] Install / Refresh Menu'
    Write-Host '  [2] Check Tools'
    Write-Host '  [3] Install Missing Tools'
    Write-Host '  [4] Uninstall Menu (current user)'
    Write-Host '  [5] Remove Legacy Machine-wide Menu (admin)'
    Write-Host '  [6] Exit'
    Write-Host ''
    Write-Host 'Menu uninstall removes registry entries only; programs stay installed.' -ForegroundColor DarkGray
    return Read-Host 'Your choice (1-6)'
}

do {
    $choice = Show-Menu
    if ($choice -notin @('1', '2', '3', '4', '5', '6')) {
        Write-Host 'Invalid choice' -ForegroundColor Red
        continue
    }
    $arguments = @()
    switch ($choice) {
        '1' { }
        '2' { $arguments = @('-CheckTools') }
        '3' { $arguments = @('-InstallMissing') }
        '4' { $arguments = @('-Uninstall') }
        '5' { $arguments = @('-RemoveLegacyMachineMenu') }
        '6' { break }
    }
    if ($choice -eq '6') { break }
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $scriptDir 'install-context-menu.ps1') @arguments
    $lastActionExitCode = $LASTEXITCODE
    if ($lastActionExitCode -ne 0) { Write-Host "[!] Action exited with code $lastActionExitCode" -ForegroundColor Red }
    Write-Host ''
    Write-Host '============================================================' -ForegroundColor Gray
    Read-Host 'Press ENTER to continue' | Out-Null
} while ($true)

Write-Host 'Goodbye!' -ForegroundColor Cyan
exit $lastActionExitCode
