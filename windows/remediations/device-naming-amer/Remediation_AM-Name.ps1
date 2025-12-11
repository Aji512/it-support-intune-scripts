<#
    Remediation SRC-AMER-REN-DEVICE - correction : renomme le poste en AM-<numero de serie>.
    Le nouveau nom s'applique au prochain redemarrage.
    
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$serial = (Get-CimInstance -ClassName Win32_BIOS).SerialNumber.Trim()
$newName = 'AM-' + $serial
if ($newName.Length -gt 15) { $newName = $newName.Substring(0, 15) }

Rename-Computer -NewName $newName -Force
Write-Output "Poste renomme en $newName (effectif au redemarrage)"
exit 0
