<#
    Remediation SRC-EMEA-REN-DEVICE - detection : le nom du poste suit la convention EM-<numero de serie>.
    Sortie 1 = non conforme (Intune lance le script de correction), sortie 0 = conforme.
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$serial = (Get-CimInstance -ClassName Win32_BIOS).SerialNumber.Trim()
$expected = 'EM-' + $serial
if ($expected.Length -gt 15) { $expected = $expected.Substring(0, 15) }   # limite NetBIOS
if ($env:COMPUTERNAME -eq $expected) { Write-Output "Nom conforme : $env:COMPUTERNAME"; exit 0 }
Write-Output "Nom $env:COMPUTERNAME, attendu $expected"
exit 1
