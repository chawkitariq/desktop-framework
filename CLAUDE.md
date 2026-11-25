# desktop-framework : contrat pour l'agent

But : reconstruire l'environnement de dev de Tariq sur un PC Windows 11 neuf ou reformate, en une passe, puis prouver que tout est conforme.
Windows sert au quotidien. WSL2 (distro `house`, Ubuntu 24.04) sert a tout ce qui a besoin de Linux, dont Docker (Docker Engine dans WSL, pas Docker Desktop).

## Ordre d'execution
1. `.\bootstrap.ps1 -DryRun` : montrer le plan a l'utilisateur et attendre son accord.
2. `.\bootstrap.ps1` : execute les phases `prereq, apps, node, vscode, claude, config, wsl, verify`.
3. Si WSL demande un redemarrage : le dire a l'utilisateur, puis relancer `.\bootstrap.ps1 -Phase wsl` apres reboot.
4. `.\verify.ps1` : doit finir avec "Tout est conforme". Sinon, corriger l'ecart et relancer (tout est idempotent).
5. Lister a l'utilisateur les etapes manuelles restantes (`docs/manual-steps.md`).

Apres une installation winget, le PATH de la session n'est pas toujours a jour : relancer le terminal ou la phase concernee.

## Source de verite
- `manifests/winget-core.json` : applications Windows.
- `manifests/vscode-extensions.txt`, `manifests/pnpm-global.txt`, `manifests/wsl-packages.txt`.
- `config/` : modeles de configuration (git, VS Code, wsl.conf).
- Pour ajouter un outil : l'ajouter dans le manifeste, jamais en dur dans un script. Puis `.\verify.ps1`.
- `.\snapshot.ps1` met a jour les listes depuis la machine et signale les paquets hors manifeste.

## Regles
- winget est le seul gestionnaire Windows. Pas de Scoop, Chocolatey ni nvm-windows. Node = fnm.
- Ne jamais ecrire de secret dans ce depot (cles SSH, tokens, `.credentials.json`, email git). Les connexions (`gh auth login`, `vercel login`, `claude`) sont faites par l'utilisateur.
- Ne jamais ecraser un fichier de config existant (settings VS Code, profil) sans accord : les scripts le sautent.
- Ne jamais supprimer ni recreer la distro WSL `house` si elle existe : elle contient les donnees de l'utilisateur.
- Scripts `.ps1` : ASCII uniquement, compatibles Windows PowerShell 5.1 et PowerShell 7. Scripts `.sh` : fins de ligne LF.
- Utiliser `$HOME` et les variables d'environnement, jamais de chemin utilisateur en dur.
- Toute modification de perimetre (nouvel outil, nouvelle phase) est consignee dans `docs/decisions.md`.
