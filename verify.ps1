# Compare l'etat reel de la machine aux manifestes. Code retour 1 s'il manque quelque chose.
. "$PSScriptRoot\scripts\lib.ps1"
$missing = 0
function Check([string]$label, [bool]$ok, [string]$detail = '') {
    if ($ok) { Write-Ok ("{0,-26} {1}" -f $label, $detail) }
    else { Write-Bad $label; $script:missing++ }
}
function Ver([string]$cmd, [string]$arg = '--version') {
    try { ((& $cmd $arg 2>&1 | Select-Object -First 1) -join '').Trim() } catch { '' }
}

Write-Step 'Outils CLI Windows'
$tools = [ordered]@{
    'pwsh' = '--version'; 'git' = '--version'; 'gh' = '--version'; 'code' = '--version'
    'fnm' = '--version'; 'node' = '--version'; 'pnpm' = '--version'; 'uv' = '--version'
    'python' = '--version'; 'dotnet' = '--version'; 'rg' = '--version'; 'fd' = '--version'
    'jq' = '--version'; 'bat' = '--version'; 'fzf' = '--version'; 'claude' = '--version'
    'vercel' = '--version'; 'cf' = '--version'; 'ovhcloud' = 'version'; 'wsl' = '--version'
}
foreach ($t in $tools.Keys) {
    if (Test-Cmd $t) { $v = (Ver $t $tools[$t]) -replace "`0", ''; Check $t $true $v } else { Check $t $false }
}
Check 'wt (Windows Terminal)' ([bool](Get-AppxPackage Microsoft.WindowsTerminal -ErrorAction SilentlyContinue) -or (Test-Cmd 'wt'))

Write-Step 'Paquets winget du manifeste'
$installed = (winget list --disable-interactivity 2>$null | Out-String)
foreach ($id in (Get-WingetIds)) { Check $id ($installed -match [regex]::Escape($id)) }

Write-Step 'Windows Sandbox'
Check 'Windows Sandbox' (Test-Path (Join-Path $env:windir 'System32\WindowsSandbox.exe')) '(activer : bootstrap.ps1 -Phase sandbox, admin + reboot)'

Write-Step 'MCP Claude Code'
if (Test-Cmd 'claude') { Check 'MCP chrome-devtools' ((claude mcp list 2>$null | Out-String) -match 'chrome-devtools') }

Write-Step 'Extensions VS Code'
if (Test-Cmd 'code') {
    $have = @(code --list-extensions 2>$null | ForEach-Object { $_.ToLower() })
    foreach ($e in (Read-List "$PSScriptRoot\manifests\vscode-extensions.txt")) {
        if ($have -notcontains $e.ToLower()) { Check $e $false }
    }
    Write-Ok "$($have.Count) extensions installees (manquantes listees ci-dessus)"
}

Write-Step 'Git / GitHub'
Check 'git user.name'  ([bool](git config --global user.name))
Check 'git user.email' ([bool](git config --global user.email))
if (Test-Cmd 'gh') { gh auth status 2>$null | Out-Null; Check 'gh auth' ($LASTEXITCODE -eq 0) }

Write-Step 'WSL2 : distro house'
$list = (wsl -l -q 2>$null | Out-String) -replace "`0", ''
$hasHouse = ($list -split "`r?`n" | ForEach-Object { $_.Trim() }) -contains 'house'
Check 'distro house' $hasHouse
if ($hasHouse) {
    $chk = wsl -d house -- bash -lc 'for c in git curl jq rg fd bat fzf docker; do command -v $c >/dev/null || echo MISSING:$c; done; docker info >/dev/null 2>&1 || echo MISSING:docker-daemon' 2>$null
    $bad = @($chk | Where-Object { $_ -like 'MISSING:*' })
    if ($bad.Count -eq 0) { Check 'outils + docker (WSL)' $true "docker $(wsl -d house -- docker --version 2>$null)" }
    else { foreach ($b in $bad) { Check "WSL $($b -replace 'MISSING:','')" $false } }
}

Write-Host ""
if ($missing -eq 0) { Write-Host "Tout est conforme." -ForegroundColor Green; exit 0 }
Write-Host "$missing element(s) manquant(s)." -ForegroundColor Yellow; exit 1
