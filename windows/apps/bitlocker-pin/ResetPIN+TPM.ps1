<#
    Outil technicien : remet a zero le PIN puis redemande un nouveau PIN a l'utilisateur
    (cas d'un PIN oublie, apres deverrouillage par la cle de recuperation).
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$ErrorActionPreference = 'Stop'
& (Join-Path $PSScriptRoot 'Reset_PIN_BitLocker.ps1')
& (Join-Path $PSScriptRoot 'Set_Pin_Bitlocker.ps1')
exit $LASTEXITCODE
