# Journal des decisions

## 2026-11-25 : creation
- **winget seul** comme gestionnaire Windows (pas de Scoop/Chocolatey). **fnm** retenu pour Node ; **nvm-windows** et yarn 1.x ecartes.
- **PowerShell 7** installe en plus du 5.1 : les scripts restent compatibles avec les deux pour pouvoir demarrer sur une machine vierge.
- **Docker Engine dans WSL2** (distro `house`), pas Docker Desktop : Tariq utilise WSL pour tout ce qui demande Linux.
- **Distro `house`** : Ubuntu 24.04, systemd actif, utilisateur `house`, sudo sans mot de passe (machine perso ; a durcir si le contexte change).
- **Perimetre volontairement minimal** : outils CLI, dev, VS Code, WSL. Les applications creatives (Unity, Blender, Krita...) et le reste sont hors perimetre, a ajouter via `manifests/` si besoin.
- Claude Code installe via l'installateur officiel (`claude.ai/install.ps1`) ; la CLI Vercel via `pnpm add -g`.
- **Windows Sandbox** ajoute au perimetre (2026-11-25) : tout programme non fiable, test vulnerable ou action irreversible est d'abord essaye dans un sandbox durci (reseau coupe, entree en lecture seule, rapport des changements). Phase `sandbox` du bootstrap = activation de la fonctionnalite (admin + reboot).
- Aucun secret dans le depot ; l'email git et les connexions sont des etapes manuelles.
