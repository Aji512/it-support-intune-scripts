<#
.SYNOPSIS
    Controles automatiques du depot (le "robot"), lances par GitHub Actions a chaque pull request.

.DESCRIPTION
    LIT    : les fichiers du depot.
    ECRIT  : rien. Affiche les erreurs (bloquantes) et les avertissements (non bloquants), et sort en code 1
             s'il y a au moins une erreur.

    Controles :
      1. Fichiers interdits dans Git (installeurs, colis, outils .exe/.dll, cles, certificats, configs VPN)
         et fichiers de plus de 1 Mo.
      2. Applis (windows/apps, macos/apps) : fiche app.json valide, type connu, coherence fiche / scripts
         (commandes Intune, installeur, transform .mst, detection, exigence), dependances,
         fichiers du partage (share_files) et secrets (secret_files) absents du depot.
      3. Remediations, configurations et scripts : fiche + fichiers declares presents.
      4. Convention de nommage Intune et versions "a-confirmer" : AVERTISSEMENTS (liste de nettoyage).
      5. Secrets ecrits en dur dans les scripts.

    Lancement local : pwsh ./tools/Test-Repository.ps1
#>
$ErrorActionPreference = 'Stop'

$root     = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$errors   = New-Object System.Collections.Generic.List[string]
$warnings = New-Object System.Collections.Generic.List[string]
$counts   = @{ apps = 0; remediations = 0; configurations = 0; scripts = 0 }

