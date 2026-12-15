<#
.SYNOPSIS
    Assemble le colis d'une appli a partir des scripts VALIDES (branche main), de l'installeur et des
    fichiers secrets stockes sur le partage, puis cree le .intunewin.

.DESCRIPTION
    Version de DEMO : -InstallerRoot et -OutputRoot sont des dossiers locaux qui jouent le role du partage.

    Rangement attendu sur le partage :
        <InstallerRoot>\<dossier de l'appli>\<version>\   installeur d'origine + fichiers "share_files"
                                                        (transform .mst, ServiceUI.exe, dossier cctk\...)
        <SecretRoot>\<dossier de l'appli>\                fichiers "secret_files" (pin.secret, FR.ovpn,
                                                        ta.key...) - dossier a acces restreint
        <InstallerRoot>\_psadt\Toolkit\                   toolkit PSADT, stocke une seule fois

    LIT    : la fiche et les scripts de l'appli dans le depot ; le partage.
    ECRIT  : <OutputRoot>\<dossier>\<version>[-<variante>]\ (contenu du colis + PUBLISHED.json)
             et le .intunewin si -IntuneWinAppUtil est fourni.
    Ne touche ni a GitHub ni a Intune : l'upload dans Intune reste manuel.

.EXAMPLE
    .\tools\Publish-Package.ps1 -Path windows/apps/dell-command-update -InstallerRoot C:\DemoPartage
.EXAMPLE
    .\tools\Publish-Package.ps1 -Path windows/apps/openvpn-config -Variant EMEA -InstallerRoot C:\DemoPartage
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)] [string] $Path,
    [string] $Variant,
    [Parameter(Mandatory = $true)] [string] $InstallerRoot,
    [string] $SecretRoot,
    [string] $OutputRoot = (Join-Path (Join-Path $PSScriptRoot '..') '_publish'),
    [string] $IntuneWinAppUtil,
    [switch] $AllowDirty
)
$ErrorActionPreference = 'Stop'

$repo = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$appDir = Join-Path $repo $Path
$fichePath = Join-Path $appDir 'app.json'
if (-not (Test-Path $fichePath)) { throw "Fiche introuvable : $Path/app.json" }
$fiche = Get-Content -Path $fichePath -Raw | ConvertFrom-Json
$folderName = Split-Path $appDir -Leaf
if (-not $SecretRoot) { $SecretRoot = Join-Path $InstallerRoot '_secrets' }

# ---------------------------------------------------------------------------------------------
# 1. On ne publie que la version relue et validee : branche main, a jour, sans modif locale
# ---------------------------------------------------------------------------------------------
$commit = 'inconnu (git absent)'
if (Get-Command git -ErrorAction SilentlyContinue) {
    $branch = (git -C $repo rev-parse --abbrev-ref HEAD).Trim()
    $dirty  = git -C $repo status --porcelain
    git -C $repo fetch --quiet origin 2>$null
    $behind = git -C $repo rev-list --count HEAD..origin/main 2>$null
    $commit = (git -C $repo rev-parse --short HEAD).Trim()
    if ($branch -ne 'main') { throw "Tu es sur la branche '$branch'. On ne publie que depuis main (la version validee)." }
    if ($dirty -and -not $AllowDirty) { throw 'Modifications locales non commitees. Passe par une pull request, ou ajoute -AllowDirty pour un test.' }
    if ($behind -and ([int]$behind -gt 0)) { throw "Ton clone a $behind commit(s) de retard sur GitHub : fais 'git pull' (ou Fetch origin dans GitHub Desktop)." }
}
else {
    Write-Warning 'git introuvable : controle de branche ignore (acceptable pour un test).'
}

# ---------------------------------------------------------------------------------------------
# 2. Cas sans colis
# ---------------------------------------------------------------------------------------------
if ($fiche.type -eq 'catalog') {
    Write-Host "$($fiche.name) vient du catalogue d'applications de Microsoft : rien a assembler."
    Write-Host 'La mise a jour se fait dans Intune (remplacement par la nouvelle version du catalogue).'
    return
}

# Variante eventuelle (ex. OpenVPN -Variant EMEA)
$variantInfo = $null
$variants = @($fiche.variants | Where-Object { $_ })
if ($variants.Count -gt 0) {
    if (-not $Variant) { throw "Cette appli a des variantes : precise -Variant ($(($variants | ForEach-Object { $_.region }) -join ', '))." }
    $variantInfo = $variants | Where-Object { $_.region -eq $Variant } | Select-Object -First 1
    if (-not $variantInfo) { throw "Variante '$Variant' absente de la fiche." }
}

$version = $fiche.version
$sourceDir = Join-Path (Join-Path $InstallerRoot $folderName) $version
$outName = $(if ($variantInfo) { "$version-$Variant" } else { $version })
$out = Join-Path (Join-Path $OutputRoot $folderName) $outName
if (Test-Path $out) { throw "Le dossier $out existe deja : cette version a deja ete publiee." }
New-Item -ItemType Directory -Path $out -Force | Out-Null

