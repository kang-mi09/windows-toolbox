# ============================================================
# Install Sentinel - v2 clean rewrite
# Architecture: contract data layer / snapshot / detection / record / UI
# Auto actions are OFF by default (see $script:POLICY in Contract.ps1).
# Source is pure ASCII; Chinese texts come from $BLOB.
# ============================================================
$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
  $a = '-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + $PSCommandPath + '"'
  # absolute path: a stripped PATH on another machine must not break the UAC relaunch
  $psHostExe = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
  Start-Process -FilePath $psHostExe -ArgumentList $a -Verb RunAs -Wait
  exit
}
# long-running guard: a probe error must never crash the whole UI (e.g. stale steam library on E:)
$ErrorActionPreference = 'Continue'
trap {
  # last-resort: log instead of the .NET unhandled-exception dialog
  try { $script:InternalError = $_.Exception.Message } catch {}
  continue
}
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$sharedDir = '_' + [char]0x5171 + [char]0x4EAB
. (Join-Path (Split-Path -Parent $PSScriptRoot) ($sharedDir + '\Contract.ps1'))
Init-ToolboxPaths $PSScriptRoot

$BLOB='eyJ0aXRsZSI6ICLlronoo4Xlk6jlhbUiLCAic3ViIjogIuebkeaOp+i9r+S7tuWuieijhSDigKIg5o+Q5YmN6aKE6K2m5Yig5LiN5o6J55qE5q6L55WZIiwgInN0YXJ0IjogIuWQr+WKqOmYsuaKpCIsICJzdG9wIjogIuWBnOatoumYsuaKpCIsICJzdGF0dXMiOiAi54q25oCBIiwgIm9uIjogIumYsuaKpOS4rSDCtyDmraPlnKjnm5HmjqciLCAib2ZmIjogIuacquWQr+WKqCIsICJiYXNlb2siOiAi5Z+657q/5bey5bu656uL77yM546w5Zyo5Y+v5Lul5a6J6KOF6L2v5Lu2IiwgInRpcCI6ICLlronoo4XliY3ngrnlkK/liqjpmLLmiqTvvJvlj5HnjrDmlrDlop7pobnlkI7mjInmj5DnpLrmiYvliqggV2luK1Ig6L6T5YWlIHNlcnZpY2VzLm1zYyAvIHRhc2tzY2hkLm1zYyAvIHJlZ2VkaXQg5p+l5om+IiwgIndhcm4iOiAi6K2m5ZGK77ya5qOA5rWL5Yiw5paw5aKe6aG555uuIiwgIm5ld1N2YyI6ICLmlrDlop7mnI3liqEiLCAibmV3RHJ2IjogIuaWsOWinumpseWKqCIsICJuZXdUYXNrIjogIuaWsOWinuiuoeWIkuS7u+WKoSIsICJuZXdSdW4iOiAi5paw5aKe5ZCv5Yqo6aG5IiwgIm5ld1N5cyI6ICLmlrDlop7pqbHliqjmlofku7YiLCAicmlzayI6ICLpq5jpo47pmanvvJrmma7pgJrljbjovb3pmr7ku6XmuIXpmaQiLCAiY2xlYXIiOiAi5LiA6ZSu5riF56m6IiwgImRlbFNlbCI6ICLliKDpmaTpgInkuK0iLCAiZXhpdCI6ICLpgIDlh7oiLCAic2Nhbm5pbmciOiAi5omr5o+P5LitIiwgIm5vY2hhbmdlIjogIuaaguaXoOWPmOWMliIsICJuYW1lIjogIuWQjeensCIsICJwYXRoIjogIui3r+W+hCIsICJ0aW1lIjogIuaXtumXtCIsICJmb3VuZCI6ICLlj5HnjrAiLCAiaXRlbXMiOiAi6aG5IiwgImFza1N0b3AiOiAi5YGc5q2i6Ziy5oqk77yfIiwgIm5lZWRiYXNlIjogIuW9leWItuW3suWwsee7qu+8iOaXoOmcgOWFiOWQr+WKqOmYsuaKpO+8iSIsICJzeXNmaWxlIjogIuezu+e7n+mpseWKqOaWh+S7tiIsICJkcnZmaWxlIjogIumpseWKqOaWh+S7tiIsICJoaWdoIjogIumrmCIsICJsb3ciOiAi5LiA6IisIiwgInJlY29yZCI6ICLorrDlvZUiLCAib3BlblN2YyI6ICLmiZPlvIDmnI3liqEoc2VydmljZXMubXNjKSIsICJvcGVuVGFzayI6ICLmiZPlvIDorqHliJLku7vliqEiLCAib3BlblJ1biI6ICLmiZPlvIDlkK/liqjpobnms6jlhozooagiLCAib3BlbkRydiI6ICLmiZPlvIDpqbHliqjmlofku7blpLkiLCAiY29weSI6ICLlpI3liLbot6/lvoQiLCAiZ290b1N2YyI6ICLljrsgc2VydmljZXMubXNjIOaJviIsICJnb3RvVGFzayI6ICLljrsgdGFza3NjaGQubXNjIOaJviIsICJnb3RvUnVuIjogIuWOuyByZWdlZGl0IOaJviBSdW4iLCAiZ290b0RydiI6ICLljrsgU3lzdGVtMzJcXGRyaXZlcnMg5om+IiwgImNvcHlOYW1lIjogIuWkjeWItuWQjeensCIsICJtYW51YWwiOiAi5omL5Yqo5p+l5om+77yaV2luK1Ig6L6T5YWlIHNlcnZpY2VzLm1zYyjmnI3liqEpIC8gdGFza3NjaGQubXNjKOS7u+WKoSkgLyByZWdlZGl0KOWQr+WKqOmhuSkiLCAibmV3U2hlbGwiOiAi5paw5aKe5Y+z6ZSu6I+c5Y2V6aG5IiwgImRpc2FibGVkIjogIuW3suemgeeUqCIsICJnb3RvU2hlbGwiOiAi5bey5Yig5rOo5YaM6KGo6aG577yM5aSH5Lu95Zyo5pel5b+X55uu5b2VIiwgInNoZWxsQmFja3VwIjogIuWPs+mUrumhueWkh+S7vSIsICJzdGFydHVwVmlldyI6ICLlkK/liqjpobnmgLvop4giLCAic3RhcnR1cFRpdGxlIjogIuW8gOacuuiHquWQr+mhuSIsICJzdmNBdXRvIjogIuiHquWKqOWQr+WKqOacjeWKoSIsICJkcnZBdXRvIjogIuiHquWKqOWQr+WKqOmpseWKqCIsICJ0YXNrSXRlbSI6ICLorqHliJLku7vliqEiLCAicnVuSXRlbSI6ICLms6jlhozooajlkK/liqjpobkiLCAiZm9sZGVySXRlbSI6ICLlkK/liqjmlofku7blpLkiLCAiZGlzYWJsZUl0ZW0iOiAi56aB55So6YCJ5LitIiwgImVuYWJsZUl0ZW0iOiAi5ZCv55So6YCJ5LitIiwgInJlZnJlc2hMaXN0IjogIuWIt+aWsCIsICJjb2xUeXBlIjogIuexu+WeiyIsICJub1NlbCI6ICLor7flhYjpgInmi6nkuIDpobkiLCAiY29uZmlybURpc2FibGUiOiAi56Gu6K6k56aB55So5q2k6aG577yfIiwgImRpc2FibGVkT2siOiAi5bey56aB55SoIiwgImVuYWJsZWRPayI6ICLlt7LlkK/nlKgiLCAiY2xvc2UiOiAi5YWz6ZetIiwgInNoZWxsVHJhY2UiOiAi5Y+z6ZSu6aG55rqv5rqQIiwgInNoZWxsVHJhY2VUaXRsZSI6ICLlj7PplK7oj5zljZXpobnmuq/mupAiLCAidHJhY2VIaW50IjogIuWIl+WHuuaJgOacieWPs+mUruiPnOWNlemhueOAguavj+ihjOacq+WwvuaYr+Wug+WunumZheiwg+eUqOeahOaWh+S7tuaJgOWcqOaWh+S7tuWkue+8m+mAieS4reeci+S4i+aWueivpuaDhe+8jOWPjOWHu+aIluWPs+mUruWPr+aJk+W8gOaWh+S7tuWkueaguOWvueadpea6kOOAgiIsICJvd25lciI6ICLmiYDlsZ7ova/ku7YiLCAiY29tbWFuZCI6ICLlkK/liqjlkb3ku6QiLCAidW5rbm93biI6ICIo5pyq5YWz6IGU5Yiw5bey5a6J6KOF6L2v5Lu2KSIsICJyZWZyZXNoIjogIuWIt+aWsCIsICJjb3B5SXRlbSI6ICLlpI3liLbmraTpobkiLCAic3lzQnVpbHRpbiI6ICLjgJDns7vnu5/oh6rluKbCt+WLv+emgeOAkSIsICJjb21tb25Tb2Z0IjogIuOAkOW4uOingei9r+S7tsK35oyJ6ZyA44CRIiwgInVua25vd25Tb2Z0IjogIuOAkOadpea6kOS4jeaYjsK35bu66K6u5p+l44CRIiwgImFkdmljZSI6ICLlu7rorq4iLCAiYWR2aWNlS2VlcCI6ICLkv53nlZkiLCAiYWR2aWNlT3B0aW9uYWwiOiAi55So5b6X5Yiw5bCx55WZ77yM55So5LiN5Yiw5Y+v56aBIiwgImFkdmljZUNoZWNrIjogIuS4jeiupOivhuWwseWFiOWIq+emge+8jOaQnOS4gOS4i+WQjeWtlyIsICJzeXN0ZW1QYXRoIjogIuezu+e7n+i3r+W+hCIsICJzeXNDcml0aWNhbCI6ICLjgJDns7vnu5/lhbPplK7Ct+WLv+emgeOAkSIsICJ0aGlyZFBhcnR5IjogIuOAkOesrOS4ieaWucK35oyJ6ZyA44CRIiwgInN5c1BhdGhJdGVtIjogIuOAkOezu+e7n+e7hOS7tsK36LCo5oWO44CRIiwgImFkdmljZUNyaXRpY2FsIjogIuemgeeUqOWPr+iDveWvvOiHtOezu+e7n+W8guW4uO+8jOWLv+WKqCIsICJhZHZpY2VUaGlyZCI6ICLnlKjlvpfliLDlsLHnlZnvvIzlj6/nlpHlj6/npoEiLCAiY2Fubm90RGlzYWJsZSI6ICLns7vnu5/lhbPplK7pobnvvIzlt7LpmLvmraLnpoHnlKgiLCAicm9sZSI6ICLkvZznlKgiLCAiZGlzYWJsZVRoaXMiOiAi56aB55So5q2k5Y+z6ZSu6aG5IiwgIm5vVHJhY2UiOiAi5rKh5pyJ5p+l5Yiw5YWz6IGU5Yiw5bey5a6J6KOF6L2v5Lu255qE5Y+z6ZSu6aG5IiwgImNvbmZpcm1TaGVsbERpc2FibGUiOiAi56Gu6K6k5Yig6Zmk6L+Z5Liq5Y+z6ZSu6aG577yf5Yig6Zmk5YmN5Lya5a+85Ye65rOo5YaM6KGo5aSH5Lu944CCIiwgInJlY29yZGVyQnRuIjogIuW8gOWni+iusOW9leWuieijhSIsICJyZWNvcmRlclN0b3AiOiAi5YGc5q2i6K6w5b2VIiwgInJlY29yZGluZyI6ICLorrDlvZXkuK0uLi4iLCAicmVjb3JkZXJJZGxlIjogIuW+heacuiIsICJhc2tOYW1lIjogIuWImuWuieijheWujOaIkOOAgui+k+WFpei9r+S7tuWQjeWtmOWFpeinhOWImeW6k++8iOWPlua2iOWImeS4jeiusOW9le+8ie+8miIsICJzYXZlZCI6ICLlt7LlrZjlhaXop4TliJnlupM6IiwgImluc3RhbGxlclNlZW4iOiAi5qOA5rWL5Yiw5a6J6KOF5ZmoOiIsICJub0RpZmYiOiAi5pyq5qOA5rWL5Yiw5piO5pi+5Y+Y5YyWIiwgInJ1bGVEaXIiOiAi6KeE5YiZ5bqTIiwgImF1dG9SZWNvcmRlZCI6ICLoh6rliqjorrDlvZUiLCAicmV2aXZhbCI6ICJb5Zue6a2CXSDlt7LliKDpmaTpobnlpI3mtLsiLCAicmV2aXZhbE1zZyI6ICLmm77liKDpmaTnmoTkuJzopb/lj4jlh7rnjrDkuoYgLSDor7fmiYvliqjliKDpmaQiLCAib3ZlcmxhcCI6ICLop4TliJnlupPlrZjlnKjnm7jkvLzorrDlvZUiLCAib3ZlcmxhcE1zZyI6ICLmo4DmtYvliLAgezB9IOe7hOebuOS8vOinhOWIme+8iOWPr+iDveWPjOaOqOmHjeWkje+8ie+8jOivt+afpeeci+aXpeW/lyIsICJkZXRlY3RJbnN0YWxsIjogIuajgOa1i+WIsOaWsOWuieijhSIsICJhc2tZZXNObyI6ICLmo4DmtYvliLDlronoo4XkuoYgezB9IOWQl++8n1xyXG7pgInjgIzmmK/jgI3lrZjlhaXop4TliJnlupPvvIzpgInjgIzlkKbjgI3ot7Pov4fvvIjku6XlkI7lj6/miYvliqjooaXorrDvvIkiLCAic2tpcHBlZCI6ICLlt7Lot7Pov4forrDlvZUiLCAiZ3Vlc3NlZE5hbWUiOiAi5o6o5pat5ZCN56ewIiwgImF1dG9NZXJnZWQiOiAi6Ieq5Yqo5b2S5YWl5bey5pyJ6L2v5Lu2OiIsICJuZXdVbmtub3duIjogIuaWsOi9r+S7tu+8iOacquWMuemFjeWIsOW3suacieiusOW9le+8iSIsICJwYXRoQ2hhbmdlZCI6ICJb6Lev5b6E6KKr5pS5XSDlt7LlrZjlnKjpobnnmoTlkb3ku6Tlj5jliqgiLCAid2FzIjogIuWOnzoiLCAibm93IjogIueOsDoiLCAicmVpbnN0YWxsIjogIlvph43oo4XnmbvorrBdIOWik+eikeW3sua4hemZpO+8jOmdnuWbnumtgiIsICJyZXZpdmFsU2NhbiI6ICLlkK/liqjlm57prYLmoLjlr7kiLCAicmV2aXZhbEZvdW5kIjogIuWPkeeOsCB7MH0g5Liq5bey5Yig6Zmk6aG55LuN5ZyoL+Wkjea0uyIsICJvZmZsaW5lU2NhbiI6ICLpmLLmiqTlhbPpl63mnJ/pl7TmlrDlop4iLCAib2ZmbGluZUZvdW5kIjogIuWFs+mXreacn+mXtOWkmuWHuiB7MH0g6aG577yM5bey5YiX5Zyo5LiL5pa5IiwgIm93bmVyR3Vlc3MiOiAi5o6o5rWL5b2S5bGeOiIsICJvd25lclVua25vd24iOiAi5a2Y55aR77ya5p+l5LiN5Yiw5b2S5bGe77yM6K+35Lq65bel56Gu6K6kIiwgImJhc2VsaW5lU2F2ZWQiOiAi5YWz6Zet5b+r54Wn5bey5L+d5a2YIiwgInNoZWxsRGlzYWJsZUZhaWwiOiAi56aB55So5aSx6LSl77ya5Y+v6IO95p2D6ZmQ5LiN6Laz5oiW5rOo5YaM6KGo6aG56KKr5Y2g55So77yM6K+35omL5Yqo5aSE55CGIiwgImRpc2FibGVkVGFnIjogIuW3suemgeeUqCIsICJyZWdpc3RyeUxhYmVsIjogIuazqOWGjOihqOmhuSIsICJjbWRMYWJlbCI6ICLlkb3ku6QiLCAiZmlsZUxhYmVsIjogIuaWh+S7tiIsICJkaXJMYWJlbCI6ICLmiYDlnKjmlofku7blpLkiLCAidmVuZG9yTGFiZWwiOiAi5Y6C5ZWGL+S6p+WTgSIsICJvcGVuRm9sZGVyIjogIuaJk+W8gOaJgOWcqOaWh+S7tuWkuSIsICJjb3B5UGF0aCI6ICLlpI3liLbot6/lvoQgLyDms6jlhozooajkvY3nva4iLCAibm9QYXRoIjogIuaJvuS4jeWIsOi/meS4quaWh+S7tuaIluaWh+S7tuWkue+8iOWPr+iDveW3suiiq+WIoOmZpO+8iSIsICJidWlsdGluVmVyYiI6ICJXaW5kb3dzIOWGhee9ruWKqOivje+8jOaXoOeLrOeri+aWh+S7tiIsICJoYW5kbGVyTGFiZWwiOiAiQ09NIOWkhOeQhueoi+W6jyIsICJidWlsdGluT3duZXIiOiAiV2luZG93cyDlhoXnva4iLCAic2hlbGxleE5vRGlzYWJsZSI6ICLov5nmmK8gQ09NIOWPs+mUruaJqeWxle+8iOeUsSBkbGwg5rOo5YaM77yJ77yM5pS55ZCN5peg5rOV56aB55So77yM6ZyA6KaB5LiT5Lia5bel5YW35oiW5omL5Yqo5aSE55CG5rOo5YaM6KGo6aG544CC5rOo5YaM6KGo6Lev5b6E5bey5pi+56S65Zyo5LiL5pa56K+m5oOF6YeM44CCIiwgImJ1aWx0aW5DbWQiOiAiV2luZG93cyDlhoXnva7lkb3ku6QiLCAiYnVpbHRpbk5vRmlsZSI6ICLov5nmmK8gV2luZG93cyDlhoXnva7lkb3ku6TvvIzmsqHmnInlr7nlupTnmoTmlofku7bmiJbmlofku7blpLnvvIzmiYDku6XmiZPkuI3lvIDkvY3nva7jgILms6jlhozooajkvY3nva7op4HkuIvmlrnor6bmg4XvvIzlj6/lpI3liLblkI7liLDms6jlhozooajnvJbovpHlmajmn6XnnIvjgIIifQ=='
$B=[Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($BLOB))|ConvertFrom-Json
function TT($k){[string]$B.$k}

