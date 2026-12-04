# ============================================================
# Tools toolbox - SHARED CONTRACT (v2 rewrite)
# ============================================================
# Dot-source this file from each tool BEFORE using any function:
#   . (Join-Path $PSScriptRoot '..\_shared\Contract.ps1')   <-- ASCII alias
#   Init-ToolboxPaths $PSScriptRoot
#
# Design rules:
#   - Source is pure ASCII. Chinese literals are built from [char] codes.
#   - ONE format per shared file. No per-tool compatibility shims.
#   - All decision helpers are pure functions (no hidden $script: state,
#     except the path globals set by Init-ToolboxPaths).
#
# Shared data formats (the ONLY formats; all tools read/write these):
#   tombstone.json : array of {Type,Name,Data,Key,Path,Time}
#                    Type in {SVC,DRV,TASK,RUN}; Key = bare identifier;
#                    Path = ImagePath (may be empty for TASK/RUN)
#   rules\*.json   : {Name,Recorded,Svc[{Name,Path}],Drv[{Name,Path}],
#                     Task[string],Run[{Key,Value}],Shell[{Path,Name}],Dirs[string]}
#   guard_baseline : {Time,Svc[{N,P}],Drv[{N,P}],Task[string],Run[{K,V}]}
# ============================================================

# NOTE: do NOT set a global $ErrorActionPreference here. This file is dot-sourced into
# long-running UI tools; a global 'Stop' turns harmless probe failures into unhandled
# exceptions. Critical writes use explicit -ErrorAction Stop locally instead.

# Chinese directory names (kept as char codes so this file stays ASCII)
$script:_CN_RULES = ([char]0x89C4 + [char]0x5219 + [char]0x5E93)   # rules
$script:_CN_LOG   = ([char]0x65E5 + [char]0x5FD7)                   # log

# Run registry keys - ONE definition shared by both tools. SoftwareManager used to keep
# a local $runKeys inside Scan-All, invisible in the button handler -> RUN never deleted.
$script:RunKeys = @(
  'HKLM:\Software\Microsoft\Windows\CurrentVersion\Run',
  'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run',
  'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Run'
)
function Get-RunKeys { return @($script:RunKeys) }

function Init-ToolboxPaths([string]$callerScriptRoot) {
  $script:ToolsRoot    = Split-Path -Parent $callerScriptRoot
  # Join-Path throws "drive not found" when the path sits on a missing drive (an
  # unplugged USB stick or a dropped network share). Startup must survive that and
  # fall back, so build the paths with pure string concatenation instead.
  $script:RuleDir      = [IO.Path]::Combine($script:ToolsRoot, $script:_CN_RULES)
  $script:TombstonePath= [IO.Path]::Combine($script:ToolsRoot, 'tombstone.json')
  $script:BaselinePath = [IO.Path]::Combine($script:ToolsRoot, 'guard_baseline.json')
  $script:ToolLogDir   = [IO.Path]::Combine($callerScriptRoot, $script:_CN_LOG)
  # The toolbox may sit in a read-only place (Program Files, a locked USB stick,
  # a network share). Writing there fails with "access denied"; instead of dying
  # on startup, fall back to %LOCALAPPDATA%\ToolboxData. Both tools compute the
  # same fallback, so the shared tombstone/rules keep working.
  $writable = $true
  foreach ($d in @($script:ToolLogDir, $script:RuleDir)) {
    try {
      if (-not (Test-Path -LiteralPath $d)) { New-Item -ItemType Directory -Force -Path $d -ErrorAction Stop | Out-Null }
      $probe = [IO.Path]::Combine($d, '.wtest_' + $PID)
      [IO.File]::WriteAllText($probe, 'x')
      Remove-Item -LiteralPath $probe -Force -ErrorAction SilentlyContinue
    } catch { $writable = $false; break }
  }
  if (-not $writable) {
    $altBase = if ($env:LOCALAPPDATA) { $env:LOCALAPPDATA } else { $env:TEMP }
    $altRoot = [IO.Path]::Combine($altBase, 'ToolboxData')
    $script:ToolsRoot    = $altRoot
    $script:RuleDir      = [IO.Path]::Combine($altRoot, $script:_CN_RULES)
    $script:TombstonePath= [IO.Path]::Combine($altRoot, 'tombstone.json')
    $script:BaselinePath = [IO.Path]::Combine($altRoot, 'guard_baseline.json')
    $script:ToolLogDir   = [IO.Path]::Combine($altRoot, $script:_CN_LOG)
    foreach ($d in @($script:ToolLogDir, $script:RuleDir)) {
      try { if (-not (Test-Path -LiteralPath $d)) { New-Item -ItemType Directory -Force -Path $d | Out-Null } } catch {}
    }
  }
}

