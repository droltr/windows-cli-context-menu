# SPDX-License-Identifier: GPL-3.0-or-later
<#
.SYNOPSIS
    Manages the current user's classic Explorer "AI Cli Tools" menu.
.DESCRIPTION
    Normal actions never require elevation. Only -RemoveLegacyMachineMenu
    removes the four old machine-wide AI_Menu keys, with an explicit UAC prompt.
#>
[CmdletBinding(DefaultParameterSetName='Register')]
param(
    [Parameter(ParameterSetName='Uninstall')][switch]$Uninstall,
    [Parameter(ParameterSetName='InstallMissing')][switch]$InstallMissing,
    [Parameter(ParameterSetName='Check')][switch]$CheckTools,
    [Parameter(ParameterSetName='Legacy')][switch]$RemoveLegacyMachineMenu,
    [Parameter(ParameterSetName='Register')]
    [Parameter(ParameterSetName='Uninstall')]
    [string]$RegistryBaseRoot = 'Registry::HKEY_CURRENT_USER\Software\Classes'
)

$ErrorActionPreference = 'Stop'
$toolsDir = Join-Path $PSScriptRoot 'tools'
$sharedDir = Join-Path $toolsDir 'shared'
. (Join-Path $sharedDir 'registry-helper.ps1')
. (Join-Path $sharedDir 'menu-command.ps1')

function Get-ToolPlugins {
    $plugins = @()
    foreach ($folder in (Get-ChildItem -LiteralPath $toolsDir -Directory -ErrorAction Stop | Where-Object { $_.Name -ne 'shared' })) {
        if (-not (Test-Path -LiteralPath (Join-Path $folder.FullName 'tool.conf.ps1'))) { continue }
        $config = Get-ToolConfiguration $folder.Name
        foreach ($field in @('Name', 'Command', 'KnownPaths', 'LaunchStyle', 'LaunchArguments')) {
            if (-not $config.ContainsKey($field)) { throw "Plugin '$($folder.Name)' has no $field." }
        }
        $iconPath = Join-Path $folder.FullName 'icon.ico'
        $config['Icon'] = if (Test-Path -LiteralPath $iconPath -PathType Leaf) { $iconPath } else { Join-Path $sharedDir 'main_ai.ico' }
        $plugins += $config
    }
    if ($plugins.Count -eq 0) { throw 'No tool plugins found.' }
    return $plugins
}

function Get-MenuRegistryPaths {
    param([string]$BaseRoot)
    # Even test overrides are confined to HKCU.
    if ($BaseRoot -notmatch '^(?:Registry::HKEY_CURRENT_USER\\|HKCU:\\).+') { throw 'RegistryBaseRoot must be under HKCU.' }
    $root = $BaseRoot.TrimEnd('\')
    return [ordered]@{
        FolderBackground = "$root\Directory\Background\shell"
        Folder = "$root\Directory\shell"
        Drive = "$root\Drive\shell"
        File = "$root\*\shell"
    }
}

function Get-LegacyMachinePaths {
    foreach ($relative in @('Directory\Background\shell', 'Directory\shell', 'Drive\shell', '*\shell')) {
        "Registry::HKEY_LOCAL_MACHINE\Software\Classes\$relative\AI_Menu"
    }
}

function Show-LegacyMachineHint {
    foreach ($path in (Get-LegacyMachinePaths)) {
        if (Test-Path -LiteralPath $path -ErrorAction SilentlyContinue) {
            Write-Host 'Old machine-wide AI_Menu keys remain; use -RemoveLegacyMachineMenu to remove them (admin).' -ForegroundColor Yellow
            return
        }
    }
}

function Invoke-LegacyMachineRemoval {
    $elevated = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $elevated) {
        $hostPath = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
        $arguments = '-NoProfile -ExecutionPolicy Bypass -File ' + (ConvertTo-NativeArgument $PSCommandPath) + ' -RemoveLegacyMachineMenu'
        try {
            $process = Start-Process -FilePath $hostPath -ArgumentList $arguments -Verb RunAs -Wait -PassThru -WindowStyle Hidden -ErrorAction Stop
            return $process.ExitCode
        }
        catch {
            $quotedScript = "'" + $PSCommandPath.Replace("'", "''") + "'"
            Write-Host "Legacy removal was not elevated: $_" -ForegroundColor Yellow
            Write-Host ("Run in an administrator PowerShell: & {0} -RemoveLegacyMachineMenu" -f $quotedScript)
            return 1
        }
    }
    $failed = 0
    foreach ($path in (Get-LegacyMachinePaths)) {
        if (-not (Remove-RegistryKeySafe -Path $path)) { $failed++ }
    }
    if ($failed) { Write-Host "Legacy removal failed for $failed key(s)." -ForegroundColor Red; return 1 }
    Write-Host 'Legacy machine-wide AI_Menu keys removed.' -ForegroundColor Green
    return 0
}

function Add-ContextMenuItem {
    param([string]$BasePath, [hashtable]$Tool, [string]$PathType, [string]$PreferredPowerShell)
    $menuPath = "$BasePath\AI_Menu\shell\$($Tool._FolderName)"
    $commandPath = "$menuPath\command"
    $results = @(
        (New-RegistryKeySafe -Path $menuPath -Force)
        (Set-RegistryValueSafe -Path $menuPath -Name '(Default)' -Value $Tool.Name)
        (Set-RegistryValueSafe -Path $menuPath -Name 'Icon' -Value $Tool.Icon)
        (New-RegistryKeySafe -Path $commandPath -Force)
        (Set-RegistryValueSafe -Path $commandPath -Name '(Default)' -Value (Get-MenuCommand -Tool $Tool -PathType $PathType -PowerShellPath $PreferredPowerShell))
    )
    if ($results -contains $false) {
        Write-Host "Registration failed: $PathType / $($Tool.Name)" -ForegroundColor Red
        return $false
    }
    return $true
}

