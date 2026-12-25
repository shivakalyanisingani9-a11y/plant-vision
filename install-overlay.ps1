$ErrorActionPreference = 'Stop'
$project = Join-Path (Get-Location) 'plant_vision'
if (!(Test-Path (Join-Path $project 'plant_vision_flutter'))) { throw 'First run serverpod create plant_vision in this folder.' }
$overlay = Join-Path $PSScriptRoot 'overlay'
Copy-Item (Join-Path $overlay 'plant_vision_server/lib/src/plant') (Join-Path $project 'plant_vision_server/lib/src') -Recurse -Force
Copy-Item (Join-Path $overlay 'plant_vision_flutter/lib/main.dart') (Join-Path $project 'plant_vision_flutter/lib/main.dart') -Force
Push-Location (Join-Path $project 'plant_vision_flutter')
flutter pub add camera google_mlkit_image_labeling
if ($LASTEXITCODE -ne 0) { throw 'Flutter dependency installation failed.' }
Pop-Location
Push-Location (Join-Path $project 'plant_vision_server')
serverpod generate
if ($LASTEXITCODE -ne 0) { throw 'Serverpod code generation failed.' }
serverpod create-migration
if ($LASTEXITCODE -ne 0) { throw 'Migration creation failed. Check the Serverpod output.' }
Pop-Location
Write-Host 'Overlay installed. Read README.md for platform configuration and deployment.'
