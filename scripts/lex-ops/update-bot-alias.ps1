param(
  [Parameter(Mandatory = $true)][string]$BotId,
  [string]$BotAliasId,
  [string]$BotAliasName,
  [Parameter(Mandatory = $true)][string]$BotVersion,
  [string]$Region,
  [string]$AwsProfile
)

$ErrorActionPreference = "Stop"

if (-not $BotAliasId -and -not $BotAliasName) {
  throw "Provide either -BotAliasId or -BotAliasName."
}

function Add-CommonArgs {
  param([string[]]$BaseArgs)
  if ($Region)     { $BaseArgs += @("--region", $Region) }
  if ($AwsProfile) { $BaseArgs += @("--profile", $AwsProfile) }
  return $BaseArgs
}

# Resolve alias ID if needed
if (-not $BotAliasId) {
  $listArgs = Add-CommonArgs @("lexv2-models", "list-bot-aliases", "--bot-id", $BotId)
  $aliases = aws @listArgs | ConvertFrom-Json
  $resolved = $aliases.botAliasSummaries |
    Where-Object { $_.botAliasName -eq $BotAliasName } |
    Select-Object -First 1

  if (-not $resolved) {
    throw "Bot alias named '$BotAliasName' not found for bot $BotId."
  }
  $BotAliasId = $resolved.botAliasId
}

# Describe alias
$describeArgs = Add-CommonArgs @(
  "lexv2-models", "describe-bot-alias",
  "--bot-id", $BotId,
  "--bot-alias-id", $BotAliasId
)
$alias = aws @describeArgs | ConvertFrom-Json

# Build locale settings (NO botVersion here)
$localeSettings = @{
  en_US = @{
    enabled = $true
  }
} | ConvertTo-Json -Depth 5 -Compress

# Correct update call
$updateArgs = @(
  "lexv2-models", "update-bot-alias",
  "--bot-id", $BotId,
  "--bot-alias-id", $BotAliasId,
  "--bot-alias-name", $alias.botAliasName,
  "--bot-version", $BotVersion,
  "--bot-alias-locale-settings", $localeSettings
)

if ($alias.conversationLogSettings) {
  $updateArgs += @(
    "--conversation-log-settings",
    ($alias.conversationLogSettings | ConvertTo-Json -Depth 8 -Compress)
  )
}

if ($alias.sentimentAnalysisSettings) {
  $updateArgs += @(
    "--sentiment-analysis-settings",
    ($alias.sentimentAnalysisSettings | ConvertTo-Json -Depth 4 -Compress)
  )
}

$updateArgs = Add-CommonArgs $updateArgs

$updated = aws @updateArgs | ConvertFrom-Json

Write-Host "Alias $($updated.botAliasName) updated to version $($updated.botVersion). Status: $($updated.botAliasStatus)"
