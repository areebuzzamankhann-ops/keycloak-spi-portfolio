$ErrorActionPreference = "Stop"
$outPath = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot "..\screenshots\architecture.png"))

Add-Type -AssemblyName System.Drawing

$width = 1400
$height = 920
$bmp = New-Object System.Drawing.Bitmap $width, $height
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::ClearTypeGridFit
$g.Clear([System.Drawing.Color]::FromArgb(248, 250, 252))

$fontTitle = New-Object System.Drawing.Font("Segoe UI", 22, [System.Drawing.FontStyle]::Bold)
$fontBox = New-Object System.Drawing.Font("Segoe UI", 11, [System.Drawing.FontStyle]::Bold)
$fontSmall = New-Object System.Drawing.Font("Segoe UI", 9)
$fontLabel = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Italic)

$brushTitle = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 15, 23, 42))
$brushText = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 30, 41, 59))
$brushSub = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 71, 85, 105))

function Draw-Box($x, $y, $w, $h, $fill, $border, $title, $lines) {
    $radius = 12
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $path.AddArc($x, $y, $radius, $radius, 180, 90)
    $path.AddArc($x + $w - $radius, $y, $radius, $radius, 270, 90)
    $path.AddArc($x + $w - $radius, $y + $h - $radius, $radius, $radius, 0, 90)
    $path.AddArc($x, $y + $h - $radius, $radius, $radius, 90, 90)
    $path.CloseFigure()
    $fillBrush = New-Object System.Drawing.SolidBrush $fill
    $borderPen = New-Object System.Drawing.Pen $border, 2
    $script:g.FillPath($fillBrush, $path)
    $script:g.DrawPath($borderPen, $path)
    $script:g.DrawString($title, $script:fontBox, $script:brushText, ($x + 14), ($y + 12))
    $ly = $y + 38
    foreach ($line in $lines) {
        $script:g.DrawString($line, $script:fontSmall, $script:brushSub, ($x + 14), $ly)
        $ly += 18
    }
}

Draw-Box 80 140 200 100 ([System.Drawing.Color]::FromArgb(219,234,254)) ([System.Drawing.Color]::FromArgb(37,99,235)) "Demo App 1" @(":3001","OIDC Client","demo-app-1")
Draw-Box 80 280 200 100 ([System.Drawing.Color]::FromArgb(204,251,241)) ([System.Drawing.Color]::FromArgb(13,148,136)) "Demo App 2" @(":3002","OIDC Client","demo-app-2")
Draw-Box 420 180 280 160 ([System.Drawing.Color]::FromArgb(254,243,199)) ([System.Drawing.Color]::FromArgb(217,119,6)) "Keycloak 26.7" @("Custom Auth SPI","picsure-external-authenticator","Realm: picsure-demo",":8080")
Draw-Box 820 180 260 160 ([System.Drawing.Color]::FromArgb(220,252,231)) ([System.Drawing.Color]::FromArgb(22,163,74)) "External Login" @("(Mock PicSure UI)",":8090","User verification","Signed callback")
Draw-Box 420 420 280 90 ([System.Drawing.Color]::FromArgb(237,233,254)) ([System.Drawing.Color]::FromArgb(109,40,217)) "PostgreSQL 16" @("Keycloak persistence")

$arrowPen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(100, 100, 116, 139)), 2
$arrowPen.CustomEndCap = New-Object System.Drawing.Drawing2D.AdjustableArrowCap 5, 5

$g.DrawLine($arrowPen, 280, 190, 420, 230)
$g.DrawString("OIDC login", $fontLabel, $brushSub, 300, 168)

$g.DrawLine($arrowPen, 280, 330, 420, 290)
$g.DrawString("OIDC login", $fontLabel, $brushSub, 300, 338)

$g.DrawLine($arrowPen, 700, 240, 820, 240)
$g.DrawString("redirect + state", $fontLabel, $brushSub, 710, 218)

$penCallback = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(220, 22, 163, 74)), 2
$penCallback.CustomEndCap = New-Object System.Drawing.Drawing2D.AdjustableArrowCap 5, 5
$g.DrawBezier($penCallback, 950, 360, 950, 420, 700, 420, 620, 340)
$g.DrawString("signed callback (HMAC)", $fontLabel, $brushSub, 760, 400)

$g.DrawLine($arrowPen, 420, 260, 280, 190)
$g.DrawString("auth code", $fontLabel, $brushSub, 310, 248)

$g.DrawLine($arrowPen, 420, 300, 280, 330)
$g.DrawString("auth code", $fontLabel, $brushSub, 310, 318)

$g.DrawLine($arrowPen, 560, 340, 560, 420)

$g.DrawString("Keycloak Custom Authentication SPI - Architecture", $fontTitle, $brushTitle, 80, 40)
$g.DrawString("External login delegation with HMAC-signed callback and multi-app OIDC", $fontSmall, $brushSub, 82, 78)

$legendY = 560
$fontBold = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)
$g.DrawString("Flow:", $fontBold, $brushText, 80, $legendY)
$steps = @(
    "1. Demo App starts OIDC Authorization Code with PKCE via Keycloak",
    "2. Custom SPI redirects browser to External Login with state and callback URL",
    "3. User authenticates externally; service returns signed result to Keycloak",
    "4. SPI validates state, HMAC, timestamp; Keycloak issues OIDC code to Demo App"
)
$sy = $legendY + 24
foreach ($s in $steps) {
    $g.DrawString($s, $fontSmall, $brushSub, 80, $sy)
    $sy += 22
}

$g.DrawString("Portfolio: docs/PROJECT-SHOWCASE.md  |  No source code in this repository", $fontSmall, $brushSub, 80, 860)

New-Item -ItemType Directory -Force -Path (Split-Path $outPath) | Out-Null
$bmp.Save($outPath, [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose()
$bmp.Dispose()
Write-Host "Saved: $outPath"
