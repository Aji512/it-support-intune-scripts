<#
    Indique si le poste est encore dans la page d'etat d'inscription Autopilot (ESP).
    Utilise par Requirement_ESP.ps1 : on ne demande pas de PIN pendant l'ESP.
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$espActive = $false
$process = Get-Process -Name 'WWAHost' -ErrorAction SilentlyContinue
$key = 'HKLM:\SOFTWARE\Microsoft\Windows\Autopilot\EnrollmentStatusTracking\Device\Setup'
$state = (Get-ItemProperty -Path $key -Name 'HasProvisioningCompleted' -ErrorAction SilentlyContinue).HasProvisioningCompleted
if ($process -or ($state -eq 0)) { $espActive = $true }
return $espActive
