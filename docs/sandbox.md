# Windows Sandbox : tester avant d'executer sur le vrai Windows

## Quand l'utiliser (obligatoire)
- Un programme, installateur ou script **dont tu ne fais pas confiance** (source inconnue, crack, outil obscur, piece jointe).
- Un test de **vulnerabilite / exploit / PoC** a executer sous Windows.
- Une manip **irreversible ou invasive** (nettoyeur, tweak registre, pilote, script qui supprime) : on la repete d'abord dans le sandbox.
- Un test de `bootstrap.ps1` sur Windows vierge.

Pour un binaire **Linux** ou un conteneur douteux : pas Windows Sandbox, mais un conteneur Docker jetable dans WSL (`docker run --rm --network none ...`).

## Activation (une fois)
```powershell
.\bootstrap.ps1 -Phase sandbox        # en PowerShell ADMIN, puis redemarrer
```

## Commandes
```powershell
# Fichier suspect : reseau coupe, copie en lecture seule, rapport des changements
.\scripts\sandbox.ps1 -Mode untrusted -InputPath $HOME\Downloads\a-tester\setup.exe

# Avec arguments, ou un dossier + fichier a lancer
.\scripts\sandbox.ps1 -Mode untrusted -InputPath C:\temp\outil -Run outil.exe -Arguments "/S"

# Si le programme a absolument besoin d'Internet (risque accepte, a decider consciemment)
.\scripts\sandbox.ps1 -Mode untrusted -InputPath ... -AllowNetwork

# Bac a sable vide, interactif
.\scripts\sandbox.ps1 -Mode shell

# Test du framework sur Windows vierge (experimental, reseau actif, sans WSL)
.\scripts\sandbox.ps1 -Mode framework-test

# Voir le .wsb genere sans rien lancer
.\scripts\sandbox.ps1 -Mode untrusted -InputPath ... -DryRun
```

## Durcissement par defaut
Reseau **coupe**, presse-papiers, GPU, audio, video et imprimante coupes. Le fichier d'entree est monte en **lecture seule**. Seul `sandbox\out\<horodatage>\` est en ecriture. Le script **refuse** de monter la racine d'un disque, ton profil utilisateur, `.ssh`, `.claude`, `.aws`, `AppData` ou le dossier Windows.

## Rapport (`sandbox\out\<horodatage>\`)
`summary.txt` (SHA256, signature, code retour), `files-added.txt` / `files-removed.txt`, `persistence-changes.txt` (Run, services, taches planifiees), `new-processes.txt`, `connections.txt`, `transcript.log`.
Lis ce rapport **avant** de decider d'executer sur le vrai Windows.

## Limites
- Un sandbox **n'est pas une barriere parfaite** : c'est une isolation Hyper-V legere, tres bonne pour des programmes douteux courants, **pas** pour des malwares avances ciblant l'hyperviseur. Pour de l'analyse de malware serieuse : VM dediee hors reseau.
- Un programme qui detecte la virtualisation peut refuser de s'executer.
- Non persistant : tout disparait a la fermeture, sauf `sandbox\out`. Une seule instance a la fois.
- **WSL2 et Docker ne fonctionnent pas dedans** (virtualisation imbriquee).
- Windows Sandbox n'a pas winget : le mode `framework-test` tente de l'installer (fragile).
- Ne telecharge pas de fichier douteux directement sur ton Windows pour le tester : recupere-le dans un dossier dedie, ou ouvre-le dans le sandbox avec `-AllowNetwork` en dernier recours.
