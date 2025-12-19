<#
    Script PSAppDeployToolkit (PSADT) - Firefox ESR.
    Le toolkit (AppDeployToolkit\, Deploy-Application.exe) n'est pas dans Git : il est ajoute au colis
    par tools/Publish-Package.ps1 depuis le partage.
    
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
[CmdletBinding()]
param(
    [ValidateSet('Install', 'Uninstall', 'Repair')]
    [string] $DeploymentType = 'Install',
    [ValidateSet('Interactive', 'Silent', 'NonInteractive')]
    [string] $DeployMode = 'Silent'
)

$appVendor  = 'Mozilla'
$appName    = 'Firefox ESR'
$appVersion = '146.0'
$installer  = 'Firefox Setup 146.0.msi'

. "$PSScriptRoot\AppDeployToolkit\AppDeployToolkitMain.ps1"

if ($DeploymentType -eq 'Install') {
    Show-InstallationWelcome -CloseApps 'firefox' -CloseAppsCountdown 300
    Execute-MSI -Action Install -Path "$dirFiles\$installer" -Parameters '/qn DESKTOP_SHORTCUT=false INSTALL_MAINTENANCE_SERVICE=false'
    # Les mises a jour passent par Intune, pas par Firefox lui-meme
    Set-RegistryKey -Key 'HKLM\SOFTWARE\Policies\Mozilla\Firefox' -Name 'DisableAppUpdate' -Value 1 -Type DWord
}
elseif ($DeploymentType -eq 'Uninstall') {
    Show-InstallationWelcome -CloseApps 'firefox' -Silent
    Remove-MSIApplications -Name 'Mozilla Firefox'
}

Exit-Script -ExitCode 0
