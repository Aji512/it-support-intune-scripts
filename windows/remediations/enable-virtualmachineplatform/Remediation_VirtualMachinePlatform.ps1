<#
    Correction : active VirtualMachinePlatform (effectif au redemarrage).
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
Enable-WindowsOptionalFeature -Online -FeatureName 'VirtualMachinePlatform' -All -NoRestart | Out-Null
Write-Output 'VirtualMachinePlatform active, redemarrage requis'
exit 0