# ---------- state ----------
$script:on=$false;$script:base=$null
$script:alertKinds=New-Object System.Collections.ArrayList
$script:recording=$false;$script:recBase=$null;$script:recDirBase=$null
$script:recSeenDirs=@{};$script:recSeenSvc=@{};$script:recSeen=@();$script:recIdleTicks=0
$script:recHadActivity=$false;$script:recTotalTicks=0
$script:startupItems=@();$script:traceItems=@();$script:busy=$false
$script:logFile=Join-Path $script:ToolLogDir ('install_sentinel_log' + '.txt')
# remember the ORIGINAL Start value before disabling, so "enable" restores it
# instead of forcing everything to Automatic (a Boot driver set to Auto may not
# load at boot any more).
$script:DisabledOriginPath=Join-Path $script:ToolLogDir 'disabled_origins.json'
function Get-DisabledOrigins{
  try{
    if(Test-Path -LiteralPath $script:DisabledOriginPath){
      $o=Read-JSON $script:DisabledOriginPath
      if($o){return $o}
    }
  }catch{}
  return [PSCustomObject]@{}
}
function Save-DisabledOrigin($kind,$name,$start){
  try{
    $o=Get-DisabledOrigins
    $o|Add-Member -NotePropertyName ($kind+':'+$name) -NotePropertyValue ([int]$start) -Force
    Write-JSON-Atomic $script:DisabledOriginPath $o 3
  }catch{}
}
function Get-DisabledOrigin($kind,$name){
  try{
    $o=Get-DisabledOrigins
    $k=$kind+':'+$name
    if($o.PSObject.Properties[$k]){return [int]$o.PSObject.Properties[$k].Value}
  }catch{}
  return $null
}
function Remove-DisabledOrigin($kind,$name){
  try{
    $o=Get-DisabledOrigins
    $k=$kind+':'+$name
    if($o.PSObject.Properties[$k]){$o.PSObject.Properties.Remove($k);Write-JSON-Atomic $script:DisabledOriginPath $o 3}
  }catch{}
}
# RUN values are disabled by deleting the value; keep {key,name,value} so "enable"
# can put it back. The old code cloned the whole key to "...\Run.disabled" (junk)
# and had no way to restore the single value.
$script:RunBackupPath=Join-Path $script:ToolLogDir 'disabled_run_values.json'
function Get-RunBackups{
  try{
    if(Test-Path -LiteralPath $script:RunBackupPath){
      $o=Read-JSON $script:RunBackupPath
      if($o){return $o}
    }
  }catch{}
  return [PSCustomObject]@{}
}
function Save-RunBackup($key,$name,$value){
  try{
    $o=Get-RunBackups
    $o|Add-Member -NotePropertyName ($key+'|'+$name) -NotePropertyValue ([PSCustomObject]@{Key=$key;Name=$name;Value=$value}) -Force
    Write-JSON-Atomic $script:RunBackupPath $o 4
  }catch{}
}
function Remove-RunBackup($key,$name){
  try{
    $o=Get-RunBackups
    $k=$key+'|'+$name
    if($o.PSObject.Properties[$k]){$o.PSObject.Properties.Remove($k);Write-JSON-Atomic $script:RunBackupPath $o 4}
  }catch{}
}

