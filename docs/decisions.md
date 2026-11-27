# Journal des decisions

## 2026-11-25 : creation
- **winget seul** comme gestionnaire Windows (pas de Scoop/Chocolatey). **fnm** retenu pour Node ; **nvm-windows** et yarn 1.x ecartes.
- **PowerShell 7** installe en plus du 5.1 : les scripts restent compatibles avec les deux pour pouvoir demarrer sur une machine vierge.
- **Docker Engine dans WSL2** (distro `house`), pas Docker Desktop : l'utilisateur utilise WSL pour tout ce qui demande Linux.
- **Distro `house`** : Ubuntu 24.04, systemd actif, utilisateur `house`, sudo sans mot de passe (machine perso ; a durcir si le contexte change).
- **Perimetre volontairement minimal** : outils CLI, dev, VS Code, WSL. Les applications creatives (Unity, Blender, Krita...) et le reste sont hors perimetre, a ajouter via `manifests/` si besoin.
- Claude Code installe via l'installateur officiel (`claude.ai/install.ps1`) ; la CLI Vercel via `pnpm add -g`.
- **Windows Sandbox** ajoute au perimetre (2026-11-25) : tout programme non fiable, test vulnerable ou action irreversible est d'abord essaye dans un sandbox durci (reseau coupe, entree en lecture seule, rapport des changements). Phase `sandbox` du bootstrap = activation de la fonctionnalite (admin + reboot).
- Aucun secret dans le depot ; l'email git et les connexions sont des etapes manuelles.

## 2026-11-25 : CLI Cloudflare et OVHcloud
- **Cloudflare `cf`** (paquet npm officiel, mainteneur Cloudflare) via `pnpm-global.txt`. Version 1.0 en release candidate. Les scripts de build de `workerd` ne sont pas approuves (inutile pour `cf`).
- **OVHcloud `ovhcloud`** : pas de paquet winget, donc binaire GitHub officiel `ovh/ovhcloud-cli` epingle (v0.17.2), checksum SHA256 verifie (`scripts/ovhcloud.ps1`, phase `cloud`). Les versions v0.11 a v0.15 ont ete retirees par OVH : ne pas redescendre sous v0.16.
- Lecon : modifier le PATH utilisateur avec `[Environment]::SetEnvironmentVariable` convertit la cle en REG_SZ et casse `%PNPM_HOME%\bin`. Utiliser `Add-UserPath` (lib.ps1), qui preserve REG_EXPAND_SZ.

## 2026-11-26 : MCP Chrome DevTools
- Serveur MCP `chrome-devtools` (paquet npm Google `chrome-devtools-mcp`, epingle 1.14.0) declare au niveau utilisateur ; **Google Chrome** ajoute au manifeste winget (prerequis ; Edge ne convient pas).
- Telemetrie d'usage et envoi d'URLs a CrUX desactives. Profil Chrome dedie, distinct du profil personnel.
- Les serveurs MCP sont desormais declaratifs : `manifests/mcp-servers.json` + `scripts/claude-mcp.ps1`.

## 2026-11-26 : CLAUDE.md global versionne
- Les consignes globales de Claude Code (`~/.claude/CLAUDE.md` : honnetete et realisme, role d'orchestrateur, sous-agents) sont versionnees dans `config/claude/CLAUDE.md`.
- La phase `claude` du bootstrap le copie s'il est absent ; un fichier existant n'est jamais ecrase. Pour resynchroniser apres modification, copier a la main dans un sens ou dans l'autre.

## 2026-11-27 : CLI plutot que MCP
- Regle generale : preferer le CLI officiel ou l'API d'un service a un serveur MCP ; a defaut, ecrire un petit CLI. Le MCP n'est qu'un dernier recours.
- Le serveur MCP `chrome-devtools` est retire ; on utilise le CLI `chrome-devtools` du meme paquet Google (`chrome-devtools-mcp@1.14.0`, installe via `pnpm-global.txt`). `manifests/mcp-servers.json` est vide et le mecanisme est garde pour un eventuel dernier recours.

## 2026-11-27 : CLI Context7
- `ctx7` (paquet npm `ctx7`, depot `upstash/context7`, epingle 0.13.1) : doc a jour des librairies pour l'agent, en CLI conformement a la regle CLI plutot que MCP. Necessite Node >= 22.13.
- Telemetrie coupee par la variable utilisateur `CTX7_TELEMETRY_DISABLED=1`. La verification de mise a jour vers registry.npmjs.org n'est pas desactivable.
- `ctx7 setup` (skill et regle dans `~/.claude`) n'est pas lance automatiquement.

## 2026-11-27 : regle de retro-inspection
- Le CLAUDE.md global demande une retro-inspection en fin de tache non triviale : les enseignements reutilisables sont proposes puis ranges dans les frameworks (`~/Documents/framework`), apres accord de l utilisateur.
