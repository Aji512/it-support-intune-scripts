<#
    Desinstalle Claude Desktop (paquet provisionne + paquets deja installes dans les profils).
    
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$ErrorActionPreference = 'SilentlyContinue'
Get-AppxProvisionedPackage -Online | Where-Object { $_.DisplayName -like '*Claude*' } |
    Remove-AppxProvisionedPackage -Online | Out-Null
Get-AppxPackage -AllUsers -Name '*Claude*' | Remove-AppxPackage -AllUsers
exit 0
