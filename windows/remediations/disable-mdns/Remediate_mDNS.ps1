<#
    Remediation SRC-GBL-DIS-MDNS - correction.
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$path = 'HKLM:\SYSTEM\CurrentControlSet\Services\Dnscache\Parameters'
New-Item -Path $path -Force | Out-Null
Set-ItemProperty -Path $path -Name 'EnableMDNS' -Value 0 -Type DWord
Write-Output 'mDNS desactive'
exit 0
