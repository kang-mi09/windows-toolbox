# ============================================================
# FULL REGRESSION SELF-TEST  -  run after ANY code change
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File <this file>
# (path is derived from $PSScriptRoot at runtime, so the toolbox can live anywhere)
# Tests the REAL scripts (function bodies + inline texts + UI init) with the message loop
# replaced by assertions. No files are deleted, no migration is performed.
# Source is UTF-8 with BOM.
# ============================================================
$ErrorActionPreference = 'Continue'
$root = Split-Path -Parent $PSScriptRoot
$script:pass = 0
$script:fail = 0
$failures = @()
function CK($name, $got, $want) {
  if ($got -eq $want) { $script:pass++ }
  else {
    $script:fail++
    $script:failures += "$name got=[$got] want=[$want]"
  }
}
function CKTrue($name, $cond) { CK $name ([bool]$cond) $true }

function Run-ToolTest($folder, $file, $testCode, $minAsserts) {
  if (-not $minAsserts) { $minAsserts = 0 }
  # Error words that mean the injected section blew up.
  $errPat = 'ERROR|Exception|异常|找不到|无法'
  $src = Join-Path (Join-Path $root $folder) $file
  $dst = Join-Path (Join-Path $root $folder) '_selftest_temp.ps1'
  if (-not (Test-Path -LiteralPath $src)) {
    $script:fail++
    $script:failures += "MISSING SCRIPT: $src"
    return
  }
  $content = [IO.File]::ReadAllText($src, [Text.Encoding]::UTF8)
  # skip elevation (self-test runs under whatever context)
  $content = $content.Replace('if (-not $principal.IsInRole', 'if ($false -and -not $principal.IsInRole')
  # replace the message loop with assertions
  $runLine = '[System.Windows.Forms.Application]::Run($form)'
  if ($content -notmatch [regex]::Escape($runLine)) {
    $script:fail++
    $script:failures += "NO RUN LINE: $src"
    return
  }
  $content = $content.Replace($runLine, $testCode)
  [IO.File]::WriteAllText($dst, $content, (New-Object Text.UTF8Encoding($true)))
  try {
    $out = & powershell -NoProfile -ExecutionPolicy Bypass -File $dst 2>&1
    $seen = 0
    foreach ($line in $out) {
      $s = [string]$line
      if ($s -match '^ASSERT\|PASS\|(.+)$') { $script:pass++; $seen++ }
      elseif ($s -match '^ASSERT\|FAIL\|(.+)$') { $script:fail++; $seen++; $script:failures += "$folder : $($Matches[1])" }
      elseif ($s -match $errPat) { $script:fail++; $script:failures += "$folder : $s" }
    }
    # A section that silently stops running (early exit, swallowed exception, broken
    # injection point) produces ZERO assertion lines and used to count as green.
    if ($seen -lt $minAsserts) {
      $script:fail++
      $script:failures += "$folder : only $seen assertions ran, expected at least $minAsserts (section did not execute)"
    }
  } catch {
    $script:fail++
    $script:failures += "$folder : test crashed: $($_.Exception.Message)"
  } finally {
    if (Test-Path -LiteralPath $dst) { Remove-Item -LiteralPath $dst -Force -ErrorAction SilentlyContinue }
  }
}
function A($name, $got, $want) {
  if ($got -eq $want) { "ASSERT|PASS|$name" }
  else { "ASSERT|FAIL|$name got=[$got] want=[$want]" }
}
function AT($name, $cond) { A $name ([bool]$cond) $true }

'=== [0/4] FILE ENCODING ==='
$ps1Files = @(Get-ChildItem -LiteralPath $root -Recurse -Filter '*.ps1' -File | Where-Object { $_.Name -notlike '*.bak.ps1' })
CKTrue 'ps1 files found' ($ps1Files.Count -ge 10)
$noBom = @($ps1Files | Where-Object {
  $bytes = [IO.File]::ReadAllBytes($_.FullName)
  ($bytes.Length -lt 3 -or $bytes[0] -ne 0xEF -or $bytes[1] -ne 0xBB -or $bytes[2] -ne 0xBF)
})
CK 'all ps1 have utf8 bom' $noBom.Count 0
$batFiles = @(Get-ChildItem -LiteralPath $root -Recurse -Filter '*.bat' -File)
$batBad = @($batFiles | Where-Object {
  $bytes = [IO.File]::ReadAllBytes($_.FullName)
  @($bytes | Where-Object { $_ -gt 127 }).Count -gt 0
})
CK 'all bat ascii' $batBad.Count 0
# Build the legacy pattern by concatenation so this assertion does not match its own source.
$legacyPat = '\$BLO' + 'B|\[char\]0' + 'x'
$legacy = @($ps1Files | Where-Object {
  $text = [IO.File]::ReadAllText($_.FullName, [Text.Encoding]::UTF8)
  $text -match $legacyPat
})
CK 'no legacy encoding' $legacy.Count 0
$ttBad = @($ps1Files | Where-Object {
  $text = [IO.File]::ReadAllText($_.FullName, [Text.Encoding]::UTF8)
  $text -match 'function TT\(\$k\)\{\[string\]\$B\.\$k\}'
})
CK 'tt uses script scope' $ttBad.Count 0

