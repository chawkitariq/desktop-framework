# Execute DANS le Windows Sandbox. Lance un fichier non fiable et documente ce qu'il change.
# Entree (lecture seule) : Desktop\in   Sortie (ecriture) : Desktop\out
param(
    [Parameter(Mandatory = $true)][string]$Target,
    [string]$Arguments = '',
    [int]$TimeoutSec = 900
)
$ErrorActionPreference = 'Continue'
$desk = 'C:\Users\WDAGUtilityAccount\Desktop'
$in = Join-Path $desk 'in'
$out = Join-Path $desk 'out'
Start-Transcript -Path (Join-Path $out 'transcript.log') -Force | Out-Null

function Get-Snap {
    $roots = 'C:\Program Files', 'C:\Program Files (x86)', 'C:\ProgramData', 'C:\Users\WDAGUtilityAccount', 'C:\Windows\System32\drivers', 'C:\Windows\Tasks'
    foreach ($r in $roots) {
        Get-ChildItem -LiteralPath $r -Recurse -Force -File -ErrorAction SilentlyContinue |
            Where-Object { $_.FullName -notlike "$desk\out\*" -and $_.FullName -notlike "$desk\in\*" -and $_.FullName -notlike "$desk\boot\*" } |
            ForEach-Object { $_.FullName }
    }
}
function Get-Autoruns {
    $keys = 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Run', 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run',
            'HKLM:\Software\Microsoft\Windows\CurrentVersion\RunOnce', 'HKCU:\Software\Microsoft\Windows\CurrentVersion\RunOnce'
    foreach ($k in $keys) { if (Test-Path $k) { (Get-ItemProperty $k).PSObject.Properties | Where-Object { $_.Name -notlike 'PS*' } | ForEach-Object { "$k : $($_.Name) = $($_.Value)" } } }
    Get-Service | Where-Object { $_.StartType -ne 'Disabled' } | ForEach-Object { "service: $($_.Name)" }
    Get-ScheduledTask -ErrorAction SilentlyContinue | ForEach-Object { "task: $($_.TaskPath)$($_.TaskName)" }
}

$file = Join-Path $in $Target
if (-not (Test-Path -LiteralPath $file)) { Write-Host "Fichier introuvable : $file"; Stop-Transcript | Out-Null; exit 2 }
"Fichier : $file" | Out-File (Join-Path $out 'summary.txt')
"SHA256  : $((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash)" | Out-File (Join-Path $out 'summary.txt') -Append
"Signature : $((Get-AuthenticodeSignature -LiteralPath $file).Status)" | Out-File (Join-Path $out 'summary.txt') -Append

Write-Host 'Snapshot AVANT...'
$before = Get-Snap
$beforeAuto = @(Get-Autoruns)
$beforeProc = @(Get-Process | ForEach-Object { $_.Id })

Write-Host "Execution : $Target $Arguments"
$ext = [IO.Path]::GetExtension($file).ToLower()
$sp = @{ PassThru = $true; ErrorAction = 'Continue' }
switch ($ext) {
    '.msi' { $proc = Start-Process msiexec.exe -ArgumentList "/i `"$file`" $Arguments" @sp }
    '.ps1' { $proc = Start-Process powershell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$file`" $Arguments" @sp }
    { $_ -in '.bat', '.cmd' } { $proc = Start-Process cmd.exe -ArgumentList "/c `"$file`" $Arguments" @sp }
    default {
        if ($Arguments) { $proc = Start-Process -FilePath $file -ArgumentList $Arguments @sp }
        else { $proc = Start-Process -FilePath $file @sp }
    }
}
if ($proc) {
    $done = $proc.WaitForExit($TimeoutSec * 1000)
    if (-not $done) { Write-Host "Timeout ${TimeoutSec}s : le programme tourne encore (laisse en l'etat)." }
    else { "Code retour : $($proc.ExitCode)" | Out-File (Join-Path $out 'summary.txt') -Append }
}
Start-Sleep -Seconds 5

Write-Host 'Snapshot APRES...'
$after = Get-Snap
$set = New-Object 'System.Collections.Generic.HashSet[string]' (, [string[]]@($before))
$added = @($after | Where-Object { -not $set.Contains($_) })
$setA = New-Object 'System.Collections.Generic.HashSet[string]' (, [string[]]@($after))
$removed = @($before | Where-Object { -not $setA.Contains($_) })
$added   | Out-File (Join-Path $out 'files-added.txt')
$removed | Out-File (Join-Path $out 'files-removed.txt')
Compare-Object $beforeAuto @(Get-Autoruns) | Out-File (Join-Path $out 'persistence-changes.txt')
Get-Process | Where-Object { $beforeProc -notcontains $_.Id } | Select-Object Id, ProcessName, Path | Format-Table -AutoSize | Out-String | Out-File (Join-Path $out 'new-processes.txt')
Get-NetTCPConnection -ErrorAction SilentlyContinue | Where-Object { $_.State -ne 'Listen' } | Select-Object LocalPort, RemoteAddress, RemotePort, State, OwningProcess | Format-Table -AutoSize | Out-String | Out-File (Join-Path $out 'connections.txt')

"Fichiers ajoutes : $($added.Count) ; supprimes : $($removed.Count)" | Out-File (Join-Path $out 'summary.txt') -Append
Write-Host "Termine. Rapport dans Desktop\out (cote hote : sandbox\out\...). Le sandbox reste ouvert pour inspection."
Stop-Transcript | Out-Null
