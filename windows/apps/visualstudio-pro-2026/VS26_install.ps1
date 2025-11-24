<#
    Installe Visual Studio Professional 2026 avec les composants listes dans .vsconfig.
    vs_Professional.exe est l'amorceur : il telecharge les composants pendant l'installation.
    
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$ErrorActionPreference = 'Stop'
$bootstrapper = Join-Path $PSScriptRoot 'vs_Professional.exe'
$config = Join-Path $PSScriptRoot '.vsconfig'
$arguments = "--quiet --wait --norestart --nocache --config `"$config`""
$process = Start-Process -FilePath $bootstrapper -ArgumentList $arguments -Wait -PassThru
if ($process.ExitCode -eq 3010) { exit 3010 }   # redemarrage requis
exit $process.ExitCode