# ---------- log ----------
function Save-Log{
  $lines=@()
  for($i=0;$i -lt $alert.Items.Count;$i++){
    $kind=if($i -lt $script:alertKinds.Count){[string]$script:alertKinds[$i]}else{'INFO'}
    $lines+=($kind+'|'+[string]$alert.Items[$i])
  }
  if($lines.Count -eq 0){$lines=@('')}
  [IO.File]::WriteAllLines($script:logFile,[string[]]$lines,(New-Object Text.UTF8Encoding($false)))
}
function Load-Log{
  if(-not(Test-Path -LiteralPath $script:logFile)){return}
  foreach($line in [IO.File]::ReadAllLines($script:logFile,[Text.Encoding]::UTF8)){
    if(-not $line){continue}
    $p=$line.IndexOf('|')
    if($p -lt 0){continue}
    $kind=$line.Substring(0,$p);$txt=$line.Substring($p+1)
    $alert.Items.Add($txt)|Out-Null
    $script:alertKinds.Add($kind)|Out-Null
  }
  if($alert.Items.Count -gt 0){$alert.SelectedIndex=$alert.Items.Count-1;$alert.TopIndex=$alert.Items.Count-1}
}
function AddAlert($kind,$type,$name,$detail){
  $goto=switch($kind){'SVC'{(TT 'gotoSvc')};'DRV'{(TT 'gotoSvc')};'TASK'{(TT 'gotoTask')};'RUN'{(TT 'gotoRun')};'SYS'{(TT 'gotoDrv')};'SHELL'{(TT 'gotoShell')};default{''}}
  $line=('[{0}] {1}: {2}  {3}  {4}' -f (Get-Date -Format 'HH:mm:ss'),$type,$name,$detail,$goto)
  $atEnd=($alert.SelectedIndex -ge $alert.Items.Count-2)
  $alert.Items.Add($line)|Out-Null
  $script:alertKinds.Add($kind)|Out-Null
  if($atEnd){$alert.SelectedIndex=$alert.Items.Count-1;$alert.TopIndex=$alert.Items.Count-1}
  try{Save-Log}catch{}
}

