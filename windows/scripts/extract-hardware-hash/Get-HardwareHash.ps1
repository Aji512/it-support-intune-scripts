<#
    Extrait le hash materiel du poste pour l'enregistrer dans Autopilot, avec le group tag de la region.
    Remplace les 3 copies regionales de l'ancien partage (un seul script, parametre -Region).
    Le script communautaire Get-WindowsAutoPilotInfo n'est plus copie : il est installe depuis
    PowerShell Gallery (source officielle, version a jour).
    Usage : Get-HardwareHash.cmd EMEA   (depuis une cle USB, sur le poste a enregistrer)
    
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('EMEA', 'AMER', 'APAC')]
    [string] $Region
)
$ErrorActionPreference = 'Stop'

$groupTag = @{ EMEA = 'EMEA-Standard'; AMER = 'AMER-Standard'; APAC = 'APAC-Standard' }[$Region]
$serial = (Get-CimInstance -ClassName Win32_BIOS).SerialNumber.Trim()
$outFile = Join-Path $PSScriptRoot "$serial.csv"

if (-not (Get-Command Get-WindowsAutoPilotInfo -ErrorAction SilentlyContinue)) {
    Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
    Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Force | Out-Null
    Install-Script -Name Get-WindowsAutoPilotInfo -Scope CurrentUser -Force
    $env:PATH += ";$env:USERPROFILE\Documents\WindowsPowerShell\Scripts"
}

Get-WindowsAutoPilotInfo -OutputFile $outFile -GroupTag $groupTag
Write-Output "Hash enregistre dans $outFile (group tag $groupTag). Importer le CSV dans Intune > Autopilot."
