# Etapes manuelles (non automatisables)

A faire par l'utilisateur, apres `bootstrap.ps1` :

1. **Connexions**
   - `gh auth login` puis `gh auth setup-git`
   - `vercel login`
   - `claude` (premier lancement : connexion au compte)
2. **Git** : `git config --global user.name <ton-nom>` et `git config --global user.email <ton-email>` (volontairement absents du depot).
3. **SSH** : restaurer ou regenerer `~/.ssh/id_ed25519` (`ssh-keygen -t ed25519`), puis `gh ssh-key add ~/.ssh/id_ed25519.pub`. Ne jamais versionner la cle privee. Depuis le gestionnaire de mots de passe de preference.
4. **Config Claude perso** (hors depot, a restaurer a la main ou via une sauvegarde privee) :
   - `~/.claude/settings.json` (le `CLAUDE.md` global est versionne dans `config/claude/CLAUDE.md` et copie par la phase `claude` s'il est absent)
   - skills (hyperframes, etc.) et plugins (Vercel) : a reinstaller depuis l'app
   - `ANTHROPIC_BASE_URL` : a redefinir si tu utilises toujours une passerelle
5. **Windows** : activation, drivers AMD/chipset (Gigabyte B650), Logitech G HUB si besoin.
6. **WSL** : l'utilisateur `house` a un sudo sans mot de passe (choix de confort, voir `decisions.md`). Les projets Linux vivent dans `~/` de la distro, pas dans `/mnt/c`, pour de bonnes performances Docker.
7. **Hors perimetre actuel** (installes a la main si besoin) : Unity/Hub, Blender, Krita, OBS, Steam, Discord, etc.
8. **CLI cloud** : `cf auth login` (Cloudflare, ouvre le navigateur ; verifier avec `cf auth whoami`) et `ovhcloud login` (cree des identifiants API OVHcloud, ecrits dans `~/.ovh.conf` ; ne jamais versionner). Pour l'automatisation : `CLOUDFLARE_API_TOKEN` / `OVH_APPLICATION_KEY`, etc., hors depot.
