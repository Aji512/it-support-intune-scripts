<#
    Script PSADT - Intel Driver & Support Assistant. Sert aussi de modele pour les paquets PSADT.
    
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
[CmdletBinding()]
param(
    [ValidateSet('Install', 'Uninstall', 'Repair')]
    [string] $DeploymentType = 'Install',
    [ValidateSet('Interactive', 'Silent', 'NonInteractive')]
    [string] $DeployMode = 'Silent'
)

$appVendor = 'Intel'
$appName   = 'Driver and Support Assistant'
$installer = 'Intel-Driver-and-Support-Assistant-Installer.exe'

. "$PSScriptRoot\AppDeployToolkit\AppDeployToolkitMain.ps1"

if ($DeploymentType -eq 'Install') {
    Execute-Process -Path "$dirFiles\$installer" -Parameters '-s -norestart'
}
elseif ($DeploymentType -eq 'Uninstall') {
    Execute-Process -Path "$dirFiles\$installer" -Parameters '-s -uninstall'
}

Exit-Script -ExitCode 0
