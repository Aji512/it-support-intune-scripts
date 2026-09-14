<#
    Installe les outils d'administration Active Directory (RSAT AD DS / LDS) - fonctionnalite Windows.
    
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$ErrorActionPreference = 'Stop'
$capability = 'Rsat.ActiveDirectory.DS-LDS.Tools~~~~0.0.1.0'

Add-WindowsCapability -Online -Name $capability | Out-Null

exit 0
