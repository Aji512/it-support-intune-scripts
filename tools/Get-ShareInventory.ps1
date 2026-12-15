<#
.SYNOPSIS
    Inventaire en LECTURE SEULE des partages de scripts IT Support (SCCM / Intune).

.DESCRIPTION
    Parcourt un ou plusieurs dossiers (UNC ou locaux) et produit, dans un dossier LOCAL :
      - inventory_files.csv    : un fichier par ligne (chemin relatif, extension, categorie, taille, date)
      - inventory_summary.csv  : totaux par dossier de premier niveau et par categorie
      - secret_hits.csv        : fichiers texte contenant un motif de secret
                                 (numero de ligne + type de motif, JAMAIS la valeur trouvee)
      - access_errors.csv      : dossiers ou fichiers illisibles

    CE QUE LE SCRIPT LIT
      - la liste des fichiers et dossiers (sans suivre les jonctions / liens symboliques) ;
      - le contenu texte des scripts et fichiers de config de moins de -MaxScanKB Ko.
    CE QUE LE SCRIPT ECRIT
      - uniquement les 4 CSV ci-dessus, dans -OutputFolder. Ce dossier est refuse s'il se trouve
        sous un des dossiers scannes.
      - aucune modification, aucun deplacement, aucune suppression sur les partages.

.PARAMETER Path
    Un ou plusieurs dossiers a inventorier.

.PARAMETER OutputFolder
    Dossier local de sortie. Par defaut : Bureau\ShareInventory_<date>.

.PARAMETER MaxScanKB
    Taille maximale (Ko) d'un fichier texte dont on lit le contenu pour chercher des secrets.

.PARAMETER IncludeHash
    Calcule le SHA-256 des scripts et fichiers de config (pas des installeurs : trop long sur un partage).
    Utile plus tard pour verifier l'import dans Git.

.PARAMETER IncludeOwner
    Lit le proprietaire NTFS des scripts (indice sur qui les a crees). Plus lent.

.EXAMPLE
    # D'abord sur un sous-dossier pour mesurer la duree
    .\Get-ShareInventory.ps1 -Path '\\serveur\partage\05 - Intune\02-Packages'

.EXAMPLE
    .\Get-ShareInventory.ps1 -Path '\\serveur\partage\05 - Intune' -IncludeHash -IncludeOwner

.NOTES
    Compatible Windows PowerShell 5.1 et PowerShell 7.
    Non teste sur les partages reels : lancer d'abord sur un sous-dossier.
    Les CSV contiennent des chemins internes : les garder en local, ne pas les publier.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string[]] $Path,

    [string] $OutputFolder = (Join-Path ([Environment]::GetFolderPath('Desktop')) ('ShareInventory_{0:yyyyMMdd_HHmm}' -f (Get-Date))),

    [ValidateRange(1, 10240)]
    [int] $MaxScanKB = 512,

    [switch] $IncludeHash,

    [switch] $IncludeOwner
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

# ---------------------------------------------------------------------------------------------
# 1. Categories par extension
# ---------------------------------------------------------------------------------------------
$categoryMap = @{
    Script    = @('.ps1', '.psm1', '.psd1', '.cmd', '.bat', '.vbs', '.vbe', '.js', '.wsf', '.sh', '.py', '.au3')
    Config    = @('.json', '.xml', '.admx', '.adml', '.reg', '.ini', '.cfg', '.config', '.txt', '.csv', '.yml', '.yaml', '.properties', '.inf')
    Installer = @('.exe', '.msi', '.msp', '.mst', '.msix', '.msixbundle', '.appx', '.appxbundle', '.intunewin',
                  '.cab', '.iso', '.wim', '.zip', '.7z', '.rar', '.dll', '.sys', '.pkg', '.dmg')
    Document  = @('.pdf', '.doc', '.docx', '.md', '.rtf', '.xlsx', '.pptx', '.png', '.jpg', '.jpeg')
}
$extToCategory = @{}
foreach ($cat in $categoryMap.Keys) {
    foreach ($ext in $categoryMap[$cat]) { $extToCategory[$ext] = $cat }
}

