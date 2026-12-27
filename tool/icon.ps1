Add-Type -AssemblyName System.Drawing
function Write-ArtVerseIcon([string]$path,[int]$size) {
    $image = [Drawing.Bitmap]::new($size,$size)
    $g = [Drawing.Graphics]::FromImage($image)
    $g.SmoothingMode = 'AntiAlias'
    $g.ScaleTransform($size/512.0,$size/512.0)
    $g.Clear([Drawing.ColorTranslator]::FromHtml('#852f40'))
    $cream = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml('#faf7f0'))
    $g.FillPolygon($cream,[Drawing.Point[]]@([Drawing.Point]::new(78,190),[Drawing.Point]::new(256,89),[Drawing.Point]::new(434,190)))
    $g.FillRectangle($cream,82,376,348,34)
    foreach($x in 118,201,284,367) {$g.FillRectangle($cream,$x,216,28,134)}
    $image.Save([IO.Path]::GetFullPath($path),[Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose()
    $cream.Dispose()
    $image.Dispose()
}
$densities = @{mdpi=48;hdpi=72;xhdpi=96;xxhdpi=144;xxxhdpi=192}
foreach ($d in $densities.Keys) { Write-ArtVerseIcon "android/app/src/main/res/mipmap-$d/ic_launcher.png" $densities[$d] }
Write-ArtVerseIcon 'web/favicon.png' 48
foreach ($size in 192,512) {
    Write-ArtVerseIcon "web/icons/Icon-$size.png" $size
    Write-ArtVerseIcon "web/icons/Icon-maskable-$size.png" $size
}
