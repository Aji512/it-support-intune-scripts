<#
    Outil technicien : pose le PIN BitLocker provisoire, lu dans pin.secret (fichier du dossier
    a acces restreint, ajoute au colis par la publication). L'utilisateur le change ensuite.
    Le PIN n'est JAMAIS ecrit dans ce script : le robot bloquerait une valeur ecrite en dur.
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '',
    Justification = 'Le PIN vient d''un fichier a acces restreint, jamais d''une valeur ecrite dans le script.')]
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'

$pinFile = Join-Path $PSScriptRoot 'pin.secret'
if (-not (Test-Path $pinFile)) { Write-Output 'pin.secret absent du colis'; exit 1 }

$pinText = (Get-Content -Path $pinFile -Raw).Trim()
$securePin = ConvertTo-SecureString -String $pinText -AsPlainText -Force
Remove-Variable -Name pinText

& (Join-Path $PSScriptRoot 'Reset_PIN_BitLocker.ps1')
Add-BitLockerKeyProtector -MountPoint $env:SystemDrive -TpmAndPinProtector -Pin $securePin | Out-Null
Write-Output 'PIN provisoire pose'
exit 0