# ---------------------------------------------------------------------------------------------
# 2. Motifs de secrets. On n'enregistre JAMAIS la valeur trouvee, seulement le type et la ligne.
#    Ces motifs donnent des faux positifs : chaque resultat est a verifier a la main.
# ---------------------------------------------------------------------------------------------
$secretPatterns = [ordered]@{
    'ConvertTo-SecureString -AsPlainText'   = '(?i)ConvertTo-SecureString\b.*-AsPlainText'
    'net use /user:'                        = '(?i)\bnet\s+use\b.*/user:'
    'Mot de passe litteral'                 = '(?i)\b(password|passwd|pwd|pass|motdepasse|mot_de_passe)\b\s*[:=]\s*["''][^"''$\s]{4,}["'']'
    'Parametre -Password litteral'          = '(?i)-(password|pwd|pass)\s+["''][^"''$]{4,}["'']'
    'Chaine de connexion avec mot de passe' = '(?i)(user id|uid)\s*=[^;]+;\s*(password|pwd)\s*='
    'Secret ou cle API'                     = '(?i)\b(client_?secret|api[_-]?key|access[_-]?key|token|bearer)\b\s*[:=]\s*["''][A-Za-z0-9_\-\./\+=]{16,}["'']'
    'Jeton GitHub'                          = '\bgh[pousr]_[A-Za-z0-9]{36}\b'
    'Cle privee'                            = '-----BEGIN (RSA |EC |OPENSSH |DSA )?PRIVATE KEY-----'
    'Cle de produit (format 5x5)'           = '\b[A-Z0-9]{5}(-[A-Z0-9]{5}){4}\b'
}
$compiledPatterns = [ordered]@{}
foreach ($name in $secretPatterns.Keys) {
    $compiledPatterns[$name] = New-Object System.Text.RegularExpressions.Regex($secretPatterns[$name])
}

