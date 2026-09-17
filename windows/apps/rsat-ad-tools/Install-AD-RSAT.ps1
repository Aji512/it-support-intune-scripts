<#
    Installe les outils d'administration Active Directory (RSAT AD DS / LDS) - fonctionnalite Windows.
    
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$ErrorActionPreference = 'Stop'
$capability = 'Rsat.ActiveDirectory.DS-LDS.Tools~~~~0.0.1.0'

# 1.1 (repris de la version de test) : contourne WSUS le temps de l'installation,
# sinon Windows ne trouve pas la fonctionnalite a la demande
$wuKey = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'
$previous = (Get-ItemProperty -Path $wuKey -Name 'UseWUServer' -ErrorAction SilentlyContinue).UseWUServer
if ($null -ne $previous) { Set-ItemProperty -Path $wuKey -Name 'UseWUServer' -Value 0 }
Restart-Service -Name wuauserv -Force

Add-WindowsCapability -Online -Name $capability | Out-Null

if ($null -ne $previous) { Set-ItemProperty -Path $wuKey -Name 'UseWUServer' -Value $previous }
Restart-Service -Name wuauserv -Force

exit 0
