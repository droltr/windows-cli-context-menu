# SPDX-License-Identifier: GPL-3.0-or-later
@{
    Name = 'Git Bash'
    Command = 'git-bash.exe'
    KnownPaths = @(
        '%ProgramFiles%\Git\git-bash.exe'
        '%LOCALAPPDATA%\Programs\Git\git-bash.exe'
    )
    LaunchStyle = 'GitBash'
    LaunchArguments = @()
    WingetId = 'Git.Git'
    OfficialUrl = 'https://git-scm.com/download/win'
}
