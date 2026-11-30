$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$projectRoot = Split-Path $PSScriptRoot -Parent
$badgePath = Join-Path $projectRoot 'assets/branding/pw_launcher_badge_v1.png'
$badge = [Drawing.Image]::FromFile($badgePath)

function Save-LauncherImage([string]$path, [int]$side, [bool]$opaque, [double]$fraction = 1.0) {
    $format = if ($opaque) { [Drawing.Imaging.PixelFormat]::Format24bppRgb } else { [Drawing.Imaging.PixelFormat]::Format32bppArgb }
    $bitmap = [Drawing.Bitmap]::new($side, $side, $format)
    $graphics = [Drawing.Graphics]::FromImage($bitmap)
    try {
        $background = if ($opaque) { [Drawing.ColorTranslator]::FromHtml('#101010') } else { [Drawing.Color]::Transparent }
        $graphics.Clear($background)
        $graphics.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $graphics.CompositingQuality = [Drawing.Drawing2D.CompositingQuality]::HighQuality
        $graphics.PixelOffsetMode = [Drawing.Drawing2D.PixelOffsetMode]::HighQuality
        $edge = [int][Math]::Round($side * $fraction)
        $offset = [int][Math]::Round(($side - $edge) / 2)
        $graphics.DrawImage($badge, [Drawing.Rectangle]::new($offset, $offset, $edge, $edge))
        if ($opaque) {
            # A quiet neutral outline for the iPhone tile around the circular badge.
            $graphics.SmoothingMode = [Drawing.Drawing2D.SmoothingMode]::AntiAlias
            $inset = [single]($side * .03)
            $arc = [single]($side * .40)
            $far = [single]($side - $inset - $arc)
            $outline = [Drawing.Drawing2D.GraphicsPath]::new()
            $pen = [Drawing.Pen]::new([Drawing.ColorTranslator]::FromHtml('#606060'), [single][Math]::Max(.45, $side * .004))
            try {
                $outline.AddArc($inset, $inset, $arc, $arc, 180, 90)
                $outline.AddArc($far, $inset, $arc, $arc, 270, 90)
                $outline.AddArc($far, $far, $arc, $arc, 0, 90)
                $outline.AddArc($inset, $far, $arc, $arc, 90, 90)
                $outline.CloseFigure()
                $graphics.DrawPath($pen, $outline)
            } finally { $pen.Dispose(); $outline.Dispose() }
        }
        New-Item -ItemType Directory -Path (Split-Path $path -Parent) -Force | Out-Null
        $bitmap.Save($path, [Drawing.Imaging.ImageFormat]::Png)
    } finally { $graphics.Dispose(); $bitmap.Dispose() }
}

try {
    foreach ($density in @(
        @{ Name = 'mdpi'; Factor = 1 }, @{ Name = 'hdpi'; Factor = 1.5 },
        @{ Name = 'xhdpi'; Factor = 2 }, @{ Name = 'xxhdpi'; Factor = 3 },
        @{ Name = 'xxxhdpi'; Factor = 4 }
    )) {
        $resourceRoot = Join-Path $projectRoot 'android/app/src/main/res'
        $iconSide = [int](48 * $density.Factor)
        foreach ($iconName in @('ic_launcher', 'ic_launcher_round')) {
            Save-LauncherImage (Join-Path $resourceRoot "mipmap-$($density.Name)/$iconName.png") $iconSide $false
        }
        # Android's 108dp layer reserves its outer area for launcher masks/motion.
        # The badge artwork occupies approximately the central 66dp safe area.
        Save-LauncherImage (Join-Path $resourceRoot "drawable-$($density.Name)/ic_launcher_foreground.png") ([int](108 * $density.Factor)) $false (70.0 / 108.0)
    }
    $iosRoot = Join-Path $projectRoot 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
    $catalog = Get-Content (Join-Path $iosRoot 'Contents.json') -Raw | ConvertFrom-Json
    foreach ($entry in $catalog.images | Group-Object filename | ForEach-Object { $_.Group[0] }) {
        $points = [double]::Parse(($entry.size -split 'x')[0], [Globalization.CultureInfo]::InvariantCulture)
        $scale = [double]::Parse($entry.scale.TrimEnd('x'), [Globalization.CultureInfo]::InvariantCulture)
        Save-LauncherImage (Join-Path $iosRoot $entry.filename) ([int]($points * $scale)) $true
    }
    Save-LauncherImage (Join-Path $projectRoot 'assets/branding/pw_launcher_ios_1024.png') 1024 $true
    $previewRoot = Join-Path $projectRoot 'build/launcher_icon_qa'
    foreach ($side in @(48, 64, 96, 180)) {
        Save-LauncherImage (Join-Path $previewRoot "pw-$side.png") $side $false
    }
    Save-LauncherImage (Join-Path $previewRoot 'pw-ios-180.png') 180 $true
    Write-Output 'Generated Android legacy/adaptive resources and every iOS AppIcon catalog size.'
} finally { $badge.Dispose() }
