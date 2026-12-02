# Tool plugins and launcher

The six plugins are antigravity, claude, codex, powershell, vscode, and git.
Each contains a restricted PowerShell data file and a Test/Install script.
The shared directory contains executable resolution, native argument quoting,
menu command construction, the launcher, registry helpers, installer runners,
and explicit icon authoring helpers.

## Configuration

```powershell
@{
    Name = 'My Tool'
    Command = 'mytool'
    KnownPaths = @('%LOCALAPPDATA%\MyTool\mytool.exe')
    LaunchStyle = 'Console'
    LaunchArguments = @()
    WingetId = 'Vendor.MyTool'
    OfficialUrl = 'https://example.com/'
}
```

Name is the display label. Command is the executable name to resolve in PATH
(only applications are accepted). KnownPaths are ordered fallback paths with
environment-variable expansion. LaunchStyle is Console, PowerShell, VSCode,
or GitBash; LaunchArguments is an array of fixed tool arguments. WingetId and
OfficialUrl are installer metadata. The folder name is the registry verb ID
and the launcher's Tool value; it must contain only lowercase letters, digits,
and hyphens.

command-path.ps1 is the single resolution implementation used by the launcher,
orchestrator, and installers. The orchestrator reads an existing icon.ico or
falls back to shared/main_ai.ico. It never converts images while checking or
registering. Codex's explicit Install tries to extract a non-generic executable
icon after resolving WinGet symlinks. No embedded icon means the shared fallback.
Convert-PngToIco is an explicit authoring helper that fits the image into a
256 by 256 transparent canvas and writes matching ICO dimensions.

## Launch contract

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/shared/launch.ps1 -Tool codex -Target 'C:\work' -DryRun
```

launch.ps1 accepts Tool, Target, TargetIsFile, and DryRun. Tool selects a plugin
folder; Target is argv data. File selections use Split-Path with LiteralPath.
The launcher resolves the executable and sets the working directory with
Set-Location -LiteralPath -ErrorAction Stop. Failure prints a message and
returns nonzero without starting the tool. DryRun writes exactly EXE=<path>
and CWD=<path> and starts nothing.

menu-command.ps1 builds the commands actually stored in the registry. Console
entries use a resolved pwsh (or Windows PowerShell), NoProfile, NoExit, a
process-only execution-policy bypass, and File pointing at the absolute launcher.
The PowerShell entry uses resolved pwsh as its host and leaves that shell open.
GUI entries use a hidden short-lived launcher host. VSCode bypasses code.cmd
when present and starts the adjacent Code.exe with the folder argument, avoiding
a cmd.exe reparse of folder names. GitBash starts git-bash.exe with --cd=<folder>.

Directory placeholders are quoted as "%V\.". After substitution a drive root
ends in \. rather than a bare backslash, so the closing quote cannot become an
escaped quote during native argv parsing. Set-Location normalizes that suffix.
File placeholders are "%1" plus TargetIsFile; file paths cannot end in a slash.
No Explorer value is interpolated into PowerShell source. Fixed native arguments
are quoted with ConvertTo-NativeArgument when using Start-Process.

## Installer contract

Each install.ps1 accepts Action Test or Install and exits 0 for success or 1 for
failure. The orchestrator invokes it in a **separate PowerShell process**, using
the call operator on the PowerShell executable with -File and argument data.

Test is observational; Claude additionally checks --version. Install validates
the executable after every method and can repair native CLI PATH locations.
Winget requests use exact package IDs and the winget source. The "no applicable
update" HRESULT is acceptable only alongside successful plugin validation.
Native PowerShell installers execute in a separate PowerShell process with
terminating errors enabled; success is determined by resolution in the parent,
not stale LASTEXITCODE. Only Codex has an npm fallback, and npm must already exist.

Menu registration uses HKCU only. RegistryBaseRoot can redirect registration
and removal into an isolated HKCU test tree; other hives are rejected. The
separate legacy action removes only four fixed HKLM AI_Menu keys.
