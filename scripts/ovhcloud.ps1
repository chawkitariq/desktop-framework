# Installe la CLI OVHcloud (pas de paquet winget) : binaire officiel GitHub ovh/ovhcloud-cli,
# version epinglee, checksum SHA256 verifie. Idempotent.
param([switch]$DryRun, [string]$Version = '0.17.2')
. "$PSScriptRoot\lib.ps1"
$global:DfDryRun = [bool]$DryRun
$dest = Join-Path $env:LOCALAPPDATA 'Programs\ovhcloud'
$exe = Join-Path $dest 'ovhcloud.exe'
Write-Step "CLI OVHcloud v$Version"
if (Test-Path $exe) { Write-Skip "deja installe ($dest)"; exit 0 }
if (-not (Test-Cmd 'gh')) { Write-Bad 'gh requis (phase apps)'; exit 1 }
Invoke-Step "telechargement + verification checksum + installation dans $dest" {
    $dl = Join-Path $env:TEMP ('ovh-dl-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory $dl | Out-Null
    try {
        gh release download "v$Version" --repo ovh/ovhcloud-cli --pattern 'ovhcloud-cli_Windows_x86_64.zip' --pattern "ovhcloud-cli_${Version}_checksums.txt" --dir $dl
        if ($LASTEXITCODE -ne 0) { throw 'telechargement impossible (gh auth login requis ?)' }
        $zip = Join-Path $dl 'ovhcloud-cli_Windows_x86_64.zip'
        $exp = ((Get-Content (Join-Path $dl "ovhcloud-cli_${Version}_checksums.txt") | Where-Object { $_ -match 'Windows_x86_64\.zip' }) -split '\s+')[0]
        if ($exp.ToLower() -ne (Get-FileHash $zip -Algorithm SHA256).Hash.ToLower()) { throw 'CHECKSUM DIFFERENT : installation annulee' }
        New-Item -ItemType Directory -Force $dest | Out-Null
        Expand-Archive $zip -DestinationPath $dest -Force
        if (Add-UserPath $dest) { Write-Warn2 'PATH utilisateur mis a jour : ouvre un nouveau terminal' }
    } finally { Remove-Item -Recurse -Force $dl -ErrorAction SilentlyContinue }
}