# ---------- generic helpers ----------

function CArray($v) {
  # PowerShell 5.1: a 1-element array can collapse to a scalar after JSON round-trip.
  if ($null -eq $v) { return @() }
  if ($v -is [array]) { return @($v) }
  return @($v)
}

function Write-JSON-Atomic([string]$path, $obj, [int]$depth = 6) {
  # temp file + atomic move: concurrent readers never see a half-written file
  $tmp = $path + '.tmp.' + $PID
  try {
    if ($null -eq $obj) { $json = '[]' }
    else {
      $json = $obj | ConvertTo-Json -Depth $depth
      if ([string]::IsNullOrWhiteSpace($json)) { $json = '[]' }
    }
    [IO.File]::WriteAllText($tmp, $json, (New-Object Text.UTF8Encoding($false)))
    Move-Item -LiteralPath $tmp -Destination $path -Force -ErrorAction Stop
    return $true
  } catch {
    if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
    throw
  }
}

function Read-JSON([string]$path) {
  if (-not (Test-Path -LiteralPath $path)) { return $null }
  try {
    $raw = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8)
    if ([string]::IsNullOrWhiteSpace($raw)) { return $null }
    return ($raw | ConvertFrom-Json)
  } catch { return $null }
}

function Clean-Display($s) {
  # Registry DisplayName can be "valid prefix + UTF-16 garbage". Cut at NUL/private-use/control.
  if (-not $s) { return '' }
  $s = [string]$s
  $cut = $s.Length
  for ($i = 0; $i -lt $s.Length; $i++) {
    $c = [int]$s[$i]
    if ($c -eq 0 -or ($c -ge 0xF000 -and $c -le 0xF0FF) -or $c -lt 32) { $cut = $i; break }
  }
  if ($cut -lt $s.Length) {
    $prefix = $s.Substring(0, $cut).Trim()
    if ($prefix.Length -ge 2) { return $prefix + ' ...' }
    return '...'
  }
  return $s
}

# ---------- path decision helpers (single source of truth) ----------

