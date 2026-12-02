# SPDX-License-Identifier: GPL-3.0-or-later
. (Join-Path $PSScriptRoot 'command-path.ps1')

function Get-MenuCommand {
    param(
        [hashtable]$Tool,
        [ValidateSet('FolderBackground', 'Folder', 'Drive', 'File')][string]$PathType,
        [string]$PowerShellPath = (Get-PreferredPowerShell)
    )
    if ($Tool.LaunchStyle -eq 'PowerShell') {
        $pwsh = Resolve-ToolExecutable $Tool
        if ($pwsh) { $PowerShellPath = $pwsh }
    }
    $options = '-NoProfile'
    if ($Tool.LaunchStyle -in @('Console', 'PowerShell')) { $options += ' -NoExit' }
    else { $options += ' -WindowStyle Hidden' }
    $launcher = Join-Path $PSScriptRoot 'launch.ps1'
    # Explorer substitutes before Windows parses argv. A fixed \. suffix keeps
    # the closing quote away from a trailing backslash (notably C:\).
    $target = if ($PathType -eq 'File') { '"%1" -TargetIsFile' } else { '"%V\."' }
    return ('{0} {1} -ExecutionPolicy Bypass -File {2} -Tool {3} -Target {4}' -f
        (ConvertTo-NativeArgument $PowerShellPath), $options,
        (ConvertTo-NativeArgument $launcher), $Tool._FolderName, $target)
}
