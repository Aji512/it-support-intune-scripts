<#
    Remediation SRC-GBL-SET-METRIC - detection : la carte filaire doit passer avant le Wi-Fi.
    Sortie 1 = non conforme (Intune lance le script de correction), sortie 0 = conforme.
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$wired = Get-NetIPInterface -AddressFamily IPv4 -InterfaceAlias 'Ethernet*' -ErrorAction SilentlyContinue | Select-Object -First 1
$wifi  = Get-NetIPInterface -AddressFamily IPv4 -InterfaceAlias 'Wi-Fi*' -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $wired -or -not $wifi) { Write-Output 'Une seule carte : conforme'; exit 0 }
if ($wired.InterfaceMetric -lt $wifi.InterfaceMetric) { Write-Output 'Metriques conformes'; exit 0 }
Write-Output "Filaire $($wired.InterfaceMetric) / Wi-Fi $($wifi.InterfaceMetric) : non conforme"
exit 1
