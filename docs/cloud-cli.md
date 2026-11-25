# CLI cloud : Cloudflare (`cf`) et OVHcloud (`ovhcloud`)

Etat verifie le 2026-11-25 : les deux CLI sont installees, connectees et fonctionnelles sur la machine de reference.

| | Cloudflare | OVHcloud |
|---|---|---|
| Commande | `cf` (alias `cloudflare`) | `ovhcloud` |
| Version | 1.0.0-rc.4 (release candidate) | v0.17.2 (ne pas descendre sous v0.16) |
| Source | paquet npm `cf` (mainteneur Cloudflare, depot `cloudflare/cf`) | binaire GitHub `ovh/ovhcloud-cli` |
| Installation | `pnpm add --global cf` (manifeste `manifests/pnpm-global.txt`, phase `node`) | `scripts/ovhcloud.ps1` (phase `cloud`), checksum SHA256 verifie |
| Emplacement | `%LOCALAPPDATA%\pnpm\bin` (via `PNPM_HOME`) | `%LOCALAPPDATA%\Programs\ovhcloud` |
| Prerequis | Node LTS (fnm). **Bun non supporte.** | `gh` (pour telecharger la release) |
| Docs | https://developers.cloudflare.com/cf/ | https://docs.ovhcloud.com/fr/guides/manage-and-operate/cli/getting-started |

## Installation

Tout est automatise : `.\bootstrap.ps1` (phases `node` puis `cloud`). A la main :

```powershell
pnpm add --global cf                      # Cloudflare
.\scripts\ovhcloud.ps1                    # OVHcloud (idempotent, -DryRun disponible)
```

Pas de paquet winget pour OVH : le script telecharge `ovhcloud-cli_Windows_x86_64.zip` depuis la release GitHub officielle, verifie le SHA256 contre `ovhcloud-cli_<version>_checksums.txt`, extrait dans `%LOCALAPPDATA%\Programs\ovhcloud` et ajoute ce dossier au PATH utilisateur. Pour changer de version : `.\scripts\ovhcloud.ps1 -Version x.y.z` (supprimer d'abord l'ancien dossier), ou `ovhcloud upgrade`.

pnpm affiche « Packages awaiting approval: workerd build » pour `cf` : **ne pas approuver**, `cf` n'en a pas besoin.

