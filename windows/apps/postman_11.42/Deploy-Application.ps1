<#
    Script PSADT - Postman (installation par utilisateur, lancee pour l'utilisateur connecte).
    
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
[CmdletBinding()]
param(
    [ValidateSet('Install', 'Uninstall', 'Repair')]
    [string] $DeploymentType = 'Install',
    [ValidateSet('Interactive', 'Silent', 'NonInteractive')]
    [string] $DeployMode = 'Silent'
)

$appVendor = 'Postman'
$appName   = 'Postman'
$appVersion = '11.42'
$installer = 'Postman (x64).exe'

. "$PSScriptRoot\AppDeployToolkit\AppDeployToolkitMain.ps1"

if ($DeploymentType -eq 'Install') {
    Show-InstallationWelcome -CloseApps 'Postman' -Silent
    Execute-ProcessAsUser -Path "$dirFiles\$installer" -Parameters '-s' -Wait
}
elseif ($DeploymentType -eq 'Uninstall') {
    Show-InstallationWelcome -CloseApps 'Postman' -Silent
    Execute-ProcessAsUser -Path "$envLocalAppData\Postman\Update.exe" -Parameters '--uninstall -s' -Wait
}

Exit-Script -ExitCode 0
