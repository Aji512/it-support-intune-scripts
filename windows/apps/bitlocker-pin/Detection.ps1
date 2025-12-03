<#
    Detection : un protecteur TPM + PIN existe sur le disque systeme.
    
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$protector = (Get-BitLockerVolume -MountPoint $env:SystemDrive -ErrorAction SilentlyContinue).KeyProtector |
    Where-Object { $_.KeyProtectorType -eq 'TpmPin' }
if ($protector) { Write-Output 'PIN BitLocker present' }
exit 0
