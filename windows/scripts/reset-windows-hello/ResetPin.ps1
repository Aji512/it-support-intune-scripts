<#
    Supprime le conteneur Windows Hello de l'utilisateur connecte : un nouveau PIN est demande
    a la prochaine ouverture de session.
    
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$ErrorActionPreference = 'Stop'
& certutil.exe -DeleteHelloContainer
if ($LASTEXITCODE -ne 0) { Write-Output "certutil a echoue (code $LASTEXITCODE)"; exit $LASTEXITCODE }
Write-Output 'Conteneur Windows Hello supprime : fermer la session pour definir un nouveau PIN'
exit 0
