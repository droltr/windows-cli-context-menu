# AI Cli Tools

Open **Antigravity CLI**, **Claude Code**, **Codex CLI**, **PowerShell 7**,
**Visual Studio Code**, or **Git Bash** in an Explorer folder.

Created by [droltr](https://github.com/droltr).

**Windows only.**

## Installation

Download `windows-cli-context-menu-vX.Y.Z.zip` from
[Releases](https://github.com/droltr/windows-cli-context-menu/releases).
Extract it to a permanent folder: registry commands point to that location.
Run `Menu.bat` from the extracted folder.

Requires Windows 10 or 11 and PowerShell 5.1 or later. Run `Menu.bat`
as your normal user, then select **[1] Install / Refresh Menu**. Administrator
rights are not required for menu registration, checks, or menu removal.

On Windows 11 this is a **classic context menu**: right-click and choose
**Show more options**, or use **Shift+right-click**. There is no Windows 11
modern-menu (IExplorerCommand) integration.

The menu is registered on folder backgrounds, folders, drives, and files.
Selecting a file opens its parent directory. A Desktop background may also
show the menu when Explorer exposes it as a directory background.

## Actions

| Menu | Action |
| --- | --- |
| 1 | Install / refresh the current-user menu, including removal of stale tool entries |
| 2 | Check tools without changing PATH, icons, registry entries, or execution policy |
| 3 | Install missing programs using the methods below |
| 4 | Uninstall the current-user menu; programs stay installed |
| 5 | Remove the old machine-wide menu; only this action requests administrator elevation |
| 6 | Exit |

Direct commands (or prefix them with `powershell.exe -NoProfile -ExecutionPolicy Bypass -File`
when your script execution policy requires it):

```powershell
.\install-context-menu.ps1
.\install-context-menu.ps1 -CheckTools
.\install-context-menu.ps1 -InstallMissing
.\install-context-menu.ps1 -Uninstall
.\install-context-menu.ps1 -RemoveLegacyMachineMenu
```

## Six supported tools

| Tool | Executable | Installation methods, in order |
| --- | --- | --- |
| Antigravity CLI | agy | WinGet Google.AntigravityCLI; official PowerShell installer |
| Claude Code | claude | Official native PowerShell installer; WinGet Anthropic.ClaudeCode |
| Codex CLI | codex | WinGet OpenAI.Codex; npm @openai/codex if npm already exists |
| PowerShell 7 | pwsh | WinGet Microsoft.PowerShell |
| Visual Studio Code | code | WinGet Microsoft.VisualStudioCode |
| Git Bash | git-bash.exe | WinGet Git.Git |

Resolution checks PATH first, then each plugin's known install paths, including
the WinGet Codex link, native CLI locations, the PowerShell WindowsApps alias
and MSI location, and both user and system VS Code installations. Claude's
check also validates its Claude Code version signature.

Codex uses `tools/shared/main_ai.ico` when no tool-specific icon is available.
Explicit Codex installation attempts extraction
from the real executable behind the WinGet link and falls back to the shared icon
when no specific icon is available.

## Registry and side effects

Normal registration writes only the four AI_Menu trees below:

```text
HKCU\Software\Classes\Directory\Background\shell\AI_Menu
HKCU\Software\Classes\Directory\shell\AI_Menu
HKCU\Software\Classes\Drive\shell\AI_Menu
HKCU\Software\Classes\*\shell\AI_Menu
```

Refresh removes obsolete children only inside these menus. Uninstall removes
only these menus. Both actions detect old HKLM menus and print a reminder;
leftover machine entries never make the current-user action fail.

Legacy removal is a separate, explicit action. It removes **only** AI_Menu at
the same four locations under HKLM\Software\Classes. When needed it elevates
only that action with UAC; if elevation fails, it prints the exact command to
run in an administrator PowerShell. It does not remove other legacy key names.

Installing missing tools downloads and runs package or vendor installers and
may change installed applications and their settings. Antigravity and Claude's
explicit Install actions can repair their User PATH. Vendor/package installers
may have their own elevation requirements. Codex Install may update its icon
file in this checkout. Checks and menu registration never generate icon files.
No action persists an execution-policy change. The batch entrypoint uses a
process-only execution-policy bypass and propagates the menu's exit status.

Explorer paths are passed as arguments to a fixed launcher, never as PowerShell
source. Navigation uses a literal path and must succeed before starting a tool.
VS Code opens the selected folder through its application executable; Git Bash
opens with --cd. Console tools stay in the chosen folder's console.

## Troubleshooting

If the menu is missing on Windows 11, open **Show more options** first. Refresh
from Menu.bat if this checkout moved: registry commands contain absolute paths.
Use Check Tools to diagnose missing executables; reopen Explorer after tool
installation if its inherited PATH is old. Known-path resolution also covers
the documented installation locations.

See [plugin and launcher documentation](tools/README.md) and
[changes](CHANGELOG.md). Registration failures are printed and return a nonzero
exit code.

## License

Copyright (C) 2025-2026 droltr. Licensed GPL-3.0-or-later;
brand icons excluded (see [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md)).

See the full license in [LICENSE](LICENSE).
