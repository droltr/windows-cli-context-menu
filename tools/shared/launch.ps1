# SPDX-License-Identifier: GPL-3.0-or-later
param(
    [Parameter(Mandatory=$true)][string]$Tool,
    [Parameter(Mandatory=$true)][string]$Target,
    [switch]$TargetIsFile,
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = New-Object Text.UTF8Encoding $false
. (Join-Path $PSScriptRoot 'command-path.ps1')

try {
    $config = Get-ToolConfiguration $Tool
    $exe = Resolve-ToolExecutable $config
    if (-not $exe) { throw "$($config.Name) executable '$($config.Command)' was not found in PATH or its known locations." }
    $directory = if ($TargetIsFile) { Split-Path -LiteralPath $Target } else { $Target }
    Set-Location -LiteralPath $directory -ErrorAction Stop
    if ((Get-Location).Provider.Name -ne 'FileSystem') { throw 'The target must be a filesystem directory.' }
    $cwd = (Get-Location).ProviderPath
    if ($DryRun) {
        Write-Output "EXE=$exe"
        Write-Output "CWD=$cwd"
        exit 0
    }
    $toolArguments = @($config.LaunchArguments)
    switch ($config.LaunchStyle) {
        'Console' { & $exe @toolArguments; if ($null -ne $LASTEXITCODE) { exit $LASTEXITCODE } }
        # The registry selects the resolved pwsh as host and supplies -NoExit.
        'PowerShell' { }
        'VSCode' {
            # Bypass code.cmd so folder names stay argv data rather than cmd source.
            if ([IO.Path]::GetExtension($exe) -in @('.cmd', '.bat')) {
                $exe = [IO.Path]::GetFullPath((Join-Path (Split-Path -Parent $exe) '..\Code.exe'))
                if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) { throw "VS Code application not found beside its CLI shim: $exe" }
            }
            $arguments = @($toolArguments) + @($cwd)
            Start-Process -FilePath $exe -ArgumentList (($arguments | ForEach-Object { ConvertTo-NativeArgument $_ }) -join ' ') -ErrorAction Stop | Out-Null
        }
        'GitBash' {
            $arguments = @($toolArguments) + @("--cd=$cwd")
            Start-Process -FilePath $exe -ArgumentList (($arguments | ForEach-Object { ConvertTo-NativeArgument $_ }) -join ' ') -ErrorAction Stop | Out-Null
        }
        default { throw "Unsupported launch style: $($config.LaunchStyle)" }
    }
}
catch {
    Write-Output "Launch failed for '$Tool': $($_.Exception.Message)"
    exit 1
}
