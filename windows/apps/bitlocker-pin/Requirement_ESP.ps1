<#
    Exigence Intune : pas d'installation tant que la page d'etat d'inscription (ESP) est affichee.
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$espActive = & (Join-Path $PSScriptRoot 'Detect-ActiveESP.ps1')
if ($espActive) { Write-Output 'Non' } else { Write-Output 'Oui' }
