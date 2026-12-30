$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$project = Split-Path $PSScriptRoot
$pics = Join-Path $project '$Samba/pics'
$fontPath = Join-Path $PSScriptRoot 'LiberationSans-Regular.ttf'
$advances = @([regex]::Matches(
    [IO.File]::ReadAllText((Join-Path $project 'Source/sambafontadvances.inc')), '\d+') |
    ForEach-Object { [int]$_.Value })
if ($advances.Count -ne 224) { throw 'Expected 224 glyph advances' }
$fonts = New-Object Drawing.Text.PrivateFontCollection
$fonts.AddFontFile($fontPath)
$family = $fonts.Families[0]
if ($family.Name -ne 'Liberation Sans') { throw "Unexpected font family $($family.Name)" }
$format = [Drawing.StringFormat]::GenericTypographic

function Write-Atlas($name, $cellWidth, $height, $size, $baseline, $scale, $brush) {
    $font = New-Object Drawing.Font($family, $size, [Drawing.FontStyle]::Regular, [Drawing.GraphicsUnit]::Pixel)
    $ascent = $family.GetCellAscent([Drawing.FontStyle]::Regular) * $size /
        $family.GetEmHeight([Drawing.FontStyle]::Regular)
    $atlas = New-Object Drawing.Bitmap(($cellWidth * 16), ($height * 14))
    $glyph = New-Object Drawing.Bitmap(40, $height)
    $atlasGraphics = [Drawing.Graphics]::FromImage($atlas)
    $glyphGraphics = [Drawing.Graphics]::FromImage($glyph)
    try {
        $atlasGraphics.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $atlasGraphics.CompositingMode = [Drawing.Drawing2D.CompositingMode]::SourceCopy
        $glyphGraphics.TextRenderingHint = [Drawing.Text.TextRenderingHint]::AntiAliasGridFit
        $nonempty = 0
        $signatures = @{}
        foreach ($code in 33..255) {
            if ($code -ge 127 -and $code -le 160) { continue }
            $glyphGraphics.Clear([Drawing.Color]::Transparent)
            $glyphGraphics.DrawString([string][char]$code, $font, $brush, 4, ($baseline - $ascent), $format)
            $left = $glyph.Width
            $right = -1
            foreach ($y in 0..($height - 1)) {
                foreach ($x in 0..($glyph.Width - 1)) {
                    if ($glyph.GetPixel($x, $y).A -gt 0) {
                        $left = [Math]::Min($left, $x)
                        $right = [Math]::Max($right, $x)
                    }
                }
            }
            if ($right -lt $left) {
                if ($code -eq 173) { continue }
                throw "Missing ink for glyph $code"
            }
            $nonempty++
            $slot = $code - 32
            $width = $right - $left + 1
            $fit = [Math]::Min($width, [Math]::Max(1, [Math]::Floor($advances[$slot] * $scale) - 1))
            $targetX = ($slot % 16) * $cellWidth
            $targetY = [Math]::Floor($slot / 16) * $height
            $rect = New-Object Drawing.Rectangle($targetX, $targetY, $fit, $height)
            $atlasGraphics.DrawImage($glyph, $rect, $left, 0, $width, $height, [Drawing.GraphicsUnit]::Pixel)
            if ($code -in 63,65,66,233) {
                $signatures[$code] = -join $(foreach ($row in 0..($height - 1)) {
                    foreach ($col in 0..($cellWidth - 1)) { '{0:X2}' -f $atlas.GetPixel(($targetX+$col), ($targetY+$row)).A }
                })
            }
        }
        if ((@($signatures.Values | Select-Object -Unique)).Count -ne 4) { throw "Glyphs are not distinct in $name" }
        $atlas.Save((Join-Path $pics $name), [Drawing.Imaging.ImageFormat]::Png)
        "PASS $name ($nonempty visible glyphs)"
    } finally {
        $glyphGraphics.Dispose()
        $atlasGraphics.Dispose()
        $glyph.Dispose()
        $atlas.Dispose()
        $font.Dispose()
    }
}
try {
    Write-Atlas 'samba-font.png' 24 25 23 19 1 ([Drawing.Brushes]::White)
    Write-Atlas 'samba-font-small.png' 18 18 17 14 0.72 ([Drawing.Brushes]::White)
    Write-Atlas 'samba-font-small-dark.png' 18 18 17 14 0.72 ([Drawing.Brushes]::Black)
} finally {
    $format.Dispose()
    $family.Dispose()
    $fonts.Dispose()
}
