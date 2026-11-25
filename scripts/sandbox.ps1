# Lance un Windows Sandbox durci pour tester un programme non fiable, une manip risquee ou irreversible,
# AVANT de le faire sur le vrai Windows. Genere un fichier .wsb puis le lance.
#
#   .\scripts\sandbox.ps1 -Mode untrusted -InputPath C:\chemin\setup.exe          # installe/lance un fichier suspect
#   .\scripts\sandbox.ps1 -Mode untrusted -InputPath C:\dossier -Run outil.exe -Arguments "/silent"
#   .\scripts\sandbox.ps1 -Mode shell                                              # bac a sable vide, interactif
#   .\scripts\sandbox.ps1 -Mode framework-test                                     # teste bootstrap.ps1 sur un Windows vierge
#   .\scripts\sandbox.ps1 ... -DryRun                                              # genere le .wsb et l'affiche, ne lance rien
#
# Par defaut : reseau COUPE, presse-papiers coupe, GPU/audio/video/imprimante coupes, dossier d'entree en LECTURE SEULE.
# Resultats (transcript, changements disque, connexions) : sandbox\out\<horodatage>\
param(
    [ValidateSet('untrusted', 'shell', 'framework-test')]
    [string]$Mode = 'shell',
    [string]$InputPath,
    [string]$Run,
    [string]$Arguments = '',
    [switch]$AllowNetwork,
    [switch]$AllowClipboard,
    [int]$MemoryMB = 4096,
    [int]$TimeoutSec = 900,
    [switch]$DryRun
)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\lib.ps1"
$root = $script:Root
$guestHome = 'C:\Users\WDAGUtilityAccount\Desktop'

function Esc([string]$s) { [Security.SecurityElement]::Escape($s) }

# --- 1. disponibilite
$wsExe = Join-Path $env:windir 'System32\WindowsSandbox.exe'
if (-not (Test-Path $wsExe) -and -not $DryRun) {
    Write-Bad 'Windows Sandbox non installe. En PowerShell ADMIN : Enable-WindowsOptionalFeature -Online -FeatureName Containers-DisposableClientVM -All (puis redemarrer). Ou : .\bootstrap.ps1 -Phase sandbox'
    exit 1
}

