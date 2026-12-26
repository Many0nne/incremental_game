# Fait tenir le jeu dans tout l'ecran le temps du tournage. F11 garde les barres de Studio, et ne laisse au jeu que 745 lignes sur 1080 : on agrandit donc la fenetre
# au-dela de l'ecran, les barres dehors, jusqu'a ce que le jeu en couvre exactement la surface. Aucun reglage de Studio ne change.
#   cadre.ps1 -Titre 'jeu incr*'                         dit quelle fenetre est devant, et sa place
#   cadre.ps1 -Titre 'jeu incr*' -Mesurer                la zone magenta du clap (FilmClap allume), en pixels : c'est le jeu
#   cadre.ps1 -Titre 'jeu incr*' -Devant                 met la fenetre devant
#   cadre.ps1 -Titre 'jeu incr*' -PleinEcran             plein ecran (F11), s'il n'y est pas
#   cadre.ps1 -Titre 'jeu incr*' -Agrandir g,h,d,b       pousse chaque bord d'autant de pixels hors de l'ecran (gauche, haut, droite, bas)
#   cadre.ps1 -Titre 'jeu incr*' -Rendre                 revient au plein ecran ordinaire, puis en sort
# Aucune touche ne part si la fenetre voulue n'est pas devant.
param([Parameter(Mandatory)][string]$Titre, [switch]$Mesurer, [switch]$Devant, [switch]$PleinEcran, [string[]]$Agrandir = @(), [switch]$Rendre)
# Tape dans PowerShell, 4,246,3,89 arrive en quatre valeurs ; par `pwsh -File`, en un seul texte
$bords = @(($Agrandir -join ',') -split ',' | Where-Object { $_ -ne '' })
if ($bords.Count -notin 0, 4 -or ($bords -notmatch '^\s*\d+\s*$')) { "-Agrandir attend quatre nombres, gauche,haut,droite,bas : recu « $($bords -join ' ; ') »"; exit 1 }
Add-Type -AssemblyName System.Drawing
Add-Type @'
using System; using System.Runtime.InteropServices; using System.Text;
public class Cadre {
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h, int n);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out R r);
  [DllImport("user32.dll")] public static extern int GetSystemMetrics(int n);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int l, int t, uint f);
  [DllImport("user32.dll")] public static extern void keybd_event(byte k, byte s, uint f, UIntPtr e);
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [StructLayout(LayoutKind.Sequential)] public struct R { public int L, T, Rt, B; }
}
'@
[void][Cadre]::SetProcessDPIAware()
$jeu = @(Get-Process RobloxStudioBeta -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle -like $Titre })
if ($jeu.Count -ne 1) { "Une seule fenetre attendue pour « $Titre », trouve $($jeu.Count)"; exit 1 }
$h = $jeu[0].MainWindowHandle
$large, $haut = [Cadre]::GetSystemMetrics(0), [Cadre]::GetSystemMetrics(1)

# Cette fonction permet de mettre la fenetre devant ; Windows ne cede le premier plan qu'apres une touche.
function Set-Front {
  if ([Cadre]::IsIconic($h)) { [void][Cadre]::ShowWindow($h, 9) }
  for ($i = 0; $i -lt 4 -and [Cadre]::GetForegroundWindow() -ne $h; $i++) {
    [Cadre]::keybd_event(0x12, 0, 0, [UIntPtr]::Zero); [void][Cadre]::SetForegroundWindow($h); [Cadre]::keybd_event(0x12, 0, 2, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds 400
  }
  if ([Cadre]::GetForegroundWindow() -ne $h) { 'La fenetre du jeu ne passe pas devant : rien envoye'; exit 1 }
}
# Cette fonction permet de savoir si la fenetre est en plein ecran, agrandi ou non : agrandie d'ordinaire, elle deborde de 9 pixels et s'arrete a la barre des taches.
function Test-Full { $p = New-Object Cadre+R; [void][Cadre]::GetWindowRect($h, [ref]$p); $p.L -le 0 -and $p.T -le 0 -and $p.Rt -ge $large -and $p.B -ge $haut }
# Cette fonction permet d'envoyer F11 a la fenetre, qui doit etre devant.
function Send-F11 {
  Set-Front
  [Cadre]::keybd_event(0x7A, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 60; [Cadre]::keybd_event(0x7A, 0, 2, [UIntPtr]::Zero)
  Start-Sleep -Milliseconds 1200
}
# Cette fonction permet de donner sa place a la fenetre ; 0x0414 : sans changer l'ordre ni prevenir d'abord, sinon Windows la borne a l'ecran.
function Set-Place($x, $y, $l, $t) { [void][Cadre]::SetWindowPos($h, [IntPtr]::Zero, $x, $y, $l, $t, 0x0414); Start-Sleep -Milliseconds 700 }

if ($Devant) { Set-Front }
if ($PleinEcran) { Set-Front; if (-not (Test-Full)) { Send-F11 } }
if ($bords) {
  if (-not (Test-Full)) { 'Pas en plein ecran : -PleinEcran d''abord'; exit 1 }
  $g, $o, $d, $b = $bords | ForEach-Object { [int]$_ }
  Set-Place (-$g) (-$o) ($large + $g + $d) ($haut + $o + $b)
}
if ($Rendre) {
  if (Test-Full) { Set-Place 0 0 $large $haut; Send-F11 }
  # Le deplacement lui a fait oublier qu'elle etait agrandie
  [void][Cadre]::ShowWindow($h, 3); Start-Sleep -Milliseconds 600
}
if ($Mesurer) {
  Set-Front
  $image = New-Object System.Drawing.Bitmap $large, $haut
  $dessin = [System.Drawing.Graphics]::FromImage($image); $dessin.CopyFromScreen(0, 0, 0, 0, $image.Size); $dessin.Dispose()
  $est = { param($x, $y) $c = $image.GetPixel($x, $y); $c.R -gt 230 -and $c.B -gt 230 -and $c.G -lt 40 }
  $cx = [int]($large / 2); $cy = [int]($haut * 0.55)
  if (-not (& $est $cx $cy)) { 'Pas de clap au milieu de l''ecran : allumer PlayerGui.FilmClap'; $image.Dispose(); exit 1 }
  $x0 = $cx; while ($x0 -gt 0 -and (& $est ($x0 - 1) $cy)) { $x0-- }
  $x1 = $cx; while ($x1 -lt $large - 1 -and (& $est ($x1 + 1) $cy)) { $x1++ }
  $y0 = $cy; while ($y0 -gt 0 -and (& $est $cx ($y0 - 1))) { $y0-- }
  $y1 = $cy; while ($y1 -lt $haut - 1 -and (& $est $cx ($y1 + 1))) { $y1++ }
  $image.Dispose()
  "jeu : $x0,$y0 a $x1,$y1, soit $($x1 - $x0 + 1) x $($y1 - $y0 + 1) sur $large x $haut"
}
$s = New-Object System.Text.StringBuilder 256; $f = [Cadre]::GetForegroundWindow(); [void][Cadre]::GetWindowText($f, $s, 256)
$r = New-Object Cadre+R; [void][Cadre]::GetWindowRect($h, [ref]$r)
"devant : $($s.ToString()) ; jeu devant : $($f -eq $h) ; sa fenetre : $($r.L),$($r.T) a $($r.Rt),$($r.B) ; plein ecran : $(Test-Full)"
