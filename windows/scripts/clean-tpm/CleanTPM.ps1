<#
    Remet le TPM a zero apres avoir suspendu BitLocker. Demande confirmation au technicien.
    Le TPM est reinitialise au prochain redemarrage (confirmation dans le BIOS selon le modele).
    
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
param()
$ErrorActionPreference = 'Stop'

$recovery = (Get-BitLockerVolume -MountPoint $env:SystemDrive).KeyProtector | Where-Object { $_.KeyProtectorType -eq 'RecoveryPassword' }
if (-not $recovery) { Write-Output 'Pas de cle de recuperation BitLocker : abandon'; exit 1 }

if ($PSCmdlet.ShouldProcess($env:COMPUTERNAME, 'Remise a zero du TPM')) {
    Suspend-BitLocker -MountPoint $env:SystemDrive -RebootCount 1 | Out-Null
    Clear-Tpm | Out-Null
    Write-Output 'TPM remis a zero au prochain redemarrage'
}
exit 0
