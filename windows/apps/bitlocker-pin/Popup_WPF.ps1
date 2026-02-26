<#
    Fenetre WPF de saisie du code PIN BitLocker (deux saisies identiques, chiffres uniquement).
    Renvoie un SecureString, ou rien si l'utilisateur annule.
    
    EXEMPLE DE DEMONSTRATION - contenu fictif reconstitue a partir du nom du fichier sur le partage.
#>
Add-Type -AssemblyName PresentationFramework

# 1.1 : longueur minimale portee a 8 chiffres et message d'aide
$minLength = 8

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        Title="Code PIN BitLocker" Width="380" Height="230" WindowStartupLocation="CenterScreen" Topmost="True">
  <StackPanel Margin="16">
    <TextBlock TextWrapping="Wrap" Text="Choisissez un code PIN qui sera demande au demarrage du PC."/>
    <PasswordBox Name="Pin1" Margin="0,10,0,0"/>
    <PasswordBox Name="Pin2" Margin="0,6,0,0"/>
    <TextBlock Name="Msg" Foreground="DarkRed" Margin="0,6,0,0"/>
    <Button Name="Ok" Content="Valider" Width="90" Margin="0,10,0,0" HorizontalAlignment="Right"/>
  </StackPanel>
</Window>
'@
$window = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
$pin1 = $window.FindName('Pin1'); $pin2 = $window.FindName('Pin2'); $msg = $window.FindName('Msg')
$script:result = $null

$window.FindName('Ok').Add_Click({
    $a = $pin1.SecurePassword; $b = $pin2.SecurePassword
    if ($a.Length -lt $minLength) { $msg.Text = "Au moins $minLength chiffres."; return }
    if ($pin1.Password -notmatch '^[0-9]+$') { $msg.Text = 'Chiffres uniquement.'; return }
    if ($pin1.Password -ne $pin2.Password) { $msg.Text = 'Les deux saisies sont differentes.'; return }
    $script:result = $a
    $window.Close()
})
$null = $window.ShowDialog()
return $script:result
