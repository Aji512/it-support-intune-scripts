# Scripts Intune de l'équipe IT Support (démo)

> **Démo sur un compte personnel.** La structure, les noms de fichiers, les versions et les dates
> reproduisent le partage `05 - Intune` de l'équipe (inventaire du 14/12/2026).
> **Le contenu des scripts est fictif** : il est reconstitué à partir du nom des fichiers.
> Aucun vrai script, chemin de serveur, nom de collègue ni secret.

## Pourquoi ce dépôt

Aujourd'hui, les scripts Intune vivent sur un partage réseau, mélangés avec les installeurs et les colis
`.intunewin`. L'inventaire du partage donne :

| Sur le partage | Fichiers | Taille |
| --- | --- | --- |
| Installeurs, colis `.intunewin`, outils `.exe` / `.dll` | 249 | 2,2 Go |
| Scripts | 121 (dont environ 73 uniques) | 2,9 Mo |
| Configurations, documents, divers | 113 | |

Ce dépôt ne garde **que ce qui s'écrit à la main** (scripts, fiches, configurations) : 95 fichiers pour
33 objets, 63 Ko. Les installeurs restent sur le partage, rangés par version.

Ce que ça apporte :

- **un historique** : qui a changé quoi, quand, pourquoi (voir l'onglet *Commits* ou l'historique d'un dossier) ;
- **une relecture** avant toute mise en production (pull request) ;
- **des contrôles automatiques** à chaque changement (le robot, voir plus bas) ;
- **plus de copies** : 1 script OpenVPN au lieu de 7 dossiers, 1 BitLocker au lieu de 3 copies,
  1 script de hash Autopilot au lieu de 3, 1 toolkit PSADT au lieu d'1 par appli.

## Organisation

```
windows/
  apps/             une appli Intune = un dossier (fiche app.json + scripts)
  remediations/     scripts de détection / correction Intune (fiche remediation.json)
  configurations/   fichiers des profils de configuration (fiche config.json)
  scripts/          outils lancés par un technicien, pas déployés par Intune (fiche script.json)
macos/
  apps/             exemple pour plus tard
templates/          modèles pour une nouvelle appli
tools/              le robot et les outils de publication
```

Chaque dossier garde **le même nom d'une version à l'autre** : la version est dans la fiche, pas dans le nom
du dossier. On ne crée un dossier par version que si deux versions doivent coexister dans Intune.

## La fiche (`app.json`)

Elle décrit l'objet Intune : nom, version, type de déploiement, installeur, commandes, détection, et ce qui
reste sur le partage. Exemple : [`windows/apps/dell-command-update/app.json`](windows/apps/dell-command-update/app.json).

| Champ | Rôle |
| --- | --- |
| `type` | `msi`, `win32-exe`, `win32-script`, `win32-psadt`, `catalog`, `store` (Windows) ; `macos-pkg`, `macos-dmg` |
| `installer.file` | nom exact de l'installeur sur le partage |
| `share_files` | fichiers non secrets qui restent sur le partage (transform `.mst`, `ServiceUI.exe`, outil `cctk\`) |
| `secret_files` | fichiers sensibles (PIN, mot de passe, profils VPN) : dossier à accès restreint, **jamais dans Git** |
| `legacy_folder` | ancien emplacement sur le partage (traçabilité de la migration) |
| `status` | `actif` par défaut, sinon `a-verifier`, `modele`, `exemple` |

`a-confirmer` signale une information absente du partage (version, nom Intune) : le robot l'affiche en
avertissement jusqu'à ce qu'elle soit renseignée.

## Le robot

À chaque pull request, GitHub Actions lance `tools/Test-Repository.ps1`. Il **bloque** si :

- un installeur, un colis, une clé, un certificat ou un profil VPN est ajouté au dépôt ;
- la fiche et les scripts ne disent pas la même chose (installeur non lancé, script de détection qui ne
  cherche pas la version, script cité dans une commande Intune mais absent, transform non appliqué) ;
- un mot de passe, un PIN ou une clé est écrit en dur dans un script.

Il **avertit sans bloquer** pour les noms Intune hors convention et les informations à confirmer.

Il écrit aussi, dans l'onglet *Summary* du run : les versions avant / après de ce que change la PR, le
catalogue complet, et un rappel si le titre de la PR ne suit pas le format
`<Élément> <ancienne> → <nouvelle> (<ticket>)`. Le titre n'est jamais renommé automatiquement.

## Mettre à jour une appli

1. Déposer le nouvel installeur sur le partage : `<dossier de l'appli>\<version>\<fichier d'origine>`.
2. Créer une branche, modifier la fiche (version, nom de l'installeur) et les scripts concernés.
3. Ouvrir une pull request avec le titre `Firefox ESR 146.0 → 147.0 (<ticket>)`.
4. Robot au vert + relecture, puis fusion.
5. `tools/Publish-Package.ps1` assemble le colis depuis `main` (scripts validés + installeur + fichiers du
   partage) et prépare le `.intunewin`. L'envoi dans Intune reste manuel.

## Historique

Les commits datés d'avant décembre 2026 sont **reconstitués** : un commit par version retrouvée sur le
partage, daté de la dernière modification des fichiers correspondants. Le robot a été ajouté ensuite.