# ============ SNAPSHOT LAYER ============
# Run keys come from the shared contract ($script:RunKeys) - one definition, two tools.
$script:runKeys = Get-RunKeys
# classic verbs (a "command" subkey with a command line)
$script:shellWatchRoots=@(
  'Registry::HKEY_CLASSES_ROOT\*\shell',
  'Registry::HKEY_CLASSES_ROOT\Directory\shell',
  'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell',
  'Registry::HKEY_CLASSES_ROOT\Drive\shell',
  'Registry::HKEY_CLASSES_ROOT\Folder\shell',
  'Registry::HKEY_CLASSES_ROOT\AllFilesystemObjects\shell',
  'Registry::HKEY_CLASSES_ROOT\exefile\shell',
  'Registry::HKEY_CLASSES_ROOT\txtfile\shell'
)
# COM context-menu handlers (the default value is a CLSID -> InprocServer32 dll).
# 7-Zip / WPS / OneDrive and most third-party shell extensions register HERE, not in
# "shell", so tracing only the classic roots missed the majority of real entries.
$script:shellComRoots=@(
  'Registry::HKEY_CLASSES_ROOT\*\shellex\ContextMenuHandlers',
  'Registry::HKEY_CLASSES_ROOT\Directory\shellex\ContextMenuHandlers',
  'Registry::HKEY_CLASSES_ROOT\Directory\Background\shellex\ContextMenuHandlers',
  'Registry::HKEY_CLASSES_ROOT\Drive\shellex\ContextMenuHandlers',
  'Registry::HKEY_CLASSES_ROOT\Folder\shellex\ContextMenuHandlers',
  'Registry::HKEY_CLASSES_ROOT\AllFilesystemObjects\shellex\ContextMenuHandlers'
)
$script:shellRoots=@($script:shellWatchRoots+$script:shellComRoots)
function Snapshot{
  $s=@{Svc=@{};Drv=@{};Task=@{};Run=@{};Sys=@{};Shell=@{}}
  Get-CimInstance Win32_Service -ErrorAction SilentlyContinue|ForEach-Object{$s.Svc[$_.Name]=[string]$_.PathName}
  Get-CimInstance Win32_SystemDriver -ErrorAction SilentlyContinue|ForEach-Object{$s.Drv[$_.Name]=[string]$_.PathName}
  # ScheduledTasks module is absent on some builds (Win7, stripped images): skip it
  # instead of throwing CommandNotFound and losing the whole snapshot.
  if(Get-Command Get-ScheduledTask -ErrorAction SilentlyContinue){
    Get-ScheduledTask -ErrorAction SilentlyContinue|ForEach-Object{
      $act=(@($_.Actions|ForEach-Object{$_.Execute+' '+$_.Arguments}) -join ';')
      $s.Task[($_.TaskPath+$_.TaskName)]=$act
    }
  }
  foreach($rk in $script:runKeys){
    if(-not(Test-Path -LiteralPath $rk)){continue}
    $rp=Get-ItemProperty -LiteralPath $rk -ErrorAction SilentlyContinue
    if(-not $rp){continue}
    $rp.PSObject.Properties|Where-Object{$_.Name -notlike 'PS*'}|ForEach-Object{$s.Run[($rk+'|'+$_.Name)]=[string]$_.Value}
  }
  Get-ChildItem -LiteralPath (Join-Path $env:WINDIR 'System32\drivers') -Filter '*.sys' -File -ErrorAction SilentlyContinue|ForEach-Object{$s.Sys[$_.Name]=1}
  # A failed CIM/WMI probe returns empty tables. Callers must not treat that as "everything
  # was deleted" and blindly overwrite base/baseline - that would flag the whole system
  # (hundreds of services/tasks) as "new" on the very next tick. Mark unusable snapshots.
  # Task table may be legitimately empty when the ScheduledTasks module is absent;
  # that must not make every snapshot "unusable" (which would disable the guard).
  $hasSched=[bool](Get-Command Get-ScheduledTask -ErrorAction SilentlyContinue)
  $s.Usable = (($s.Svc.Count -gt 0) -and ($s.Drv.Count -gt 0) -and (($s.Task.Count -gt 0) -or (-not $hasSched)))
  foreach($sr in $script:shellRoots){
    if(-not(Test-Path -LiteralPath $sr)){continue}
    Get-ChildItem -LiteralPath $sr -ErrorAction SilentlyContinue|Where-Object{-not $_.PSChildName.StartsWith('_')}|ForEach-Object{
      $s.Shell[$_.PSPath]=[string]$_.PSChildName
    }
  }
  return $s
}
function Snapshot-Dirs{
  $r=@{}
  $roots=@('C:\Program Files','C:\Program Files (x86)',$env:ProgramData,$env:LOCALAPPDATA,$env:APPDATA)
  # Steam libraries via contract helper - it normalizes paths and SKIPS drives that don't exist.
  # (vdf may list E:\SteamLibrary while E: is unplugged; Join-Path on that throws "drive E not found")
  foreach($lib in (Get-SteamLibraries)){
    $common=Join-Path $lib 'steamapps\common'
    if(Test-Path -LiteralPath $common){$roots+=$common}
  }
  foreach($root in $roots){
    if(-not(Test-Path -LiteralPath $root)){continue}
    Get-ChildItem -LiteralPath $root -Directory -ErrorAction SilentlyContinue|ForEach-Object{
      $r[$_.FullName]=1
      if(($_.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0){
        Get-ChildItem -LiteralPath $_.FullName -Directory -ErrorAction SilentlyContinue|ForEach-Object{$r[$_.FullName]=1}
      }
    }
  }
  return $r
}
function Get-OwnerIndex{
  $idx=@()
  foreach($root in @('HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall','HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall','HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall')){
    if(-not(Test-Path -LiteralPath $root)){continue}
    foreach($key in (Get-ChildItem -LiteralPath $root -ErrorAction SilentlyContinue)){
      $p=Get-ItemProperty -LiteralPath $key.PSPath -ErrorAction SilentlyContinue
      if(-not $p -or -not $p.DisplayName){continue}
      $dirs=@()
      if($p.InstallLocation){$d=([string]$p.InstallLocation).TrimEnd([char]92);if($d.Length -gt 3){$dirs+=$d}}
      if($p.UninstallString -and $p.UninstallString -match '^"([^"]+\.exe)"'){$d=Split-Path -Parent $Matches[1];if($d -and $d.Length -gt 3){$dirs+=$d}}
      foreach($d in $dirs){$idx+=[PSCustomObject]@{Name=$p.DisplayName;Dir=$d}}
    }
  }
  return $idx
}
function Resolve-Owner($path,$idx){
  if(-not $path){return ''}
  $dir=if(Test-Path -LiteralPath $path -PathType Leaf){Split-Path -Parent $path}else{$path}
  $best='';$bl=0
  foreach($e in $idx){if((Test-Under $dir $e.Dir) -and $e.Dir.Length -gt $bl){$best=$e.Name;$bl=$e.Dir.Length}}
  return $best
}
function Get-FileVendor([string]$path){
  # the most reliable "which software is this from" answer: the file's own version info
  if(-not $path -or -not (Test-Path -LiteralPath $path -PathType Leaf)){return ''}
  try{
    $vi=(Get-Item -LiteralPath $path -ErrorAction Stop).VersionInfo
    $p=@()
    if($vi.CompanyName){$p+=[string]$vi.CompanyName}
    if($vi.ProductName -and $vi.ProductName -ne $vi.CompanyName){$p+=[string]$vi.ProductName}
    if($p.Count -gt 0){return ($p -join ' / ')}
  }catch{}
  return ''
}
function Get-ShellSourceFile([string]$cmd){
  # A shell command is not always "some.exe". Real-world forms:
  #   "C:\Program Files\7-Zip\7zG.exe" "%1"
  #   rundll32.exe "C:\Program Files\X\x.dll",Entry
  #   {CLSID}  /  -Embedding          (context-menu COM handler)
  # Return the most informative NON-system file, so the user can open its folder.
  if(-not $cmd){return ''}
  $c=[Environment]::ExpandEnvironmentVariables(([string]$cmd).Trim())
  $cands=@()
  foreach($m in [regex]::Matches($c,'"([^"]+\.(exe|dll|bat|cmd|ps1|msc))"')){$cands+=$m.Groups[1].Value}
  foreach($m in [regex]::Matches($c,'([A-Za-z]:\\[^\s"]+\.(exe|dll|bat|cmd|ps1|msc))')){$cands+=$m.Groups[1].Value}
  foreach($m in [regex]::Matches($c,'\{[0-9A-Fa-f\-]{36}\}')){
    $id=$m.Value
    foreach($ck in @(('Registry::HKEY_CLASSES_ROOT\CLSID\'+$id+'\InprocServer32'),('Registry::HKEY_CLASSES_ROOT\WOW6432Node\CLSID\'+$id+'\InprocServer32'))){
      if(Test-Path -LiteralPath $ck){
        $d=(Get-ItemProperty -LiteralPath $ck -ErrorAction SilentlyContinue).'(default)'
        if($d){$cands+=[Environment]::ExpandEnvironmentVariables(([string]$d).Trim('"'))}
      }
    }
  }
  if($cands.Count -eq 0){
    # bare command such as "cmd.exe /s /k ..." has no path; resolve it against the
    # Windows dirs so the row can still show a real folder instead of nothing
    $first=($c.Trim().Split(' ')[0]).Trim('"')
    if($first){
      # PATH lookup first: powershell.exe lives in System32\WindowsPowerShell\v1.0,
      # not directly in System32, so a plain combine would miss it
      $g=Get-Command $first -ErrorAction SilentlyContinue
      if($g -and $g.Source -and (Test-Path -LiteralPath $g.Source)){return [string]$g.Source}
      foreach($d in @([IO.Path]::Combine($env:WINDIR,'System32'),$env:WINDIR,[IO.Path]::Combine($env:WINDIR,'SysWOW64'))){
        $p=[IO.Path]::Combine($d,$first)
        if(Test-Path -LiteralPath $p){return $p}
      }
    }
    return ''
  }
  $fallback=''
  foreach($f in $cands){
    if(-not $f){continue}
    if(-not $fallback){$fallback=$f}
    if(Test-Path -LiteralPath $f){
      if(-not (Is-SystemPath $f)){return $f}
    }
  }
  return $fallback
}
function Get-InstallerProcesses{
  $kw=@('msiexec','setup','install','steam','epic','winget','pip','npm','office','java','python','git','update','launcher','installer','unins','dotnet','vscode','7z','rar','adb','node','yarn','pnpm','brew','choco','scoop')
  $out=@()
  Get-CimInstance Win32_Process -ErrorAction SilentlyContinue|ForEach-Object{
    $n=$_.Name -replace '\.exe$',''
    $hit=$false
    foreach($k in $kw){if($n.ToLowerInvariant().Contains($k)){$hit=$true;break}}
    if($hit){$out+=($_.Name+' PID='+$_.ProcessId)}
  }
  return $out
}
function Disable-ShellItem([string]$pspath){
  $bk=Join-Path $script:ToolLogDir ('shell_backup_'+[DateTime]::Now.ToString('yyyyMMdd_HHmmss_fff')+'.reg')
  $rp=$pspath -replace '^Microsoft\.PowerShell\.Core\\Registry::',''
  $rp=$rp -replace '^HKEY_CLASSES_ROOT\','HKCR\'
  try{& reg.exe export $rp $bk /y 2>&1|Out-Null}catch{}
  $leaf=Split-Path -Leaf $pspath
  $cur=$pspath
  if(-not $leaf.StartsWith('_')){
    try{Rename-Item -LiteralPath $pspath -NewName ('_'+$leaf) -ErrorAction Stop}catch{return [PSCustomObject]@{Ok=$false;Backup=$bk}}
    $cur=Join-Path (Split-Path -Parent $pspath) ('_'+$leaf)
  }
  # Renaming the key alone does NOT hide the menu entry - Explorer still enumerates
  # "_Foo" and shows it. LegacyDisable is the documented way to make shell ignore a verb.
  try{
    $ex=Get-ItemProperty -LiteralPath $cur -Name 'LegacyDisable' -ErrorAction SilentlyContinue
    if(-not $ex){New-ItemProperty -LiteralPath $cur -Name 'LegacyDisable' -Value '' -PropertyType String -Force|Out-Null}
  }catch{return [PSCustomObject]@{Ok=$false;Backup=$bk}}
  return [PSCustomObject]@{Ok=$true;Backup=$bk}
}

# ============ DETECTION LAYER ============
function Compare-Snapshot{
  if(-not $script:on){return}
  $cur=Snapshot
  # unusable snapshot (CIM timeout / empty WMI) -> skip this round, keep the old base
  if(-not $cur -or -not $cur.Usable){return}
  $found=0
  foreach($n in $cur.Svc.Keys){if(-not $script:base.Svc.ContainsKey($n)){
    $rv=Match-Tombstone 'SVC' $n $cur.Svc[$n]
    if($rv){AddAlert 'REVIVAL' (TT 'revival') $n ((TT 'revivalMsg')+' | '+$rv.Name)}
    else{AddAlert 'SVC' (TT 'newSvc') $n $cur.Svc[$n]}
    $found++
  }}
  foreach($n in $cur.Drv.Keys){if(-not $script:base.Drv.ContainsKey($n)){
    $rv=Match-Tombstone 'DRV' $n $cur.Drv[$n]
    if($rv){AddAlert 'REVIVAL' (TT 'revival') $n ((TT 'revivalMsg')+' | '+$rv.Name)}
    else{AddAlert 'DRV' (TT 'newDrv') $n $cur.Drv[$n]}
    $found++
  }}
  foreach($n in $cur.Task.Keys){if(-not $script:base.Task.ContainsKey($n)){
    $rv=Match-Tombstone 'TASK' $n ''
    if($rv){AddAlert 'REVIVAL' (TT 'revival') $n ((TT 'revivalMsg')+' | '+$rv.Name)}
    else{AddAlert 'TASK' (TT 'newTask') $n ''}
    $found++
  }}
  foreach($n in $cur.Run.Keys){if(-not $script:base.Run.ContainsKey($n)){
    $rv=Match-Tombstone 'RUN' $n $cur.Run[$n]
    if($rv){AddAlert 'REVIVAL' (TT 'revival') $n ((TT 'revivalMsg')+' | '+$rv.Name)}
    else{AddAlert 'RUN' (TT 'newRun') $n $cur.Run[$n]}
    $found++
  }}
  foreach($n in $cur.Sys.Keys){if(-not $script:base.Sys.ContainsKey($n)){AddAlert 'SYS' (TT 'newSys') $n '';$found++}}
  # tamper (SVC/DRV/RUN/TASK)
  foreach($kv in @(@('SVC',$cur.Svc),@('DRV',$cur.Drv),@('RUN',$cur.Run),@('TASK',$cur.Task))){
    $kind=$kv[0];$tbl=$kv[1]
    foreach($n in $tbl.Keys){
      if(-not $script:base[$kind].ContainsKey($n)){continue}
      $old=[string]$script:base[$kind][$n];$new=[string]$tbl[$n]
      if($old -and $new -and $old.ToLowerInvariant() -ne $new.ToLowerInvariant()){
        AddAlert 'TAMPER' (TT 'pathChanged') $n ((TT 'was')+' '+$old+' | '+(TT 'now')+' '+$new)
        $found++
      }
    }
  }
  # new shell keys: recommend only when policy is off
  foreach($n in $cur.Shell.Keys){if(-not $script:base.Shell.ContainsKey($n)){
    $detail=[string]$cur.Shell[$n]
    if($n -match '(?i)\\shellex\\'){
      # COM handlers are enumerated by CLSID; renaming the key does NOT disable them,
      # so never pretend we disabled one - just report it with its path
      $detail+=' | '+'[COM handler - manual review]'
    }elseif(Get-Policy 'AutoDisableShell'){
      $r=Disable-ShellItem $n
      $detail+=' | '+$([string]$B.disabled)+' | '+$r.Backup
    }else{
      $detail+=' | '+'[RECOMMEND DISABLE]'
    }
    AddAlert 'SHELL' (TT 'newShell') $n $detail
    $found++
  }}
  if($found -gt 0){AddAlert 'INFO' (TT 'warn') ((TT 'found')+' '+$found+' '+(TT 'items')) (TT 'risk')}
  $script:base=$cur
}
function Check-ExistingRevivals{
  $cur=Snapshot;$found=0
  if(-not $cur -or -not $cur.Usable){return 0}
  # Build a normalized key set per type ONCE (O(N)). The old version called
  # Match-Tombstone inside a T x N loop, and every call re-read + re-parsed
  # tombstone.json from disk -> tens of seconds of frozen UI on a normal machine.
  $sets=@{}
  foreach($pair in @(@('SVC',$cur.Svc),@('DRV',$cur.Drv),@('TASK',$cur.Task),@('RUN',$cur.Run))){
    $kind=[string]$pair[0];$tbl=$pair[1];$set=@{}
    foreach($n in $tbl.Keys){$k2=(Tombstone-Key $kind ([string]$n)).ToLowerInvariant();if($k2){$set[$k2]=1}}
    $sets[$kind]=$set
  }
  foreach($k in (Read-Tombstone)){
    $kind=[string]$k.Type
    if($kind -notin @('SVC','DRV','TASK','RUN')){continue}
    $key=([string]$k.Key).ToLowerInvariant()
    if(-not $key){$key=([string]$k.Data).ToLowerInvariant()}
    if($key -and $sets[$kind].ContainsKey($key)){
      AddAlert 'REVIVAL' (TT 'revival') ([string]$k.Key) ((TT 'revivalMsg')+' - '+(TT 'revivalScan')+' | '+$k.Name);$found++
    }
  }
  return $found
}
function Save-GuardBaseline{
  $snap=Snapshot
  # never persist a broken snapshot as "the system has nothing" - it would turn every
  # service/task into an "added while guard was off" alert on next start
  if(-not $snap -or -not $snap.Usable){return $false}
  $svc=@();foreach($n in $snap.Svc.Keys){$svc+=[PSCustomObject]@{N=$n;P=[string]$snap.Svc[$n]}}
  $drv=@();foreach($n in $snap.Drv.Keys){$drv+=[PSCustomObject]@{N=$n;P=[string]$snap.Drv[$n]}}
  $tsk=@(CArray $snap.Task.Keys)
  $run=@();foreach($n in $snap.Run.Keys){$run+=[PSCustomObject]@{K=$n;V=[string]$snap.Run[$n]}}
  $sh=@();foreach($n in $snap.Shell.Keys){$sh+=[PSCustomObject]@{K=$n;V=[string]$snap.Shell[$n]}}
  $bl=[PSCustomObject]@{Time=[DateTime]::Now.ToString('yyyy-MM-dd HH:mm:ss');Svc=$svc;Drv=$drv;Task=$tsk;Run=$run;Shell=$sh}
  try{Write-JSON-Atomic $script:BaselinePath $bl 5;return $true}catch{return $false}
}
function Check-OfflineChanges{
  if(-not(Test-Path -LiteralPath $script:BaselinePath)){return 0}
  $bl=Read-JSON $script:BaselinePath
  if(-not $bl){Remove-Item -LiteralPath $script:BaselinePath -Force -ErrorAction SilentlyContinue;return 0}
  $cur=Snapshot;$idx=Get-OwnerIndex;$found=0
  $oldSvc=@(CArray $bl.Svc|ForEach-Object{$_.N});$oldDrv=@(CArray $bl.Drv|ForEach-Object{$_.N})
  $oldTask=@(CArray $bl.Task);$oldRun=@(CArray $bl.Run|ForEach-Object{$_.K})
  foreach($n in $cur.Svc.Keys){if($oldSvc -notcontains $n){
    $own=Resolve-Owner $cur.Svc[$n] $idx
    $d=if($own){((TT 'ownerGuess')+' '+$own+' | '+$cur.Svc[$n])}else{((TT 'ownerUnknown')+' | '+$cur.Svc[$n])}
    AddAlert 'OFFLINE' (TT 'offlineScan') ('SVC: '+$n) $d;$found++
  }}
  foreach($n in $cur.Drv.Keys){if($oldDrv -notcontains $n){
    $own=Resolve-Owner $cur.Drv[$n] $idx
    $d=if($own){((TT 'ownerGuess')+' '+$own+' | '+$cur.Drv[$n])}else{((TT 'ownerUnknown')+' | '+$cur.Drv[$n])}
    AddAlert 'OFFLINE' (TT 'offlineScan') ('DRV: '+$n) $d;$found++
  }}
  foreach($n in $cur.Task.Keys){if($oldTask -notcontains $n){AddAlert 'OFFLINE' (TT 'offlineScan') ('TASK: '+$n) '';$found++}}
  foreach($n in $cur.Run.Keys){if($oldRun -notcontains $n){
    $own=Resolve-Owner $cur.Run[$n] $idx
    $d=if($own){((TT 'ownerGuess')+' '+$own+' | '+$cur.Run[$n])}else{((TT 'ownerUnknown')+' | '+$cur.Run[$n])}
    AddAlert 'OFFLINE' (TT 'offlineScan') ('RUN: '+$n) $d;$found++
  }}
  if($found -gt 0){AddAlert 'INFO' (TT 'offlineScan') ((TT 'offlineFound') -f $found) ($bl.Time)}
  Remove-Item -LiteralPath $script:BaselinePath -Force -ErrorAction SilentlyContinue
  return $found
}

# ============ RECORD LAYER ============
function Find-OwnerRule($path){
  $best=$null;$bl=0
  foreach($e in (Read-RuleFiles)){
    foreach($d in (CArray $e.Rule.Dirs)){
      if((Test-Under $path $d) -and $d.Length -gt $bl){$best=$e;$bl=$d.Length}
    }
  }
  return $best
}
function Finish-Recording{
  if(-not $script:recording){return}
  $script:recording=$false
  $timer.Interval=5000
  if(-not $script:on){$timer.Stop()}
  $btnRec.Text=(TT 'recorderBtn');$btnRec.BackColor=[System.Drawing.Color]::FromArgb(220,235,250)
  $lblRec.Text=(TT 'recorderIdle');$lblRec.ForeColor=[System.Drawing.Color]::Gray
  $cur=Snapshot
  $script:base=$cur
  $curDirs=Snapshot-Dirs
  $d=[PSCustomObject]@{Svc=@();Drv=@();Task=@();Run=@();Shell=@();Dirs=@()}
  foreach($n in $cur.Svc.Keys){if(-not $script:recBase.Svc.ContainsKey($n)){$d.Svc+=([PSCustomObject]@{Name=$n;Path=$cur.Svc[$n]})}}
  foreach($n in $cur.Drv.Keys){if(-not $script:recBase.Drv.ContainsKey($n)){$d.Drv+=([PSCustomObject]@{Name=$n;Path=$cur.Drv[$n]})}}
  foreach($n in $cur.Task.Keys){if(-not $script:recBase.Task.ContainsKey($n)){$d.Task+=$n}}
  foreach($n in $cur.Run.Keys){if(-not $script:recBase.Run.ContainsKey($n)){$d.Run+=([PSCustomObject]@{Key=$n;Value=$cur.Run[$n]})}}
  foreach($n in $cur.Shell.Keys){if(-not $script:recBase.Shell.ContainsKey($n)){$d.Shell+=([PSCustomObject]@{Path=$n;Name=$cur.Shell[$n]})}}
  foreach($n in $curDirs.Keys){if(-not $script:recDirBase.ContainsKey($n)){$d.Dirs+=$n}}
  $total=$d.Svc.Count+$d.Drv.Count+$d.Task.Count+$d.Run.Count+$d.Shell.Count+$d.Dirs.Count
  if($total -eq 0){AddAlert 'INFO' (TT 'noDiff') '' '';return}
  # auto-merge: only when policy allows
  if(Get-Policy 'AutoMergeRule'){
    $owner=$null
    foreach($dir in $d.Dirs){$owner=Find-OwnerRule $dir;if($owner){break}}
    if($owner){Merge-Rule $owner.Rule $d|Out-Null;Write-JSON-Atomic $owner.File $owner.Rule 6;Clear-TombstoneFor $owner.Rule;AddAlert 'INFO' (TT 'autoMerged') $owner.Rule.Name ('+'+ $total+' items');return}
  }
  $guess=''
  foreach($dir in $d.Dirs){
    $leaf=Split-Path -Leaf $dir
    if($leaf -match '^[0-9]+$'){continue}
    if($leaf -in @('common','steamapps','bin','appcache','config','logs')){continue}
    $guess=$leaf;break
  }
  if(-not $guess -and $d.Svc.Count -gt 0){$guess=$d.Svc[0].Name}
  if(-not $guess){$guess=(TT 'detectInstall')}
  $ans=[System.Windows.Forms.MessageBox]::Show((((TT 'askYesNo') -f $guess)),(TT 'title'),'YesNo','Question')
  if($ans -ne [System.Windows.Forms.DialogResult]::Yes){AddAlert 'INFO' (TT 'skipped') $guess '';return}
  $rule=New-Rule $guess $d
  $path=Save-Rule $rule
  AddAlert 'INFO' (TT 'saved') $guess $path
}

# ============ UI ============
$fn=New-Object System.Drawing.Font('Microsoft YaHei',11)
$fs=New-Object System.Drawing.Font('Microsoft YaHei',10)
$ft=New-Object System.Drawing.Font('Microsoft YaHei',17,[System.Drawing.FontStyle]::Bold)
$form=New-Object System.Windows.Forms.Form
$form.Text=(TT 'title');$form.Size=New-Object System.Drawing.Size(700,585)
$form.StartPosition='CenterScreen';$form.FormBorderStyle='FixedDialog';$form.MaximizeBox=$false
$form.BackColor=[System.Drawing.Color]::FromArgb(248,248,248)
function New-Label($text,$x,$y,$w,$h,$font){$l=New-Object System.Windows.Forms.Label;$l.Text=$text;$l.Font=$font;$l.Location=New-Object System.Drawing.Point($x,$y);$l.Size=New-Object System.Drawing.Size($w,$h);return $l}
function New-Button($text,$x,$y,$w,$h,$font){$b=New-Object System.Windows.Forms.Button;$b.Text=$text;$b.Font=$font;$b.Location=New-Object System.Drawing.Point($x,$y);$b.Size=New-Object System.Drawing.Size($w,$h);return $b}
$lbl=New-Label (TT 'title') 24 16 400 32 $ft;$form.Controls.Add($lbl)
$lblSub=New-Label (TT 'sub') 24 48 640 24 $fs;$lblSub.ForeColor=[System.Drawing.Color]::Gray;$form.Controls.Add($lblSub)
$btnToggle=New-Button (TT 'start') 24 84 200 44 (New-Object System.Drawing.Font('Microsoft YaHei',13,[System.Drawing.FontStyle]::Bold))
$btnToggle.BackColor=[System.Drawing.Color]::FromArgb(220,240,220);$form.Controls.Add($btnToggle)
$lblStatus=New-Label (TT 'off') 240 94 420 30 (New-Object System.Drawing.Font('Microsoft YaHei',12,[System.Drawing.FontStyle]::Bold))
$lblStatus.ForeColor=[System.Drawing.Color]::FromArgb(120,120,120);$form.Controls.Add($lblStatus)
$lblTip=New-Label (TT 'tip') 24 136 640 26 $fs;$lblTip.ForeColor=[System.Drawing.Color]::Gray;$form.Controls.Add($lblTip)
$alert=New-Object System.Windows.Forms.ListBox
$alert.Font=$fn;$alert.Location=New-Object System.Drawing.Point(24,172);$alert.Size=New-Object System.Drawing.Size(640,240)
$alert.HorizontalScrollbar=$true;$form.Controls.Add($alert)
$btnExit=New-Button (TT 'exit') 24 440 200 40 $fn;$form.Controls.Add($btnExit)
$btnStartup=New-Button (TT 'startupView') 234 440 210 40 $fn;$form.Controls.Add($btnStartup)
$btnTrace=New-Button (TT 'shellTrace') 454 440 210 40 $fn;$form.Controls.Add($btnTrace)
$btnRec=New-Button (TT 'recorderBtn') 24 490 210 40 $fn;$btnRec.BackColor=[System.Drawing.Color]::FromArgb(220,235,250);$form.Controls.Add($btnRec)
$lblRec=New-Label (TT 'recorderIdle') 250 500 420 28 (New-Object System.Drawing.Font('Microsoft YaHei',11,[System.Drawing.FontStyle]::Bold))
$lblRec.ForeColor=[System.Drawing.Color]::Gray;$form.Controls.Add($lblRec)

# alert context menu
$ctx=New-Object System.Windows.Forms.ContextMenuStrip
$miCopyName=New-Object System.Windows.Forms.ToolStripMenuItem;$miCopyName.Text=(TT 'copyName')
$miCopyName.Add_Click({
  if($alert.SelectedIndex -lt 0){return}
  $s=[string]$alert.Items[$alert.SelectedIndex]
  $p=$s.IndexOf(': ')
  if($p -ge 0){$s=$s.Substring($p+2)}
  $p2=$s.IndexOf('  ')
  if($p2 -gt 0){$s=$s.Substring(0,$p2)}
  [System.Windows.Forms.Clipboard]::SetText($s)
})
$miCopy=New-Object System.Windows.Forms.ToolStripMenuItem;$miCopy.Text=(TT 'copy')
$miCopy.Add_Click({if($alert.SelectedIndex -ge 0){[System.Windows.Forms.Clipboard]::SetText([string]$alert.Items[$alert.SelectedIndex])}})
$miDel=New-Object System.Windows.Forms.ToolStripMenuItem;$miDel.Text=(TT 'delSel')
$miDel.Add_Click({while($alert.SelectedIndices.Count -gt 0){$i=$alert.SelectedIndices[0];$alert.Items.RemoveAt($i);if($i -lt $script:alertKinds.Count){$script:alertKinds.RemoveAt($i)}};Save-Log})
$miClear=New-Object System.Windows.Forms.ToolStripMenuItem;$miClear.Text=(TT 'clear')
$miClear.Add_Click({$alert.Items.Clear();$script:alertKinds.Clear();Save-Log})
$ctx.Items.Add($miCopyName)|Out-Null;$ctx.Items.Add($miCopy)|Out-Null;$ctx.Items.Add($miDel)|Out-Null;$ctx.Items.Add($miClear)|Out-Null
$alert.ContextMenuStrip=$ctx

# startup window
$sf=New-Object System.Windows.Forms.Form
$sf.Text=(TT 'startupTitle');$sf.Size=New-Object System.Drawing.Size(820,560)
$sf.StartPosition='CenterParent';$sf.FormBorderStyle='FixedDialog';$sf.MaximizeBox=$false;$sf.MinimizeBox=$false
$sfList=New-Object System.Windows.Forms.ListBox
$sfList.Font=$fn;$sfList.Dock='Fill';$sfList.HorizontalScrollbar=$true
$sf.Controls.Add($sfList)
$sfCtx=New-Object System.Windows.Forms.ContextMenuStrip
$sfDisable=New-Object System.Windows.Forms.ToolStripMenuItem;$sfDisable.Text=(TT 'disableItem')
$sfEnable=New-Object System.Windows.Forms.ToolStripMenuItem;$sfEnable.Text=(TT 'enableItem')
$sfRefresh=New-Object System.Windows.Forms.ToolStripMenuItem;$sfRefresh.Text=(TT 'refreshList')
$sfCopy=New-Object System.Windows.Forms.ToolStripMenuItem;$sfCopy.Text=(TT 'copyName')
$sfClose=New-Object System.Windows.Forms.ToolStripMenuItem;$sfClose.Text=(TT 'close')
$sfCtx.Items.Add($sfDisable)|Out-Null;$sfCtx.Items.Add($sfEnable)|Out-Null;$sfCtx.Items.Add($sfRefresh)|Out-Null;$sfCtx.Items.Add($sfCopy)|Out-Null;$sfCtx.Items.Add($sfClose)|Out-Null
$sfList.ContextMenuStrip=$sfCtx

# trace window
$tf=New-Object System.Windows.Forms.Form
$tf.Text=(TT 'shellTraceTitle');$tf.Size=New-Object System.Drawing.Size(900,700)
$tf.StartPosition='CenterParent';$tf.FormBorderStyle='FixedDialog';$tf.MaximizeBox=$false;$tf.MinimizeBox=$false
$tfHint=New-Label (TT 'traceHint') 20 14 850 24 $fs;$tfHint.ForeColor=[System.Drawing.Color]::Gray;$tf.Controls.Add($tfHint)
$tfList=New-Object System.Windows.Forms.ListBox
$tfList.Font=$fn;$tfList.Location=New-Object System.Drawing.Point(20,44);$tfList.Size=New-Object System.Drawing.Size(840,380)
$tfList.HorizontalScrollbar=$true;$tf.Controls.Add($tfList)
$tfDetail=New-Label '' 20 432 840 130 $fs
$tfDetail.BorderStyle='FixedSingle';$tfDetail.BackColor=[System.Drawing.Color]::White
$tf.Controls.Add($tfDetail)
$tfCtx=New-Object System.Windows.Forms.ContextMenuStrip
$tfCp=New-Object System.Windows.Forms.ToolStripMenuItem;$tfCp.Text=(TT 'copyItem')
$tfCpPath=New-Object System.Windows.Forms.ToolStripMenuItem;$tfCpPath.Text=(TT 'copyPath')
$tfOpen=New-Object System.Windows.Forms.ToolStripMenuItem;$tfOpen.Text=(TT 'openFolder')
$tfDis=New-Object System.Windows.Forms.ToolStripMenuItem;$tfDis.Text=(TT 'disableThis')
$tfRf=New-Object System.Windows.Forms.ToolStripMenuItem;$tfRf.Text=(TT 'refresh')
$tfCtx.Items.Add($tfOpen)|Out-Null;$tfCtx.Items.Add($tfCpPath)|Out-Null;$tfCtx.Items.Add($tfCp)|Out-Null;$tfCtx.Items.Add($tfDis)|Out-Null;$tfCtx.Items.Add($tfRf)|Out-Null
$tfList.ContextMenuStrip=$tfCtx

# verdict tables
$script:criticalPrefixes=@('Microsoft','Windows','WSearch','W32Time','Winmgmt','WinRM','BITS','wuauserv','Dnscache','Dhcp','PlugPlay','ProfSvc','Schedule','FontCache','ShellHW','Spooler','Themes','SysMain','Superfetch','FDResPub','FunctionDiscovery','HomeGroup','IKEEXT','MpsSvc','SharedAccess','StorSvc','TimeBroker','UserManager','CDPSvc','CoreMessaging','DeviceAssociation','DeviceSetup','DispBroker','gpsvc','HvHost','Iphlp','lfsvc','Ngc','Nla','NSI','OneSync','Wbio','WCM','WpnService','Lsa','Sam','Sens','Pca','UxSms','Wudf','Wdi','Wlan','UmRdp','Delivery')
function Get-StartupVerdict($kind,$name,$path){
  if($kind -eq 'SVC' -or $kind -eq 'DRV'){
    # HARD RULE first: Start 0(Boot) / 1(System) means Windows needs it to boot.
    # Name prefixes and path checks alone cannot catch this - 429 drivers use a
    # relative ImagePath and 123 of them are Boot/System start.
    $sv=$null
    try{$sv=(Get-ItemProperty -LiteralPath ('HKLM:\SYSTEM\CurrentControlSet\Services\'+$name) -Name Start -ErrorAction Stop).Start}catch{}
    if($null -ne $sv -and [int]$sv -in @(0,1)){
      return [PSCustomObject]@{Level=(TT 'sysCritical');Advice=(TT 'adviceCritical');Critical=$true}
    }
    foreach($p in $script:criticalPrefixes){if($name.StartsWith($p,[StringComparison]::OrdinalIgnoreCase)){return [PSCustomObject]@{Level=(TT 'sysCritical');Advice=(TT 'adviceCritical');Critical=$true}}}
    $pp=Get-ExePath $path
    if(Is-SystemPath $pp){return [PSCustomObject]@{Level=(TT 'sysPathItem');Advice=(TT 'adviceCritical');Critical=$true}}
    return [PSCustomObject]@{Level=(TT 'thirdParty');Advice=(TT 'adviceThird');Critical=$false}
  }
  if($kind -eq 'TASK' -and (([string]$name) -like '\Microsoft\*' -or ([string]$name) -like 'Microsoft\*')){
    return [PSCustomObject]@{Level=(TT 'sysCritical');Advice=(TT 'adviceCritical');Critical=$true}
  }
  return [PSCustomObject]@{Level=(TT 'thirdParty');Advice=(TT 'adviceThird');Critical=$false}
}
function Refresh-Startup{
  $script:startupItems=@();$sfList.Items.Clear()
  Get-CimInstance Win32_Service -ErrorAction SilentlyContinue|Where-Object{$_.StartMode -in @('Auto','Disabled')}|ForEach-Object{
    $mark=if($_.StartMode -eq 'Disabled'){'[DISABLED] '}else{''}
    $v=Get-StartupVerdict 'SVC' $_.Name $_.PathName
    $script:startupItems+=[PSCustomObject]@{Kind='SVC';Name=$_.Name;Data=$_.PathName;V=$v}
    $sfList.Items.Add($v.Level+' ['+(TT 'svcAuto')+'] '+$mark+$_.Name+' | '+(TT 'advice')+': '+$v.Advice+'  '+$_.PathName)|Out-Null
  }
  Get-CimInstance Win32_SystemDriver -ErrorAction SilentlyContinue|Where-Object{$_.StartMode -in @('Boot','System','Auto','Disabled')}|ForEach-Object{
    $mark=if($_.StartMode -eq 'Disabled'){'[DISABLED] '}else{''}
    $v=Get-StartupVerdict 'DRV' $_.Name $_.PathName
    $script:startupItems+=[PSCustomObject]@{Kind='DRV';Name=$_.Name;Data=$_.PathName;V=$v}
    $sfList.Items.Add($v.Level+' ['+$_.StartMode+'] '+$mark+$_.Name+' | '+(TT 'advice')+': '+$v.Advice+'  '+$_.PathName)|Out-Null
  }
  if(Get-Command Get-ScheduledTask -ErrorAction SilentlyContinue){
  Get-ScheduledTask -ErrorAction SilentlyContinue|Where-Object{$_.State -in @('Ready','Disabled') -and $_.Triggers.Count -gt 0}|ForEach-Object{
    $full=$_.TaskPath+$_.TaskName;$mark=if($_.State -eq 'Disabled'){'[DISABLED] '}else{''}
    $v=Get-StartupVerdict 'TASK' $full ''
    $script:startupItems+=[PSCustomObject]@{Kind='TASK';Name=$full;Data=$_.TaskName;V=$v}
    $sfList.Items.Add($v.Level+' ['+(TT 'taskItem')+'] '+$mark+$full+' | '+(TT 'advice')+': '+$v.Advice)|Out-Null
  }
  }
  foreach($rk in $script:runKeys){
    if(-not(Test-Path -LiteralPath $rk)){continue}
    $rp=Get-ItemProperty -LiteralPath $rk -ErrorAction SilentlyContinue
    if(-not $rp){continue}
    $rp.PSObject.Properties|Where-Object{$_.Name -notlike 'PS*'}|ForEach-Object{
      $v=Get-StartupVerdict 'RUN' $_.Name ([string]$_.Value)
      $script:startupItems+=[PSCustomObject]@{Kind='RUN';Name=$_.Name;Data=$rk;V=$v}
      $sfList.Items.Add($v.Level+' ['+(TT 'runItem')+'] '+$_.Name+' | '+(TT 'advice')+': '+$v.Advice+'  '+$_.Value)|Out-Null
    }
  }
  # RUN values we disabled are gone from the Run key; list them from the sidecar
  # so the user can actually enable them again.
  $rbAll=Get-RunBackups
  foreach($pr in $rbAll.PSObject.Properties){
    $b=$pr.Value;$still=$false
    try{Get-ItemProperty -LiteralPath ([string]$b.Key) -Name ([string]$b.Name) -ErrorAction Stop|Out-Null;$still=$true}catch{}
    if($still){continue}
    $vv=[PSCustomObject]@{Level=(TT 'thirdParty');Advice=(TT 'adviceThird');Critical=$false}
    $script:startupItems+=[PSCustomObject]@{Kind='RUN';Name=[string]$b.Name;Data=[string]$b.Key;V=$vv}
    $sfList.Items.Add((TT 'thirdParty')+' ['+(TT 'runItem')+'] '+$b.Name+'  ['+(TT 'disabledTag')+']  '+$b.Value)|Out-Null
  }
  foreach($fd in @((Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Startup'),(Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs\Startup'))){
    if(-not(Test-Path -LiteralPath $fd)){continue}
    Get-ChildItem -LiteralPath $fd -File -ErrorAction SilentlyContinue|ForEach-Object{
      # a disabled shortcut keeps its .disabled suffix - mark it and let "enable" work on it
      $isOff=$_.Name -like '*.disabled'
      $showName=if($isOff){$_.Name.Substring(0,$_.Name.Length-9)+'  ['+(TT 'disabledTag')+']'}else{$_.Name}
      $v=Get-StartupVerdict 'FOLDER' $_.Name ''
      $script:startupItems+=[PSCustomObject]@{Kind='FOLDER';Name=$showName;Data=$_.FullName;V=$v;Disabled=$isOff}
      $sfList.Items.Add($v.Level+' ['+(TT 'folderItem')+'] '+$showName+' | '+(TT 'advice')+': '+$v.Advice+'  '+$_.FullName)|Out-Null
    }
  }
}
function Get-ShellVerdict($exe,$cmd,$owner,$handler){
  # only path INSIDE Windows dirs is system-builtin; a missing command line is NOT proof of it
  if($exe -and (Is-SystemPath $exe)){return [PSCustomObject]@{Level=(TT 'sysBuiltin');Advice=(TT 'adviceKeep')}}
  # No command key at all: a built-in shell verb (Pin to Home / Remove properties /
  # Update encryption settings ...). There is no file and no folder to inspect - the
  # old code called these "unknown source", which is exactly what looked useless.
  if(-not $cmd -and -not $handler){
    # no command + no COM handler + no owner = OS built-in verb
    # but if it resolves to an owner, keep it "check first" instead of blessing it
    if($owner){return [PSCustomObject]@{Level=(TT 'unknownSoft');Advice=(TT 'adviceCheck')}}
    return [PSCustomObject]@{Level=(TT 'sysBuiltin');Advice=(TT 'adviceKeep')}
  }
  # A handler that is NOT a CLSID is an explorer-internal command alias
  # ("Taskband Pin" / "Start Menu Pin"): no dll, no folder, purely OS-provided.
  if(-not $cmd -and $handler -and $handler -notmatch '^\{[0-9A-Fa-f\-]{36}\}$'){
    return [PSCustomObject]@{Level=(TT 'sysBuiltin');Advice=(TT 'adviceKeep')}
  }
  # A command that is only the pass-through placeholder ("%1" %*) is the standard
  # open / runas / print verb implemented by the shell itself - not an unknown source.
  if(-not $handler -and $cmd -and $cmd -match '^\s*"%1"\s*(\*|%1|%\*)?\s*$'){
    return [PSCustomObject]@{Level=(TT 'sysBuiltin');Advice=(TT 'adviceKeep')}
  }
  # NOTE: do not return early for "handler but no command" here - a COM handler that
  # resolved to a known vendor (7-Zip / WPS / OneDrive) still deserves the vendor rules
  # below; returning here made every COM entry look like an unknown source.
  # bare system commands (cmd.exe / powershell.exe / explorer.exe with no absolute path)
  $bareSys=@('cmd.exe','powershell.exe','pwsh.exe','explorer.exe','rundll32.exe','regsvr32.exe','notepad.exe','mmc.exe')
  $first=if($cmd){([string]$cmd).Trim().Split(' ')[0].Trim('"') }else{''}
  if($first -and ($bareSys -contains $first.ToLowerInvariant())){return [PSCustomObject]@{Level=(TT 'sysBuiltin');Advice=(TT 'adviceKeep')}}
  $vendors=@('Microsoft','Windows','Visual Studio','WinRAR','7-Zip','PotPlayer','Notepad++','Adobe','Google','Mozilla','IDM','Internet Download Manager','Bandizip','Foxit',([char]0x798F+[char]0x542C),'VLC','Steam','NVIDIA','Intel','ACDSee','VS Code',
    'WPS','Kingsoft','OneDrive','Tencent','Baidu','Qihoo','360','Sogou','Xunlei','Aliyun','Huawei','Realtek','Logitech','Razer','Corsair','Dropbox','Box','Evernote','JetBrains','GitHub','Git for Windows','Tortoise')
  $ownerLc=([string]$owner).ToLowerInvariant()
  foreach($v in $vendors){if($owner -and $ownerLc.Contains(([string]$v).ToLowerInvariant())){return [PSCustomObject]@{Level=(TT 'commonSoft');Advice=(TT 'adviceOptional')}}}
  if($owner){return [PSCustomObject]@{Level=(TT 'unknownSoft');Advice=(TT 'adviceCheck')}}
  if($exe -and $exe.StartsWith('C:\Program Files',[StringComparison]::OrdinalIgnoreCase)){return [PSCustomObject]@{Level=(TT 'commonSoft');Advice=(TT 'adviceOptional')}}
  return [PSCustomObject]@{Level=(TT 'unknownSoft');Advice=(TT 'adviceCheck')}
}
function Refresh-Trace{
  $script:traceItems=@();$tfList.Items.Clear()
  $idx=Get-OwnerIndex
  $all=@()
  foreach($sr in $script:shellRoots){
    if(-not(Test-Path -LiteralPath $sr)){continue}
    Get-ChildItem -LiteralPath $sr -ErrorAction SilentlyContinue|Where-Object{-not $_.PSChildName.StartsWith('_')}|ForEach-Object{
      $isCom=([string]$sr -match '(?i)\\shellex\\')
      $cmd='';$handler=''
      if($isCom){
        # COM handler: the key's default value IS the CLSID. Some keys leave it empty
        # and use the KEY NAME as the CLSID instead; a few store an explorer-internal
        # command alias ("Taskband Pin" / "Start Menu Pin") that has no file at all.
        $hp=Get-ItemProperty -LiteralPath $_.PSPath -ErrorAction SilentlyContinue
        if($hp){$handler=([string]$hp.'(default)').Trim()}
        if(-not $handler -and ([string]$_.PSChildName -match '^\{[0-9A-Fa-f\-]{36}\}$')){$handler=[string]$_.PSChildName}
      }else{
        $cmdFile=Join-Path $_.PSPath 'command'
        if(Test-Path -LiteralPath $cmdFile){$cp=Get-ItemProperty -LiteralPath $cmdFile -ErrorAction SilentlyContinue;if($cp){$cmd=[string]$cp.'(default)'}}
        if(-not $cmd){
          $hp=Get-ItemProperty -LiteralPath $_.PSPath -ErrorAction SilentlyContinue
          if($hp -and $hp.PSObject.Properties['ExplorerCommandHandler']){$handler=[string]$hp.ExplorerCommandHandler}
          if(-not $handler -and $hp -and $hp.PSObject.Properties['DelegateExecute']){$handler=[string]$hp.DelegateExecute}
        }
      }
      # resolve the REAL source file: exe, rundll32 dll, CLSID -> InprocServer32 dll,
      # or a COM handler CLSID read from a shellex key
      $srcRef=$cmd
      if(-not $srcRef -and $handler){$srcRef=$handler}
      $file=Get-ShellSourceFile $srcRef
      $dir=if($file){Split-Path -Parent $file}else{''}
      $vendor=Get-FileVendor $file
      $owner=if($file){Resolve-Owner $file $idx}else{''}
      # a 1-2 char owner is usually a Windows app alias ("Photos"); the file's own
      # version info names the real product, so prefer it in that case
      if($vendor -and (-not $owner -or ([string]$owner).Length -lt 6)){$owner=$vendor}
      $v=Get-ShellVerdict $file $cmd $owner $handler
      # show EVERY shell key, including unknown-owner ones - those are exactly what needs review
      # "concern unknown" next to "system builtin" reads like a contradiction; a verb
      # with no command key is simply an OS-provided one
      # an explorer-internal alias (handler not a CLSID) is OS-provided; saying
      # "unknown owner" next to "system builtin" is contradictory
      $isAlias=($handler -and ([string]$handler -notmatch '^\{[0-9A-Fa-f\-]{36}\}$'))
      $ownerText=if($owner){$owner}elseif($isAlias -or (-not $cmd -and -not $handler)){(TT 'builtinOwner')}else{(TT 'ownerUnknown')}
      $verb=[string]$_.PSChildName
      if($sr -match '\\([^\\]+)\\shellex\\ContextMenuHandlers$'){$scope=$Matches[1]+'(COM)'}
      elseif($sr -match '\\([^\\]+)\\shell$'){$scope=$Matches[1]}
      else{$scope='shell'}
      $all+=[PSCustomObject]@{Name=$verb;Owner=$ownerText;Scope=$scope;PSPath=$_.PSPath;Cmd=$cmd;Exe=$file;Dir=$dir;Vendor=$vendor;Handler=$handler;IsCom=$isCom;Level=[string]$v.Level;AdviceText=[string]$v.Advice}
    }
  }
  # The same verb is registered under several roots (*, Folder, Directory,
  # AllFilesystemObjects...). Listing it four times is pure noise; merge them and let
  # the scope column show every root it lives in.
  $merged=@();$map=@{}
  foreach($it in $all){
    $k=(([string]$it.Name)+'|'+([string]$it.Cmd)).ToLowerInvariant()
    if($map.ContainsKey($k)){
      $m=$map[$k]
      if([string]$m.Scope -notlike ('*'+[string]$it.Scope+'*')){$m.Scope=[string]$m.Scope+'/'+[string]$it.Scope}
    }else{$map[$k]=$it;$merged+=$it}
  }
  foreach($it in $merged){
    $script:traceItems+=$it
    # the folder is the whole point: without it the row says nothing about where it came from
    $line=[string]$it.Level+' | '+[string]$it.Owner+' | '+[string]$it.Name
    if($it.Scope){$line+=' ['+[string]$it.Scope+']'}
    if($it.Dir){$line+='  ==>  '+[string]$it.Dir}
    elseif($it.Handler -and ([string]$it.Handler -notmatch '^\{[0-9A-Fa-f\-]{36}\}$')){$line+='  ==>  ['+(TT 'builtinCmd')+': '+[string]$it.Handler+']'}
    elseif($it.Handler){$line+='  ==>  [COM: '+[string]$it.Handler+' / no dll]'}
    elseif(-not $it.Cmd){$line+='  ==>  ['+(TT 'builtinVerb')+']'}
    $tfList.Items.Add($line)|Out-Null
  }
  if($script:traceItems.Count -eq 0){$tfList.Items.Add((TT 'noTrace'))|Out-Null}
}
function Update-TraceDetail{
  if($tfList.SelectedIndex -lt 0 -or $tfList.SelectedIndex -ge $script:traceItems.Count){$tfDetail.Text='';return}
  $it=$script:traceItems[$tfList.SelectedIndex]
  $L=@()
  $regKey=([string]$it.PSPath) -replace '^Microsoft\.PowerShell\.Core\\Registry::',''
  $L+=((TT 'registryLabel')+': '+$regKey)
  if($it.Cmd){$L+=((TT 'cmdLabel')+': '+[string]$it.Cmd)}
  if($it.Exe){$L+=((TT 'fileLabel')+': '+[string]$it.Exe)}
  if($it.Dir){$L+=((TT 'dirLabel')+': '+[string]$it.Dir)}
  if($it.Vendor){$L+=((TT 'vendorLabel')+': '+[string]$it.Vendor)}
  if($it.Handler){$L+=((TT 'handlerLabel')+': '+[string]$it.Handler)}
  if($it.AdviceText){$L+=((TT 'advice')+': '+[string]$it.AdviceText)}
  $tfDetail.Text=($L -join "`r`n")
}
function Open-TraceFolder{
  if($tfList.SelectedIndex -lt 0 -or $tfList.SelectedIndex -ge $script:traceItems.Count){return}
  $it=$script:traceItems[$tfList.SelectedIndex]
  $t=[string]$it.Exe
  if(-not $t){$t=[string]$it.Dir}
  if(-not $t){
    # built-in alias / COM key with no dll - say WHY instead of "not found"
    $msg=(TT 'builtinNoFile')+"`r`n`r`n"+(TT 'registryLabel')+': '+(([string]$it.PSPath) -replace '^Microsoft\.PowerShell\.Core\\Registry::','')
    [System.Windows.Forms.MessageBox]::Show($msg,(TT 'title'),'OK','Information');return
  }
  if(-not (Test-Path -LiteralPath $t)){[System.Windows.Forms.MessageBox]::Show((TT 'noPath'),(TT 'title'));return}
  $explorer=Join-Path $env:WINDIR 'explorer.exe'
  if(Test-Path -LiteralPath $t -PathType Leaf){Start-Process -FilePath $explorer -ArgumentList ('/select,"'+$t+'"')}
  else{Start-Process -FilePath $explorer -ArgumentList ('"'+$t+'"')}
}

# disable/enable startup items
$sfDisable.Add_Click({
  if($sfList.SelectedIndex -lt 0 -or $sfList.SelectedIndex -ge $script:startupItems.Count){return}
  $it=$script:startupItems[$sfList.SelectedIndex]
  if($it.V.Critical){[System.Windows.Forms.MessageBox]::Show((TT 'cannotDisable'),(TT 'title'),'OK','Warning');return}
  if([System.Windows.Forms.MessageBox]::Show((TT 'confirmDisable'),(TT 'title'),'YesNo','Warning') -ne [System.Windows.Forms.DialogResult]::Yes){return}
  try{
    switch($it.Kind){
      'SVC'{
        $sp='HKLM:\SYSTEM\CurrentControlSet\Services\'+$it.Name
        $sv0=$null;try{$sv0=(Get-ItemProperty -LiteralPath $sp -Name Start -ErrorAction Stop).Start}catch{}
        # second gate: even if the verdict said third-party, never disable Boot/System
        if($null -ne $sv0 -and [int]$sv0 -in @(0,1)){throw 'boot/system service - refusing to disable'}
        if($null -ne $sv0){Save-DisabledOrigin 'SVC' $it.Name ([int]$sv0)}
        Set-ItemProperty -LiteralPath $sp -Name Start -Value 4 -ErrorAction Stop
      }
      'DRV'{
        $sp='HKLM:\SYSTEM\CurrentControlSet\Services\'+$it.Name
        $sv0=$null;try{$sv0=(Get-ItemProperty -LiteralPath $sp -Name Start -ErrorAction Stop).Start}catch{}
        if($null -ne $sv0 -and [int]$sv0 -in @(0,1)){throw 'boot/system driver - refusing to disable'}
        if($null -ne $sv0){Save-DisabledOrigin 'DRV' $it.Name ([int]$sv0)}
        Set-ItemProperty -LiteralPath $sp -Name Start -Value 4 -ErrorAction Stop
      }
      'TASK'{$tp=Split-Path -Parent $it.Name;if(-not $tp){$tp='\'};Disable-ScheduledTask -TaskName $it.Data -TaskPath $tp -ErrorAction Stop|Out-Null}
      'RUN'{
        $rk0=[string]$it.Data;$vn0=[string]$it.Name
        $val=''
        try{$val=[string](Get-ItemProperty -LiteralPath $rk0 -Name $vn0 -ErrorAction Stop).$vn0}catch{}
        Save-RunBackup $rk0 $vn0 $val
        Remove-ItemProperty -LiteralPath $rk0 -Name $vn0 -ErrorAction Stop
      }
      'FOLDER'{
        if($it.Data -like '*.disabled'){throw 'already disabled'}
        Rename-Item -LiteralPath $it.Data -NewName ((Split-Path -Leaf $it.Data)+'.disabled') -ErrorAction Stop
      }
    }
    AddAlert 'INFO' (TT 'disabledOk') $it.Name '';Refresh-Startup
  }catch{[System.Windows.Forms.MessageBox]::Show($_.Exception.Message,(TT 'title'))}
})
$sfEnable.Add_Click({
  if($sfList.SelectedIndex -lt 0 -or $sfList.SelectedIndex -ge $script:startupItems.Count){return}
  $it=$script:startupItems[$sfList.SelectedIndex]
  try{
    switch($it.Kind){
      'SVC'{
        $sp='HKLM:\SYSTEM\CurrentControlSet\Services\'+$it.Name
        $orig=Get-DisabledOrigin 'SVC' $it.Name
        if($null -ne $orig){Set-ItemProperty -LiteralPath $sp -Name Start -Value $orig -ErrorAction Stop;Remove-DisabledOrigin 'SVC' $it.Name}
        else{Set-Service -Name $it.Name -StartupType Automatic -ErrorAction Stop}
      }
      'DRV'{
        $sp='HKLM:\SYSTEM\CurrentControlSet\Services\'+$it.Name
        $orig=Get-DisabledOrigin 'DRV' $it.Name
        $val=if($null -ne $orig){$orig}else{2}
        Set-ItemProperty -LiteralPath $sp -Name Start -Value $val -ErrorAction Stop
        if($null -ne $orig){Remove-DisabledOrigin 'DRV' $it.Name}
      }
      'TASK'{$tp=Split-Path -Parent $it.Name;if(-not $tp){$tp='\'};Enable-ScheduledTask -TaskName $it.Data -TaskPath $tp -ErrorAction Stop|Out-Null}
      'RUN'{
        $rk0=[string]$it.Data;$vn0=[string]$it.Name
        $b=$null
        $o=Get-RunBackups
        $k=$rk0+'|'+$vn0
        if($o.PSObject.Properties[$k]){$b=$o.PSObject.Properties[$k].Value}
        if(-not $b){[System.Windows.Forms.MessageBox]::Show((TT 'gotoRun'),(TT 'title'));return}
        if(-not(Test-Path -LiteralPath $b.Key)){New-Item -Path $b.Key -Force|Out-Null}
        New-ItemProperty -LiteralPath $b.Key -Name ([string]$b.Name) -Value ([string]$b.Value) -PropertyType String -Force|Out-Null
        Remove-RunBackup ([string]$b.Key) ([string]$b.Name)
      }
      'FOLDER'{
        if($it.Data -notlike '*.disabled'){throw 'shortcut is not disabled'}
        $orig=$it.Data.Substring(0,$it.Data.Length-9)
        Rename-Item -LiteralPath $it.Data -NewName (Split-Path -Leaf $orig) -ErrorAction Stop
      }
    }
    AddAlert 'INFO' (TT 'enabledOk') $it.Name '';Refresh-Startup
  }catch{[System.Windows.Forms.MessageBox]::Show($_.Exception.Message,(TT 'title'))}
})
$sfRefresh.Add_Click({Refresh-Startup})
$sfCopy.Add_Click({if($sfList.SelectedIndex -ge 0 -and $sfList.SelectedIndex -lt $script:startupItems.Count){[System.Windows.Forms.Clipboard]::SetText([string]$script:startupItems[$sfList.SelectedIndex].Name)}})
$sfClose.Add_Click({$sf.Close()})
$tfCp.Add_Click({if($tfList.SelectedIndex -ge 0){[System.Windows.Forms.Clipboard]::SetText([string]$tfList.Items[$tfList.SelectedIndex])}})
$tfDis.Add_Click({
  if($tfList.SelectedIndex -lt 0 -or $tfList.SelectedIndex -ge $script:traceItems.Count){return}
  $it=$script:traceItems[$tfList.SelectedIndex]
  if($it.IsCom){
    # renaming a shellex key does not hide the menu (Explorer enumerates by CLSID),
    # so claiming "disabled" would be a lie
    [System.Windows.Forms.MessageBox]::Show((TT 'shellexNoDisable'),(TT 'title'),'OK','Information');return
  }
  $sysLevel=[string](TT 'sysBuiltin')
  if($it.Level -eq $sysLevel -or [string]::IsNullOrWhiteSpace([string]$it.Cmd)){
    [System.Windows.Forms.MessageBox]::Show((TT 'cannotDisable'),(TT 'title'),'OK','Warning');return
  }
  if([System.Windows.Forms.MessageBox]::Show((TT 'confirmShellDisable'),(TT 'title'),'YesNo','Warning') -ne [System.Windows.Forms.DialogResult]::Yes){return}
  $r=Disable-ShellItem $it.PSPath
  if($r.Ok){AddAlert 'INFO' (TT 'disabledOk') $it.Name ((TT 'owner')+' '+$it.Owner)}else{[System.Windows.Forms.MessageBox]::Show((TT 'shellDisableFail'),(TT 'title'),'OK','Warning')}
  Refresh-Trace
})
$tfRf.Add_Click({Refresh-Trace})
$tfOpen.Add_Click({Open-TraceFolder})
$tfCpPath.Add_Click({
  if($tfList.SelectedIndex -ge 0 -and $tfList.SelectedIndex -lt $script:traceItems.Count){
    $it=$script:traceItems[$tfList.SelectedIndex]
    # no file? copy the registry path instead - it is the only real "location" left
    $t=if($it.Exe){[string]$it.Exe}elseif($it.Dir){[string]$it.Dir}else{(([string]$it.PSPath) -replace '^Microsoft\.PowerShell\.Core\\Registry::','')}
    if($t){[System.Windows.Forms.Clipboard]::SetText($t)}
  }
})
$tfList.Add_SelectedIndexChanged({Update-TraceDetail})
$tfList.Add_DoubleClick({Open-TraceFolder})

# timer
$timer=New-Object System.Windows.Forms.Timer
$timer.Interval=5000
$timer.Add_Tick({
  if($script:busy){return}
  $script:busy=$true
  try{
    if($script:recording){
      $script:recTotalTicks++
      $inst=Get-InstallerProcesses
      $installerActive=@($inst).Count
      foreach($p in $inst){if($script:recSeen -notcontains $p){$script:recSeen+=$p;AddAlert 'INFO' (TT 'installerSeen') $p ''}}
      $curDirs=Snapshot-Dirs
      $newDirs=0
      foreach($n in $curDirs.Keys){if(-not $script:recDirBase.ContainsKey($n) -and -not $script:recSeenDirs.ContainsKey($n)){$script:recSeenDirs[$n]=1;$newDirs++}}
      $newSvc=0
      if($script:recIdleTicks % 5 -eq 0){
        $cur=Snapshot
        foreach($n in $cur.Svc.Keys){if(-not $script:recBase.Svc.ContainsKey($n) -and -not $script:recSeenSvc.ContainsKey($n)){$script:recSeenSvc[$n]=1;$newSvc++}}
      }
      # File/service changes are the real install activity. A resident process (steam.exe,
      # python.exe, node.exe...) must NOT keep resetting the idle counter, otherwise the
      # recording never auto-finishes and the hard cap below is unreachable.
      $diskActivity=$newDirs+$newSvc
      if($diskActivity -gt 0){
        $script:recIdleTicks=0
        $script:recHadActivity=$true
      }else{
        $script:recIdleTicks++
        # an installer still running only extends the quiet window, it does not reset it
        $idleNeeded=if($installerActive -gt 0){30}else{20}
        if($script:recHadActivity -and $script:recIdleTicks -ge $idleNeeded){Finish-Recording;return}
      }
      # hard cap: independent of activity, so a forgotten recording cannot run forever (30 min)
      if($script:recTotalTicks -ge 1800){$script:recTotalTicks=0;Finish-Recording;return}
      return
    }
    Compare-Snapshot
  }catch{}
  finally{$script:busy=$false}
})

$btnToggle.Add_Click({
  if(-not $script:on){
    $script:base=Snapshot
    $n=Check-ExistingRevivals
    if($n -gt 0){AddAlert 'INFO' (TT 'revivalScan') ((TT 'revivalFound') -f $n) ''}
    $script:on=$true;$timer.Start()
    $btnToggle.Text=(TT 'stop');$btnToggle.BackColor=[System.Drawing.Color]::FromArgb(255,225,225)
    $lblStatus.Text=(TT 'on');$lblStatus.ForeColor=[System.Drawing.Color]::FromArgb(0,120,0)
    AddAlert 'INFO' (TT 'record') (TT 'baseok') ''
  }else{
    if($script:recording){Finish-Recording}
    if(Save-GuardBaseline){AddAlert 'INFO' (TT 'offlineScan') (TT 'baselineSaved') ''}
    $script:on=$false;$timer.Stop()
    $btnToggle.Text=(TT 'start');$btnToggle.BackColor=[System.Drawing.Color]::FromArgb(220,240,220)
    $lblStatus.Text=(TT 'off');$lblStatus.ForeColor=[System.Drawing.Color]::FromArgb(120,120,120)
  }
})
$btnStartup.Add_Click({Refresh-Startup;$sf.ShowDialog($form)|Out-Null})
$btnTrace.Add_Click({Refresh-Trace;$tf.ShowDialog($form)|Out-Null})
$btnRec.Add_Click({
  if($script:recording){Finish-Recording;return}
  # recording works standalone; it just diffs snapshots, no need for guard to be on
  $base0=Snapshot
  if(-not $base0 -or -not $base0.Usable){
    $lblRec.Text=(TT 'needbase');return
  }
  $script:recording=$true
  $script:recBase=$base0
  $script:recDirBase=Snapshot-Dirs
  $script:recSeen=@();$script:recSeenDirs=@{};$script:recSeenSvc=@{}
  $script:recIdleTicks=0;$script:recHadActivity=$false;$script:recTotalTicks=0
  $timer.Interval=1000
  $timer.Start()   # drive recording ticks even when guard is off
  $btnRec.Text=(TT 'recorderStop');$btnRec.BackColor=[System.Drawing.Color]::FromArgb(255,235,220)
  $lblRec.Text=(TT 'recording');$lblRec.ForeColor=[System.Drawing.Color]::FromArgb(180,80,0)
  AddAlert 'INFO' (TT 'recorderBtn') (TT 'recording') ''
})
$btnExit.Add_Click({
  if($script:recording){$script:recording=$false}
  if($script:on){Save-GuardBaseline|Out-Null}
  $timer.Stop();$form.Close()
})
$form.Add_FormClosing({if($script:on){Save-GuardBaseline|Out-Null};$timer.Stop()})

Load-Log
Check-OfflineChanges|Out-Null
[System.Windows.Forms.Application]::Run($form)
