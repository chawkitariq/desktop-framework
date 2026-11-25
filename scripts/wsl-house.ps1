# Cree (si absente) la distro WSL2 "house" (Ubuntu 24.04), puis la provisionne.
# Idempotent : ne recree jamais une distro existante.
param([switch]$DryRun, [string]$Name = 'house', [string]$Base = 'Ubuntu-24.04')
. "$PSScriptRoot\lib.ps1"
$global:DfDryRun = [bool]$DryRun

Write-Step "WSL2 : distro '$Name'"
if (-not (Test-Cmd 'wsl')) { Write-Bad 'wsl.exe introuvable (installer Microsoft.WSL puis redemarrer)'; exit 1 }

$existing = (wsl -l -q 2>$null | Out-String) -replace "`0", ''
$exists = ($existing -split "`r?`n" | ForEach-Object { $_.Trim() }) -contains $Name

if ($exists) {
    Write-Skip "distro '$Name' deja presente (aucune recreation)"
} else {
    Invoke-Step "wsl --set-default-version 2" { wsl --set-default-version 2 | Out-Null }
    Invoke-Step "wsl --install $Base --name $Name --no-launch" {
        wsl --install $Base --name $Name --no-launch
        if ($LASTEXITCODE -ne 0) { throw "Echec creation distro (redemarrage requis ? relancer ensuite bootstrap.ps1)" }
    }
    Invoke-Step "creation utilisateur '$Name' (sudo sans mot de passe) + wsl.conf" {
        wsl -d $Name -u root -- bash -c "id -u $Name >/dev/null 2>&1 || useradd -m -s /bin/bash -G sudo $Name; echo '$Name ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/$Name; chmod 440 /etc/sudoers.d/$Name"
        $conf = (Get-Content (Join-Path $script:Root 'config\wsl.conf') -Raw) -replace 'default=house', "default=$Name"
        $tmp = Join-Path $env:TEMP 'wsl.conf'
        [IO.File]::WriteAllText($tmp, ($conf -replace "`r`n", "`n"))
        wsl -d $Name -u root --cd $env:TEMP -- bash -c "cp wsl.conf /etc/wsl.conf"
        wsl --terminate $Name   # applique systemd + utilisateur par defaut
    }
}

Invoke-Step "provisionnement (apt, outils, Docker Engine)" {
    wsl -d $Name -u root --cd $script:Root -- bash scripts/wsl-setup.sh $Name
    if ($LASTEXITCODE -ne 0) { throw 'wsl-setup.sh a echoue' }
    wsl --terminate $Name   # recharge le groupe docker pour l'utilisateur
}
Write-Ok "distro '$Name' prete"
