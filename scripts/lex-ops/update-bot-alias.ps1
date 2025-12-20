param(
  [Parameter(Mandatory = $true)][string]$BotId,
  [string]$BotAliasId,
  [string]$BotAliasName,
  [Parameter(Mandatory = $true)][string]$BotVersion,
  [string]$Region,
  [string]$Profile
)

if (-not $BotAliasId -and -not $BotAliasName) {
  throw "Provide either -BotAliasId or -BotAliasName."
}

function Invoke-Aws {
  param([string[]]$Args)
  $psi = $Args
  aws @psi
}

function Add-CommonArgs {
  param([string[]]$Args)
  if ($Region) { $Args += @("--region", $Region) }
  if ($Profile) { $Args += @("--profile", $Profile) }
  return $Args
}

if (-not $BotAliasId) {
  $listArgs = Add-CommonArgs @("lexv2-models", "list-bot-aliases", "--bot-id", $BotId)
  $aliases = Invoke-Aws -Args $listArgs | ConvertFrom-Json
  $resolved = $aliases.botAliasSummaries | Where-Object { $_.botAliasName -eq $BotAliasName } | Select-Object -First 1
  if (-not $resolved) {
    throw "Bot alias named '$BotAliasName' not found for bot $BotId."
  }
  $BotAliasId = $resolved.botAliasId
}

$describeArgs = Add-CommonArgs @("lexv2-models", "describe-bot-alias", "--bot-id", $BotId, "--bot-alias-id", $BotAliasId)
$alias = Invoke-Aws -Args $describeArgs | ConvertFrom-Json

if ($alias.botVersion -eq $BotVersion) {
  Write-Host "Alias $($alias.botAliasName) already points to version $BotVersion. Nothing to do."
  exit 0
}

$updateArgs = @("lexv2-models", "update-bot-alias",
  "--bot-id", $BotId,
  "--bot-alias-id", $BotAliasId,
  "--bot-version", $BotVersion,
  "--bot-alias-name", $alias.botAliasName
)

if ($alias.botAliasLocaleSettings) {
  $localeJson = $alias.botAliasLocaleSettings | ConvertTo-Json -Depth 8
  $updateArgs += @("--bot-alias-locale-settings", $localeJson)
}

if ($alias.conversationLogSettings) {
  $convJson = $alias.conversationLogSettings | ConvertTo-Json -Depth 8
  $updateArgs += @("--conversation-log-settings", $convJson)
}

if ($alias.sentimentAnalysisSettings) {
  $sentimentJson = $alias.sentimentAnalysisSettings | ConvertTo-Json -Depth 4
  $updateArgs += @("--sentiment-analysis-settings", $sentimentJson)
}

$updateArgs = Add-CommonArgs $updateArgs

$updated = Invoke-Aws -Args $updateArgs | ConvertFrom-Json
Write-Host "Alias $($updated.botAliasName) updated to version $($updated.botVersion) with status $($updated.botAliasStatus)."
