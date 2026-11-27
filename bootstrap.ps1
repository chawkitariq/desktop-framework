# Point d'entree unique. Idempotent : peut etre relance autant de fois que necessaire.
#   .\bootstrap.ps1 -DryRun          # montre ce qui serait fait, ne modifie rien
#   .\bootstrap.ps1                  # tout executer
#   .\bootstrap.ps1 -Phase wsl       # une seule phase
#   .\bootstrap.ps1 -SkipWsl
# Phases : prereq, apps, node, vscode, claude, config, wsl, verify
param(
    [switch]$DryRun,
    [switch]$SkipWsl,
    [ValidateSet('all','prereq','apps','node','vscode','claude','config','wsl','sandbox','cloud','verify')]
    [string]$Phase = 'all'
)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\scripts\lib.ps1"
$global:DfDryRun = [bool]$DryRun
$root = $PSScriptRoot
function Run([string]$p) { return ($Phase -eq 'all' -or $Phase -eq $p) }

if ($DryRun) { Write-Host "MODE DRY-RUN : aucune modification ne sera effectuee" -ForegroundColor Magenta }

# ---------------------------------------------------------------- 1. prerequis
if (Run 'prereq') {
    Write-Step '1/8 Prerequis'
    Invoke-Step 'ExecutionPolicy RemoteSigned (utilisateur courant)' {
        Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned -Force
    }
    if (-not (Test-Cmd 'winget')) { Write-Bad 'winget absent : installer "App Installer" depuis le Microsoft Store'; exit 1 }
    Write-Ok "winget $(winget --version)"
}

# ---------------------------------------------------------------- 2. applications
if (Run 'apps') {
    Write-Step '2/8 Applications (winget)'
    $manifest = Join-Path $root 'manifests\winget-core.json'
    Invoke-Step "winget import $manifest" {
        winget import -i $manifest --accept-package-agreements --accept-source-agreements --ignore-unavailable --disable-interactivity
    }
    if (-not $DryRun) { Update-SessionPath }
}

# ---------------------------------------------------------------- 3. Node / pnpm / globaux
if (Run 'node') {
    Write-Step '3/8 Node (fnm), pnpm, outils globaux'
    if (-not (Test-Cmd 'fnm')) { Write-Warn2 'fnm introuvable dans le PATH (relancer le terminal apres phase apps)' }
    else {
        Invoke-Step 'fnm install --lts + default' {
            fnm install --lts
            fnm default lts-latest
        }
        if (-not $DryRun) { fnm env --use-on-cd | Out-String | Invoke-Expression }
        if (Test-Cmd 'node') {
            if (-not (Test-Cmd 'pnpm')) { Invoke-Step 'npm install -g pnpm' { npm install -g pnpm } }
            else { Write-Skip 'pnpm deja installe' }
            if (Test-Cmd 'pnpm') {
                Invoke-Step 'pnpm setup' { pnpm setup }
                foreach ($pkg in (Read-List (Join-Path $root 'manifests\pnpm-global.txt'))) {
                    Invoke-Step "pnpm add -g $pkg" { pnpm add -g $pkg }
                }
                if ([Environment]::GetEnvironmentVariable('CTX7_TELEMETRY_DISABLED','User') -ne '1') {
                    Invoke-Step 'CTX7_TELEMETRY_DISABLED=1 (telemetrie Context7 coupee)' {
                        [Environment]::SetEnvironmentVariable('CTX7_TELEMETRY_DISABLED','1','User')
                        $env:CTX7_TELEMETRY_DISABLED = '1'
                    }
                } else { Write-Skip 'telemetrie Context7 deja coupee' }
            }
        }
    }
}

# ---------------------------------------------------------------- 4. VS Code
if (Run 'vscode') {
    Write-Step '4/8 VS Code (extensions + settings)'
    if (-not (Test-Cmd 'code')) { Write-Warn2 'commande code introuvable (relancer le terminal apres phase apps)' }
    else {
        $have = @(code --list-extensions 2>$null | ForEach-Object { $_.ToLower() })
        foreach ($e in (Read-List (Join-Path $root 'manifests\vscode-extensions.txt'))) {
            if ($have -contains $e.ToLower()) { Write-Skip $e }
            else { Invoke-Step "code --install-extension $e" { code --install-extension $e --force | Out-Null } }
        }
    }
    $dst = Join-Path $env:APPDATA 'Code\User\settings.json'
    if (Test-Path $dst) { Write-Skip 'settings.json existe deja (non ecrase)' }
    else {
        Invoke-Step "copie config\vscode-settings.json -> $dst" {
            New-Item -ItemType Directory -Force (Split-Path $dst) | Out-Null
            Copy-Item (Join-Path $root 'config\vscode-settings.json') $dst
        }
    }
}