function Add-Err([string] $Message)  { $script:errors.Add($Message) }
function Add-Warn([string] $Message) { $script:warnings.Add($Message) }
function Get-Rel([string] $Path)     { $Path.Substring($root.Length).TrimStart('\', '/').Replace('\', '/') }

function Read-Fiche([string] $Path) {
    try { return (Get-Content -Path $Path -Raw | ConvertFrom-Json) }
    catch { Add-Err "$(Get-Rel $Path) : JSON invalide ($($_.Exception.Message))"; return $null }
}

function Test-FileContains([string] $Path, [string] $Text) {
    return (Test-Path -LiteralPath $Path) -and (Select-String -LiteralPath $Path -SimpleMatch $Text -Quiet)
}

# Noms de scripts .ps1 cites dans une commande Intune (ex. ".\Install.ps1 -Region EMEA")
function Get-ScriptRefs([string] $Command) {
    return @([regex]::Matches("$Command", '(?i)([A-Za-z0-9_+\-.]+\.ps1)\b') | ForEach-Object { $_.Groups[1].Value } | Select-Object -Unique)
}

# Executables cites dans une commande Intune, hors executables systeme et hors chemins complets
# (ex. "%ProgramFiles(x86)%\...\setup.exe" designe un fichier deja present sur le poste, pas dans le colis)
$systemExe = @('powershell.exe', 'pwsh.exe', 'msiexec.exe', 'cmd.exe', 'explorer.exe', 'deploy-application.exe')
function Get-ExeRefs([string] $Command) {
    return @([regex]::Matches("$Command", '(?i)(?<![\\/%A-Za-z0-9_+\-.])([A-Za-z0-9_+\-.]+\.exe)\b') | ForEach-Object { $_.Groups[1].Value } |
        Where-Object { $systemExe -notcontains $_.ToLowerInvariant() } | Select-Object -Unique)
}

# Convention de nommage Intune : doc "Global Intune Naming Convention" (03/06/2026) + pratique observee
# (les remediations suivent SRC-<Region>-<Action sur 3 lettres>-<Nom> ; les espaces sont tolerees)
$namePatterns = @{
    app           = '^(WKS|MAC)-(GBL|EMEA|AMER|APAC)-APP-[A-Za-z0-9 .+()-]+$'
    remediation   = '^SRC-(GBL|EMEA|AMER|APAC)-[A-Z]{3}-[A-Za-z0-9 ._-]+$'
    configuration = '^WKS-(GBL|EMEA|AMER|APAC)-CFG-[A-Za-z0-9 .+()-]+$'
    script        = '^WKS-(GBL|EMEA|AMER|APAC)-SCR-[A-Za-z0-9 .+()-]+$'
}
function Test-IntuneName([string] $Kind, [string] $Name, [string] $Where) {
    if (-not $Name) { Add-Err "$Where : nom Intune (intune_name) manquant"; return }
    if ($Name -eq 'a-confirmer') { Add-Warn "$Where : nom Intune a confirmer"; return }
    if ($Name -notmatch $namePatterns[$Kind]) { Add-Warn "$Where : nom Intune hors convention : '$Name'" }
}

# Fichiers qui restent sur le partage (share_files, secret_files) : ils ne doivent pas etre dans le depot
function Test-NotInRepo([string] $Dir, $Names, [string] $Where, [string] $Label) {
    foreach ($name in @($Names | Where-Object { $_ })) {
        if (Test-Path -LiteralPath (Join-Path $Dir $name)) {
            Add-Err "$Where : $name est declare dans $Label : il doit rester sur le partage, pas dans Git"
        }
    }
}

$allFiles = Get-ChildItem -Path $root -Recurse -File -Force |
    Where-Object { $_.FullName -notmatch '[\\/]\.git[\\/]' -and $_.FullName -notmatch '[\\/]_publish[\\/]' }

# ---------------------------------------------------------------------------------------------
# 1. Fichiers interdits et taille
# ---------------------------------------------------------------------------------------------
$forbidden = @('.exe', '.msi', '.msp', '.mst', '.msix', '.appx', '.intunewin', '.zip', '.7z', '.cab', '.iso',
               '.wim', '.dll', '.pkg', '.dmg', '.key', '.pfx', '.pem', '.cer', '.crt', '.secret', '.ovpn', '.bak')
foreach ($file in $allFiles) {
    $rel = Get-Rel $file.FullName
    if ($forbidden -contains $file.Extension.ToLowerInvariant()) {
        Add-Err "Fichier interdit dans Git : $rel (installeurs, outils, colis, cles et configs sensibles restent sur le partage)"
    }
    elseif ($file.Name -eq 'Thumbs.db') {
        Add-Err "Fichier systeme Windows a retirer : $rel"
    }
    elseif ($file.Length -gt 1MB) {
        Add-Err "Fichier trop gros (plus de 1 Mo) : $rel"
    }
}

# ---------------------------------------------------------------------------------------------
# 2. Applis
# ---------------------------------------------------------------------------------------------
$appTypes = @{
    windows = @('catalog', 'store', 'msi', 'win32-exe', 'win32-script', 'win32-psadt')
    macos   = @('catalog', 'macos-pkg', 'macos-dmg')
}

foreach ($platform in 'windows', 'macos') {
    $appsDir = Join-Path $root "$platform/apps"
    if (-not (Test-Path $appsDir)) { continue }
    $appFolders = @(Get-ChildItem -Path $appsDir -Directory)
    $appNames = $appFolders | ForEach-Object { $_.Name }

    foreach ($app in $appFolders) {
        $counts.apps++
        $where = "$platform/apps/$($app.Name)"
        $dir = $app.FullName
        $fichePath = Join-Path $dir 'app.json'
        if (-not (Test-Path $fichePath)) { Add-Err "$where : fiche app.json manquante"; continue }
        $f = Read-Fiche $fichePath
        if (-not $f) { continue }

        foreach ($field in 'name', 'platform', 'type', 'version') {
            if (-not $f.$field) { Add-Err "$where/app.json : champ '$field' manquant" }
        }
        if ($f.version -eq 'a-confirmer') { Add-Warn "$where : version a confirmer (absente du partage)" }
        if ($f.platform -and $f.platform -ne $platform) {
            Add-Err "$where/app.json : platform '$($f.platform)' alors que le dossier est range dans $platform/"
        }
        if ($f.type -and ($appTypes[$platform] -notcontains $f.type)) {
            Add-Err "$where/app.json : type '$($f.type)' inconnu pour $platform (attendus : $($appTypes[$platform] -join ', '))"
        }

        # Variantes (meme script, plusieurs applis Intune, ex. une par region) ou appli simple
        $variants = @($f.variants | Where-Object { $_ })
        if ($variants.Count -gt 0) {
            foreach ($v in $variants) { Test-IntuneName 'app' $v.intune_name "$where (variante $($v.region))" }
            $installCommands = @($variants | ForEach-Object { $_.install_command })
            $detections = @($variants | ForEach-Object { $_.detection })
        }
        else {
            Test-IntuneName 'app' $f.intune_name $where
            $installCommands = @($f.install_command)
            $detections = @($f.detection)
        }

        $installerFile = $null
        if ($f.installer) { $installerFile = $f.installer.file }
        $shareFiles  = @(@($f.share_files) | Where-Object { $_ })
        $secretFiles = @(@($f.secret_files) + @($variants | ForEach-Object { $_.secret_files })) | Where-Object { $_ }

        # Commandes Intune : chaque script .ps1 cite doit exister dans le dossier,
        # chaque .exe cite doit etre l'installeur de la fiche ou un fichier du partage (share_files)
        if ($f.type -notin @('catalog', 'store', 'macos-pkg', 'macos-dmg')) {   # pas de commande pour un .pkg/.dmg
            foreach ($command in @($installCommands + @($f.uninstall_command)) | Where-Object { $_ }) {
                foreach ($ref in Get-ScriptRefs $command) {
                    if (-not (Test-Path -LiteralPath (Join-Path $dir $ref))) {
                        Add-Err "$where : la commande Intune lance $ref, absent du dossier"
                    }
                }
                foreach ($exe in Get-ExeRefs $command) {
                    if ($exe -ne $installerFile -and $shareFiles -notcontains $exe) {
                        Add-Err "$where : la commande Intune lance $exe, qui n'est ni l'installeur de la fiche ni dans share_files"
                    }
                }
            }
            if (-not ($installCommands | Where-Object { $_ })) { Add-Err "$where : install_command manquant" }
        }

        switch ($f.type) {
            { $_ -in @('catalog', 'store') } {
                if ($f.installer) { Add-Err "$where : une appli $($f.type) n'a pas d'installeur a gerer" }
            }
            'msi' {
                if (-not $installerFile -or $installerFile -notmatch '\.msi$') {
                    Add-Err "$where : type msi mais installer.file n'est pas un .msi"
                }
                elseif ("$($f.install_command)" -notlike "*$installerFile*") {
                    Add-Err "$where : install_command ne lance pas l'installeur de la fiche ($installerFile)"
                }
                $transform = $f.installer.transform
                if ($transform) {
                    if ("$($f.install_command)" -notlike "*$transform*") {
                        Add-Err "$where : install_command n'applique pas le transform de la fiche ($transform)"
                    }
                    if ($shareFiles -notcontains $transform) {
                        Add-Err "$where : le transform $transform doit etre declare dans share_files (il reste sur le partage)"
                    }
                }
            }
            'win32-exe' {
                if (-not $installerFile -or $installerFile -notmatch '\.exe$') {
                    Add-Err "$where : type win32-exe mais installer.file n'est pas un .exe"
                }
                elseif ("$($f.install_command)" -notlike "*$installerFile*") {
                    Add-Err "$where : install_command ne lance pas l'installeur de la fiche ($installerFile)"
                }
            }
            'win32-script' {
                # Le script d'installation est le premier .ps1 cite dans la commande d'installation
                $installScript = Get-ScriptRefs ($installCommands | Select-Object -First 1) | Select-Object -First 1
                if (-not $installScript) {
                    Add-Err "$where : type win32-script mais install_command ne lance aucun script .ps1"
                }
                elseif ($installerFile -and -not (Test-FileContains (Join-Path $dir $installScript) $installerFile)) {
                    Add-Err "$where : $installScript ne lance pas l'installeur de la fiche ($installerFile)"
                }
            }
            'win32-psadt' {
                $deploy = Join-Path $dir 'Deploy-Application.ps1'
                if (-not (Test-Path $deploy)) { Add-Err "$where : Deploy-Application.ps1 manquant" }
                elseif ($installerFile -and -not (Test-FileContains $deploy $installerFile)) {
                    Add-Err "$where : Deploy-Application.ps1 ne lance pas l'installeur de la fiche ($installerFile)"
                }
            }
            'macos-pkg' {
                if (-not $installerFile -or $installerFile -notmatch '\.pkg$') {
                    Add-Err "$where : type macos-pkg mais installer.file n'est pas un .pkg"
                }
                if (-not $f.detection -or -not $f.detection.bundle_id) {
                    Add-Err "$where : detection sans bundle_id (identifiant de l'appli Mac)"
                }
            }
        }

        # Regle de detection (sauf catalogue et Store : geree par Microsoft)
        if ($f.type -notin @('catalog', 'store')) {
            foreach ($detection in $detections) {
                if (-not $detection -or -not $detection.type) { Add-Err "$where : regle de detection manquante dans la fiche"; continue }
                switch ($detection.type) {
                    'script' {
                        $detectName = $(if ($detection.file) { $detection.file } else { 'detect.ps1' })
                        $detectPath = Join-Path $dir $detectName
                        if (-not (Test-Path -LiteralPath $detectPath)) {
                            Add-Err "$where : detection par script mais $detectName manquant"
                        }
                        elseif ($installerFile -and $f.version -ne 'a-confirmer' -and -not (Test-FileContains $detectPath $f.version)) {
                            Add-Err "$where : $detectName ne cherche pas la version de la fiche ($($f.version))"
                        }
                    }
                    'msi' { if (-not $detection.product_code) { Add-Err "$where : detection msi sans product_code" } }
                }
            }
        }

        # Scripts d'exigence (requirements) eventuels
        foreach ($requirement in @($f.requirements | Where-Object { $_ })) {
            if ($requirement.type -eq 'script' -and -not (Test-Path -LiteralPath (Join-Path $dir $requirement.file))) {
                Add-Err "$where : script d'exigence $($requirement.file) manquant"
            }
        }

        # Dependances : doivent exister dans la meme plateforme
        foreach ($dependency in @($f.dependencies | Where-Object { $_ })) {
            if ($appNames -notcontains $dependency) { Add-Err "$where : dependance '$dependency' introuvable dans $platform/apps" }
        }

        Test-NotInRepo $dir $shareFiles $where 'share_files'
        Test-NotInRepo $dir $secretFiles $where 'secret_files'
    }
}

# ---------------------------------------------------------------------------------------------
# 3. Remediations, configurations, scripts
# ---------------------------------------------------------------------------------------------
$remediationsDir = Join-Path $root 'windows/remediations'
if (Test-Path $remediationsDir) {
    foreach ($remediation in Get-ChildItem -Path $remediationsDir -Directory) {
        $counts.remediations++
        $where = "windows/remediations/$($remediation.Name)"
        $fichePath = Join-Path $remediation.FullName 'remediation.json'
        if (-not (Test-Path $fichePath)) { Add-Err "$where : remediation.json manquant"; continue }
        $f = Read-Fiche $fichePath
        if (-not $f) { continue }
        Test-IntuneName 'remediation' $f.intune_name $where
        foreach ($field in 'detect', 'remediate') {
            if (-not $f.$field) { Add-Err "$where/remediation.json : champ '$field' manquant (nom du script)"; continue }
            if (-not (Test-Path -LiteralPath (Join-Path $remediation.FullName $f.$field))) { Add-Err "$where : $($f.$field) manquant" }
        }
    }
}

$configurationsDir = Join-Path $root 'windows/configurations'
if (Test-Path $configurationsDir) {
    foreach ($configuration in Get-ChildItem -Path $configurationsDir -Directory) {
        $counts.configurations++
        $where = "windows/configurations/$($configuration.Name)"
        $fichePath = Join-Path $configuration.FullName 'config.json'
        if (-not (Test-Path $fichePath)) { Add-Err "$where : config.json manquant"; continue }
        $others = @(Get-ChildItem -Path $configuration.FullName -File | Where-Object { $_.Name -ne 'config.json' })
        if ($others.Count -eq 0) { Add-Err "$where : aucun fichier a cote de config.json (au minimum un README.md)" }
        $f = Read-Fiche $fichePath
        if (-not $f) { continue }
        Test-IntuneName 'configuration' $f.intune_name $where
        Test-NotInRepo $configuration.FullName $f.share_files $where 'share_files'
    }
}

$scriptsDir = Join-Path $root 'windows/scripts'
if (Test-Path $scriptsDir) {
    foreach ($folder in Get-ChildItem -Path $scriptsDir -Directory) {
        $counts.scripts++
        $where = "windows/scripts/$($folder.Name)"
        $fichePath = Join-Path $folder.FullName 'script.json'
        if (-not (Test-Path $fichePath)) { Add-Err "$where : script.json manquant"; continue }
        $code = @(Get-ChildItem -Path $folder.FullName -File | Where-Object { $_.Extension -in @('.ps1', '.cmd', '.bat') })
        if ($code.Count -eq 0) { Add-Err "$where : aucun script (.ps1, .cmd) a cote de script.json" }
        $f = Read-Fiche $fichePath
        if (-not $f) { continue }
        if (-not $f.name -or -not $f.run_by) { Add-Err "$where/script.json : champs 'name' et 'run_by' obligatoires" }
        if ($f.intune_name) { Test-IntuneName 'script' $f.intune_name $where }   # seulement si deploye par Intune
        if ($f.entry -and -not (Test-Path -LiteralPath (Join-Path $folder.FullName $f.entry))) { Add-Err "$where : $($f.entry) manquant" }
    }
}

# ---------------------------------------------------------------------------------------------
# 4. Secrets ecrits en dur (on n'affiche jamais la valeur)
#    Lire une valeur depuis un fichier du colis est accepte ; l'ecrire dans le script est bloque.
# ---------------------------------------------------------------------------------------------
$secretPatterns = [ordered]@{
    'Valeur en dur dans ConvertTo-SecureString' = '(?i)ConvertTo-SecureString\s+(-String\s+)?["''][^"'']+["'']'
    'net use /user:'                            = '(?i)\bnet\s+use\b.*/user:'
    'Mot de passe litteral'                     = '(?i)\$?\w*(password|passwd|pwd|pin|motdepasse|mot_de_passe)\s*[:=]\s*["''][^"''$\s]{4,}["'']'
    'Parametre -Password litteral'              = '(?i)-(password|pwd|pass|pin)\s+["''][^"''$]{4,}["'']'
    'Mot de passe BIOS en argument'             = '(?i)(setuppwd|syspwd|valsetuppwd|valsyspwd)=[^\s"''$]{4,}'
    'Secret ou cle API'                         = '(?i)\b(client_?secret|api[_-]?key|access[_-]?key|token|bearer)\b\s*[:=]\s*["''][A-Za-z0-9_\-\./\+=]{16,}["'']'
    'Jeton GitHub'                              = '\bgh[pousr]_[A-Za-z0-9]{36}\b'
    'Cle privee'                                = '(?i)-----BEGIN ((RSA |EC |OPENSSH |DSA )?PRIVATE KEY|OpenVPN Static key)'
}
$textExtensions = @('.ps1', '.psm1', '.psd1', '.cmd', '.bat', '.vbs', '.sh', '.json', '.xml', '.txt', '.ini', '.reg', '.yml', '.yaml', '.vsconfig', '.admx', '.adml')

foreach ($file in $allFiles) {
    if ($textExtensions -notcontains $file.Extension.ToLowerInvariant()) { continue }
    # Les outils qui contiennent les motifs de recherche eux-memes ne sont pas scannes
    if ((Get-Rel $file.FullName) -in @('tools/Test-Repository.ps1', 'tools/Get-ShareInventory.ps1')) { continue }
    $lineNumber = 0
    foreach ($line in [System.IO.File]::ReadAllLines($file.FullName)) {
        $lineNumber++
        foreach ($patternName in $secretPatterns.Keys) {
            if ($line -cmatch $secretPatterns[$patternName]) {
                Add-Err "Secret possible ($patternName) : $(Get-Rel $file.FullName) ligne $lineNumber"
            }
        }
    }
}

# ---------------------------------------------------------------------------------------------
# Resultat (les lignes ::warning / ::error s'affichent aussi en annotations dans GitHub)
# ---------------------------------------------------------------------------------------------
Write-Host "Controle : $($counts.apps) applis, $($counts.remediations) remediations, $($counts.configurations) configurations, $($counts.scripts) scripts, $($allFiles.Count) fichiers."
foreach ($warning in $warnings) {
    Write-Host "AVERTISSEMENT : $warning" -ForegroundColor Yellow
    if ($env:GITHUB_ACTIONS) { Write-Host "::warning title=A nettoyer::$warning" }
}
foreach ($err in $errors) {
    Write-Host "ERREUR : $err" -ForegroundColor Red
    if ($env:GITHUB_ACTIONS) { Write-Host "::error title=Controle bloquant::$err" }
}

if ($errors.Count -gt 0) {
    Write-Host "`n$($errors.Count) erreur(s), $($warnings.Count) avertissement(s) : la pull request est bloquee." -ForegroundColor Red
    exit 1
}
Write-Host "`nAucune erreur. $($warnings.Count) avertissement(s) non bloquant(s)." -ForegroundColor Green
exit 0
