<#
.SYNOPSIS
  Cree, reutilise et demarre (ou arrete, ou supprime) un worktree Game avec son propre serveur Rojo.

.DESCRIPTION
  Une branche = un worktree worktrees\game-<slug> = un slot N (le checkout principal etant le slot 0, port 35100) :
  `rojo serve` du worktree ecoute sur le port 35100+N. Rien de versionne n'est modifie : port, pid et journal du serveur
  sont dans worktrees\.run\<slug>.port|.pid|.log, hors du worktree (git status y reste propre, meme sur une vieille branche).

  Idempotent : a relancer sans risque au debut de chaque tache. Un worktree deja present sur la bonne branche est
  reutilise (modifications et slot conserves). Par defaut le script demarre `rojo serve` en arriere-plan et attend que
  http://localhost:<port>/api/rojo reponde. -NoUp : sans demarrer.

  Le worktree recoit un .claude\settings.local.json (exclu de git) qui autorise sa session Claude a ecrire dans
  worktrees\.briefs (compte rendu du brief /delegate) et dans %TEMP%, malgre blockWritesOutsideWorkingDirectories.

  Studio ne suit qu'un serveur Rojo par fenetre. Avec le plugin Rojo a connexion automatique installe sur le poste (depot
  CSGO_surf_combat, tools\rojo-plugin), -AcquireStudio connecte la place du jeu au worktree et la liberation la renvoie
  sur 35100 (deconnectee si le checkout principal ne sert pas) ; sinon connexion a la main (mode Edit, port, Connect).

  Registre de nettoyage (worktrees\.owners.json, lu par game-worktree-cleanup.ps1) : la session Claude qui lance le
  script est inscrite comme utilisatrice du worktree. Quand ses threads T3 ne sont plus actifs, Rojo est arrete ;
  quand la PR de la branche est mergee (ou fermee), le worktree est supprime (si tout est commite et pousse).

.EXAMPLE
  .\scripts\game-worktree.ps1 feature/x                 # cree/reutilise et demarre rojo serve (branche creee depuis main si absente)
  .\scripts\game-worktree.ps1 fix/y -Base feature/x     # nouvelle branche creee depuis une autre base
  .\scripts\game-worktree.ps1 feature/x -NoUp           # sans demarrer Rojo
  .\scripts\game-worktree.ps1 feature/x -Stop           # arrete Rojo
  .\scripts\game-worktree.ps1 feature/x -Remove         # arrete Rojo, supprime le worktree (branche conservee)

  Pour /delegate :
  .\scripts\game-worktree.ps1 feature/x -NoUp -NoRegister     # creer sans inscrire la session courante
  .\scripts\game-worktree.ps1 feature/x -RegisterThread <id>  # inscrire seulement un thread T3 (rien d'autre)

  Studio partage (une seule fenetre Studio pour tous les worktrees, verrou worktrees\.run\studio.lock) :
  .\scripts\game-worktree.ps1 feature/x -AcquireStudio                # reserve Studio, ou sort en code 2 avec le detenteur
  .\scripts\game-worktree.ps1 feature/x -AcquireStudio -WaitStudio 20 # attend jusqu'a 20 min qu'il se libere
  .\scripts\game-worktree.ps1 feature/x -ReleaseStudio                # libere (aussi fait par -Stop et -Remove)
  .\scripts\game-worktree.ps1 feature/x -StudioStatus                 # detenteur actuel et port auquel Studio est connecte
  Le verrou retient les sessions Claude qui l'ont pris pour sa branche (et leurs threads T3) : tant que l'une d'elles
  travaille (thread actif, ou transcript ecrit depuis moins de 30 min), le nettoyage n'arrete pas son Rojo et une autre
  branche ne le reprend pas, meme si elle n'est pas inscrite. Il est repris d'office si son worktree est supprime
  ou son Rojo arrete, ou si ni ces sessions ni les threads inscrits de la branche ne sont plus actifs. Une session seule
  a le tenir peut le deplacer sur une autre branche.
#>
param(
  [Parameter(Position = 0, Mandatory = $true)][string]$Branch,
  [string]$Base = 'main',
  [int]$Slot = 0,
  [switch]$NoUp,
  [switch]$Stop,
  [switch]$Remove,
  [switch]$NoRegister,
  [string]$RegisterThread,
  [switch]$AcquireStudio,
  [int]$WaitStudio = 0,
  [switch]$ReleaseStudio,
  [switch]$StudioStatus
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 't3-threads.ps1')