function Test-Under([string]$path, [string]$dir) {
  # boundary-aware: "C:\Program Files\7-Zip" is NOT under "...\7-ZipThemeManager"
  if ([string]::IsNullOrWhiteSpace($path) -or [string]::IsNullOrWhiteSpace($dir)) { return $false }
  $p = $path.TrimEnd([char]92)
  $d = $dir.TrimEnd([char]92)
  return ($p -eq $d) -or $p.StartsWith($d + '\', [StringComparison]::OrdinalIgnoreCase)
}

function Normalize-Dir($p) {
  # keep drive root "C:\" intact (TrimEnd would yield "C:" = drive-relative CWD)
  if ([string]::IsNullOrWhiteSpace($p)) { return $null }
  # cheap pre-check: reject paths on a missing drive before any provider call
  if ($p -match '^[A-Za-z]:\\') {
    $vol = $p.Substring(0, 2)
    if (-not (Test-Path -LiteralPath $vol)) { return $null }
  }
  try { $f = (Get-Item -LiteralPath $p.Trim() -Force -ErrorAction Stop).FullName }
  catch { return $null }
  $root = [IO.Path]::GetPathRoot($f)
  if ($root -eq $f) { return $root }
  return $f.TrimEnd([char]92)
}

function Get-ExePath($p) {
  # "C:\Program Files\Foo\svc.exe" -arg  ->  C:\Program Files\Foo\svc.exe
  if (-not $p) { return '' }
  $s = [string]$p
  if ($s -match '^\s*"([^"]+)"') { $s = $Matches[1] }
  # expand device/system prefixes BEFORE the generic exe matcher, which would
  # otherwise swallow "\SystemRoot\..." as one big path token.
  if ($s -match '^\\SystemRoot\\(.*)$') { $s = Join-Path $env:WINDIR $Matches[1] }
  elseif ($s -match '^\\\?\?\^?([A-Za-z]:\\.*)$') { $s = $Matches[1] }
  if ($s -match '^(\S+?\.(exe|sys|dll))') { return $Matches[1] }
  return $s
}

function Is-SystemPath($path) {
  if (-not $path) { return $false }
  $s = Get-ExePath $path
  if (-not $s) { return $false }
  # A relative ImagePath like "System32\drivers\ACPI.sys" is the NORM for 400+ drivers
  # on a real machine (123 of them are Boot/System start). Resolve it against
  # %SystemRoot% first - otherwise those drivers look like third-party software
  # and become disable-able, which can make Windows unbootable.
  if ($s -notmatch '^[A-Za-z]:\\' -and $s -notmatch '^\\\\') {
    $s = Join-Path $env:WINDIR $s
  }
  $sys = @(
    (Join-Path $env:WINDIR 'System32'),
    (Join-Path $env:WINDIR 'SysWOW64'),
    $env:WINDIR,
    (Join-Path $env:WINDIR 'WinSxS'),
    (Join-Path $env:ProgramData 'Microsoft')
  )
  foreach ($d in $sys) {
    if ($d -and (Test-Under $s $d)) { return $true }
  }
  return $false
}

function Test-DangerousSource([string]$path) {
  # true for drive roots and any system directory (including children).
  # FAIL-CLOSED on the obvious ones: the string checks below run even when the path
  # does not exist, so "I cannot see it" never means "it is safe to delete".
  if (-not $path) { return $true }
  $raw = ([string]$path).Trim()
  if ($raw -match '^\\\\\?\\') { $raw = $raw.Substring(4) }
  $raw = $raw -replace '/', '\'
  if (-not $raw) { return $true }
  # UNC / device paths are never valid deletion targets for this toolbox
  if ($raw -match '^\\\\') { return $true }
  # only absolute filesystem paths are deletable; a PID, a registry path or a
  # relative string must be treated as dangerous (fail-closed) instead of throwing
  if ($raw -notmatch '^[A-Za-z]:\\') { return $true }
  # any drive root, with or without trailing backslash
  if ($raw -match '^[A-Za-z]:\\?$') { return $true }
  # segment-level guard on EVERY drive, existence-independent.
  # ProgramData is handled separately: its ROOT and a few OS-owned subfolders are
  # protected, but "C:\ProgramData\<app>" is exactly the leftover this tool cleans.
  if ($raw -match '(?i)^[A-Za-z]:\\(Program Files|Program Files \(x86\)|Windows|Windows\.old|\$Recycle\.Bin|System Volume Information|Recovery|Boot|EFI|PerfLogs|Config\.Msi|\$WinREAgent|\$SysReset|MSOCache)(\\|$)') { return $true }
  if ($raw -match '(?i)^[A-Za-z]:\\ProgramData(\\)?$') { return $true }
  if ($raw -match '(?i)^[A-Za-z]:\\ProgramData\\(Microsoft|Packages|USOShared|USOPrivate|Windows Defender|Windows|System32|Desktop\.ini)(\\|$)') { return $true }
  # user area, existence-independent: C:\Users\<anyone> and its first level
  # (Desktop/Documents/Downloads/AppData) are never valid delete targets, even for
  # an account that does not exist right now.
  $upRaw = [Environment]::GetFolderPath('UserProfile')
  if ($upRaw) {
    $urRaw = (Split-Path -Parent $upRaw).TrimEnd([char]92)
    if ($urRaw -and $raw.StartsWith($urRaw + '\', [StringComparison]::OrdinalIgnoreCase)) {
      $relRaw = $raw.Substring($urRaw.Length + 1)
      $segsRaw = @($relRaw.Split([char]92) | Where-Object { $_ })
      if ($segsRaw.Count -ge 1 -and $segsRaw.Count -le 2) { return $true }
    }
  }
  $it = Get-Item -LiteralPath $path -Force -ErrorAction SilentlyContinue
  if (-not $it) { return $false }
  $p = $it.FullName
  if ([IO.Path]::GetPathRoot($p) -eq $p) { return $true }
  $p = $p.TrimEnd([char]92)
  $sys = @(
    $env:WINDIR,
    (Join-Path $env:WINDIR 'System32'),
    (Join-Path $env:WINDIR 'SysWOW64'),
    (Join-Path $env:WINDIR 'WinSxS'),
    $env:ProgramFiles,
    ${env:ProgramFiles(x86)}
  )
  foreach ($s in $sys) {
    if (-not $s) { continue }
    $ss = ([string]$s).TrimEnd([char]92)
    if (($p -eq $ss) -or $p.StartsWith($ss + '\', [StringComparison]::OrdinalIgnoreCase)) { return $true }
  }
  # user profile area: protect the profile root and its FIRST-LEVEL folders
  # (Desktop/Documents/Downloads/AppData/...), but still allow deeper app folders
  # such as AppData\Local\SomeApp that cleanup legitimately targets.
  # The old list contained the whole UserProfile, which blocked every AppData path
  # and left the real deletion unguarded - protection and reality did not match.
  $up = [Environment]::GetFolderPath('UserProfile')
  if ($up) {
    $usersRoot = Split-Path -Parent $up
    if ($usersRoot) {
      $ur = $usersRoot.TrimEnd([char]92)
      if ($p -eq $ur) { return $true }
      if ($p.StartsWith($ur + '\', [StringComparison]::OrdinalIgnoreCase)) {
        $rel = $p.Substring($ur.Length + 1)
        $segs = @($rel.Split([char]92) | Where-Object { $_ })
        if ($segs.Count -ge 1) {
          if ($segs.Count -le 2) { return $true }   # C:\Users\Bob , C:\Users\Bob\Documents
        }
      }
    }
  }
  return $false
}

function Get-SteamLibraries {
  # returns all steam library roots (from registry + libraryfolders.vdf)
  $roots = @()
  foreach ($k in @('HKLM:\SOFTWARE\WOW6432Node\Valve\Steam','HKCU:\SOFTWARE\Valve\Steam','HKLM:\SOFTWARE\Valve\Steam')) {
    if (-not (Test-Path -LiteralPath $k)) { continue }
    $p = Get-ItemProperty -LiteralPath $k -ErrorAction SilentlyContinue
    if (-not $p) { continue }
    $cand = @()
    if ($p.InstallPath) { $cand += ([string]$p.InstallPath).TrimEnd([char]92) }
    if ($p.SteamPath)   { $cand += ([string]$p.SteamPath).TrimEnd([char]92) }
    foreach ($c in $cand) {
      if (-not $c) { continue }
      $n = Normalize-Dir $c
      if ($n -and (Test-Path -LiteralPath $n)) { $roots += $n }
    }
  }
  $extra = @()
  foreach ($r in $roots) {
    $vdf = Join-Path $r 'steamapps\libraryfolders.vdf'
    if (-not (Test-Path -LiteralPath $vdf)) { continue }
    $txt = [IO.File]::ReadAllText($vdf)
    foreach ($m in [regex]::Matches($txt, '"path"\s+"([^"]+)"')) {
      $lib = $m.Groups[1].Value.Replace('\\\\', '\')
      $n = Normalize-Dir $lib
      if ($n -and (Test-Path -LiteralPath $n)) { $extra += $n }
    }
  }
  return @($roots + $extra | Sort-Object -Unique)
}

function Resolve-SteamApp([string]$appId) {
  # Steam App <id> registry entries have no InstallLocation. Read appmanifest_<id>.acf
  # from every library to find installdir, then return <lib>\steamapps\common\<installdir>.
  if (-not $appId -or $appId -notmatch '^\d+$') { return @() }
  $out = @()
  foreach ($lib in (Get-SteamLibraries)) {
    $acf = Join-Path $lib ('steamapps\appmanifest_' + $appId + '.acf')
    if (-not (Test-Path -LiteralPath $acf)) { continue }
    $txt = [IO.File]::ReadAllText($acf)
    $m = [regex]::Match($txt, '"installdir"\s+"([^"]+)"')
    if (-not $m.Success) { continue }
    $dir = Join-Path $lib ('steamapps\common\' + $m.Groups[1].Value)
    if (Test-Path -LiteralPath $dir) { $out += $dir }
  }
  return @($out)
}

function Get-SteamInstalledApps {
  # enumerate every game that still has an appmanifest, whether or not it is registered
  # in Uninstall. Returns {AppId,Name,InstallDir,Dir,MissingManifest}.
  $out = @()
  foreach ($lib in (Get-SteamLibraries)) {
    $acfDir = Join-Path $lib 'steamapps'
    if (-not (Test-Path -LiteralPath $acfDir)) { continue }
    foreach ($f in (Get-ChildItem -LiteralPath $acfDir -Filter 'appmanifest_*.acf' -File -ErrorAction SilentlyContinue)) {
      $txt = [IO.File]::ReadAllText($f.FullName)
      $idM = [regex]::Match($f.Name, 'appmanifest_(\d+)\.acf')
      $nm = [regex]::Match($txt, '"name"\s+"([^"]+)"')
      $im = [regex]::Match($txt, '"installdir"\s+"([^"]+)"')
      if (-not $idM.Success -or -not $im.Success) { continue }
      $dir = Join-Path $acfDir ('common\' + $im.Groups[1].Value)
      $out += [PSCustomObject]@{
        AppId    = $idM.Groups[1].Value
        Name     = if ($nm.Success) { $nm.Groups[1].Value } else { $im.Groups[1].Value }
        InstallDir = $im.Groups[1].Value
        Dir      = $dir
        Exists   = (Test-Path -LiteralPath $dir)
      }
    }
  }
  return @($out)
}

function Get-SteamOrphanDirs($knownApps) {
  # Steam games whose manifest + registry entry are gone but folder remains.
  # Returns directories under steamapps\common with no matching registered app.
  $out = @()
  $known = @()
  foreach ($a in (CArray $knownApps)) {
    if ($a.Name) { $known += ([string]$a.Name).ToLowerInvariant() }
    if ($a.InstallDir) { $known += ([string]$a.InstallDir).ToLowerInvariant() }
    if ($a.Dir) { $known += [IO.Path]::GetFileName(([string]$a.Dir).TrimEnd([char]92)).ToLowerInvariant() }
  }
  foreach ($lib in (Get-SteamLibraries)) {
    $common = Join-Path $lib 'steamapps\common'
    if (-not (Test-Path -LiteralPath $common)) { continue }
    Get-ChildItem -LiteralPath $common -Directory -ErrorAction SilentlyContinue | ForEach-Object {
      $leaf = $_.Name.ToLowerInvariant()
      if ($known -notcontains $leaf) { $out += $_.FullName }
    }
  }
  return @($out)
}

function Measure-Tree([string]$p) {
  # count only real files (skip reparse points - matches robocopy /XJ)
  $f = @(Get-ChildItem -LiteralPath $p -Recurse -File -Force -ErrorAction SilentlyContinue |
          Where-Object { ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) -eq 0 })
  $sum = ($f | Measure-Object Length -Sum).Sum
  if ($null -eq $sum) { $sum = 0 }
  [PSCustomObject]@{ Files = $f.Count; Bytes = [int64]$sum }
}

function Remove-Tree-Safe([string]$root) {
  # delete a tree WITHOUT following any junction: unlink links, never recurse into them.
  # Never throws; caller must verify with Test-Path.
  if (-not (Test-Path -LiteralPath $root)) { return }
  $ri = Get-Item -LiteralPath $root -Force -ErrorAction SilentlyContinue
  if ($ri -and (($ri.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0)) {
    try { [IO.Directory]::Delete($root, $false) } catch {}
    return
  }
  $dirs = @(Get-ChildItem -LiteralPath $root -Recurse -Directory -Force -ErrorAction SilentlyContinue |
            Sort-Object { $_.FullName.Length } -Descending)
  foreach ($d in $dirs) {
    if (($d.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
      try { [IO.Directory]::Delete($d.FullName, $false) } catch {}
    }
  }
  $files = @(Get-ChildItem -LiteralPath $root -Recurse -File -Force -ErrorAction SilentlyContinue)
  foreach ($f in $files) {
    try {
      if (($f.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) { [IO.File]::Delete($f.FullName) }
      else { Remove-Item -LiteralPath $f.FullName -Force -ErrorAction SilentlyContinue }
    } catch {}
  }
  $dirs2 = @(Get-ChildItem -LiteralPath $root -Recurse -Directory -Force -ErrorAction SilentlyContinue |
             Sort-Object { $_.FullName.Length } -Descending)
  foreach ($d in $dirs2) {
    if (($d.Attributes -band [IO.FileAttributes]::ReparsePoint) -eq 0) {
      try { [IO.Directory]::Delete($d.FullName, $false) } catch {}
    }
  }
  try { [IO.Directory]::Delete($root, $false) } catch {}
}

# ---------- tombstone: the single reader/writer ----------

function Read-Tombstone {
  $j = Read-JSON $script:TombstonePath
  if ($null -eq $j) { return @() }
  return @(CArray $j)
}

function Tombstone-Key([string]$kind, [string]$key) {
  # normalize a snapshot key to the tombstone's bare identifier
  $k = [string]$key
  if ($kind -eq 'RUN' -and $k.Contains('|')) { $k = ($k -split '\|')[-1] }
  if ($kind -eq 'TASK' -and $k.StartsWith('\')) { $k = Split-Path -Leaf $k }
  return $k
}

function New-TombstoneEntry([string]$type, [string]$key, [string]$name, [string]$path) {
  $bare = Tombstone-Key $type $key
  [PSCustomObject]@{
    Type = $type
    Name = (Clean-Display $name)
    Data = $bare
    Key  = $bare
    Path = [string]$path
    Time = [DateTime]::Now.ToString('yyyy-MM-dd HH:mm:ss')
  }
}

function Write-TombstoneEntries($entries) {
  # merge into existing: keep only 4 valid types, dedupe by Type+Key, then atomic write
  $validTypes = @('SVC','DRV','TASK','RUN')
  $keep = @()
  foreach ($t in (Read-Tombstone)) {
    $tt = [string]$t.Type
    if ($tt -in $validTypes) { $keep += $t }
  }
  foreach ($e in (CArray $entries)) {
    if ($null -eq $e) { continue }
    $et = [string]$e.Type
    if ($et -notin $validTypes) { continue }
    $ek = [string]$e.Key
    $keep = @($keep | Where-Object { -not (([string]$_.Type -eq $et) -and ([string]$_.Key -eq $ek)) })
    $keep += $e
  }
  if ($keep.Count -eq 0) { $json = '[]' }
  elseif ($keep.Count -eq 1) { $json = '[' + ($keep[0] | ConvertTo-Json -Depth 4) + ']' }
  else { $json = $keep | ConvertTo-Json -Depth 4 }
  $tmp = $script:TombstonePath + '.tmp.' + $PID
  for ($i = 0; $i -lt 3; $i++) {
    try {
      [IO.File]::WriteAllText($tmp, $json, (New-Object Text.UTF8Encoding($false)))
      Move-Item -LiteralPath $tmp -Destination $script:TombstonePath -Force -ErrorAction Stop
      return $true
    } catch { Start-Sleep -Milliseconds 300 }
  }
  return $false
}

function Match-Tombstone($kind, [string]$name, [string]$path) {
  # returns the matched tombstone entry or $null; supports new Key/Path + legacy Name/Data.
  # Type MUST match: deleting a service FooSvc must never make an unrelated Run value
  # named FooSvc look like a "revived service" in the sentinel.
  $bare = Tombstone-Key $kind $name
  $kl = $bare.ToLowerInvariant()
  $pl = ([string]$path).ToLowerInvariant()
  foreach ($t in (Read-Tombstone)) {
    $tt = ([string]$t.Type).ToUpperInvariant()
    if ($tt -and $tt -ne ([string]$kind).ToUpperInvariant()) { continue }
    $tk = ''
    $tp = ''
    if ($t.PSObject.Properties['Key']) { $tk = ([string]$t.Key).ToLowerInvariant() }
    if ($t.PSObject.Properties['Path']) { $tp = ([string]$t.Path).ToLowerInvariant() }
    if ($tk -and $tk -eq $kl) { return $t }
    if ($tp -and $pl -and $tp -eq $pl) { return $t }
    $tn = ([string]$t.Name).ToLowerInvariant()
    if (-not $tk -and $tn -and ($tn -eq $kl -or $tn.StartsWith($kl + ' - '))) { return $t }
    $td = ([string]$t.Data).ToLowerInvariant()
    if (-not $tp -and $td -and $pl -and $td -eq $pl) { return $t }
  }
  return $null
}

function Clear-TombstoneFor($rule) {
  # A reinstall recorded into the rule library: drop the matching tombstones.
  # Keys are grouped BY TYPE: a Run value must never clear a same-named service tombstone.
  # Dirs are paths, not identifiers, so they only match a tombstone's Path field.
  $byType = @{ SVC=@(); DRV=@(); TASK=@(); RUN=@() }
  $dirs = @()
  foreach ($d in (CArray $rule.Dirs)) { if ($d) { $dirs += ([string]$d).ToLowerInvariant() } }
  foreach ($s in (CArray $rule.Svc)) { if ($s.Name) { $byType.SVC += ([string]$s.Name).ToLowerInvariant() } }
  foreach ($d in (CArray $rule.Drv)) { if ($d.Name) { $byType.DRV += ([string]$d.Name).ToLowerInvariant() } }
  foreach ($t in (CArray $rule.Task)) { if ($t) { $byType.TASK += (Tombstone-Key 'TASK' ([string]$t)).ToLowerInvariant() } }
  foreach ($r in (CArray $rule.Run)) {
    $k = if ($r.Key) { $r.Key } else { '' }
    if ($k) { $byType.RUN += (Tombstone-Key 'RUN' ([string]$k)).ToLowerInvariant() }
  }
  $kept = @()
  foreach ($t in (Read-Tombstone)) {
    $tt = ([string]$t.Type).ToUpperInvariant()
    if ($tt -notin @('SVC','DRV','TASK','RUN')) { $kept += $t; continue }
    $id = ([string]$t.Key).ToLowerInvariant()
    $nm = ([string]$t.Name).ToLowerInvariant()
    $dt = ([string]$t.Data).ToLowerInvariant()
    $tp = ([string]$t.Path).ToLowerInvariant()
    $hit = $false
    foreach ($k in $byType[$tt]) {
      if (-not $k) { continue }
      if ($k -eq $id -or $k -eq $nm -or $k -eq $dt) { $hit = $true; break }
    }
    # Dirs are absolute paths: only compare against the tombstone Path, never against an id
    if (-not $hit -and $tp) {
      foreach ($d in $dirs) { if ($d -eq $tp -or $tp.StartsWith($d + '\')) { $hit = $true; break } }
    }
    if (-not $hit) { $kept += $t }
  }
  $before = @(Read-Tombstone).Count
  if ($kept.Count -ne $before) {
    # write the filtered list DIRECTLY (Write-TombstoneEntries would merge old ones back in)
    $json = if ($kept.Count -eq 0) { '[]' }
            elseif ($kept.Count -eq 1) { '[' + ($kept[0] | ConvertTo-Json -Depth 4) + ']' }
            else { $kept | ConvertTo-Json -Depth 4 }
    $tmp = $script:TombstonePath + '.tmp.' + $PID
    [IO.File]::WriteAllText($tmp, $json, (New-Object Text.UTF8Encoding($false)))
    Move-Item -LiteralPath $tmp -Destination $script:TombstonePath -Force -ErrorAction Stop
  }
}

# ---------- rule library: the single reader/writer ----------

function Read-Rules {
  $out = @()
  if (-not (Test-Path -LiteralPath $script:RuleDir)) { return @($out) }
  foreach ($f in (Get-ChildItem -LiteralPath $script:RuleDir -Filter '*.json' -File -ErrorAction SilentlyContinue)) {
    $r = Read-JSON $f.FullName
    if ($null -eq $r) { continue }
    if ($r -is [array]) {
      foreach ($one in $r) { if ($one.Name) { $out += $one } }
      continue
    }
    if ($r.Name) { $out += $r }
  }
  return @($out)
}

function Read-RuleFiles {
  # returns [{Rule, File}] pairs
  $out = @()
  if (-not (Test-Path -LiteralPath $script:RuleDir)) { return @($out) }
  foreach ($f in (Get-ChildItem -LiteralPath $script:RuleDir -Filter '*.json' -File -ErrorAction SilentlyContinue)) {
    $r = Read-JSON $f.FullName
    if ($null -eq $r -or $r -is [array]) { continue }
    if ($r.Name) { $out += [PSCustomObject]@{ Rule = $r; File = $f.FullName } }
  }
  return @($out)
}

function New-Rule([string]$name, $d) {
  [PSCustomObject]@{
    Name     = (Clean-Display $name)
    Recorded = [DateTime]::Now.ToString('yyyy-MM-dd HH:mm:ss')
    Svc      = @(CArray $d.Svc)
    Drv      = @(CArray $d.Drv)
    Task     = @(CArray $d.Task)
    Run      = @(CArray $d.Run)
    Shell    = @(CArray $d.Shell)
    Dirs     = @(CArray $d.Dirs)
  }
}

function Save-Rule($rule) {
  $safe = ([string]$rule.Name -replace '[\\/:*?"<>|]', '_')
  $path = Join-Path $script:RuleDir ($safe + '.json')
  # A same-named rule already exists (reinstall of the same software). Merging is safer
  # than overwriting: silently replacing it would drop services/dirs recorded last time.
  if (Test-Path -LiteralPath $path) {
    $old = Read-JSON $path
    if ($null -ne $old -and $old.Name) {
      $d = [PSCustomObject]@{
        Svc = $rule.Svc; Drv = $rule.Drv; Task = $rule.Task
        Run = $rule.Run; Shell = $rule.Shell; Dirs = $rule.Dirs
      }
      Merge-Rule $old $d
      Write-JSON-Atomic $path $old 6
      Clear-TombstoneFor $old
      return $path
    }
  }
  Write-JSON-Atomic $path $rule 6
  Clear-TombstoneFor $rule
  return $path
}

function Merge-Rule($ownerRule, $d) {
  # append-only merge, then rewrite + clear tombstones
  foreach ($f in @('Svc','Drv','Task','Run','Shell','Dirs')) {
    if (-not $ownerRule.PSObject.Properties[$f]) {
      $ownerRule | Add-Member -NotePropertyName $f -NotePropertyValue @()
    }
  }
  foreach ($x in (CArray $d.Svc))  { if ($ownerRule.Svc.Name -notcontains $x.Name) { $ownerRule.Svc = @($ownerRule.Svc) + $x } }
  foreach ($x in (CArray $d.Drv))  { if ($ownerRule.Drv.Name -notcontains $x.Name) { $ownerRule.Drv = @($ownerRule.Drv) + $x } }
  foreach ($x in (CArray $d.Task)) { if ($ownerRule.Task -notcontains $x) { $ownerRule.Task = @($ownerRule.Task) + $x } }
  foreach ($x in (CArray $d.Run))  { if ($ownerRule.Run.Key -notcontains $x.Key) { $ownerRule.Run = @($ownerRule.Run) + $x } }
  foreach ($x in (CArray $d.Shell)){ if ($ownerRule.Shell.Path -notcontains $x.Path) { $ownerRule.Shell = @($ownerRule.Shell) + $x } }
  foreach ($x in (CArray $d.Dirs)) { if ($ownerRule.Dirs -notcontains $x) { $ownerRule.Dirs = @($ownerRule.Dirs) + $x } }
  return $ownerRule
}

# ---------- security policy (auto actions OFF by default) ----------

$script:POLICY = [PSCustomObject]@{
  AutoDisableShell  = $false   # do not auto-rename new context-menu keys
  AutoKillGuardian  = $false   # do not auto-kill detected guardian processes
  AutoMergeRule     = $false   # do not silently merge into an existing rule
  ShowRecommend     = $true    # still SHOW recommendation + trace info
}

function Get-Policy([string]$name) {
  if ($script:POLICY.PSObject.Properties[$name]) { return [bool]$script:POLICY.$name }
  return $false
}
