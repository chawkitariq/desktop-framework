# CLI Brevo (`brevo`)

Etat verifie le 2026-11-29 : `@getbrevo/cli` 2.6.1 installee et connectee sur la machine de reference.
Source : https://developers.brevo.com/docs/cli-reference (paquet npm publie par l'equipe Brevo, depot `getbrevo/brevo-cli`).

## Perimetre (a savoir avant de l'installer)
Le CLI officiel gere **uniquement** les apps OAuth (dont les apps machine-a-machine, M2M) et les fonctions Brevo :
`login/logout/whoami`, `app create|list|credentials|token|scopes update|secret rotate|delete...`, `function ...`.
Il ne gere **pas** les domaines, expediteurs, cles SMTP, contacts ni campagnes : pour cela, appeler l'API REST v3
(`https://api.brevo.com/v3/...`) avec un jeton obtenu par `brevo app token` (voir plus bas).

## Installation
Manifeste `manifests/pnpm-global.txt` (phase `node`). A la main : `pnpm add --global @getbrevo/cli@2.6.1`
(prerequis : Node >= 20.15). Verifier : `brevo --version`.

## Connexion (etape manuelle, faite par l'utilisateur)
```powershell
brevo login      # choisir "Browser" ; alternative : "API key"
brevo whoami     # "Authenticated as ... (browser login)"
```
- Interactif (menu fleches) : un agent le lance dans un onglet de terminal visible et attend la confirmation de l'utilisateur.
- Identifiants stockes dans `%USERPROFILE%\.brevo\credentials.json` : jamais dans un depot ni une conversation.
- Fonctionnement du mode navigateur : le CLI ouvre un serveur local sur `127.0.0.1:<port aleatoire>` ; la page
  `oauth-cli.brevo.com` lui renvoie les jetons par un `fetch` vers ce port.
- Preferer le mode navigateur : le mode "API key" stocke une cle d'acces complet au compte, valable jusqu'a revocation.

## Acces API sans cle permanente : app M2M
Methode recommandee par Brevo (https://developers.brevo.com/docs/oauth-m2m-authentication) : une app privee M2M
avec les seuls scopes utiles, puis des jetons Bearer d'environ 1 h.
```powershell
brevo app create --name "<nom>" --distribution private --m2m --scopes "<scope1>,<scope2>" --json
brevo app token --app-id <app-id> --scope <scope1>        # affiche "Authorization: Bearer ..."
curl https://api.brevo.com/v3/account -H "Authorization: Bearer <jeton>"
```
- Toujours passer `--scope` explicitement (sans lui, le jeton porte tous les scopes de l'app).
- Pas de revocation d'un jeton deja emis (il expire en ~1 h) ; `brevo app secret rotate` pour le secret.
- Catalogue des scopes : https://developers.brevo.com/docs/oauth-scopes

## Depannage
| Symptome | Cause / remede |
|---|---|
| Page navigateur "Login failed - Could not reach the CLI - Failed to fetch" | la page n'a pas joint le serveur local du CLI. Causes rencontrees ou probables : CLI arrete (Ctrl+C) avant la fin de la connexion ; Chrome bloque l'acces au reseau local (autoriser "Acces au reseau local" pour `oauth-cli.brevo.com` via le cadenas) ; antivirus/VPN/bloqueur. Relancer `brevo login`, ne plus toucher au terminal, autoriser la demande de Chrome. Repli : mode "API key". |
| `brevo` introuvable | `PNPM_HOME` / PATH : voir `docs/cloud-cli.md`, section Depannage |