# --- 2. dossier d'entree (lecture seule) + garde-fous
$inDir = $null
if ($Mode -eq 'framework-test') {
    $inDir = $root
} elseif ($InputPath) {
    $p = (Resolve-Path -LiteralPath $InputPath).Path
    if (Test-Path -LiteralPath $p -PathType Leaf) {
        if (-not $Run) { $Run = Split-Path $p -Leaf }
        $inDir = Split-Path $p -Parent
    } else { $inDir = $p }
}
if ($inDir) {
    $inDir = $inDir.TrimEnd('\')
    $sensitive = @($HOME, "$HOME\.ssh", "$HOME\.claude", "$HOME\.aws", "$HOME\AppData", $env:SystemRoot, $env:ProgramFiles, "${env:ProgramFiles(x86)}") | Where-Object { $_ }
    $isRoot = ($inDir -match '^[A-Za-z]:$')
    $isAncestor = $false
    foreach ($s in $sensitive) { if ($s.TrimEnd('\').StartsWith($inDir + '\', [StringComparison]::OrdinalIgnoreCase) -or $s.TrimEnd('\') -ieq $inDir) { $isAncestor = $true } }
    $isInside = $false
    foreach ($s in @("$HOME\.ssh", "$HOME\.claude", "$HOME\.aws", "$HOME\AppData")) { if ($inDir.StartsWith($s, [StringComparison]::OrdinalIgnoreCase)) { $isInside = $true } }
    if ($env:TEMP -and $inDir.StartsWith($env:TEMP.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase)) { $isInside = $false }
    if ($Mode -ne 'framework-test' -and ($isRoot -or $isAncestor -or $isInside)) {
        Write-Bad "Dossier refuse ($inDir) : racine de disque, profil utilisateur, secrets ou systeme. Copie le fichier dans un dossier dedie (ex: $HOME\Downloads\a-tester) puis relance."
        exit 1
    }
}
if ($Mode -eq 'untrusted' -and -not $inDir) { Write-Bad 'Mode untrusted : -InputPath obligatoire (fichier ou dossier a tester).'; exit 1 }
if ($Run -and $Run -match '["`;&|<>]') { Write-Bad 'Caracteres interdits dans -Run.'; exit 1 }
if ($Arguments -match '["`]') { Write-Bad 'Guillemets interdits dans -Arguments.'; exit 1 }

# --- 3. dossier de sortie (ecriture) + dossier invite (scripts, lecture seule)
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$outDir = Join-Path $root "sandbox\out\$stamp"
$guestDir = Join-Path $root 'sandbox\guest'
New-Item -ItemType Directory -Force $outDir | Out-Null

# --- 4. reseau / presse-papiers
$net = 'Disable'
if ($AllowNetwork -or $Mode -eq 'framework-test') { $net = 'Default' }
$clip = 'Disable'
if ($AllowClipboard) { $clip = 'Default' }
if ($net -ne 'Disable') { Write-Warn2 'Reseau ACTIVE dans le sandbox : un programme malveillant peut communiquer / scanner ton reseau local.' }

# --- 5. commande de demarrage
$gBoot = "$guestHome\boot"
$base = "powershell.exe -NoProfile -ExecutionPolicy Bypass -File $gBoot"
$cmd = $null
switch ($Mode) {
    'untrusted' {
        if (-not $Run) { Write-Bad 'Mode untrusted : indique -Run <fichier> (ou passe un fichier en -InputPath).'; exit 1 }
        $cmd = "$base\run-untrusted.ps1 -Target `"$Run`" -Arguments `"$Arguments`" -TimeoutSec $TimeoutSec"
    }
    'framework-test' { $cmd = "$base\test-framework.ps1" }
    'shell'          { $cmd = $null }
}

# --- 6. generation du .wsb
$sb = New-Object Text.StringBuilder
[void]$sb.AppendLine('<Configuration>')
[void]$sb.AppendLine('  <VGpu>Disable</VGpu>')
[void]$sb.AppendLine("  <Networking>$net</Networking>")
[void]$sb.AppendLine('  <ProtectedClient>Enable</ProtectedClient>')
[void]$sb.AppendLine('  <PrinterRedirection>Disable</PrinterRedirection>')
[void]$sb.AppendLine("  <ClipboardRedirection>$clip</ClipboardRedirection>")
[void]$sb.AppendLine('  <AudioInput>Disable</AudioInput>')
[void]$sb.AppendLine('  <VideoInput>Disable</VideoInput>')
[void]$sb.AppendLine("  <MemoryInMB>$MemoryMB</MemoryInMB>")
[void]$sb.AppendLine('  <MappedFolders>')
[void]$sb.AppendLine("    <MappedFolder><HostFolder>$(Esc $guestDir)</HostFolder><SandboxFolder>$(Esc $gBoot)</SandboxFolder><ReadOnly>true</ReadOnly></MappedFolder>")
if ($inDir) {
    [void]$sb.AppendLine("    <MappedFolder><HostFolder>$(Esc $inDir)</HostFolder><SandboxFolder>$(Esc "$guestHome\in")</SandboxFolder><ReadOnly>true</ReadOnly></MappedFolder>")
}
[void]$sb.AppendLine("    <MappedFolder><HostFolder>$(Esc $outDir)</HostFolder><SandboxFolder>$(Esc "$guestHome\out")</SandboxFolder><ReadOnly>false</ReadOnly></MappedFolder>")
[void]$sb.AppendLine('  </MappedFolders>')
if ($cmd) { [void]$sb.AppendLine("  <LogonCommand><Command>$(Esc $cmd)</Command></LogonCommand>") }
[void]$sb.AppendLine('</Configuration>')

$wsb = Join-Path $outDir "$Mode.wsb"
[IO.File]::WriteAllText($wsb, $sb.ToString(), (New-Object Text.UTF8Encoding($false)))
[xml]$null = Get-Content $wsb -Raw   # verifie que le XML est valide

Write-Step "Sandbox ($Mode)"
Write-Host "  reseau=$net  presse-papiers=$clip  memoire=${MemoryMB}Mo"
if ($inDir) { Write-Host "  entree (lecture seule) : $inDir" }
Write-Host "  sorties/logs           : $outDir"
Write-Host "  config                 : $wsb"
if ($DryRun) { Write-Host "`n--- .wsb genere (DRY RUN, rien lance) ---" -ForegroundColor Magenta; Get-Content $wsb; exit 0 }

Start-Process -FilePath $wsExe -ArgumentList "`"$wsb`""
Write-Ok 'Sandbox lance. Tout est detruit a sa fermeture, sauf le contenu de sandbox\out.'