Apres installation, **ouvrir un nouveau terminal** (le PATH n'est pas rafraichi dans les sessions ouvertes).

## Connexion (etape manuelle, faite par l'utilisateur)

### Cloudflare
```powershell
cf auth login          # affiche un lien + code, ouvre le navigateur, approuver l'acces
cf auth whoami         # doit afficher "authenticated": true
cf zones list          # test simple
```
- Options : `--no-browser` (SSH, conteneur), `--force` (reconnexion).
- Le jeton OAuth est stocke dans `%APPDATA%\xdg.config\cloudflare\config\default.json` (a ne jamais versionner) et expire : relancer `cf auth login`.
- **Le jeton OAuth obtenu par `cf auth login` a des permissions tres larges.** Pour de l'automatisation ou un acces limite : creer un jeton API restreint dans le dashboard Cloudflare et l'exporter dans la session, hors depot :
  ```powershell
  $env:CLOUDFLARE_API_TOKEN = "<token>"
  $env:CLOUDFLARE_ACCOUNT_ID = "<account id>"
  ```
  Priorite des identifiants : `CLOUDFLARE_API_TOKEN`, puis `--profile`, `CLOUDFLARE_AUTH_PROFILE`, profil lie au dossier, profil par defaut. La Global API Key n'est pas supportee. `cf` ne reutilise pas la connexion de Wrangler.

### OVHcloud
```powershell
ovhcloud login         # mode interactif : cree des identifiants API et les ecrit dans le fichier de config
ovhcloud account get   # doit afficher les infos du compte
```
- Fichier de config : **`%USERPROFILE%\.ovh.conf` (avec le point)**. La CLI cherche `./ovh.conf`, `~/.ovh.conf`, puis `/etc/ovh.conf`. Un fichier nomme `ovh.conf` dans le profil (sans point) n'est PAS lu depuis un autre dossier.
- Format (ini) :
  ```ini
  [default]
  endpoint = ovh-eu

  [ovh-eu]
  application_key    = <application key>
  application_secret = <application secret>
  consumer_key       = <consumer key>

  [ovh-cli]
  default_cloud_project = <ID du projet Public Cloud, optionnel>
  ```
  OAuth2 possible : `client_id` / `client_secret` a la place des trois cles.
- Variables d'environnement equivalentes : `OVH_ENDPOINT`, `OVH_APPLICATION_KEY`, `OVH_APPLICATION_SECRET`, `OVH_CONSUMER_KEY` (ou `OVH_CLIENT_ID` / `OVH_CLIENT_SECRET`), `OVH_CLOUD_PROJECT_SERVICE`.
- Endpoints : `ovh-eu`, `ovh-us`, `ovh-ca`, `soyoustart-eu`, `soyoustart-ca`, `kimsufi-eu`, `kimsufi-ca`.
- **Erreur 403 « This call has not been granted »** : les identifiants sont valides mais la consumer key n'a pas le droit d'appeler cette route. Refaire `ovhcloud login` en accordant les droits voulus (au minimum `GET /me` ; `GET /*` pour de la lecture complete) ; `ovhcloud logout` revoque les identifiants.
- **Erreur « API client not initialized »** : fichier de config introuvable (nom ou dossier) ; verifier `.ovh.conf` dans le profil.

## Utilisation

### Cloudflare
`cf <ressource> <action>` ; l'aide de chaque ressource : `cf <ressource> --help`.
```powershell
cf --version
cf auth whoami                  # etat de la connexion (la sortie est longue : liste des scopes)
cf zones list                   # domaines (zones) du compte
cf cli search "<description anonyme de la tache>"   # trouver la bonne commande
cf docs search "<question>"                          # chercher dans la doc Cloudflare
cf complete powershell          # completion PowerShell (cf complete --help)
```
Ressources principales : `zones`, `dns`, `accounts`, `access`, `ai-gateway`, `analytics`, `argo`, `audit-logs`, etc. (liste complete : `cf --help`). Pour les details d'API d'une commande : remplacer le `cf` initial par `cf schema`.

### OVHcloud
`ovhcloud <service> <action>` ; aide : `ovhcloud <service> --help`.
```powershell
ovhcloud version
ovhcloud account get                 # infos du compte
ovhcloud domain-name list            # domaines
ovhcloud domain-name get <domaine>
ovhcloud domain-zone --help          # zones DNS
ovhcloud vps --help ; ovhcloud cloud --help
ovhcloud domain-name list -o json    # sorties : json, yaml, interactive, ou expression (-o 'id')
ovhcloud domain-name list -d         # mode debug : journalise les requetes HTTP
ovhcloud config --help               # gestion de la configuration de la CLI
ovhcloud upgrade                     # mise a jour de la CLI
ovhcloud completion powershell       # completion PowerShell
```
Services : `domain-name`, `domain-zone`, `vps`, `cloud` (Public Cloud), `baremetal`, `ip`, `iam`, `email-*`, `ssl`, `sms`, `support-tickets`, etc. (liste complete : `ovhcloud --help`).

## Regles de securite
- Aucun jeton, `.ovh.conf` ni `default.json` Cloudflare dans le depot (`.gitignore` couvre `.env*`, `*.local`, `secrets/`).
- Ne pas coller de secrets dans une conversation ni dans les requetes `cf cli search` / `cf docs search` : decrire la tache sans nom, domaine, email ni identifiant.
- Preferer des droits minimaux (jeton Cloudflare restreint, consumer key OVH limitee aux routes necessaires).
- Une commande qui modifie ou supprime (DNS, domaine, instance) se confirme avec l'utilisateur avant execution.

## Depannage
| Symptome | Cause / remede |
|---|---|
| `cf` ou `vercel` introuvable | `PNPM_HOME` absent ou PATH casse : ne **jamais** ecrire le PATH avec `[Environment]::SetEnvironmentVariable` (convertit la cle en REG_SZ et casse `%PNPM_HOME%\bin`). Utiliser `Add-UserPath` (`scripts/lib.ps1`) ; verifier que le type est `ExpandString`. |
| `ovhcloud` introuvable | nouveau terminal requis, ou relancer `.\scripts\ovhcloud.ps1` |
| `cf auth whoami` : non authentifie / expire | `cf auth login --force` |
| OVH 403 | droits de la consumer key : `ovhcloud login` (voir plus haut) |
| OVH « not initialized » | nom du fichier : `.ovh.conf` dans le profil |
