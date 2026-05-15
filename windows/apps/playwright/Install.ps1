<#
    Installe Playwright et ses navigateurs pour tous les utilisateurs (dossier partage dans ProgramData).
    Necessite Node.js deja installe.
    
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
$ErrorActionPreference = 'Stop'
$npm = Join-Path $env:ProgramFiles 'nodejs\npm.cmd'
if (-not (Test-Path $npm)) { Write-Output 'Node.js absent : installer d''abord Node.js'; exit 1 }

$browsers = Join-Path $env:ProgramData 'ms-playwright'
[Environment]::SetEnvironmentVariable('PLAYWRIGHT_BROWSERS_PATH', $browsers, 'Machine')
$env:PLAYWRIGHT_BROWSERS_PATH = $browsers

& $npm install --global playwright
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& (Join-Path $env:ProgramFiles 'nodejs\npx.cmd') playwright install --with-deps chromium
exit $LASTEXITCODE
