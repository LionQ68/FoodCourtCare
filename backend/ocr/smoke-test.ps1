Add-Type -AssemblyName System.Drawing
$bitmap = New-Object System.Drawing.Bitmap 1200,800
$graphics = [System.Drawing.Graphics]::FromImage($bitmap)
$graphics.Clear([System.Drawing.Color]::White)
$font = New-Object System.Drawing.Font 'Arial',28
$graphics.DrawString("TEST FIXTURE - NOT A BANK TRANSACTION`n12/09/2026 12:30`nRecipient: Test Receiver`nKASIKORN BANK`n123-4-56789-0`nAmount: 80.00 THB`nReference: TEST123456", $font, [System.Drawing.Brushes]::Black, 30,30)
$fixturePath = Join-Path $PSScriptRoot '.cache/smoke-test.png'
$bitmap.Save($fixturePath, [System.Drawing.Imaging.ImageFormat]::Png)
$graphics.Dispose()
$font.Dispose()
$bitmap.Dispose()
node (Join-Path $PSScriptRoot 'recognize.mjs') $fixturePath
