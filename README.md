# desktop-framework

Reconstruit l'environnement de dev (Windows 11 + WSL2) en une commande, par un humain ou un agent IA.

```powershell
git clone <ce-depot> $HOME\Documents\desktop-framework
cd $HOME\Documents\desktop-framework
.\bootstrap.ps1 -DryRun   # voir le plan
.\bootstrap.ps1           # installer
.\verify.ps1              # prouver que tout est conforme
```

Sur une machine neuve sans git : telecharger le depot en zip, ou `winget install Git.Git` d'abord.
Un agent (Claude Code) doit lire `CLAUDE.md` en premier.

| Fichier | Role |
|---|---|
| `bootstrap.ps1` | point d'entree, phases `prereq, apps, node, vscode, claude, config, wsl, verify`, option `-DryRun` |
| `verify.ps1` | compare la machine aux manifestes |
| `snapshot.ps1` | met a jour les listes depuis la machine, signale les ecarts |
| `manifests/` | winget, extensions VS Code, paquets pnpm globaux, paquets WSL |
| `config/` | modeles git, VS Code, wsl.conf |
| `scripts/` | creation de la distro `house`, provisionnement Linux (Docker Engine) |
| `scripts/sandbox.ps1` + `sandbox/guest/` | Windows Sandbox durci pour tester un programme non fiable avant l'hote |
| `scripts/ovhcloud.ps1` | installe la CLI OVHcloud (binaire GitHub, checksum verifie) |
| `docs/` | etapes manuelles, sandbox, CLI cloud (Cloudflare/OVH/Oracle), CLI Brevo (emailing), journal des decisions |