# ---------------------------------------------------------------- 5. Claude Code
if (Run 'claude') {
    Write-Step '5/8 Claude Code'
    if (Test-Cmd 'claude') { Write-Ok "deja installe : $(claude --version)" }
    else {
        Invoke-Step 'installateur officiel Claude Code (https://claude.ai/install.ps1)' {
            Invoke-RestMethod https://claude.ai/install.ps1 | Invoke-Expression
        }
    }
    $claudeDst = Join-Path $HOME '.claude\CLAUDE.md'
    if (Test-Path $claudeDst) { Write-Skip "CLAUDE.md global deja present (non ecrase) : $claudeDst" }
    else {
        Invoke-Step "CLAUDE.md global -> $claudeDst" {
            New-Item -ItemType Directory -Force (Split-Path $claudeDst) | Out-Null
            Copy-Item (Join-Path $root 'config\claude\CLAUDE.md') $claudeDst
        }
    }
    Write-Warn2 'Config perso (settings, skills, plugins) : voir docs\manual-steps.md'
    & "$root\scripts\claude-mcp.ps1" -DryRun:$DryRun
}

# ---------------------------------------------------------------- 6. Config git + profil
if (Run 'config') {
    Write-Step '6/8 Configuration (git, profil PowerShell 7)'
    if (Test-Cmd 'git') {
        Invoke-Step 'git config global (defaultBranch, editor, autocrlf)' {
            git config --global init.defaultBranch main
            git config --global core.editor 'code --wait'
            git config --global core.autocrlf true
        }
        if (-not (git config --global user.name)) { Write-Warn2 'user.name non defini : git config --global user.name <ton-nom>' }
        if (-not (git config --global user.email)) { Write-Warn2 'user.email non defini : git config --global user.email <ton-email>' }
        if (Test-Cmd 'gh') {
            gh auth status 2>$null | Out-Null
            if ($LASTEXITCODE -ne 0) { Write-Warn2 'gh non connecte : lancer "gh auth login" puis "gh auth setup-git"' }
        }
    }
    $prof = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'PowerShell\Microsoft.PowerShell_profile.ps1'
    $marker = '# >>> desktop-framework >>>'
    $block = @"
$marker
if (Get-Command fnm -ErrorAction SilentlyContinue) { fnm env --use-on-cd --shell power-shell | Out-String | Invoke-Expression }
# <<< desktop-framework <<<
"@
    if ((Test-Path $prof) -and ((Get-Content $prof -Raw) -match [regex]::Escape($marker))) { Write-Skip 'profil pwsh deja configure' }
    else {
        Invoke-Step "ecriture du bloc fnm dans $prof" {
            New-Item -ItemType Directory -Force (Split-Path $prof) | Out-Null
            Add-Content -Path $prof -Value "`n$block"
        }
    }
}

# ---------------------------------------------------------------- 7. WSL
if ((Run 'wsl') -and -not $SkipWsl) {
    Write-Step '7/8 WSL2 (distro house + Docker Engine)'
    & "$root\scripts\wsl-house.ps1" -DryRun:$DryRun
}

# ---------------------------------------------------------------- 7b. Windows Sandbox
if (Run 'sandbox') {
    Write-Step 'Windows Sandbox (test de programmes non fiables)'
    if (Test-Path (Join-Path $env:windir 'System32\WindowsSandbox.exe')) { Write-Ok 'Windows Sandbox deja installe' }
    elseif (Test-Admin) {
        Invoke-Step 'Enable-WindowsOptionalFeature Containers-DisposableClientVM (redemarrage requis)' {
            Enable-WindowsOptionalFeature -Online -FeatureName Containers-DisposableClientVM -All -NoRestart | Out-Null
        }
        Write-Warn2 'Redemarre Windows pour finaliser Windows Sandbox.'
    }
    else {
        Write-Warn2 'Droits admin requis. En PowerShell ADMIN : Enable-WindowsOptionalFeature -Online -FeatureName Containers-DisposableClientVM -All  (puis redemarrer)'
    }
}

# ---------------------------------------------------------------- 7c. CLI cloud (OVHcloud ; Cloudflare `cf` est installe par la phase node via pnpm-global.txt)
if (Run 'cloud') {
    & "$root\scripts\ovhcloud.ps1" -DryRun:$DryRun
}

# ---------------------------------------------------------------- 8. Verification
if (Run 'verify') {
    Write-Step '8/8 Verification'
    & "$root\verify.ps1"
}
