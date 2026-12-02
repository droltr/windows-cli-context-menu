# SPDX-License-Identifier: GPL-3.0-or-later
@{
    Name = 'PowerShell 7'
    Command = 'pwsh'
    KnownPaths = @(
        '%LOCALAPPDATA%\Microsoft\WindowsApps\pwsh.exe'
        '%ProgramFiles%\PowerShell\7\pwsh.exe'
    )
    LaunchStyle = 'PowerShell'
    LaunchArguments = @()
    WingetId = 'Microsoft.PowerShell'
    OfficialUrl = 'https://github.com/PowerShell/PowerShell/releases'
}
