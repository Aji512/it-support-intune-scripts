<#
    Remediation SRC-EMEA-REN-DEVICE - correction : renomme le poste en EM-<numero de serie>.
    Le nouveau nom s'applique au prochain redemarrage.
    
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$serial = (Get-CimInstance -ClassName Win32_BIOS).SerialNumber.Trim()
$newName = 'EM-' + $serial
if ($newName.Length -gt 15) { $newName = $newName.Substring(0, 15) }

# 2e version : ne renomme pas si un redemarrage est deja en attente, et journalise
$pending = Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending'
if ($pending) { Write-Output 'Redemarrage deja en attente : renommage reporte'; exit 1 }

Rename-Computer -NewName $newName -Force
Write-Output "Poste renomme en $newName (effectif au redemarrage)"
exit 0