# ---------------------------------------------------------------------------------------------
# 3. Assemblage : installeur + scripts valides + fichiers secrets (+ toolkit PSADT)
# ---------------------------------------------------------------------------------------------
$installerHash = $null
$installerFile = $null
if ($fiche.installer) { $installerFile = $fiche.installer.file }
if ($installerFile) {
    $installer = Join-Path $sourceDir $installerFile
    if (-not (Test-Path $installer)) { throw "Installeur introuvable : $installer (depose-le sur le partage dans $folderName\$version\)." }
    Copy-Item -Path $installer -Destination $out
    $installerHash = (Get-FileHash -Path $installer -Algorithm SHA256).Hash
}

# Scripts et fichiers de config du depot. Restent hors du colis : la fiche, les scripts de detection
# et d'exigence (ils se collent dans Intune, pas dans le .intunewin) et le README.
$detectionSource = $(if ($variantInfo) { $variantInfo.detection } else { $fiche.detection })
$notPackaged = @('app.json', 'README.md', 'detect.ps1')
if ($detectionSource -and $detectionSource.file) { $notPackaged += $detectionSource.file }
foreach ($requirement in @($fiche.requirements | Where-Object { $_ })) { $notPackaged += $requirement.file }
Get-ChildItem -Path $appDir -File -Force |
    Where-Object { $_.Name -notin $notPackaged } |
    ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination $out }

# Fichiers non secrets qui restent sur le partage (transform, outils .exe, dossiers d'outils)
foreach ($shared in @($fiche.share_files | Where-Object { $_ })) {
    $sharedPath = Join-Path $sourceDir $shared
    if (-not (Test-Path -LiteralPath $sharedPath)) { throw "Fichier du partage introuvable : $sharedPath" }
    Copy-Item -LiteralPath $sharedPath -Destination $out -Recurse
}

# Fichiers secrets (dossier a acces restreint, jamais dans Git)
$secretNames = @(@($fiche.secret_files) + @($variantInfo.secret_files)) | Where-Object { $_ }
foreach ($secret in $secretNames) {
    $secretPath = Join-Path (Join-Path $SecretRoot $folderName) $secret
    if (-not (Test-Path -LiteralPath $secretPath)) { throw "Fichier secret introuvable : $secretPath" }
    Copy-Item -LiteralPath $secretPath -Destination $out
}

# Toolkit PSADT, stocke une seule fois
# Fichier de lancement pour IntuneWinAppUtil : premier script cite dans la commande d'installation
$installCommand0 = $(if ($variantInfo) { $variantInfo.install_command } else { $fiche.install_command })
$setupFile = ([regex]::Match("$installCommand0", '(?i)([A-Za-z0-9_+\-.]+\.ps1)\b')).Groups[1].Value
if ($fiche.type -eq 'win32-psadt') {
    $toolkit = Join-Path $InstallerRoot '_psadt\Toolkit'
    if (-not (Test-Path $toolkit)) { throw "Toolkit PSADT introuvable : $toolkit" }
    Copy-Item -Path (Join-Path $toolkit '*') -Destination $out -Recurse
    New-Item -ItemType Directory -Path (Join-Path $out 'Files') -Force | Out-Null
    if ($installerFile) { Move-Item -Path (Join-Path $out $installerFile) -Destination (Join-Path $out 'Files') }
    $setupFile = 'Deploy-Application.exe'
}
elseif ($fiche.type -in @('msi', 'win32-exe')) {
    $setupFile = $installerFile
}
if (-not $setupFile) { throw "Impossible de deduire le fichier de lancement depuis install_command." }

[pscustomobject]@{
    app             = $fiche.name
    intune_name     = $(if ($variantInfo) { $variantInfo.intune_name } else { $fiche.intune_name })
    version         = $version
    variant         = $Variant
    commit          = $commit
    published_by    = $env:USERNAME
    published_at    = (Get-Date).ToString('s')
    installer_sha256 = $installerHash
    secret_files    = @($secretNames)
} | ConvertTo-Json | Set-Content -Path (Join-Path $out 'PUBLISHED.json') -Encoding UTF8

# ---------------------------------------------------------------------------------------------
# 4. Creation du .intunewin
# ---------------------------------------------------------------------------------------------
$intuneOut = Split-Path $out -Parent
if ($IntuneWinAppUtil) {
    & $IntuneWinAppUtil -c $out -s $setupFile -o $intuneOut -q
    Write-Host "Colis .intunewin cree dans $intuneOut" -ForegroundColor Green
}
else {
    Write-Host "Etape suivante : IntuneWinAppUtil.exe -c `"$out`" -s $setupFile -o `"$intuneOut`""
}

# ---------------------------------------------------------------------------------------------
# 5. Ce qu'il faut regler dans Intune (repris de la fiche)
# ---------------------------------------------------------------------------------------------
$installCommand = $(if ($variantInfo) { $variantInfo.install_command } else { $fiche.install_command })
$detection = $(if ($variantInfo) { $variantInfo.detection } else { $fiche.detection })
Write-Host ''
Write-Host "Appli Intune         : $(if ($variantInfo) { $variantInfo.intune_name } else { $fiche.intune_name })"
Write-Host "Version              : $version (commit $commit)"
Write-Host "Commande d'install   : $installCommand"
Write-Host "Commande de desinst. : $($fiche.uninstall_command)"
Write-Host "Detection            : $($detection | ConvertTo-Json -Compress)"
Write-Host "Pense a noter le commit $commit dans la description de l'app Intune et dans le ticket."
