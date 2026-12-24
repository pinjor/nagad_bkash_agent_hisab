# Makes the Android legacy launcher icons from assets/icon/icon-512.png (the web's PWA icon).
# Run from mobile/ in Windows PowerShell:  powershell -File tool/make_launcher_icons.ps1
# (flutter_launcher_icons 0.14 can't be added: its cli_util range clashes with flutter_svg.)
Add-Type -AssemblyName System.Drawing
$src = [System.Drawing.Image]::FromFile((Resolve-Path 'assets/icon/icon-512.png'))
$sizes = @{ 'mdpi' = 48; 'hdpi' = 72; 'xhdpi' = 96; 'xxhdpi' = 144; 'xxxhdpi' = 192 }
foreach ($k in $sizes.Keys) {
  $n = $sizes[$k]
  $bmp = New-Object System.Drawing.Bitmap $n, $n
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
  $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
  $g.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
  $g.DrawImage($src, 0, 0, $n, $n)
  $g.Dispose()
  $bmp.Save((Join-Path (Get-Location) "android/app/src/main/res/mipmap-$k/ic_launcher.png"), [System.Drawing.Imaging.ImageFormat]::Png)
  $bmp.Dispose()
}
$src.Dispose()
