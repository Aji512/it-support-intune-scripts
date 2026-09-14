<#
    Detection : la fonctionnalite RSAT Active Directory est installee.
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$state = (Get-WindowsCapability -Online -Name 'Rsat.ActiveDirectory.DS-LDS.Tools~~~~0.0.1.0').State
if ($state -eq 'Installed') { Write-Output 'RSAT AD installe' }
exit 0
