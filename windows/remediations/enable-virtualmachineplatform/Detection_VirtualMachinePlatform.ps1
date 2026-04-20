<#
    Detection : la fonctionnalite Windows VirtualMachinePlatform est active.
    Sortie 1 = non conforme (Intune lance le script de correction), sortie 0 = conforme.
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$feature = Get-WindowsOptionalFeature -Online -FeatureName 'VirtualMachinePlatform'
if ($feature.State -eq 'Enabled') { Write-Output 'Active'; exit 0 }
Write-Output "Etat : $($feature.State)"
exit 1