# ---------------------------------------------------------------------------------------------
# 3. Verification des dossiers source et du dossier de sortie
# ---------------------------------------------------------------------------------------------
$roots = @()
foreach ($p in $Path) {
    if (-not (Test-Path -LiteralPath $p -PathType Container)) {
        Write-Warning "Dossier introuvable ou inaccessible, ignore : $p"
        continue
    }
    $roots += (Get-Item -LiteralPath $p).FullName.TrimEnd('\')
}
if ($roots.Count -eq 0) { throw 'Aucun dossier lisible parmi ceux fournis.' }

$outFull = [System.IO.Path]::GetFullPath($OutputFolder).TrimEnd('\')
foreach ($r in $roots) {
    if (($outFull + '\').StartsWith($r + '\', [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Le dossier de sortie ($outFull) est situe sous un dossier scanne ($r). Choisis un dossier local."
    }
}
New-Item -ItemType Directory -Path $outFull -Force | Out-Null

# ---------------------------------------------------------------------------------------------
# 4. Parcours (pile manuelle : on ne suit pas les jonctions, et une erreur d'acces ne stoppe rien)
# ---------------------------------------------------------------------------------------------
$files  = New-Object System.Collections.Generic.List[object]
$hits   = New-Object System.Collections.Generic.List[object]
$errors = New-Object System.Collections.Generic.List[object]
$count  = 0

foreach ($root in $roots) {
    $stack = New-Object System.Collections.Generic.Stack[string]
    $stack.Push($root)

    while ($stack.Count -gt 0) {
        $dir = $stack.Pop()
        try {
            $entries = (New-Object System.IO.DirectoryInfo($dir)).GetFileSystemInfos()
        }
        catch {
            $errors.Add([pscustomobject]@{ Root = $root; Path = $dir; Error = $_.Exception.Message })
            continue
        }

        foreach ($entry in $entries) {
            $isReparse = ($entry.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0

            if ($entry -is [System.IO.DirectoryInfo]) {
                if (-not $isReparse) { $stack.Push($entry.FullName) }
                continue
            }

            $count++
            if ($count % 500 -eq 0) {
                Write-Progress -Activity 'Inventaire des partages (lecture seule)' -Status "$count fichiers - $dir"
            }

            $rel = $entry.FullName.Substring($root.Length).TrimStart('\')
            if ($rel.Contains('\')) { $top = $rel.Split('\')[0] } else { $top = '(racine)' }
            $ext = $entry.Extension.ToLowerInvariant()
            if ($extToCategory.ContainsKey($ext)) { $cat = $extToCategory[$ext] } else { $cat = 'Autre' }
            $isText = ($cat -eq 'Script') -or ($cat -eq 'Config')

            $hash = ''
            if ($isText -and $IncludeHash) {
                try { $hash = (Get-FileHash -LiteralPath $entry.FullName -Algorithm SHA256).Hash } catch { $hash = 'ERREUR' }
            }
            $owner = ''
            if (($cat -eq 'Script') -and $IncludeOwner) {
                try { $owner = (Get-Acl -LiteralPath $entry.FullName).Owner } catch { $owner = 'ERREUR' }
            }

            $files.Add([pscustomobject]@{
                Root          = $root
                RelativePath  = $rel
                TopFolder     = $top
                Extension     = $ext
                Category      = $cat
                SizeBytes     = $entry.Length
                LastWriteTime = $entry.LastWriteTime.ToString('yyyy-MM-dd HH:mm')
                SHA256        = $hash
                Owner         = $owner
            })

            # Recherche de secrets dans les petits fichiers texte uniquement
            if ($isText -and ($entry.Length -le ($MaxScanKB * 1KB))) {
                try {
                    $lines = [System.IO.File]::ReadAllLines($entry.FullName)
                }
                catch {
                    $errors.Add([pscustomobject]@{ Root = $root; Path = $entry.FullName; Error = $_.Exception.Message })
                    continue
                }
                for ($i = 0; $i -lt $lines.Length; $i++) {
                    foreach ($name in $compiledPatterns.Keys) {
                        if ($compiledPatterns[$name].IsMatch($lines[$i])) {
                            $hits.Add([pscustomobject]@{
                                Root         = $root
                                RelativePath = $rel
                                Line         = $i + 1
                                Pattern      = $name
                            })
                        }
                    }
                }
            }
        }
    }
}
Write-Progress -Activity 'Inventaire des partages (lecture seule)' -Completed

# ---------------------------------------------------------------------------------------------
# 5. Synthese par dossier de premier niveau et par categorie
# ---------------------------------------------------------------------------------------------
$summary = $files | Group-Object Root, TopFolder, Category | ForEach-Object {
    $first = $_.Group[0]
    [pscustomobject]@{
        Root        = $first.Root
        TopFolder   = $first.TopFolder
        Category    = $first.Category
        FileCount   = $_.Count
        TotalMB     = [math]::Round((($_.Group | Measure-Object SizeBytes -Sum).Sum) / 1MB, 1)
        NewestWrite = ($_.Group | Sort-Object LastWriteTime -Descending | Select-Object -First 1).LastWriteTime
    }
} | Sort-Object Root, TopFolder, Category

# ---------------------------------------------------------------------------------------------
# 6. Export CSV (separateur ; et UTF-8 avec BOM pour Excel en francais)
# ---------------------------------------------------------------------------------------------
if ($PSVersionTable.PSVersion.Major -ge 6) { $csvEncoding = 'utf8BOM' } else { $csvEncoding = 'UTF8' }

function Export-Result {
    param([object[]] $Data, [string] $FileName, [string[]] $Header)
    $target = Join-Path $outFull $FileName
    if ($Data -and $Data.Count -gt 0) {
        $Data | Export-Csv -LiteralPath $target -Delimiter ';' -NoTypeInformation -Encoding $csvEncoding
    }
    else {
        # Fichier vide mais avec l'en-tete, pour que l'absence de resultat soit explicite
        Set-Content -LiteralPath $target -Value ($Header -join ';') -Encoding $csvEncoding
    }
}

Export-Result -Data $files.ToArray()  -FileName 'inventory_files.csv'   -Header @('Root', 'RelativePath', 'TopFolder', 'Extension', 'Category', 'SizeBytes', 'LastWriteTime', 'SHA256', 'Owner')
Export-Result -Data @($summary)       -FileName 'inventory_summary.csv' -Header @('Root', 'TopFolder', 'Category', 'FileCount', 'TotalMB', 'NewestWrite')
Export-Result -Data $hits.ToArray()   -FileName 'secret_hits.csv'       -Header @('Root', 'RelativePath', 'Line', 'Pattern')
Export-Result -Data $errors.ToArray() -FileName 'access_errors.csv'     -Header @('Root', 'Path', 'Error')

# ---------------------------------------------------------------------------------------------
# 7. Resume console
# ---------------------------------------------------------------------------------------------
Write-Host ''
Write-Host "Fichiers inventories : $($files.Count)"
$files | Group-Object Category | Sort-Object Name | ForEach-Object {
    $mb = [math]::Round((($_.Group | Measure-Object SizeBytes -Sum).Sum) / 1MB, 1)
    Write-Host ('  {0,-10} {1,8} fichiers {2,12} Mo' -f $_.Name, $_.Count, $mb)
}
$filesWithHits = @($hits | Select-Object -ExpandProperty RelativePath -Unique).Count
Write-Host "Fichiers avec un motif de secret : $filesWithHits ($($hits.Count) lignes) -> a verifier a la main"
Write-Host "Erreurs d'acces : $($errors.Count)"
Write-Host "Resultats : $outFull"