# Racine du checkout principal, meme si le script est lance depuis la copie d'un worktree.
$commonDir = git -C $PSScriptRoot rev-parse --path-format=absolute --git-common-dir
$root = (Resolve-Path (Split-Path -Parent $commonDir)).Path
$worktrees = Join-Path $root 'worktrees'
$runDir = Join-Path $worktrees '.run'
$slug = $Branch -replace '[^A-Za-z0-9._-]', '-'
$dir = Join-Path $worktrees "game-$slug"
$portFile = Join-Path $runDir "$slug.port"
$pidFile = Join-Path $runDir "$slug.pid"
$logFile = Join-Path $runDir "$slug.log"
$ownersFile = Join-Path $worktrees '.owners.json'
$basePort = 35100

# Cette methode permet d'autoriser la session Claude du worktree a ecrire son compte rendu (worktrees\.briefs) et ses
# fichiers temporaires (%TEMP%) : ajoute ces dossiers a .claude\settings.local.json (ignore par git), sans toucher au reste.
function Set-AgentSettings {
  $exclude = Join-Path $commonDir 'info\exclude'
  $pattern = '.claude/settings.local.json'
  if (-not ((Test-Path $exclude) -and ((Get-Content $exclude) -contains $pattern))) {
    New-Item -ItemType Directory -Force (Split-Path -Parent $exclude) | Out-Null
    Add-Content -Path $exclude -Value $pattern
  }
  $dirs = @((Join-Path $worktrees '.briefs'), [IO.Path]::GetTempPath().TrimEnd('\', '/'))
  $file = Join-Path $dir '.claude\settings.local.json'
  $settings = [pscustomobject]@{}
  if (Test-Path $file) {
    try { $settings = Get-Content -Raw $file | ConvertFrom-Json } catch { Write-Warning "$file illisible : non modifie."; return }
    if ($null -eq $settings) { $settings = [pscustomobject]@{} }
  }
  if (-not $settings.PSObject.Properties['permissions']) { $settings | Add-Member permissions ([pscustomobject]@{}) }
  $current = @($settings.permissions.additionalDirectories | Where-Object { $_ })
  $missing = @($dirs | Where-Object { $current -notcontains $_ })
  if (-not $missing) { return }
  $settings.permissions | Add-Member -Force additionalDirectories @($current + $missing)
  New-Item -ItemType Directory -Force (Split-Path -Parent $file) | Out-Null
  # UTF-8 sans BOM (le Set-Content -Encoding UTF8 de PowerShell 5.1 en ajoute un).
  [IO.File]::WriteAllText($file, ($settings | ConvertTo-Json -Depth 10), [Text.UTF8Encoding]::new($false))
}

# Cette methode permet de lire le registre des worktrees lorsqu'on doit l'enrichir ou le nettoyer, en ramenant chaque
# entree a la forme { branch, sessions[], threads[] } quel que soit l'etat du fichier (vide, ancien format, PS 5.1).
function Get-Owners {
  if (-not (Test-Path $ownersFile)) { return @() }
  $raw = Get-Content $ownersFile -Raw
  if (-not "$raw".Trim()) { return @() }
  # foreach deroule le tableau JSON : Windows PowerShell 5.1 le renvoie d'un bloc (un seul objet Object[]).
  $parsed = $raw | ConvertFrom-Json
  return @(foreach ($o in $parsed) {
      if (-not $o.branch) { continue }
      [pscustomobject]@{
        branch = [string]$o.branch
        sessions = @($o.sessions | Where-Object { $_ })
        threads = @($o.threads | Where-Object { $_ })
      }
    })
}

# Cette methode permet d'inscrire la session Claude courante (ou le thread T3 donne) comme utilisatrice de la branche
# lorsque le script cree ou reutilise un worktree depuis Claude Code, ou quand /delegate a cree son thread.
function Register-Owner([string]$Thread) {
  $session = if ($Thread) { $null } else { $env:CLAUDE_CODE_SESSION_ID }
  if (-not ($session -or $Thread)) { return }
  New-Item -ItemType Directory -Force $worktrees | Out-Null
  # @() : PowerShell deroule le tableau renvoye, une seule entree reviendrait comme objet nu (sans +=).
  $owners = @(Get-Owners)
  $entry = $owners | Where-Object { $_.branch -eq $Branch } | Select-Object -First 1
  if (-not $entry) {
    $entry = [pscustomobject]@{ branch = $Branch; sessions = @(); threads = @() }
    $owners += $entry
  }
  $t = $Thread
  if ($session) {
    if ($session -notin $entry.sessions) { $entry.sessions = @($entry.sessions) + $session }
    # Le thread T3 (stable meme apres /clear) ; vide si la session ne tourne pas dans T3.
    $t = Invoke-T3Threads thread-of $session
  }
  if ($t -and $t -notin $entry.threads) { $entry.threads = @($entry.threads) + $t }
  ConvertTo-Json @($owners) -Depth 4 | Set-Content $ownersFile
}

# Cette methode permet de retirer la branche du registre lorsque son worktree vient d'etre supprime.
function Unregister-Owner {
  if (-not (Test-Path $ownersFile)) { return }
  $owners = @(Get-Owners | Where-Object { $_.branch -ne $Branch })
  ConvertTo-Json @($owners) -Depth 4 | Set-Content $ownersFile
}

# Cette methode permet de savoir si une ref git existe dans le depot principal.
function Test-Ref([string]$Ref) {
  git -C $root show-ref --verify --quiet $Ref
  return ($LASTEXITCODE -eq 0)
}

# Cette methode permet de savoir si le dossier est un worktree enregistre du depot (et pas un reliquat).
function Test-WorktreeRegistered {
  $target = (Resolve-Path $dir).Path -replace '\\', '/'
  [bool](git -C $root worktree list --porcelain | Where-Object { $_ -eq "worktree $target" })
}

# Cette methode permet de savoir si un port local est deja ecoute par un processus.
function Test-PortBusy([int]$Port) {
  [bool](Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue)
}

# Cette methode permet de savoir si le serveur Rojo lance pour ce worktree (pid enregistre) tourne encore.
function Test-RojoRunning {
  (Test-Path $pidFile) -and [bool](Get-Process -Id ([int](Get-Content $pidFile)) -ErrorAction SilentlyContinue)
}

# Cette methode permet de renvoyer le code HTTP d'une URL, ou $null si rien ne repond.
function Get-UrlCode([string]$Url) {
  try { return (Invoke-WebRequest -Uri $Url -TimeoutSec 3 -SkipHttpErrorCheck).StatusCode } catch { return $null }
}

# Cette methode permet d'attendre que Rojo reponde 200 sur /api/rojo lorsqu'il demarre ; s'arrete apres 30 s,
# ou des que son processus est mort. Renvoie le dernier code.
function Wait-Rojo([string]$Url) {
  $code = $null
  for ($i = 0; $i -lt 30; $i++) {
    $code = Get-UrlCode $Url
    if ($code -eq 200) { break }
    if (-not (Test-RojoRunning)) { break }
    Start-Sleep -Seconds 1
  }
  return $code
}

# Cette methode permet d'arreter le Rojo du worktree : arbre du pid enregistre, puis tout processus rojo qui ecoute
# encore sur le port du slot. Renvoie $true si quelque chose a ete arrete.
function Stop-Rojo([int]$Port) {
  $stopped = $false
  if (Test-Path $pidFile) {
    $rojoPid = [int](Get-Content $pidFile)
    if (Get-Process -Id $rojoPid -ErrorAction SilentlyContinue) { taskkill /PID $rojoPid /T /F *> $null; $stopped = $true }
    Remove-Item $pidFile
  }
  if ($Port -gt 0) {
    $listeners = @(Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue |
        Select-Object -ExpandProperty OwningProcess -Unique)
    foreach ($p in $listeners) {
      if ((Get-Process -Id $p -ErrorAction SilentlyContinue).ProcessName -eq 'rojo') { taskkill /PID $p /T /F *> $null; $stopped = $true }
    }
  }
  return $stopped
}

$studioLock = Join-Path $runDir 'studio.lock'

# Cette methode permet de lire le verrou Studio (branche, port, depuis) lorsqu'on veut savoir qui utilise Studio ; $null si libre.
function Get-StudioLock {
  if (-not (Test-Path $studioLock)) { return $null }
  try { return Get-Content $studioLock -Raw | ConvertFrom-Json } catch { return $null }
}

# Cette methode permet de savoir si une session Claude a ecrit son transcript depuis moins de 30 min, lorsqu'il faut dire
# si la session qui a pris le verrou Studio travaille encore (meme logique que game-worktree-cleanup.ps1).
function Test-RecentSession([string]$SessionId) {
  $claudeDir = if ($env:CLAUDE_CONFIG_DIR) { $env:CLAUDE_CONFIG_DIR } else { Join-Path $HOME '.claude' }
  $limit = (Get-Date).AddMinutes(-30)
  [bool](Get-ChildItem (Join-Path $claudeDir "projects\*\$SessionId.jsonl") -File -ErrorAction SilentlyContinue |
    Where-Object { $_.LastWriteTime -gt $limit })
}

# Cette methode permet de savoir si une des sessions qui ont pris le verrou Studio pour sa branche travaille encore (thread
# T3 actif, ou transcript recent si T3 la montre au repos entre deux runs), lorsqu'une autre branche demande Studio.
function Test-StudioHolderActive($Lock) {
  $sessions = @($Lock.sessions | Where-Object { $_ })
  if (@($sessions | Where-Object { Test-RecentSession $_ })) { return $true }
  $threads = @(@($Lock.threads) + @(foreach ($s in $sessions) { Invoke-T3Threads thread-of $s }) | Where-Object { $_ } | Select-Object -Unique)
  if (-not $threads) { return $false }
  # Statut illisible (Python absent, base verrouillee) : detenteur considere actif, comme au nettoyage.
  $raw = Invoke-T3Threads status @threads
  $states = if ($raw) { $raw | ConvertFrom-Json }
  return [bool](-not $states -or @($threads | Where-Object { $states.$_ -eq 'active' }))
}

# Cette methode permet de dire pourquoi le detenteur du verrou Studio ne l'utilise plus (worktree supprime, Rojo arrete,
# threads T3 tous termines) lorsqu'une autre branche le demande ; renvoie $null si le detenteur est encore actif.
function Get-StudioLockStaleReason($Lock) {
  $holderSlug = $Lock.branch -replace '[^A-Za-z0-9._-]', '-'
  if (-not (Test-Path (Join-Path $worktrees "game-$holderSlug"))) { return 'worktree supprime' }
  # La session qui demande Studio est seule a tenir le verrou (pour une autre branche) : elle le deplace.
  $holders = @($Lock.sessions | Where-Object { $_ })
  if ($env:CLAUDE_CODE_SESSION_ID -and $holders -and -not @($holders | Where-Object { $_ -ne $env:CLAUDE_CODE_SESSION_ID })) {
    return 'meme session'
  }
  $holderPid = Join-Path $runDir "$holderSlug.pid"
  if (-not ((Test-Path $holderPid) -and (Get-Process -Id ([int](Get-Content $holderPid)) -ErrorAction SilentlyContinue))) {
    return 'Rojo arrete'
  }
  # Session qui a pris le verrou encore au travail, inscrite ou non au registre : verrou garde.
  if (Test-StudioHolderActive $Lock) { return $null }
  $entry = Get-Owners | Where-Object { $_.branch -eq $Lock.branch } | Select-Object -First 1
  $threads = @($entry.threads | Where-Object { $_ })
  if ($threads) {
    $raw = Invoke-T3Threads status @threads
    $states = if ($raw) { $raw | ConvertFrom-Json }
    if ($states -and -not @($threads | Where-Object { $states.$_ -eq 'active' })) { return 'threads T3 termines' }
  }
  return $null
}

# Cette methode permet de lister les ports Rojo (checkout principal et worktrees) auxquels Studio est connecte en ce moment,
# lorsqu'il faut dire a l'agent ou a l'utilisateur s'il doit faire Disconnect avant de se connecter ailleurs.
function Get-StudioConnectedPorts {
  $ports = @($basePort) + @(Get-ChildItem -Path $runDir -Filter '*.port' -File -ErrorAction SilentlyContinue |
      ForEach-Object { [int](Get-Content $_.FullName) })
  @(Get-NetTCPConnection -State Established -ErrorAction SilentlyContinue |
      Where-Object { $_.LocalPort -in $ports } | Select-Object -ExpandProperty LocalPort -Unique | Sort-Object)
}

# Cette methode permet de decrire en une ligne le detenteur du verrou Studio lorsqu'on l'affiche.
function Format-StudioLock($Lock) { "'$($Lock.branch)' (port $($Lock.port), depuis $($Lock.since))" }

# Cette methode permet d'executer une action sur le verrou Studio sous un mutex systeme, lorsque deux agents le demandent en meme temps.
function Invoke-StudioLocked([scriptblock]$Action) {
  $m = New-Object System.Threading.Mutex($false, 'Local\game-studio-lock')
  [void]$m.WaitOne()
  try { & $Action } finally { $m.ReleaseMutex() }
}

$studioTarget = Join-Path $runDir 'studio.target'
$studioStateFile = Join-Path $runDir 'studio.status'
# Serveur de commande du plugin, commun aux projets du poste : il ne donne a chaque place que la cible du projet qui l'a
# declaree. Installe par CSGO_surf_combat (tools\rojo-plugin). ROJO_AUTOCONNECT_DIR : autre dossier (tests).
$controlDir = if ($env:ROJO_AUTOCONNECT_DIR) { $env:ROJO_AUTOCONNECT_DIR } else { Join-Path $env:LOCALAPPDATA 'RojoAutoconnect' }
$controlUrl = 'http://127.0.0.1:34870/health'
# Place « jeu incrementiel » : aucune autre place ne suit les cibles de ce script.
$placeId = '131145369943400'

# Cette methode permet d'inscrire le jeu dans le registre du serveur de commande lorsqu'une cible est publiee, par
# fichier temporaire puis remplacement, pour que le serveur ne lise jamais une inscription a moitie ecrite.
function Register-AutoconnectProject {
  $projects = Join-Path $controlDir 'projects'
  New-Item -ItemType Directory -Force $projects | Out-Null
  $entry = [pscustomobject]@{ name = 'gribouillis'; placeIds = @($placeId); mainPort = $basePort; target = $studioTarget; status = $studioStateFile }
  $file = Join-Path $projects 'gribouillis.json'
  [IO.File]::WriteAllText("$file.tmp", ($entry | ConvertTo-Json -Compress), [Text.UTF8Encoding]::new($false))
  for ($i = 0; $i -lt 10; $i++) {
    try { Move-Item -Force "$file.tmp" $file; return } catch { Start-Sleep -Milliseconds 100 }
  }
  Write-Warning "Inscription $file non mise a jour (fichier occupe)."
}

# Cette methode permet de savoir si le serveur de commande repond dans une version compatible (rojo-control 3 ou plus).
function Test-RojoControl {
  try { $health = (Invoke-WebRequest $controlUrl -TimeoutSec 3).Content } catch { return $false }
  return ("$health" -match '^rojo-control (\d+)$' -and [int]$Matches[1] -ge 3)
}

# Cette methode permet de demarrer la copie commune du serveur de commande lorsqu'il ne repond pas (poste redemarre),
# sans jamais arreter un processus existant ; renvoie $false si la connexion automatique est indisponible.
function Start-RojoControl {
  $server = Join-Path $controlDir 'control-server.luau'
  if (-not (Test-Path $server)) { return $false }
  # Mutex commun a tous les projets : un seul d'entre eux demarre le serveur.
  $m = New-Object System.Threading.Mutex($false, 'Local\rojo-autoconnect-control')
  $owned = $false
  try {
    try { $owned = $m.WaitOne(60000) } catch [System.Threading.AbandonedMutexException] { $owned = $true }
    if (-not $owned) { return $false }
    if (Test-RojoControl) { return $true }
    $lune = (Get-Command lune -ErrorAction SilentlyContinue).Source
    if (-not $lune -or (Test-PortBusy 34870)) { return $false }
    # Chemins entre apostrophes dans -Command : une apostrophe du chemin y est doublee.
    $q = { param($s) "'" + ($s -replace "'", "''") + "'" }
    $command = "& $(& $q $lune) run $(& $q $server) $(& $q $controlDir) *>$(& $q (Join-Path $controlDir 'control.log'))"
    # Dossier de travail = checkout principal (rokit.toml pour lune), pas un worktree que le serveur bloquerait.
    $proc = Start-Process -FilePath (Get-Command pwsh).Source -WorkingDirectory $root -WindowStyle Hidden -PassThru `
      -ArgumentList '-NoProfile', '-NonInteractive', '-Command', $command
    Set-Content -Path (Join-Path $controlDir 'control.pid') -Value $proc.Id
    for ($i = 0; $i -lt 40; $i++) {
      if (Test-RojoControl) { return $true }
      Start-Sleep -Milliseconds 500
    }
    return $false
  } finally {
    if ($owned) { $m.ReleaseMutex() }
    $m.Dispose()
  }
}

# Cette methode permet de publier le port Rojo que la place doit suivre lorsque le verrou change de main ('' = deconnecter).
# Renvoie la revision publiee, ou $null si la connexion automatique est indisponible.
function Set-StudioTarget([string]$Port) {
  New-Item -ItemType Directory -Force $runDir | Out-Null
  $rev = [string](Get-Date).Ticks
  [pscustomobject]@{ port = $Port; rev = $rev } | ConvertTo-Json -Compress | Set-Content $studioTarget
  # Sans serveur de commande installe sur le poste, rien a inscrire : connexion a la main.
  if (-not (Test-Path (Join-Path $controlDir 'control-server.luau'))) { return $null }
  Register-AutoconnectProject
  if (Start-RojoControl) { return $rev }
  return $null
}

# Cette methode permet d'attendre que le plugin signale sa connexion a cette cible lorsque Studio vient d'etre reserve ;
# renvoie $false apres le delai (plugin absent, Studio ferme ou en Play).
function Wait-StudioConnected([string]$Rev, [int]$Port, [int]$Seconds = 15) {
  for ($i = 0; $i -lt $Seconds; $i++) {
    $s = try { Get-Content $studioStateFile -Raw -ErrorAction Stop | ConvertFrom-Json } catch { $null }
    if ($s -and $s.rev -eq $Rev -and $s.state -eq 'connected' -and $s.port -eq "$Port") { return $true }
    Start-Sleep -Seconds 1
  }
  return $false
}

# Cette methode permet de liberer le verrou Studio lorsqu'il est tenu par la branche courante (fin de verification, -Stop,
# -Remove) ; la place est alors renvoyee sur le checkout principal s'il sert, sinon deconnectee.
function Release-StudioLock {
  Invoke-StudioLocked {
    $lock = Get-StudioLock
    if ($lock -and $lock.branch -eq $Branch) {
      Remove-Item -Force $studioLock
      $mainUp = (Get-UrlCode "http://localhost:$basePort/api/rojo") -eq 200
      [void](Set-StudioTarget $(if ($mainUp) { "$basePort" } else { '' }))
      return $true
    }
    return $false
  }
}

$exists = Test-Path $dir
$currentPort = if (Test-Path $portFile) { [int](Get-Content $portFile) } else { 0 }

if ($StudioStatus) {
  $lock = Get-StudioLock
  Write-Host $(if ($lock) { "Studio reserve par $(Format-StudioLock $lock)." } else { 'Studio libre.' })
  $conn = Get-StudioConnectedPorts
  Write-Host $(if ($conn) { "Studio connecte au(x) port(s) Rojo : $($conn -join ', ')." } else { "Studio n'est connecte a aucun serveur Rojo." })
  return
}

if ($ReleaseStudio) {
  Write-Host $(if (Release-StudioLock) { "Studio libere par '$Branch'." } else { "Studio n'etait pas reserve par '$Branch'." })
  return
}

if ($AcquireStudio) {
  # Sans Rojo, le verrou serait aussitot considere comme abandonne (et Studio n'aurait rien a suivre).
  if (-not (Test-RojoRunning)) { throw "Rojo ne tourne pas pour '$Branch' : lancer d'abord .\scripts\game-worktree.ps1 $Branch." }
  $deadline = (Get-Date).AddMinutes($WaitStudio)
  # Detenteur retenu dans le verrou, inscrit ou non au registre (relecteur, thread lance dans un worktree existant) :
  # le nettoyage et les autres branches le laissent tranquille tant qu'il travaille.
  $holderSession = $env:CLAUDE_CODE_SESSION_ID
  $holderThread = if ($holderSession) { Invoke-T3Threads thread-of $holderSession }
  while ($true) {
    $result = Invoke-StudioLocked {
      $lock = Get-StudioLock
      $taken = $null
      if ($lock -and $lock.branch -ne $Branch) {
        $stale = Get-StudioLockStaleReason $lock
        if (-not $stale) { return @{ ok = $false; lock = $lock } }
        $taken = "verrou de $(Format-StudioLock $lock) repris ($stale)"
      }
      New-Item -ItemType Directory -Force $runDir | Out-Null
      $same = $lock -and $lock.branch -eq $Branch
      $since = if ($same) { $lock.since } else { Get-Date -Format 'yyyy-MM-dd HH:mm' }
      # Meme branche : les sessions qui tenaient deja le verrou restent detentrices (delegue et relecteur ensemble).
      $sessions = @(@(if ($same) { $lock.sessions }) + @($holderSession) | Where-Object { $_ } | Select-Object -Unique)
      $threads = @(@(if ($same) { $lock.threads }) + @($holderThread) | Where-Object { $_ } | Select-Object -Unique)
      [pscustomobject]@{ branch = $Branch; port = $currentPort; since = $since; sessions = $sessions; threads = $threads } |
        ConvertTo-Json | Set-Content $studioLock
      $rev = Set-StudioTarget "$currentPort"
      return @{ ok = $true; taken = $taken; rev = $rev }
    }
    if ($result.ok) { break }
    if ((Get-Date) -ge $deadline) {
      Write-Host "Studio occupe par $(Format-StudioLock $result.lock)."
      Write-Host "Continuer le travail sans Studio, puis relancer avec -AcquireStudio (ou -WaitStudio <minutes> pour attendre)."
      exit 2
    }
    Start-Sleep -Seconds 15
  }
  if ($result.taken) { Write-Host "Note : $($result.taken)." }
  Write-Host "Studio reserve pour '$Branch' (port $currentPort). Liberer des la verification finie : -ReleaseStudio."
  if ($result.rev -and (Wait-StudioConnected $result.rev $currentPort)) {
    Write-Host "Studio connecte au port $currentPort (connexion automatique)."
  } else {
    $conn = Get-StudioConnectedPorts
    Write-Host "Studio ne s'est pas connecte seul (plugin absent, place fermee ou en Play)."
    $from = if ($conn) { "Disconnect dans le plugin Rojo (connecte au port $($conn -join ', ')), puis " } else { '' }
    Write-Host "Connexion (mode Edit, pas en Play) : $($from)plugin Rojo > port $currentPort > Connect."
  }
  return
}

if ($RegisterThread) {
  Register-Owner $RegisterThread
  Write-Host "Thread $RegisterThread inscrit pour le nettoyage de '$Branch'."
  return
}

if ($Stop -or $Remove) {
  $s = Stop-Rojo $currentPort
  Write-Host $(if ($s) { "Rojo arrete (port $currentPort)." } else { "Aucun Rojo en cours pour '$Branch'." })
  if (Release-StudioLock) { Write-Host "Studio libere par '$Branch'." }
  if ($Stop) { return }
}

if ($Remove) {
  if ($exists) {
    if (Test-WorktreeRegistered) {
      if (git -C $dir status --porcelain) { throw "Modifications non commitees dans $dir : commiter ou annuler avant -Remove." }
      git -C $root worktree remove --force $dir
      if ($LASTEXITCODE -ne 0) { throw "Suppression echouee : fermer les terminaux ouverts dans $dir (y compris le repertoire courant d'une session Claude), puis relancer -Remove." }
    } elseif (-not (Get-ChildItem -Path $dir -Recurse -File -Force)) {
      # Reliquat d'un -Remove interrompu : git a deja desinscrit le worktree, il ne reste que des dossiers vides.
      Remove-Item -Recurse -Force $dir -Confirm:$false
    } else {
      throw "$dir n'est pas un worktree git mais contient des fichiers : a verifier et supprimer a la main."
    }
  }
  Remove-Item -Force -ErrorAction SilentlyContinue $portFile, $logFile
  Unregister-Owner
  Write-Host $(if ($exists) { "Worktree supprime (branche '$Branch' conservee)." } else { "Rien a supprimer : pas de worktree $dir." })
  return
}

# Verification du dossier existant avant toute action : reutilise s'il est sur la bonne branche, sinon on bloque.
if ($exists) {
  if (-not (Test-WorktreeRegistered)) { throw "$dir existe mais n'est pas un worktree du depot (reliquat ? -Remove puis relancer)." }
  $current = git -C $dir branch --show-current
  if ($current -ne $Branch) { throw "$dir est sur '$current' au lieu de '$Branch'." }
}
# Inscription apres la verification : un echec ne laisse pas d'entree orpheline dans le registre.
if (-not $NoRegister) { Register-Owner }

# Choix du slot : celui deja attribue au worktree, sinon le premier numero >= 1 libre (ports des autres worktrees et ports reellement libres).
if ($Slot -le 0 -and $currentPort -gt 0) { $Slot = $currentPort - $basePort }
if ($Slot -le 0) {
  $used = @(Get-ChildItem -Path $runDir -Filter '*.port' -File -ErrorAction SilentlyContinue | ForEach-Object { [int](Get-Content $_.FullName) })
  $Slot = 1
  while (($used -contains ($basePort + $Slot)) -or (Test-PortBusy ($basePort + $Slot))) { $Slot++ }
}
$port = $basePort + $Slot
New-Item -ItemType Directory -Force $runDir | Out-Null
Set-Content -Path $portFile -Value $port

if (-not $exists) {
  $hasOrigin = (git -C $root remote) -contains 'origin'
  if ($hasOrigin) { git -C $root fetch origin --quiet }
  # Branche existante (locale ou origin) : on la reprend ; sinon creee depuis la base (origin si present).
  if (Test-Ref "refs/heads/$Branch") {
    git -C $root worktree add $dir $Branch
  } elseif ($hasOrigin -and (Test-Ref "refs/remotes/origin/$Branch")) {
    git -C $root worktree add --track -b $Branch $dir "origin/$Branch"
  } else {
    # Base locale en avance sur origin (commits pas encore pousses) : on part de la locale pour ne pas les perdre de vue.
    $start = $Base
    if ($hasOrigin -and (Test-Ref "refs/remotes/origin/$Base")) {
      git -C $root merge-base --is-ancestor "origin/$Base" $Base 2>$null
      $localAhead = ($LASTEXITCODE -eq 0) -and ((git -C $root rev-parse $Base) -ne (git -C $root rev-parse "origin/$Base"))
      if ($localAhead) { Write-Warning "'$Base' local est en avance sur origin/$Base : branche creee depuis le local (penser a pousser $Base)." }
      else { $start = "origin/$Base" }
    }
    git -C $root worktree add -b $Branch $dir $start
  }
  if ($LASTEXITCODE -ne 0) { throw "git worktree add a echoue" }
}
Set-AgentSettings

$rojoCode = $null
if (-not $NoUp) {
  if (-not (Test-RojoRunning)) {
    if (Test-PortBusy $port) { throw "Port $port deja pris par un autre processus : liberer le port ou relancer avec -Slot <autre>." }
    $rojo = (Get-Command rojo -ErrorAction SilentlyContinue).Source
    if (-not $rojo) { throw "rojo introuvable : lancer ``rokit install`` dans $root." }
    $proc = Start-Process -FilePath (Get-Command pwsh).Source -WorkingDirectory $dir -WindowStyle Hidden -PassThru `
      -ArgumentList '-NoProfile', '-NonInteractive', '-Command', "& '$rojo' serve default.project.json --port $port *> '$logFile'"
    Set-Content -Path $pidFile -Value $proc.Id
  }
  $rojoCode = Wait-Rojo "http://localhost:$port/api/rojo"
}

Write-Host ""
Write-Host "Worktree '$Branch' : $dir (slot $Slot)"
# Cette methode permet de formater l'etat du serveur pour le resume ([OK (200)] attendu par les briefs /delegate).
function Format-State($Code) { if ($NoUp) { '' } elseif ($Code -eq 200) { '  [OK (200)]' } else { "  [NE REPOND PAS$(if ($Code) { " ($Code)" })]" } }
Write-Host "  rojo : http://localhost:$port$(Format-State $rojoCode)"
if ($NoUp) { Write-Host "Rojo non demarre (-NoUp) : relancer sans -NoUp pour le demarrer."; return }
Write-Host "  journal : $logFile"
Write-Host "  Studio : -AcquireStudio le reserve et connecte la place du jeu (sinon plugin Rojo > port $port > Connect, mode Edit)."
if ($rojoCode -ne 200) { throw "Rojo ne repond pas sur le port $port : voir $logFile." }
