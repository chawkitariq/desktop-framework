# Fonctions communes. Compatible Windows PowerShell 5.1 et PowerShell 7. ASCII uniquement.
$script:Root = Split-Path -Parent $PSScriptRoot
if ($null -eq $global:DfDryRun) { $global:DfDryRun = $false }

function Write-Step([string]$m) { Write-Host "`n== $m" -ForegroundColor Cyan }
function Write-Ok([string]$m)   { Write-Host "  [OK]   $m" -ForegroundColor Green }
function Write-Skip([string]$m) { Write-Host "  [SKIP] $m" -ForegroundColor DarkGray }
function Write-Warn2([string]$m){ Write-Host "  [WARN] $m" -ForegroundColor Yellow }
function Write-Bad([string]$m)   { Write-Host "  [MANQUE] $m" -ForegroundColor Red }

function Test-Cmd([string]$n) { [bool](Get-Command $n -ErrorAction SilentlyContinue) }

function Invoke-Step([string]$desc, [scriptblock]$action) {
    if ($global:DfDryRun) { Write-Host "  [DRY]  $desc" -ForegroundColor Magenta; return }
    Write-Host "  [RUN]  $desc"
    & $action
}

function Test-Admin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    (New-Object Security.Principal.WindowsPrincipal($id)).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Update-SessionPath {
    $m = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $u = [Environment]::GetEnvironmentVariable('Path', 'User')
    $env:Path = "$m;$u"
}

function Read-List([string]$file) {
    if (-not (Test-Path $file)) { return @() }
    Get-Content $file | ForEach-Object { $_.Trim() } | Where-Object { $_ -and -not $_.StartsWith('#') }
}

function Get-WingetIds {
    $j = Get-Content (Join-Path $script:Root 'manifests\winget-core.json') -Raw | ConvertFrom-Json
    $j.Sources.Packages.PackageIdentifier
}

# Ajoute un dossier au PATH utilisateur SANS casser le type REG_EXPAND_SZ (preserve %VAR%).
function Add-UserPath([string]$dir) {
    $k = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment', $true)
    try {
        $raw = [string]$k.GetValue('Path', '', [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
        if (($raw -split ';') -contains $dir) { return $false }
        $new = (($raw.TrimEnd(';')) + ';' + $dir).TrimStart(';')
        $k.SetValue('Path', $new, [Microsoft.Win32.RegistryValueKind]::ExpandString)
    } finally { $k.Close() }
    # diffuse le changement (WM_SETTINGCHANGE) aux nouveaux processus
    [Environment]::SetEnvironmentVariable('DF_TMP_BROADCAST', '1', 'User'); [Environment]::SetEnvironmentVariable('DF_TMP_BROADCAST', $null, 'User')
    return $true
}
