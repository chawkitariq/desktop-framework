# Execute DANS le Windows Sandbox. Teste desktop-framework sur un Windows vierge (sans WSL).
# EXPERIMENTAL : Windows Sandbox n'embarque pas winget, on tente de l'installer.
$ErrorActionPreference = 'Continue'
$desk = 'C:\Users\WDAGUtilityAccount\Desktop'
$out = Join-Path $desk 'out'
Start-Transcript -Path (Join-Path $out 'transcript.log') -Force | Out-Null

Write-Host '== copie du depot (entree en lecture seule)'
Copy-Item -Recurse -Force (Join-Path $desk 'in') 'C:\df'

if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    Write-Host '== installation de winget (App Installer)'
    $tmp = Join-Path $env:TEMP 'wg'; New-Item -ItemType Directory -Force $tmp | Out-Null
    $files = @{
        'vclibs.appx'  = 'https://aka.ms/Microsoft.VCLibs.x64.14.00.Desktop.appx'
        'xaml.appx'    = 'https://github.com/microsoft/microsoft-ui-xaml/releases/download/v2.8.6/Microsoft.UI.Xaml.2.8.x64.appx'
        'winget.msixbundle' = 'https://aka.ms/getwinget'
    }
    $ProgressPreference = 'SilentlyContinue'
    foreach ($k in $files.Keys) { try { Invoke-WebRequest -Uri $files[$k] -OutFile (Join-Path $tmp $k) -UseBasicParsing } catch { Write-Host "Echec telechargement $k : $_" } }
    try { Add-AppxPackage (Join-Path $tmp 'vclibs.appx') } catch { Write-Host "vclibs : $_" }
    try { Add-AppxPackage (Join-Path $tmp 'xaml.appx') } catch { Write-Host "xaml : $_" }
    try { Add-AppxPackage (Join-Path $tmp 'winget.msixbundle') } catch { Write-Host "winget : $_" }
    $env:Path += ";$env:LOCALAPPDATA\Microsoft\WindowsApps"
}

Write-Host '== bootstrap (sans WSL)'
Set-Location C:\df
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\bootstrap.ps1 -SkipWsl -Phase prereq
foreach ($ph in 'apps', 'node', 'vscode', 'claude', 'config') {
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\bootstrap.ps1 -Phase $ph
}

Write-Host '== verification'
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\verify.ps1 2>&1 | Tee-Object -FilePath (Join-Path $out 'verify.txt')
"exit verify = $LASTEXITCODE (attendu : seule la distro WSL house manque)" | Out-File (Join-Path $out 'result.txt')
Write-Host "Termine. Rapport : Desktop\out. Le sandbox reste ouvert."
Stop-Transcript | Out-Null
