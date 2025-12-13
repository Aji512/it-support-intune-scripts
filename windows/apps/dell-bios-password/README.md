# Mot de passe BIOS Dell

Repris du `ReadMe.txt` de l'ancien dossier du partage.

- Outil utilise : Dell Command | Configure (`cctk.exe`). Le dossier `cctk\` (exe, dll, scripts WinPE)
  reste sur le partage et est ajoute au colis par `tools/Publish-Package.ps1` (`share_files`).
- Le mot de passe est dans `bios.secret`, dans le dossier a acces restreint du partage (`secret_files`).
  Il n'est jamais dans Git.
- Changement de mot de passe : remplacer `bios.secret` sur le partage, republier, puis tester
  `Remove_Dell_Bios_Password.ps1` sur un poste de test avant tout deploiement.
