# SPDX-License-Identifier: GPL-3.0-or-later
# Shared executable resolution. Checks and launches use the same plugin data.
# A pwsh parent can put its modules ahead of Windows PowerShell's modules.
# Load this host's Utility module explicitly: the other edition's manifest can
# import without exporting Import-PowerShellDataFile on Windows PowerShell 5.1.
Import-Module (Join-Path $PSHOME 'Modules/Microsoft.PowerShell.Utility/Microsoft.PowerShell.Utility.psd1') -ErrorAction Stop

function Get-CommandPath {
    param([string]$CommandName, [array]$KnownPaths = @())
    $command = Get-Command -Name $CommandName -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($command) { return $command.Source }
    foreach ($path in $KnownPaths) {
        $expanded = [Environment]::ExpandEnvironmentVariables($path)
        if (Test-Path -LiteralPath $expanded -PathType Leaf) {
            return (Get-Item -LiteralPath $expanded -ErrorAction Stop).FullName
        }
    }
    return $null
}

function Get-ToolConfiguration {
    param([Parameter(Mandatory=$true)][string]$Tool)
    if ($Tool -notmatch '^[a-z0-9-]+$') { throw "Invalid plugin folder name: $Tool" }
    $config = Import-PowerShellDataFile -LiteralPath (Join-Path $PSScriptRoot "..\$Tool\tool.conf.ps1") -ErrorAction Stop
    $config['_FolderName'] = $Tool
    return $config
}

function Resolve-ToolExecutable {
    param([Parameter(Mandatory=$true)][hashtable]$Configuration)
    return Get-CommandPath -CommandName $Configuration.Command -KnownPaths $Configuration.KnownPaths
}

function Get-PreferredPowerShell {
    $pwsh = Resolve-ToolExecutable (Get-ToolConfiguration 'powershell')
    if ($pwsh) { return $pwsh }
    return (Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe')
}

# Windows native argv quoting (also used for Start-Process.ArgumentList).
function ConvertTo-NativeArgument {
    param([AllowEmptyString()][string]$Value)
    return '"' + (($Value -replace '(\\*)"', '$1$1\"') -replace '(\\+)$', '$1$1') + '"'
}

function Update-SessionPath {
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
}

function Repair-ToolUserPath {
    param([hashtable]$Configuration)
    $exe = Resolve-ToolExecutable $Configuration
    if (-not $exe -or (Get-Command -Name $Configuration.Command -CommandType Application -ErrorAction SilentlyContinue)) { return }
    $bin = Split-Path -Parent $exe
    $userPath = [string][Environment]::GetEnvironmentVariable('Path', 'User')
    if (($userPath -split ';') -notcontains $bin) {
        [Environment]::SetEnvironmentVariable('Path', (($userPath.TrimEnd(';') + ';' + $bin).TrimStart(';')), 'User')
    }
    Update-SessionPath
}
