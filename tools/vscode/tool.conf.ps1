# SPDX-License-Identifier: GPL-3.0-or-later
@{
    Name = 'Visual Studio Code'
    Command = 'code'
    KnownPaths = @(
        '%LOCALAPPDATA%\Programs\Microsoft VS Code\bin\code.cmd'
        '%ProgramFiles%\Microsoft VS Code\bin\code.cmd'
    )
    LaunchStyle = 'VSCode'
    LaunchArguments = @()
    WingetId = 'Microsoft.VisualStudioCode'
    OfficialUrl = 'https://code.visualstudio.com/'
}
