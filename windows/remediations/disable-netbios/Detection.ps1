<#
    Remediation SRC-GBL-DIS-NETBIOS - detection : NetBIOS desactive sur toutes les cartes.
    Sortie 1 = non conforme (Intune lance le script de correction), sortie 0 = conforme.
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$interfaces = Get-ChildItem -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\NetBT\Parameters\Interfaces'
$enabled = $interfaces | Where-Object { (Get-ItemProperty -Path $_.PSPath).NetbiosOptions -ne 2 }
if ($enabled) { Write-Output "$(@($enabled).Count) carte(s) avec NetBIOS actif"; exit 1 }
Write-Output 'NetBIOS desactive partout'
exit 0
