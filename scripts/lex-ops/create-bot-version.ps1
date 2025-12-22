param(
  [Parameter(Mandatory = $true)][string]$BotId,
  [string]$LocaleId = "en_US",
  [string]$Description = "Created by lex-ops/create-bot-version.ps1",
  [string]$Region,
  [string]$Profile
)

$ErrorActionPreference = "Stop"

$describeLocaleArgs = @("lexv2-models", "describe-bot-locale", "--bot-id", $BotId, "--bot-version", "DRAFT", "--locale-id", $LocaleId)
if ($Region) { $describeLocaleArgs += @("--region", $Region) }
if ($Profile) { $describeLocaleArgs += @("--profile", $Profile) }

$locale = aws @describeLocaleArgs | ConvertFrom-Json
$localeStatus = $locale.botLocaleStatus

if ($localeStatus -notin @("Built", "ReadyExpressTesting")) {
  throw "Locale $LocaleId is $localeStatus. Run build-bot-locale.ps1 before creating a version."
}

$listArgs = @("lexv2-models", "list-bot-versions", "--bot-id", $BotId)
if ($Region) { $listArgs += @("--region", $Region) }
if ($Profile) { $listArgs += @("--profile", $Profile) }

$versions = aws @listArgs | ConvertFrom-Json
$latestAvailable = $versions.botVersionSummaries |
  Where-Object {
    $_.botStatus -eq "Available" -and $_.botVersion -ne "DRAFT"
  } |
  Sort-Object { [int]$_.botVersion } -Descending |
  Select-Object -First 1

if ($latestAvailable -and $latestAvailable.description -eq $Description) {
  Write-Host "Latest available version $($latestAvailable.botVersion) already matches description. Reusing."
  exit 0
}

$localeSpec = @{ $LocaleId = @{ sourceBotVersion = "DRAFT" } } | ConvertTo-Json -Depth 4

$createArgs = @(
  "lexv2-models", "create-bot-version",
  "--bot-id", $BotId,
  "--bot-version-locale-specification", $localeSpec
)

if ($Description) { $createArgs += @("--description", $Description) }
if ($Region) { $createArgs += @("--region", $Region) }
if ($Profile) { $createArgs += @("--profile", $Profile) }

$created = aws @createArgs | ConvertFrom-Json
Write-Host "Created bot version $($created.botVersion) with status $($created.botStatus)."
