<#
    Retire le PIN BitLocker et revient a la protection TPM seule (desinstallation de l'appli Intune).
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$ErrorActionPreference = 'Stop'
$volume = Get-BitLockerVolume -MountPoint $env:SystemDrive
foreach ($protector in $volume.KeyProtector | Where-Object { $_.KeyProtectorType -eq 'TpmPin' }) {
    Remove-BitLockerKeyProtector -MountPoint $env:SystemDrive -KeyProtectorId $protector.KeyProtectorId | Out-Null
}
if (-not ($volume.KeyProtector | Where-Object { $_.KeyProtectorType -eq 'Tpm' })) {
    Add-BitLockerKeyProtector -MountPoint $env:SystemDrive -TpmProtector | Out-Null
}
exit 0
