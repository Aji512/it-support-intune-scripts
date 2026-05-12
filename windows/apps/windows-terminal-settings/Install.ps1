<#
    Copie les parametres Windows Terminal de l'equipe dans le profil de l'utilisateur.
    
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$target = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows Terminal'
New-Item -ItemType Directory -Path $target -Force | Out-Null
Copy-Item -Path (Join-Path $PSScriptRoot 'settings.json') -Destination $target -Force
exit 0
