# Empaqueta el código de la Lambda de forma independiente del cwd
$scriptDir = Split-Path -Path $MyInvocation.MyCommand.Definition -Parent
$lambdaDir = Join-Path $scriptDir "..\backend\lambda" | Resolve-Path
$zipPath = Join-Path $lambdaDir "lambda.zip"

Remove-Item $zipPath -ErrorAction SilentlyContinue
Push-Location $lambdaDir
Compress-Archive -Path *.py -DestinationPath $zipPath
Pop-Location
