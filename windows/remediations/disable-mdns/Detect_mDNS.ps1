<#
    Remediation SRC-GBL-DIS-MDNS - detection.
    Sortie 1 = non conforme (Intune lance le script de correction), sortie 0 = conforme.
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$path = 'HKLM:\SYSTEM\CurrentControlSet\Services\Dnscache\Parameters'
$value = (Get-ItemProperty -Path $path -Name 'EnableMDNS' -ErrorAction SilentlyContinue).EnableMDNS
if ($value -eq 0) { Write-Output 'mDNS desactive : conforme'; exit 0 }
Write-Output 'mDNS actif : non conforme'
exit 1
