<#
    Supprime les parametres deployes (Windows Terminal recree ses parametres par defaut).
    
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
Remove-Item -Path (Join-Path $env:LOCALAPPDATA 'Microsoft\Windows Terminal\settings.json') -Force -ErrorAction SilentlyContinue
exit 0
