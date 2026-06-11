<#
    Remediation SRC-GBL-SET-Create-NET Folder - detection.
    Sortie 1 = non conforme (Intune lance le script de correction), sortie 0 = conforme.
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
if (Test-Path -Path 'C:\NET') { exit 0 }
Write-Output 'Dossier C:\NET absent'
exit 1
