# Declare les serveurs MCP de manifests\mcp-servers.json dans Claude Code. Idempotent.
# Dernier recours : preferer le CLI ou l'API du service (voir CLAUDE.md). Liste vide par defaut.
param([switch]$DryRun)
. "$PSScriptRoot\lib.ps1"
$global:DfDryRun = [bool]$DryRun
Write-Step 'Serveurs MCP Claude Code'
if (-not (Test-Cmd 'claude')) { Write-Warn2 'claude introuvable (phase claude, puis nouveau terminal)'; exit 0 }
$cfg = Get-Content (Join-Path $script:Root 'manifests\mcp-servers.json') -Raw | ConvertFrom-Json
$existing = (claude mcp list 2>$null | Out-String)
foreach ($s in $cfg.servers) {
    if ($existing -match ('(?m)^' + [regex]::Escape($s.name) + ':')) { Write-Skip "$($s.name) deja declare"; continue }
    $cmdArgs = @($s.command)
    Invoke-Step "claude mcp add $($s.name) --scope $($s.scope)" {
        claude mcp add $s.name --scope $s.scope -- @cmdArgs
    }
}
