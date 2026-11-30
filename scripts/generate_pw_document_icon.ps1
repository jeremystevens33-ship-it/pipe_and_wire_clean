# Rebuilds the native PW document badge from simple geometry matching PWDocument.svg.
Add-Type -AssemblyName System.Drawing
$iconRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../ios/Runner'))
$bitmap = [Drawing.Bitmap]::new(320, 320)
$graphics = [Drawing.Graphics]::FromImage($bitmap)
$graphics.SmoothingMode = [Drawing.Drawing2D.SmoothingMode]::AntiAlias
$graphics.TextRenderingHint = [Drawing.Text.TextRenderingHint]::AntiAliasGridFit
$graphics.Clear([Drawing.Color]::Transparent)
$page = [Drawing.Drawing2D.GraphicsPath]::new()
$page.AddLines([Drawing.Point[]]@([Drawing.Point]::new(48,18),[Drawing.Point]::new(205,18),[Drawing.Point]::new(270,83),[Drawing.Point]::new(270,302),[Drawing.Point]::new(48,302)))
$page.CloseFigure()
$graphics.FillPath([Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml('#f3f3f0')), $page)
$edge = [Drawing.Pen]::new([Drawing.ColorTranslator]::FromHtml('#a7abb0'), 5)
$graphics.DrawPath($edge,$page)
$fold = [Drawing.Point[]]@([Drawing.Point]::new(205,18),[Drawing.Point]::new(205,83),[Drawing.Point]::new(270,83))
$graphics.FillPolygon([Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml('#d3d6da')),$fold)
$graphics.DrawLines($edge,$fold)
$graphics.FillRectangle([Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml('#292d31')),70,112,180,116)
$graphics.DrawRectangle($edge,70,112,180,116)
$font = [Drawing.Font]::new('Arial',66,[Drawing.FontStyle]::Bold -bor [Drawing.FontStyle]::Italic,[Drawing.GraphicsUnit]::Pixel)
$graphics.DrawString('P',$font,[Drawing.Brushes]::White,83,132)
$graphics.DrawString('W',$font,[Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml('#ef5350')),137,132)
$extensionFont = [Drawing.Font]::new('Arial',25,[Drawing.FontStyle]::Bold,[Drawing.GraphicsUnit]::Pixel)
$format = [Drawing.StringFormat]::new()
$format.Alignment = [Drawing.StringAlignment]::Center
$graphics.DrawString('.PW',$extensionFont,[Drawing.Brushes]::DarkSlateGray,160,247,$format)
$bitmap.Save((Join-Path $iconRoot 'PWDocument.png'),[Drawing.Imaging.ImageFormat]::Png)
$format.Dispose(); $extensionFont.Dispose(); $font.Dispose(); $page.Dispose(); $edge.Dispose(); $graphics.Dispose(); $bitmap.Dispose()
