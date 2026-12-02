# SPDX-License-Identifier: GPL-3.0-or-later
<#
.SYNOPSIS
    Low-level Windows Registry helpers shared by the orchestrator

.DESCRIPTION
    Safe wrappers around registry key/value creation used when building the
    "AI Tools" context menu. Dot-source this file, do not execute it directly.
#>

function Test-RegistryKey {
    param([string]$Path)
    return (Test-Path -LiteralPath $Path)
}

function New-RegistryKeySafe {
    param([string]$Path, [switch]$Force)
    try {
        if (-not (Test-RegistryKey $Path)) {
            # New-Item has no LiteralPath parameter. Use the registry API so
            # wildcard characters in key names never reach provider expansion.
            $keyPath = $Path -replace '^(?:Microsoft.PowerShell.Core\\)?Registry::', ''
            if ($keyPath -notmatch '^(HKEY_CLASSES_ROOT|HKEY_CURRENT_USER|HKEY_LOCAL_MACHINE|HKEY_USERS|HKEY_CURRENT_CONFIG|HKCR|HKCU|HKLM|HKU|HKCC):?\\(.+)$') {
                throw "Unsupported registry path: $Path"
            }
            $hives = @{
                HKEY_CLASSES_ROOT = 'ClassesRoot'; HKCR = 'ClassesRoot'
                HKEY_CURRENT_USER = 'CurrentUser'; HKCU = 'CurrentUser'
                HKEY_LOCAL_MACHINE = 'LocalMachine'; HKLM = 'LocalMachine'
                HKEY_USERS = 'Users'; HKU = 'Users'
                HKEY_CURRENT_CONFIG = 'CurrentConfig'; HKCC = 'CurrentConfig'
            }
            $hive = [Microsoft.Win32.RegistryHive]$hives[$Matches[1]]
            $subKeyPath = $Matches[2]
            $baseKey = $null
            $key = $null
            try {
                $baseKey = [Microsoft.Win32.RegistryKey]::OpenBaseKey(
                    $hive, [Microsoft.Win32.RegistryView]::Default)
                # CreateSubKey creates missing parents and preserves existing keys.
                $key = $baseKey.CreateSubKey($subKeyPath)
                if ($null -eq $key) { throw "Could not create registry key: $Path" }
            }
            finally {
                if ($null -ne $key) { $key.Dispose() }
                if ($null -ne $baseKey) { $baseKey.Dispose() }
            }
        }
        return $true
    }
    catch {
        Write-Host "  [Error] Creating key '$Path': $_" -ForegroundColor Red
        return $false
    }
}

function Set-RegistryValueSafe {
    param(
        [string]$Path,
        [string]$Name,
        [string]$Value,
        [string]$PropertyType = "String"
    )
    try {
        Set-ItemProperty -LiteralPath $Path -Name $Name -Value "$Value" -Type $PropertyType -ErrorAction Stop
        return $true
    }
    catch {
        Write-Host "  [Error] Setting '$Name' in '$Path': $_" -ForegroundColor Red
        return $false
    }
}

function Remove-RegistryKeySafe {
    param([string]$Path)
    try {
        if (Test-RegistryKey $Path) {
            Remove-Item -LiteralPath $Path -Recurse -Force -ErrorAction Stop
        }
        return $true
    }
    catch {
        Write-Host "  [Error] Removing key '$Path': $_" -ForegroundColor Red
        return $false
    }
}
