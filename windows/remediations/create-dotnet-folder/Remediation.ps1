<#
    Remediation SRC-GBL-SET-Create-NET Folder - correction : cree le dossier, modifiable par les utilisateurs.
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
New-Item -ItemType Directory -Path 'C:\NET' -Force | Out-Null
$acl = Get-Acl -Path 'C:\NET'
$rule = New-Object System.Security.AccessControl.FileSystemAccessRule('*S-1-5-32-545', 'Modify', 'ContainerInherit,ObjectInherit', 'None', 'Allow')
$acl.AddAccessRule($rule)
Set-Acl -Path 'C:\NET' -AclObject $acl
exit 0
