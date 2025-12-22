param(
  [Parameter(Mandatory = $true)][string]$BotId,
  [string]$LocaleId = "en_US",
  [string]$BotVersion = "DRAFT",
  [string]$Region,
  [string]$Profile
)

$ErrorActionPreference = "Stop"

$describeArgs = @(
  "lexv2-models", "describe-bot-locale",
  "--bot-id", $BotId,
  "--bot-version", $BotVersion,
  "--locale-id", $LocaleId
)
if ($Region) { $describeArgs += @("--region", $Region) }
if ($Profile) { $describeArgs += @("--profile", $Profile) }

$describe = aws @describeArgs | ConvertFrom-Json
$status = $describe.botLocaleStatus

if ($status -eq "Built") {
  Write-Host "Locale $LocaleId already Built. Nothing to do."
  exit 0
}

Write-Host "Locale $LocaleId status: $status. Triggering build."

$buildArgs = @(
  "lexv2-models", "build-bot-locale",
  "--bot-id", $BotId,
  "--bot-version", $BotVersion,
  "--locale-id", $LocaleId
)
if ($Region) { $buildArgs += @("--region", $Region) }
if ($Profile) { $buildArgs += @("--profile", $Profile) }

aws @buildArgs | Out-Null
Write-Host "Build request sent for locale $LocaleId on bot $BotId (version $BotVersion)."
