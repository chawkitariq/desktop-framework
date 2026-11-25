# Met a jour les manifestes depuis la machine actuelle et signale les ecarts.
#   .\snapshot.ps1            # rapport + mise a jour des listes simples (extensions VS Code)
# Les paquets winget NE sont PAS ecrases automatiquement : on liste ceux installes hors manifeste
# pour que tu (ou l'agent) decides lesquels ajouter a manifests\winget-core.json.
. "$PSScriptRoot\scripts\lib.ps1"

Write-Step 'Extensions VS Code'
if (Test-Cmd 'code') {
    code --list-extensions | Sort-Object | Set-Content "$PSScriptRoot\manifests\vscode-extensions.txt" -Encoding ascii
    Write-Ok 'manifests\vscode-extensions.txt mis a jour'
}

Write-Step 'Paquets pnpm globaux (information)'
if (Test-Cmd 'pnpm') { pnpm list -g --depth=0 2>$null | Select-Object -First 20 }

Write-Step 'Paquets winget installes hors manifeste (a trier)'
$tmp = Join-Path $env:TEMP 'winget_snap.json'
winget export -o $tmp --accept-source-agreements 2>$null | Out-Null
if (Test-Path $tmp) {
    $all = (Get-Content $tmp -Raw | ConvertFrom-Json).Sources.Packages.PackageIdentifier
    $known = Get-WingetIds
    $noise = '^Microsoft\.(VCRedist|VCLibs|UI\.Xaml|WindowsAppRuntime|DotNet\.Native|AppInstaller|GameInput|Edge|OneDrive|Teams|Outlook|365Copilot)'
    $all | Where-Object { $known -notcontains $_ -and $_ -notmatch $noise } | Sort-Object
    Remove-Item $tmp -Force
}
Write-Host "`nAjoute les ids voulus dans manifests\winget-core.json puis relance .\verify.ps1" -ForegroundColor DarkGray
