# Changelog

## 0.9.0 - 2026-12-02

### Added
- Codex CLI support.
- An explicit action to remove the legacy machine-wide menu.

### Changed
- License changed from MIT to GPL-3.0-or-later.
- Menu registration is per-user and needs no administrator rights.
- The menu contains six tools: Antigravity CLI, Claude Code, Codex CLI,
  PowerShell 7, Visual Studio Code, and Git Bash.
- Tool checks no longer change PATH, icons, or execution policy.

### Removed
- GitHub CLI, GitHub Copilot, Node.js, and Python menu plugins.

### Fixed
- Folder names containing an apostrophe could run commands or break the menu; fixed.
- The GitHub CLI fallback installed an unrelated npm package; fixed.
- The Git Bash entry did not open Git Bash in the selected folder; fixed.
- Failed registry writes were reported as success; fixed.
- Removed tool entries could remain after refresh; fixed.
- Drive roots could lose their closing quote; fixed.
- Tools could start after changing directories failed; fixed.
- Some installed tools were missed without PATH entries; fixed.
- Oversized icon images had incorrect dimensions; fixed.
- Windows PowerShell could load an incompatible Utility module inherited from a
  PowerShell 7 parent and fail to read plugin configuration; fixed.

## 0.8.0 - 2025-12-22

- Initial release with interactive menu management, tool checks, and menu removal.