'=== [1/4] CONTRACT REGRESSION ==='
$sharedDir = '_共享'
. (Join-Path $root ($sharedDir + '\Contract.ps1'))
$mgmt = '软件管理'
Init-ToolboxPaths (Join-Path $root $mgmt)
CK 'Test-Under prefix' (Test-Under 'C:\Program Files\7-ZipThemeManager' 'C:\Program Files\7-Zip') $false
CK 'Test-Under child' (Test-Under 'C:\Program Files\7-Zip\x' 'C:\Program Files\7-Zip') $true
CK 'Normalize root' (Normalize-Dir 'C:\') 'C:\'
CKTrue 'Normalize missing drive' ($null -eq (Normalize-Dir 'E:\NoSuchDrive'))
CK 'ExePath quoted' (Get-ExePath '"C:\Program Files\F\svc.exe" -arg') 'C:\Program Files\F\svc.exe'
CK 'ExePath SystemRoot' (Get-ExePath '\SystemRoot\System32\drivers\x.sys') 'C:\Windows\System32\drivers\x.sys'
CKTrue 'IsSystemPath' (Is-SystemPath 'C:\Windows\System32\drivers\x.sys')
CKTrue 'Dangerous root' (Test-DangerousSource 'C:\')
CKTrue 'Dangerous windows' (Test-DangerousSource 'C:\Windows\System32')
# danger coverage must not depend on %env% (all env paths point to C:)
CKTrue 'Dangerous ProgramData any drive' (Test-DangerousSource 'C:\ProgramData')
CKTrue 'Dangerous windows any drive' (Test-DangerousSource 'C:\Windows')
CKTrue 'Dangerous users root' (Test-DangerousSource (Split-Path -Parent ([Environment]::GetFolderPath('UserProfile'))))
$pubProfile = Join-Path (Split-Path -Parent ([Environment]::GetFolderPath('UserProfile'))) 'Public'
if (Test-Path -LiteralPath $pubProfile) { CKTrue 'Dangerous public profile' (Test-DangerousSource $pubProfile) }
CKTrue 'Safe app dir on D' (-not (Test-DangerousSource 'D:\MC163launcher\FeverGames'))
# other accounts / public subfolders / boot-recovery areas must be refused too.
$usersRoot = Split-Path -Parent ([Environment]::GetFolderPath('UserProfile'))
CKTrue 'Dangerous other profile' (Test-DangerousSource (Join-Path $usersRoot 'SomeOtherUser'))
CKTrue 'Dangerous public subfolder' (Test-DangerousSource (Join-Path (Join-Path $usersRoot 'Public') 'Documents'))
CKTrue 'Dangerous desktop of user' (Test-DangerousSource (Join-Path ([Environment]::GetFolderPath('UserProfile')) 'Desktop'))
CKTrue 'Dangerous Recovery' (Test-DangerousSource 'C:\Recovery')
CKTrue 'Dangerous Boot' (Test-DangerousSource 'C:\Boot')
CKTrue 'Dangerous EFI' (Test-DangerousSource 'C:\EFI')
CKTrue 'Dangerous PerfLogs' (Test-DangerousSource 'C:\PerfLogs')
CKTrue 'Dangerous winre' (Test-DangerousSource 'C:\$WinREAgent')
CKTrue 'Dangerous windows old string' (Test-DangerousSource 'C:\Windows.old')
CKTrue 'Dangerous unc path' (Test-DangerousSource '\\server\share\dir')
# a deep app folder under AppData is exactly what cleanup must still allow
CKTrue 'Safe deep appdata' (-not (Test-DangerousSource (Join-Path ([Environment]::GetFolderPath('UserProfile')) 'AppData\Local\SomeApp')))
# ProgramData root / OS subfolders are protected, but an app's own folder under it
# must be deletable - otherwise the list shows a leftover that can never be removed.
CKTrue 'Dangerous ProgramData root' (Test-DangerousSource 'C:\ProgramData')
CKTrue 'Dangerous ProgramData microsoft' (Test-DangerousSource 'C:\ProgramData\Microsoft\Windows')
CKTrue 'Safe ProgramData app folder' (-not (Test-DangerousSource 'C:\ProgramData\SomeVendorApp'))
# real leftovers on this machine (only asserted when present, so the test stays portable)
foreach($pd in @('C:\ProgramData\FeverGamesService','C:\ProgramData\Ubisoft')){
  if(Test-Path -LiteralPath $pd){ CKTrue ('Safe ProgramData real: '+$pd) (-not (Test-DangerousSource $pd)) }
}
# 429 drivers use a relative ImagePath; 123 of them are Boot/System. They must be
# recognised as system paths or the UI offers to disable ACPI/atapi and bricks boot.
CKTrue 'IsSystemPath relative driver' (Is-SystemPath 'System32\drivers\ACPI.sys')
CKTrue 'IsSystemPath relative driver lower' (Is-SystemPath 'system32\drivers\atapi.sys')
CKTrue 'IsSystemPath systemroot form' (Is-SystemPath '\SystemRoot\System32\drivers\acpi.sys')
# portability: a toolbox placed in a read-only folder must fall back to %LOCALAPPDATA%
CKTrue 'readonly data fallback' ((Get-Command Init-ToolboxPaths).Definition -match 'ToolboxData')
CKTrue 'Steam libs is array' (@(Get-SteamLibraries) -is [array])
CKTrue 'Steam apps is array' (@(Get-SteamInstalledApps) -is [array])
CKTrue 'Orphan dirs is array' (@(Get-SteamOrphanDirs @()) -is [array])
CKTrue 'Rules is array' (@(Read-Rules) -is [array])
$tp = Join-Path $env:TEMP '_selftest_tomb.json'
if (Test-Path $tp) { Remove-Item $tp -Force }
$script:TombstonePath = $tp
$e = New-TombstoneEntry 'RUN' 'HKLM:\...\Run|Foo' 'Foo' 'C:\Foo\foo.exe'
Write-TombstoneEntries @($e) | Out-Null
Write-TombstoneEntries @($e) | Out-Null
CK 'Tombstone dedupe' @(Read-Tombstone).Count 1
CKTrue 'Tombstone match' ($null -ne (Match-Tombstone 'RUN' 'HKLM:\...\Run|Foo' 'C:\Foo\foo.exe'))
$rule = [PSCustomObject]@{ Name = 'Foo'; Dirs = @(); Svc = @(); Drv = @(); Task = @(); Run = @($e); Shell = @() }
Clear-TombstoneFor $rule
CK 'Tombstone clear' @(Read-Tombstone).Count 0
Remove-Item $tp -Force -ErrorAction SilentlyContinue

# ---- cross-tool interop: manager writes tombstone, sentinel reads it -----
# Isolate ALL shared data paths so a test can never touch the real tombstone/rules.
$itmp = Join-Path $env:TEMP ('iton_' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $itmp -Force | Out-Null
$realTomb = $script:TombstonePath; $realRules = $script:RuleDir; $realBase = $script:BaselinePath
$script:TombstonePath = Join-Path $itmp 'tombstone.json'
$script:RuleDir = Join-Path $itmp 'rules'
$script:BaselinePath = Join-Path $itmp 'baseline.json'
New-Item -ItemType Directory -Path $script:RuleDir -Force | Out-Null
# single tombstone must serialize as a JSON ARRAY, not a bare object
$one = New-TombstoneEntry 'SVC' 'InteropSvc' 'InteropSvc' ''
Write-TombstoneEntries @($one) | Out-Null
CK 'tombstone single is array' ([IO.File]::ReadAllText($script:TombstonePath).TrimStart()[0]) '['
# Type must be honored: a Run value with the same name is NOT a revived service
CKTrue 'tombstone type aware RUN' (-not (Match-Tombstone 'RUN' ('HKCU:\Software\Microsoft\Windows\CurrentVersion\Run|InteropSvc') 'C:\x.exe'))
CKTrue 'tombstone type aware TASK' (-not (Match-Tombstone 'TASK' '\Custom\InteropSvc' ''))
CKTrue 'tombstone type aware DRV' (-not (Match-Tombstone 'DRV' 'InteropSvc' ''))
CKTrue 'tombstone real revival' ($null -ne (Match-Tombstone 'SVC' 'InteropSvc' ''))
# Clear must be type aware too: a Run rule must not wipe a service tombstone
$rrule = [PSCustomObject]@{ Name='X'; Dirs=@(); Svc=@(); Drv=@(); Task=@(); Run=@([PSCustomObject]@{Key='InteropSvc';Value=''}); Shell=@() }
Clear-TombstoneFor $rrule
CK 'clear type aware' @(Read-Tombstone).Count 1
# Run keys come from the shared contract (one definition used by both tools)
CK 'RunKeys count' @(Get-RunKeys).Count 3
CKTrue 'RunKeys HKLM' (@(Get-RunKeys) -contains 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Run')
# Rule written by sentinel must be readable by manager with every field intact
Get-ChildItem $script:RuleDir -Filter '*.json' -File -ErrorAction SilentlyContinue | Remove-Item -Force
$rd = [PSCustomObject]@{ Svc=@([PSCustomObject]@{Name='ISvc';Path='C:\i.exe'}); Drv=@(); Task=@('\Microsoft\Windows\ITask'); Run=@([PSCustomObject]@{Key='HKCU:\...\Run|IRun';Value='C:\i.exe'}); Shell=@(); Dirs=@('D:\apps\interop') }
$irule = New-Rule 'Interop App' $rd
Save-Rule $irule | Out-Null
CK 'interop rule count' @(Read-Rules).Count 1
$iro = @(Read-Rules)[0]
CK 'interop rule svc' $iro.Svc[0].Name 'ISvc'
CK 'interop rule task' $iro.Task[0] '\Microsoft\Windows\ITask'
CK 'interop rule dirs' $iro.Dirs[0] 'D:\apps\interop'
# Saving a SAME-NAMED rule again (reinstall) must MERGE, not silently overwrite:
# the old fields have to survive alongside the newly recorded ones.
$rd2 = [PSCustomObject]@{ Svc=@([PSCustomObject]@{Name='ISvc2';Path='C:\i2.exe'}); Drv=@(); Task=@(); Run=@(); Shell=@(); Dirs=@('D:\apps\interop2') }
$irule2 = New-Rule 'Interop App' $rd2
Save-Rule $irule2 | Out-Null
CK 'same-name rule stays one file' @(Read-Rules).Count 1
$merged = @(Read-Rules)[0]
CK 'merge keeps old svc' (@($merged.Svc|Where-Object{$_.Name -eq 'ISvc'}).Count) 1
CK 'merge adds new svc' (@($merged.Svc|Where-Object{$_.Name -eq 'ISvc2'}).Count) 1
CK 'merge keeps old dirs' (@($merged.Dirs|Where-Object{$_ -eq 'D:\apps\interop'}).Count) 1
$script:TombstonePath = $realTomb; $script:RuleDir = $realRules; $script:BaselinePath = $realBase
Remove-Item $itmp -Recurse -Force -ErrorAction SilentlyContinue

'=== [2/4] SOFTWARE MANAGER (real code) ==='
$smCode = @'
function A($n,$g,$w){if($g -eq $w){"ASSERT|PASS|$n"}else{"ASSERT|FAIL|$n got=[$g] want=[$w]"}}
function AT($n,$c){A $n ([bool]$c) $true}
A 'title text' ([string](TT 'title')) '软件管理'
& { $b='shadow'; A 'tt survives b shadow' ([string](TT 'title')) '软件管理' }
AT 'apps loaded' (@($script:apps).Count -gt 0)
Build-OwnerIndex
AT 'owner index built' (@($script:ownerIndex).Count -gt 0)
$script:kws=@('wallpaper')
AT 'MatchAny leaf' (MatchAny 'wallpaper_engine')
AT 'MatchAny unrelated' (-not (MatchAny 'totally_unrelated_xyz'))
Scan-All 'wallpaper'
AT 'scan found items' (@($script:items).Count -gt 0)
A 'list sync' $clist.Items.Count $script:items.Count
AT 'evidence resolved' (@($script:evidenceDirs).Count -gt 0)
# every listed row must carry a known type: catches a broken type table or an
# empty text table (the old assertion here was (... -ge 0), which can never fail).
AT 'all rows have known type' (@($script:items|Where-Object{$_.Type -notin @('DIR','CFG','LNK','REG','RUN','SVC','TASK','DRV','PROC')}).Count -eq 0)
# $b vs $B shadow bug: a lowercase loop var used to overwrite the text table and make TT return empty.
AT 'row type label present' ([string]$clist.Items[0] -match '^\[[^]]+\]')
$tagBad = '可放心' + '|' + '存疑'
AT 'no recommendation tags' (-not ([string]$clist.Items[0] -match $tagBad))
AT 'nothing prechecked' (-not $clist.GetItemChecked(0))
# uninstall URL like fevergames://uninstall/ must NOT wipe the extracted exe name.
# btnDel body uses: extract exe, then test ONLY $short (not the whole command line).
$uninstallCmd = '\"D:\\MC163launcher\\FeverGames\\FeverGamesLauncher.exe\" fevergames://uninstall/?gameId=81'
$shortTest = $key
if ($uninstallCmd -match '([A-Za-z0-9][A-Za-z0-9 _-]{2,})\.exe') { $shortTest = $Matches[1] }
if ($shortTest -match '(?i)^(msiexec|setup|uninstall|unins000|uninst)') { $shortTest = '' }
A 'short name survives uninstall URL' $shortTest 'FeverGamesLauncher'
# a real generic uninstaller exe must still be wiped
$shortTest2 = 'uninstall'
if ($shortTest2 -match '(?i)^(msiexec|setup|uninstall|unins000|uninst)') { $shortTest2 = '' }
A 'generic uninstaller wiped' $shortTest2 ''
# size display: DIR items carry a byte count and the row shows a formatted size
AT 'dir item has bytes' (@($script:items|Where-Object{$_.Type -eq 'DIR' -and $_.Bytes -gt 0}).Count -gt 0)
AT 'row shows size' ([string]$clist.Items[0] -match '\[[0-9.]+ (KB|MB|GB|B)\]')
AT 'non-fs item zero bytes' (@($script:items|Where-Object{$_.Type -in @('SVC','REG','RUN') -and $_.Bytes -eq 0}).Count -gt 0)
# selected-size label: check one item and confirm the label shows a byte total
$clist.SetItemChecked(0,$true)
Update-SelSize
AT 'sel size label updated' ([string]$lblSelSize.Text -match ('共'))
$clist.SetItemChecked(0,$false)
# Evidence collection must accept a mojibake DisplayName when the Uninstall PATH matches.
# This is the root cause of "NetEase Fever Games / Minecraft not removable": the display
# name is garbage, so matching only on DisplayName yielded no evidence dir for D:\ games.
$mojiName = '我的世界'+': ?????'
$unPath = 'D:\MC163launcher\FeverGames'
AT 'mojibake name misses keyword' (-not (MatchAny $mojiName))
# with FeverGames as the keyword the real install path matches, so evidence survives
$oldKws = @($script:kws)
$script:kws = @('fevergames')
AT 'uninstall path matches keyword' (MatchAny $unPath)
$script:kws = $oldKws
$gname = Split-Path -Leaf $unPath
A 'game dir leaf extracted' $gname 'FeverGames'
# RUN items must carry the hive path in Data ("<key>|<name>") so a same-named value
# under HKLM and HKCU is not deleted/verified in the wrong hive.
# The old fallback was AT ... $true, which silently passed when no RUN item existed.
$runItems = @($script:items|Where-Object{$_.Type -eq 'RUN'})
if ($runItems.Count -eq 0) {
  $probe = ''
  foreach ($rk in (Get-RunKeys)) {
    if ($probe) { break }
    if (-not (Test-Path -LiteralPath $rk)) { continue }
    $p = Get-ItemProperty -LiteralPath $rk -ErrorAction SilentlyContinue
    if ($p) { foreach ($pr in $p.PSObject.Properties) { if ($pr.Name -notlike 'PS*') { $probe = $pr.Name; break } } }
  }
  if ($probe) { Scan-All $probe; $runItems = @($script:items|Where-Object{$_.Type -eq 'RUN'}) }
}
AT 'run item exists to verify' ($runItems.Count -gt 0)
if ($runItems.Count -gt 0) {
  AT 'run data keeps hive' ([string]$runItems[0].Data -match '^HK(LM|CU):.*\|')
}
# Classes keys must never be matched by a short substring: scanning with keyword 'app'
# must NOT list HKCR\AppID / \Applications (deleting those -Recurse would wreck COM).
Scan-All 'app'
$appIdListed = @($script:items|Where-Object{$_.Type -eq 'REG' -and ([string]$_.Data) -match '\\Classes\\(AppID|Applications|Directory)($|\\)'}).Count -gt 0
AT 'classes exact match only' (-not $appIdListed)
# backup must be a REAL .reg that reg import can restore, and must still work when
# reg.exe itself is blocked (pure PowerShell exporter fallback).
$tmpBk=Join-Path $env:TEMP ('bk'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmpBk -Force|Out-Null
New-Item -Path 'HKCU:\Software\_SelftestBk' -Force|Out-Null
New-ItemProperty -LiteralPath 'HKCU:\Software\_SelftestBk' -Name 'P' -Value 'v1' -PropertyType String -Force|Out-Null
$bkOut=Join-Path $tmpBk 'x.reg'
AT 'reg exporter works' (Export-RegKeyTree 'HKCU\Software\_SelftestBk' $bkOut)
$bkTxt=[IO.File]::ReadAllText($bkOut,[Text.Encoding]::Unicode)
AT 'reg backup is importable' ($bkTxt.StartsWith('Windows Registry Editor Version 5.00') -and $bkTxt.Contains('[HKEY_CURRENT_USER\Software\_SelftestBk]') -and $bkTxt.Contains('"P"="v1"'))
Remove-Item -LiteralPath 'HKCU:\Software\_SelftestBk' -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item -LiteralPath $tmpBk -Recurse -Force -ErrorAction SilentlyContinue
# deletion safety guards (static checks on the real file: they lock in the fixes
# for junction-following deletes, unguarded deletes and fake tombstones)
$srcMgr=[IO.File]::ReadAllText($PSCommandPath)
AT 'delete uses Remove-Tree-Safe' ($srcMgr -match 'Remove-Tree-Safe \$it\.Data')
# build the forbidden pattern by concatenation: writing it whole would match the
# assertion line itself (self-reference) and always fail.
$patRaw = 'else{Remove-Item -LiteralPath $it.Data -Recur' + 'se'
AT 'no raw recursive dir delete' (-not $srcMgr.Contains($patRaw))
AT 'danger gate before delete' ($srcMgr -match 'if\(Test-DangerousSource \$it\.Data\)')
# a launcher/platform root must never be offered as ONE deletable folder:
# Steam's steam.exe sits in D:\steam, Ubisoft's upc.exe sits in the folder that
# also contains games\ - deleting either wipes the launcher AND every game.
AT 'container root steam' (Test-ContainerRoot 'D:\steam')
AT 'container root ubisoft' (Test-ContainerRoot 'D:\Ubisoft\Ubisoft Game Launcher')
AT 'container root epic' (Test-ContainerRoot 'D:\Epic Games')
AT 'container root battlenet' (Test-ContainerRoot 'D:\Battle.net')
AT 'game dir is not container' (-not (Test-ContainerRoot 'D:\Ubisoft\Ubisoft Game Launcher\games\Assassin'))
AT 'normal app dir is not container' (-not (Test-ContainerRoot 'D:\MC163launcher\FeverGames'))
AT 'install location wins over uninstaller dir' ($srcMgr.Contains('-not $hasLoc'))
# portability guards (another machine may have a different system drive / PATH /
# Windows build): absolute host exe, scan roots from environment, guarded cmdlets
AT 'host exe absolute' ($srcMgr.Contains('WindowsPowerShell\v1.0\powershell.exe'))
$patBases = 'bases=@(' + "'C:" + '\Program Files'
AT 'scan roots not hardcoded' (-not $srcMgr.Contains($patBases))
AT 'sched cmdlets guarded' ($srcMgr.Contains('Get-Command Get-ScheduledTask'))
# scan roots must come from the environment and cover every fixed drive
$scanRoots=@(Get-ScanRoots)
AT 'scan roots from env' (@($scanRoots|Where-Object{$_ -match '(?i)\\Program Files$'}).Count -ge 1)
AT 'scan roots include appdata' (@($scanRoots|Where-Object{$_ -like '*AppData*'}).Count -ge 1)
$dPf='D:\Program Files'
if(Test-Path -LiteralPath $dPf){ AT 'scan roots cover non-system drive' (@($scanRoots) -contains $dPf) }
AT 'tombstone only for deleted' ($srcMgr -match '\$delOk\.ContainsKey')
AT 'system path never listed' ($srcMgr -match 'if\(\$isSys\)\{return\}')
# OS scheduled tasks (\Microsoft\...) must never be listed or unregistered
AT 'system tasks never listed' ($srcMgr.Contains('\\Microsoft(\\|$)'))
AT 'system task delete blocked' ($srcMgr.Contains('SKIP system task'))
# PendingFileRenameOperations is a pair list; odd input must not shift pairs
AT 'pending rename pairs rebuilt' ($srcMgr.Contains('ci+=2'))
'@
Run-ToolTest $mgmt 'SoftwareManager.ps1' $smCode 43

'=== [3/4] SENTINEL (real code) ==='
$sg = '安装哨兵'
$snCode = @'
function A($n,$g,$w){if($g -eq $w){"ASSERT|PASS|$n"}else{"ASSERT|FAIL|$n got=[$g] want=[$w]"}}
function AT($n,$c){A $n ([bool]$c) $true}
A 'title text' ([string](TT 'title')) '安装哨兵'
& { $b='shadow'; A 'tt survives b shadow' ([string](TT 'title')) '安装哨兵' }
$snap=Snapshot
AT 'snapshot svc' (@($snap.Svc.Keys).Count -gt 0)
# Drv must be populated too; the old 'snapshot run' check used (... -ge 0) and
# could never fail, so a broken driver table went unnoticed.
AT 'snapshot drv' (@($snap.Drv.Keys).Count -gt 0)
$dirs=Snapshot-Dirs
AT 'snapshot dirs' (@($dirs.Keys).Count -gt 0)
# steam coverage: hard-coded D:\steam made this pass on one machine and fail on
# another; assert against the libraries that actually exist here.
$steamLibs=@(Get-SteamLibraries)
if($steamLibs.Count -gt 0){
  $steamHit=$false
  foreach($l in $steamLibs){
    $c=Join-Path $l 'steamapps\common'
    if(@($dirs.Keys|Where-Object{$_.StartsWith($c,[StringComparison]::OrdinalIgnoreCase)}).Count -gt 0){$steamHit=$true;break}
  }
  AT 'snapshot dirs steam' $steamHit
}
$v=Get-StartupVerdict 'SVC' 'WinDefend' 'C:\Windows\System32\svchost.exe'
AT 'critical verdict' $v.Critical
$v2=Get-StartupVerdict 'SVC' 'SomeThirdParty' 'C:\Program Files\X\x.exe'
AT 'thirdparty verdict' (-not $v2.Critical)
$sv1=Get-ShellVerdict 'cmd.exe' 'cmd.exe /s /k pushd "%V"' ''
A 'shell bare system' ([string]$sv1.Level) ([string](TT 'sysBuiltin'))
$sv2=Get-ShellVerdict '' '' 'ThirdPartyTool'
AT 'shell empty cmd not system' ($sv2.Level -ne [string](TT 'sysBuiltin'))
AT 'installer detection array' (@(Get-InstallerProcesses) -is [array])
# Boot/System drivers must be Critical no matter how ImagePath is written.
# 123 such drivers on a real machine use a RELATIVE path; missing that made the
# UI offer to disable ACPI/atapi, which can make Windows unbootable.
$vb=Get-StartupVerdict 'DRV' 'ACPI' 'System32\drivers\ACPI.sys'
AT 'boot driver acpi critical' ([bool]$vb.Critical)
$vq=Get-StartupVerdict 'DRV' 'atapi' 'system32\drivers\atapi.sys'
AT 'boot driver atapi critical' ([bool]$vq.Critical)
# a snapshot from a failed CIM probe (empty tables) must be marked unusable
AT 'snapshot usable' ([bool]$snap.Usable)
# recorder must NOT treat a resident process as disk activity (that made recording never end)
$src=[IO.File]::ReadAllText($PSCommandPath)
AT 'recorder ignores resident procs' (-not ($src -match '\$activity=\$installerActive\+'))
AT 'recorder has hard cap counter' ($src -match '\$script:recTotalTicks\+\+')
# broken snapshot must not overwrite base
AT 'compare guards unusable' ($src -match 'not \$cur\.Usable\)\{return\}')
AT 'baseline guards unusable' ($src -match 'not \$snap\.Usable\)\{return \$false\}')
# second gate inside the disable action + original Start restored on enable
AT 'disable refuses boot driver' ($src -match 'refusing to disable')
AT 'enable restores origin start' ($src -match 'Get-DisabledOrigin')
# the Start 0/1 rule is the depth-defence layer: path checks alone can be fooled by
# an odd ImagePath, so the rule itself must stay in the verdict function.
AT 'verdict has boot-start rule' ($src -match '\[int\]\$sv -in @\(0,1\)')
# snapshots must not die when the ScheduledTasks module is missing (Win7 / stripped images)
AT 'snapshot sched guarded' ($src.Contains('Get-Command Get-ScheduledTask'))
# shell trace must resolve a real folder + vendor, not just the verb name
$tfFile=Get-ShellSourceFile '"C:\Program Files (x86)\Common Files\Microsoft Shared\MSEnv\VSLauncher.exe" "%1"'
AT 'shell trace file parsed' ([string]$tfFile -like '*VSLauncher.exe')
$tfVendor=Get-FileVendor $tfFile
AT 'shell trace vendor read' ([string]$tfVendor -match 'Microsoft')
$tfBare=Get-ShellSourceFile 'cmd.exe /s /k pushd "%V"'
AT 'shell trace bare resolved' ([string]$tfBare -like '*cmd.exe')
AT 'shell trace empty' ([string]::IsNullOrEmpty((Get-ShellSourceFile '')))
$tfv=Get-ShellVerdict '' '' '' ''
AT 'builtin verb is system' ([string]$tfv.Level -eq [string](TT 'sysBuiltin'))
# COM context-menu handlers are CLSIDs; the shell has to follow InprocServer32 to a dll
$tfClsid=Get-ShellSourceFile '{00021401-0000-0000-C000-000000000046}'
AT 'shell trace clsid resolved' ([string]$tfClsid -like '*.dll')
# both classic roots and COM roots must be covered
AT 'shell roots include com' (@($script:shellComRoots).Count -ge 4)
AT 'shell roots include classic' (@($script:shellWatchRoots).Count -ge 6)
# a shellex key with an EMPTY default value uses the key name as the CLSID
$tfEmpty=Get-ShellSourceFile '{596AB062-B4D2-4215-9F74-E9109B0A8153}'
AT 'shell trace empty-value clsid' ([string]$tfEmpty -like '*.dll')
# "Taskband Pin" is an explorer-internal alias: no file, and it must be system, not unknown
$tfAlias=Get-ShellVerdict '' '' '' 'Taskband Pin'
AT 'shell alias is builtin' ([string]$tfAlias.Level -eq [string](TT 'sysBuiltin'))
# open / runas use only the pass-through placeholder; the shell implements them
$tfPass=Get-ShellVerdict '' '"%1" %*' '' ''
AT 'passthrough verb is builtin' ([string]$tfPass.Level -eq [string](TT 'sysBuiltin'))
'@
Run-ToolTest $sg 'InstallSentinel.ps1' $snCode 27

'=== [4/4] DRIVE MIGRATE (real code) ==='
$dm = '一键换盘'
$dmCode = @'
function A($n,$g,$w){if($g -eq $w){"ASSERT|PASS|$n"}else{"ASSERT|FAIL|$n got=[$g] want=[$w]"}}
function AT($n,$c){A $n ([bool]$c) $true}
A 'title text' ([string]$T_TITLE) '一键换盘'
AT 'ui controls' ($form.Controls.Count -eq 15)
A 'normalize root' (Normalize-Dir 'C:\') 'C:\'
AT 'normalize missing drive' ($null -eq (Normalize-Dir 'E:\NoSuchDrive'))
AT 'dangerous windows' (Test-DangerousSource 'C:\Windows')
AT 'safe D root' (-not (Test-DangerousSource 'D:\steam'))
Update-RecordLabel $lblRec
AT 'record label set' ([string]$lblRec.Text.Length -gt 0)
$script:src='C:\Tools\Tools\software';$script:dst='D:\target'
Update-Preview $lblPreview
AT 'preview two lines' ([string]$lblPreview.Text.Contains('D:\target'))
# migration safety: target must pass the danger gate, robocopy must never follow
# junctions nor mirror-delete existing files on the target drive
$srcDm=[IO.File]::ReadAllText($PSCommandPath)
AT 'target danger check' ($srcDm -match 'Test-DangerousSource \$final')
# a preview must survive a target path on a missing drive (typed-in / just unplugged)
$script:src='D:\App';$script:dst='E:\NoSuchDrive'
try{Update-Preview $lblPreview;AT 'preview survives missing drive' ([string]$lblPreview.Text.Length -gt 0)}catch{AT 'preview survives missing drive' $false}
AT 'robocopy excludes junctions' ($srcDm -match "'/XJ'")
$patMir = "'/" + "MIR'"
AT 'no mirror delete' (-not $srcDm.Contains($patMir))
'@
Run-ToolTest $dm 'DriveMigrate.ps1' $dmCode 9

'=== SUMMARY ==='
"PASS=$script:pass FAIL=$script:fail"
if ($script:fail -gt 0) {
  'FAILURES:'
  foreach ($f in $script:failures) { '  ' + $f }
  exit 1
}
'ALL GREEN'
