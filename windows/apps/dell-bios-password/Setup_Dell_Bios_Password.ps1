<#
    Pose le mot de passe administrateur du BIOS Dell avec Dell Command | Configure (cctk.exe).
    Le mot de passe est lu dans bios.secret (dossier a acces restreint du partage, ajoute au colis
    par la publication). cctk\ reste aussi sur le partage (outil Dell, fichiers .exe et .dll).
    
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$secretFile = Join-Path $PSScriptRoot 'bios.secret'
if (-not (Test-Path $secretFile)) { Write-Output 'bios.secret absent du colis'; exit 1 }
$BiosPassword = (Get-Content -Path $secretFile -Raw).Trim()
$cctk = Join-Path $PSScriptRoot 'cctk\cctk.exe'
$logDir = Join-Path $env:ProgramData 'ITSupport\Logs'
New-Item -ItemType Directory -Path $logDir -Force | Out-Null

$process = Start-Process -FilePath $cctk -ArgumentList "--setuppwd=$BiosPassword" -Wait -PassThru -WindowStyle Hidden
Remove-Variable -Name BiosPassword

if ($process.ExitCode -in @(0, 157)) {   # 157 = mot de passe deja defini
    New-Item -Path 'HKLM:\SOFTWARE\ITSupport\BiosPassword' -Force | Out-Null
    Set-ItemProperty -Path 'HKLM:\SOFTWARE\ITSupport\BiosPassword' -Name 'Set' -Value 1 -Type DWord
    Add-Content -Path (Join-Path $logDir 'BiosPassword.log') -Value "$(Get-Date -Format s) mot de passe BIOS en place"
    exit 0
}
Add-Content -Path (Join-Path $logDir 'BiosPassword.log') -Value "$(Get-Date -Format s) echec cctk, code $($process.ExitCode)"
exit $process.ExitCode
