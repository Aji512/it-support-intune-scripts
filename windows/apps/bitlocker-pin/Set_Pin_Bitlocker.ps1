<#
    Demande a l'utilisateur de choisir un code PIN BitLocker (fenetre Popup_WPF.ps1), puis ajoute
    le protecteur TPM + PIN. Lance par ServiceUI.exe pour s'afficher dans la session de l'utilisateur.
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$ErrorActionPreference = 'Stop'
$logDir = Join-Path $env:ProgramData 'ITSupport\Logs'
New-Item -ItemType Directory -Path $logDir -Force | Out-Null
$log = Join-Path $logDir 'BitLockerPin.log'

$existing = (Get-BitLockerVolume -MountPoint $env:SystemDrive).KeyProtector |
    Where-Object { $_.KeyProtectorType -eq 'TpmPin' }
if ($existing) { Add-Content $log "$(Get-Date -Format s) PIN deja present"; exit 0 }

# La fenetre renvoie le PIN sous forme de SecureString (jamais en clair)
$securePin = & (Join-Path $PSScriptRoot 'Popup_WPF.ps1')
if (-not $securePin) { Add-Content $log "$(Get-Date -Format s) saisie annulee"; exit 1 }

Add-BitLockerKeyProtector -MountPoint $env:SystemDrive -TpmAndPinProtector -Pin $securePin | Out-Null
Add-Content $log "$(Get-Date -Format s) protecteur TPM + PIN ajoute"
exit 0
