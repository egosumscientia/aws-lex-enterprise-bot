param(
  [Parameter(Mandatory = $true)][string]$BotId,
  [string]$LocaleId = "en_US",
  [string]$BotVersion = "DRAFT",
  [string]$Region,
  [string]$Profile
)

function Invoke-Aws {
  param([string[]]$Args)
  $psi = $Args
  aws @psi
}

$commonDescribeArgs = @("lexv2-models", "describe-bot-locale", "--bot-id", $BotId, "--bot-version", $BotVersion, "--locale-id", $LocaleId)
if ($Region) { $commonDescribeArgs += @("--region", $Region) }
if ($Profile) { $commonDescribeArgs += @("--profile", $Profile) }

$describe = Invoke-Aws -Args $commonDescribeArgs | ConvertFrom-Json
$status = $describe.botLocaleStatus

if ($status -in @("Building", "Built", "ReadyExpressTesting")) {
  Write-Host "Locale $LocaleId already $status. Nothing to do."
  exit 0
}

Write-Host "Locale $LocaleId status: $status. Triggering build."

$buildArgs = @("lexv2-models", "build-bot-locale", "--bot-id", $BotId, "--bot-version", $BotVersion, "--locale-id", $LocaleId)
if ($Region) { $buildArgs += @("--region", $Region) }
if ($Profile) { $buildArgs += @("--profile", $Profile) }

Invoke-Aws -Args $buildArgs | Out-Null
Write-Host "Build request sent for locale $LocaleId on bot $BotId (version $BotVersion)."