function Register-ContextMenus {
    param([string]$BaseRoot)
    $paths = Get-MenuRegistryPaths $BaseRoot
    $plugins = @(Get-ToolPlugins)
    $preferredPowerShell = Get-PreferredPowerShell
    foreach ($tool in $plugins) {
        if (-not (Resolve-ToolExecutable $tool)) {
            Write-Host "  [WARN] $($tool.Name) is missing; its menu entry will explain this when opened." -ForegroundColor Yellow
        }
    }
    $failed = 0
    foreach ($pathType in $paths.Keys) {
        $basePath = $paths[$pathType]
        $menuPath = "$basePath\AI_Menu"
        $shellPath = "$menuPath\shell"
        $results = @(
            (New-RegistryKeySafe -Path $menuPath -Force)
            (Set-RegistryValueSafe -Path $menuPath -Name 'MUIVerb' -Value 'AI Cli Tools')
            (Set-RegistryValueSafe -Path $menuPath -Name 'SubCommands' -Value '')
            (Set-RegistryValueSafe -Path $menuPath -Name 'Icon' -Value (Join-Path $sharedDir 'main_ai.ico'))
            (New-RegistryKeySafe -Path $shellPath -Force)
        )
        if ($results -contains $false) { Write-Host "Registration failed: $pathType menu" -ForegroundColor Red; $failed++ }
        if (Test-Path -LiteralPath $shellPath) {
            try {
                foreach ($child in (Get-ChildItem -LiteralPath $shellPath -ErrorAction Stop)) {
                    if ($plugins._FolderName -notcontains $child.PSChildName) {
                        if (-not (Remove-RegistryKeySafe -Path $child.PSPath)) { $failed++ }
                    }
                }
            }
            catch { Write-Host "Cannot reconcile $pathType entries: $_" -ForegroundColor Red; $failed++ }
        }
        foreach ($tool in $plugins) {
            if (-not (Add-ContextMenuItem -BasePath $basePath -Tool $tool -PathType $pathType -PreferredPowerShell $preferredPowerShell)) { $failed++ }
        }
    }
    if ($failed) { Write-Host "Registration incomplete: $failed failed menu operation(s)." -ForegroundColor Red; return 1 }
    Write-Host 'Current-user menu installed / refreshed (6 tools).' -ForegroundColor Green
    return 0
}

function Unregister-ContextMenus {
    param([string]$BaseRoot)
    $failed = 0
    $paths = Get-MenuRegistryPaths $BaseRoot
    foreach ($path in $paths.Values) {
        if (-not (Remove-RegistryKeySafe -Path "$path\AI_Menu")) { $failed++ }
    }
    if ($failed) { Write-Host "Menu removal failed for $failed key(s)." -ForegroundColor Red; return 1 }
    Write-Host 'Current-user menu removed. Installed programs were not touched.' -ForegroundColor Green
    return 0
}

function Invoke-PluginAction {
    param([string]$PluginName, [ValidateSet('Test', 'Install')][string]$Action)
    $scriptPath = Join-Path $toolsDir "$PluginName\install.ps1"
    $hostPath = Get-PreferredPowerShell
    & $hostPath -NoProfile -NonInteractive -ExecutionPolicy Bypass -File $scriptPath -Action $Action | Out-Host
    return ($LASTEXITCODE -eq 0)
}

function Invoke-CheckTools {
    $missing = 0
    foreach ($tool in (Get-ToolPlugins)) {
        if (Invoke-PluginAction -PluginName $tool._FolderName -Action Test) { Write-Host "  [OK] $($tool.Name)" -ForegroundColor Green }
        else { Write-Host "  [X] $($tool.Name) - NOT FOUND / invalid" -ForegroundColor Yellow; $missing++ }
    }
    if ($missing) { return 1 }
    return 0
}

function Invoke-InstallMissing {
    $failed = 0
    foreach ($tool in (Get-ToolPlugins)) {
        if (Invoke-PluginAction -PluginName $tool._FolderName -Action Test) { continue }
        Write-Host "Installing $($tool.Name)..." -ForegroundColor Cyan
        if (-not (Invoke-PluginAction -PluginName $tool._FolderName -Action Install)) { $failed++ }
    }
    if ($failed) { Write-Host "$failed tool installation(s) failed." -ForegroundColor Red; return 1 }
    return 0
}

# Dot-sourcing exposes functions for isolated tests without touching the registry.
if ($MyInvocation.InvocationName -eq '.') { return }

try {
    if ($RemoveLegacyMachineMenu) { exit (Invoke-LegacyMachineRemoval) }
    if ($CheckTools) { exit (Invoke-CheckTools) }
    if ($InstallMissing) { exit (Invoke-InstallMissing) }
    Show-LegacyMachineHint
    if ($Uninstall) { exit (Unregister-ContextMenus $RegistryBaseRoot) }
    exit (Register-ContextMenus $RegistryBaseRoot)
}
catch { Write-Host "[ERROR] $($_.Exception.Message)" -ForegroundColor Red; exit 1 }
