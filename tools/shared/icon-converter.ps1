# SPDX-License-Identifier: GPL-3.0-or-later
# Explicit icon authoring only. Checks and plugin discovery never write icons.
function Convert-PngToIco {
    param([Parameter(Mandatory=$true)][string]$PngPath, [Parameter(Mandatory=$true)][string]$IcoPath)
    $image = $null
    $bitmap = $null
    $graphics = $null
    $stream = $null
    try {
        Add-Type -AssemblyName System.Drawing
        $image = [Drawing.Image]::FromFile((Get-Item -LiteralPath $PngPath).FullName)
        $bitmap = New-Object Drawing.Bitmap 256, 256
        $graphics = [Drawing.Graphics]::FromImage($bitmap)
        $graphics.Clear([Drawing.Color]::Transparent)
        $graphics.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $scale = [Math]::Min(256.0 / $image.Width, 256.0 / $image.Height)
        $width = [int][Math]::Round($image.Width * $scale)
        $height = [int][Math]::Round($image.Height * $scale)
        $graphics.DrawImage($image, [int]((256 - $width) / 2), [int]((256 - $height) / 2), $width, $height)
        $stream = New-Object IO.MemoryStream
        $bitmap.Save($stream, [Drawing.Imaging.ImageFormat]::Png)
        $pngData = $stream.ToArray()
        # The zero width/height bytes mean exactly 256, matching the PNG payload.
        $header = [byte[]]@(0,0,1,0,1,0,0,0,0,0,1,0,32,0,
            ($pngData.Length -band 255), (($pngData.Length -shr 8) -band 255),
            (($pngData.Length -shr 16) -band 255), (($pngData.Length -shr 24) -band 255),
            22,0,0,0)
        [IO.File]::WriteAllBytes($IcoPath, [byte[]]($header + $pngData))
        return $true
    }
    catch { Write-Host "Icon conversion failed: $_" -ForegroundColor Yellow; return $false }
    finally {
        if ($stream) { $stream.Dispose() }
        if ($graphics) { $graphics.Dispose() }
        if ($bitmap) { $bitmap.Dispose() }
        if ($image) { $image.Dispose() }
    }
}

function Export-ToolIcon {
    param([string]$Executable, [string]$Destination)
    $icon = $null
    $stream = $null
    $genericStream = $null
    $fileStream = $null
    try {
        Add-Type -AssemblyName System.Drawing
        $item = Get-Item -LiteralPath $Executable -ErrorAction Stop
        # WinGet exposes a symbolic link; extract from its real PE, not the link.
        $seen = @()
        while ($item.LinkType -and $item.Target) {
            if ($seen -contains $item.FullName) { throw 'Executable link cycle.' }
            $seen += $item.FullName
            $target = @($item.Target)[0]
            if (-not [IO.Path]::IsPathRooted($target)) { $target = Join-Path $item.DirectoryName $target }
            $item = Get-Item -LiteralPath $target -ErrorAction Stop
        }
        if ($item.Extension -ne '.exe') { throw 'Resolved command is a shim without an executable icon.' }
        Write-Host "Trying executable icon: $($item.FullName)"
        if (-not ('MenuIconResources' -as [type])) {
            Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class MenuIconResources {
    [DllImport("shell32.dll", CharSet = CharSet.Unicode)]
    public static extern uint ExtractIconEx(string path, int index, IntPtr large, IntPtr small, uint count);
}
'@
        }
        if ([MenuIconResources]::ExtractIconEx($item.FullName, -1, [IntPtr]::Zero, [IntPtr]::Zero, 0) -eq 0) {
            throw 'Executable has no embedded icon; the associated icon is generic.'
        }
        $icon = [Drawing.Icon]::ExtractAssociatedIcon($item.FullName)
        if (-not $icon) { throw 'No associated icon.' }
        $stream = New-Object IO.MemoryStream
        $genericStream = New-Object IO.MemoryStream
        $icon.Save($stream)
        [Drawing.SystemIcons]::Application.Save($genericStream)
        if ([Convert]::ToBase64String($stream.ToArray()) -eq [Convert]::ToBase64String($genericStream.ToArray())) {
            throw 'Executable has only a generic application icon.'
        }
        $fileStream = [IO.File]::Create($Destination)
        $icon.Save($fileStream)
        Write-Host "Extracted executable icon: $Destination"
        return $true
    }
    catch {
        # A shared fallback is intentionally used rather than claiming a brand icon.
        if (Test-Path -LiteralPath $Destination) { [IO.File]::Delete($Destination) }
        Write-Host "Using tools/shared/main_ai.ico: $($_.Exception.Message)"
        return $false
    }
    finally {
        if ($fileStream) { $fileStream.Dispose() }
        if ($stream) { $stream.Dispose() }
        if ($genericStream) { $genericStream.Dispose() }
        if ($icon) { $icon.Dispose() }
    }
}
