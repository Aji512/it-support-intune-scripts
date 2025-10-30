<#
    Remediation SRC-GBL-SET-METRIC - correction : metrique 10 pour le filaire, 50 pour le Wi-Fi.
    
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
Get-NetIPInterface -AddressFamily IPv4 -InterfaceAlias 'Ethernet*' -ErrorAction SilentlyContinue | Set-NetIPInterface -InterfaceMetric 10
Get-NetIPInterface -AddressFamily IPv4 -InterfaceAlias 'Wi-Fi*' -ErrorAction SilentlyContinue | Set-NetIPInterface -InterfaceMetric 50
Write-Output 'Metriques corrigees'
exit 0
