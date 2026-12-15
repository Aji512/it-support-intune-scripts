# Toolkit PSADT (stocké une seule fois)

Les applis de type `win32-psadt` (`firefox-esr`, `postman`, `intel-driver-support-assistant`) ne contiennent
que leur `Deploy-Application.ps1`.

Sur l'ancien partage, chacune embarquait sa propre copie complète du toolkit PSAppDeployToolkit
(`AppDeployToolkit\`, dont `AppDeployToolkitMain.ps1` de 714 Ko, plus `Deploy-Application.exe`), soit
3 copies à maintenir, avec des logos et des fichiers de configuration qui avaient divergé.

Cible : le toolkit est déposé **une seule fois** sur le partage, dans `_psadt\Toolkit\`, à partir de la
version officielle du projet PSAppDeployToolkit. `tools/Publish-Package.ps1` l'ajoute au colis au moment de
la publication.

- une seule copie à mettre à jour lors d'une nouvelle version du toolkit ;
- le logo et la bannière de l'entreprise sont réglés une fois pour toutes.

Le toolkit n'est pas dans Git parce qu'il contient un `.exe`, que le robot refuse dans le dépôt.
