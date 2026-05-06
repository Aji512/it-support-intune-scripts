<#
    Detection Claude Desktop : paquet provisionne en version 1.6259.1.0 ou plus.
    
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$expected = [version]'1.6259.1.0'
$package = Get-AppxProvisionedPackage -Online | Where-Object { $_.DisplayName -like '*Claude*' } | Select-Object -First 1
if ($package -and [version]$package.Version -ge $expected) {
    Write-Output "Claude $($package.Version) detecte"
}
exit 0
