# SPDX-License-Identifier: GPL-3.0-or-later
@{
    Name = 'Codex CLI'
    Command = 'codex'
    KnownPaths = @(
        '%LOCALAPPDATA%\Microsoft\WinGet\Links\codex.exe'
        '%LOCALAPPDATA%\Microsoft\WinGet\Links\codex'
        '%APPDATA%\npm\codex.cmd'
    )
    LaunchStyle = 'Console'
    LaunchArguments = @()
    WingetId = 'OpenAI.Codex'
    OfficialUrl = 'https://developers.openai.com/codex/cli'
}
