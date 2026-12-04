# ============================================================
# Software Manager - v2 clean rewrite
# Architecture: UI layer / scan layer / delete layer / data layer
# All shared data logic lives in _shared\Contract.ps1
# Source is pure ASCII; Chinese texts come from $BLOB (base64 JSON).
# ============================================================
$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
  $a = '-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + $PSCommandPath + '"'
  # absolute path: a stripped PATH on another machine must not break the UAC relaunch
  $psHostExe = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
  Start-Process -FilePath $psHostExe -ArgumentList $a -Verb RunAs -Wait
  exit
}
# scanning tool: never use a global 'Stop' here (a missing drive would kill the UI)
$ErrorActionPreference = 'Continue'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# ---- shared contract ----
$sharedDir = '_' + [char]0x5171 + [char]0x4EAB
. (Join-Path (Split-Path -Parent $PSScriptRoot) ($sharedDir + '\Contract.ps1'))
Init-ToolboxPaths $PSScriptRoot

$BLOB='eyJ0aXRsZSI6ICLova/ku7bnrqHnkIYiLCAic2VhcmNoIjogIuaQnOe0oui9r+S7tiIsICJyZWZyZXNoIjogIuWIt+aWsCIsICJkZXRhaWwiOiAi5p+l55yL6K+m5oOFIiwgImRlbCI6ICLliKDpmaTmiYDpgIkiLCAiY29uZmlybWRlbCI6ICLnoa7orqTliKDpmaQiLCAiY2FuY2VsIjogIuWPlua2iCIsICJiYWNrIjogIui/lOWbnuWIl+ihqCIsICJleGl0IjogIumAgOWHuiIsICJ3aWxsZGVsIjogIuWwhuWIoOmZpOS7peS4i+WGheWuue+8iOWPr+WPlua2iOWLvumAie+8iSIsICJsb2ciOiAi5pON5L2c5pel5b+XIiwgIm5vYXBwcyI6ICLmnKrmib7liLDova/ku7YiLCAicGlja2ZpcnN0IjogIuivt+WFiOmAieaLqeS4gOS4qui9r+S7tiIsICJ3YXJuIjogIua3seW6pua4heeQhuWwhue7k+adn+i/m+eoi+OAgeWIoOmZpOacjeWKoeWSjOazqOWGjOihqO+8jOivt+WFiOS/neWtmOW3peS9nOOAguaXoOazleaSpOmUgOOAgiIsICJmb3VuZCI6ICLlhbHmib7liLAiLCAiaXRlbXMiOiAi6aG5IiwgIm5vaXRlbSI6ICLmnKrlj5HnjrDnm7jlhbPmrovnlZkiLCAibmFtZSI6ICLova/ku7blkI3np7AiLCAicHViIjogIuWPkeW4g+iAhSIsICJ2ZXIiOiAi54mI5pysIiwgImxvYyI6ICLlronoo4XkvY3nva4iLCAidW5pbnN0IjogIuWNuOi9veeoi+W6jyIsICJrZXlwYXRoIjogIuazqOWGjOihqOmUriIsICJwcm9jIjogIui/m+eoiyIsICJzdmMiOiAi5pyN5YqhIiwgImRydiI6ICLpqbHliqgiLCAidGFzayI6ICLorqHliJLku7vliqEiLCAicmVnIjogIuazqOWGjOihqCIsICJkaXIiOiAi5paH5Lu25aS5IiwgImxuayI6ICLlv6vmjbfmlrnlvI8iLCAicDEiOiAi56aB55So5pyN5Yqh6amx5YqoIiwgInAyIjogIuWIoOmZpOiuoeWIkuS7u+WKoSIsICJwMyI6ICLljovliLblrojmiqTov5vnqIsiLCAicDQiOiAi5Yig6Zmk5paH5Lu2IiwgInA1IjogIua4heeQhuazqOWGjOihqCIsICJwNiI6ICLpqozor4EiLCAia2lsbGluZyI6ICLnu5PmnZ/ov5vnqIsiLCAicmVtb3ZpbmciOiAi5Yig6ZmkIiwgImZhaWxlZCI6ICLlpLHotKUiLCAicmVib290IjogIumDqOWIhuaWh+S7tuW3suagh+iusOmHjeWQr+WQjuWIoOmZpCIsICJkb25lIjogIuWIoOmZpOWujOaIkCIsICJjbGVhbiI6ICLpqozor4HpgJrov4fvvJrml6DmrovnlZkiLCAibGVmdCI6ICLku43mnInmrovnlZnvvIzop4Hml6Xlv5ciLCAiYmFja3VwIjogIuazqOWGjOihqOWkh+S7vSIsICJuZWVka3ciOiAi6K+36L6T5YWl5YWz6ZSu6K+NIiwgImNvbmZpcm1hc2siOiAi56Gu6K6k5Yig6Zmk5Yu+6YCJ55qE5YWo6YOo5YaF5a6577yfIiwgInJlYWxMb2MiOiAi5a6e6ZmF6Lev5b6EIiwgInJlZ0xvYyI6ICLms6jlhozot6/lvoQiLCAibW92ZWQiOiAiW+W3suenu+WKqF0iLCAibm90Zm91bmQiOiAiW+acquaJvuWIsF0iLCAic3Ryb25nIjogIuW8uuivgeaNriIsICJ3ZWFrIjogIuWtmOeWkSIsICJ3ZWFrVGlwIjogIlvlrZjnlpFdIOS7heWQjeWtl+WMuemFje+8jOacquWcqOWuieijheebruW9leWGhSAtIOm7mOiupOS4jeWIoO+8jOivt+S6uuW3peehruiupCIsICJldmlkZW5jZURpciI6ICLor4Hmja7nm67lvZUiLCAibm9FdmlkZW5jZSI6ICLmnKrmib7liLDlronoo4Xnm67lvZUiLCAia3dXYXJuIjogIuWFs+mUruivjei/h+WuvSIsICJrd1dhcm5Nc2ciOiAi5YWz6ZSu6K+N5ZG95Lit5LqGIHswfSDkuKrlt7Llronoo4Xova/ku7bvvIzlj6/og73or6/liKDjgILlu7rorq7nlKjmm7Tnsr7noa7nmoTova/ku7blkI3jgILku43opoHnu6fnu63lkJfvvJ8iLCAib3duZXJUYXJnZXQiOiAi5b2S5bGeOiDnm67moIfova/ku7YiLCAib3duZXJPdGhlciI6ICLlvZLlsZ46IOWFtuS7lui9r+S7tiBbezB9XSAtIOW3suaOkumZpCIsICJvd25lclN5c3RlbSI6ICLlvZLlsZ46IOezu+e7n+e7hOS7tiAtIOW3suaOkumZpCIsICJvd25lclVua25vd24iOiAi5b2S5bGeOiDmnKrmn6XliLAgLSDpnIDkurrlt6Xnoa7orqQiLCAiYXV0b1Jlc29sdmVkIjogIuiHquWKqOW9kuexu+WujOaIkCIsICJydWxlSGl0IjogIlvop4TliJnlupPorrDlvZVdIiwgInJ1bGVMb2FkZWQiOiAi5bey6L295YWl6KeE5YiZ5bqT6K6w5b2VOiIsICJub1J1bGUiOiAi6KeE5YiZ5bqT5peg5q2k6L2v5Lu26K6w5b2VIiwgInJ1bGVDbGVhbiI6ICLmuIXnkIblpLHmlYjop4TliJkiLCAicnVsZVJlbW92ZWQiOiAi5bey5Yig6Zmk5aSx5pWI6KeE5YiZOiIsICJydWxlS2VwdCI6ICLop4TliJnku43mnInmrovnlZnvvIzkv53nlZk6IiwgIm92ZXJsYXAiOiAi6KeE5YiZ6YeN5ZCIIiwgIm92ZXJsYXBNc2ciOiAi5qOA5rWL5YiwIHswfSDnu4Tnm7jkvLzop4TliJnvvIjlj6/og73ph43lpI3orrDlvZXvvInvvIzor6bmg4Xop4Hml6Xlv5ciLCAiZm91bmRDb3VudCI6ICLor4bliKvliLAgezB9IOS4qui9r+S7tu+8iOWFsSB7MX0g5Liq77yJIiwgInNpemUiOiAi5aSn5bCPIiwgIm1vamliYWtlIjogIlvnvJbnoIHlvILluLjot6/lvoRdIiwgInNhZmVUYWciOiAi4oia5Y+v5pS+5b+D5YigIiwgImRvdWJ0VGFnIjogIj/lrZjnlpEt6ZyA56Gu6K6kIiwgImJ1c3lDbG9zZSI6ICLmraPlnKjliKDpmaTvvIzor7fnrYnlrozmiJDlho3lhbPpl63nqpflj6MiLCAiY2ZnIjogIumFjee9ruaui+eVmSIsICJmcmVlZCI6ICLmnKzmrKHph4rmlL7no4Hnm5jnqbrpl7QifQ=='
$B=[Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($BLOB))|ConvertFrom-Json
function TT($k){[string]$B.$k}

# ---------- state ----------
$script:apps=@(); $script:items=@(); $script:kws=@(); $script:kw=''
$script:busy=$false; $script:guardJob=$null; $script:guardStop=$null
$script:ownerIndex=@(); $script:evidenceDirs=@(); $script:ruleData=@()
$script:selApp=$null; $script:totalApps=0

# ---------- UI: fonts + root ----------
$fn=New-Object System.Drawing.Font('Microsoft YaHei',11)
$fs=New-Object System.Drawing.Font('Microsoft YaHei',10)
$ft=New-Object System.Drawing.Font('Microsoft YaHei',16,[System.Drawing.FontStyle]::Bold)
$form=New-Object System.Windows.Forms.Form
$form.Text=(TT 'title');$form.Size=New-Object System.Drawing.Size(720,560)
$form.StartPosition='CenterScreen';$form.FormBorderStyle='FixedDialog';$form.MaximizeBox=$false
$form.BackColor=[System.Drawing.Color]::FromArgb(248,248,248)

# ---------- UI: Page1 app list ----------
$page1=New-Object System.Windows.Forms.Panel
$page1.Dock='Fill';$page1.Padding=New-Object System.Windows.Forms.Padding(20)
$form.Controls.Add($page1)
$lblTitle=New-Object System.Windows.Forms.Label
$lblTitle.Text=(TT 'title');$lblTitle.Font=$ft;$lblTitle.Location=New-Object System.Drawing.Point(20,14);$lblTitle.Size=New-Object System.Drawing.Size(300,30)
$page1.Controls.Add($lblTitle)
$txtSearch=New-Object System.Windows.Forms.TextBox
$txtSearch.Font=$fn;$txtSearch.Location=New-Object System.Drawing.Point(20,52);$txtSearch.Size=New-Object System.Drawing.Size(300,30)
$page1.Controls.Add($txtSearch)
$btnSearch=New-Object System.Windows.Forms.Button
$btnSearch.Font=$fn;$btnSearch.Text=(TT 'search');$btnSearch.Location=New-Object System.Drawing.Point(328,52);$btnSearch.Size=New-Object System.Drawing.Size(80,30)
$page1.Controls.Add($btnSearch)
$btnRefresh=New-Object System.Windows.Forms.Button
$btnRefresh.Font=$fn;$btnRefresh.Text=(TT 'refresh');$btnRefresh.Location=New-Object System.Drawing.Point(414,52);$btnRefresh.Size=New-Object System.Drawing.Size(80,30)
$page1.Controls.Add($btnRefresh)
$lblCount=New-Object System.Windows.Forms.Label
$lblCount.Font=$fs;$lblCount.Location=New-Object System.Drawing.Point(20,83);$lblCount.Size=New-Object System.Drawing.Size(474,20)
$lblCount.ForeColor=[System.Drawing.Color]::Gray
$page1.Controls.Add($lblCount)
$appList=New-Object System.Windows.Forms.ListBox
$appList.Font=$fn;$appList.Location=New-Object System.Drawing.Point(20,104);$appList.Size=New-Object System.Drawing.Size(474,368)
$page1.Controls.Add($appList)
$btnDetail=New-Object System.Windows.Forms.Button
$btnDetail.Font=$fn;$btnDetail.Text=(TT 'detail');$btnDetail.Location=New-Object System.Drawing.Point(510,92);$btnDetail.Size=New-Object System.Drawing.Size(180,36)
$page1.Controls.Add($btnDetail)
$btnDel=New-Object System.Windows.Forms.Button
$btnDel.Font=(New-Object System.Drawing.Font('Microsoft YaHei',12,[System.Drawing.FontStyle]::Bold))
$btnDel.Text=(TT 'del');$btnDel.Location=New-Object System.Drawing.Point(510,140);$btnDel.Size=New-Object System.Drawing.Size(180,40)
$btnDel.BackColor=[System.Drawing.Color]::FromArgb(255,225,225)
$page1.Controls.Add($btnDel)
$btnLogView=New-Object System.Windows.Forms.Button
$btnLogView.Font=$fn;$btnLogView.Text=([char]0x67E5+[char]0x770B+[char]0x65E5+[char]0x5FD7);$btnLogView.Location=New-Object System.Drawing.Point(510,192);$btnLogView.Size=New-Object System.Drawing.Size(180,36)
$page1.Controls.Add($btnLogView)
$btnExit1=New-Object System.Windows.Forms.Button
$btnExit1.Font=$fn;$btnExit1.Text=(TT 'exit');$btnExit1.Location=New-Object System.Drawing.Point(510,436);$btnExit1.Size=New-Object System.Drawing.Size(180,36)
$page1.Controls.Add($btnExit1)

# log viewer window
$logForm=New-Object System.Windows.Forms.Form
$logForm.Text=([char]0x64CD+[char]0x4F5C+[char]0x65E5+[char]0x5FD7);$logForm.Size=New-Object System.Drawing.Size(720,440)
$logForm.StartPosition='CenterParent';$logForm.FormBorderStyle='FixedDialog';$logForm.MaximizeBox=$false;$logForm.MinimizeBox=$false
$logBox=New-Object System.Windows.Forms.ListBox
$logBox.Font=$fs;$logBox.Dock='Fill';$logBox.HorizontalScrollbar=$true
$logForm.Controls.Add($logBox)
$logCtx=New-Object System.Windows.Forms.ContextMenuStrip
$logMiDel=New-Object System.Windows.Forms.ToolStripMenuItem
$logMiDel.Text=([char]0x5220+[char]0x9664+[char]0x9009+[char]0x4E2D)
$logMiDel.Add_Click({ while($logBox.SelectedIndices.Count -gt 0){$i=$logBox.SelectedIndices[0];$logBox.Items.RemoveAt($i);if($i -lt $lstLog.Items.Count){$lstLog.Items.RemoveAt($i)}} })
$logMiClear=New-Object System.Windows.Forms.ToolStripMenuItem
$logMiClear.Text=([char]0x6E05+[char]0x7A7A+[char]0x65E5+[char]0x5FD7)
$logMiClear.Add_Click({$logBox.Items.Clear();$lstLog.Items.Clear()})
$logCtx.Items.Add($logMiDel)|Out-Null;$logCtx.Items.Add($logMiClear)|Out-Null
$logBox.ContextMenuStrip=$logCtx

# ---------- UI: Page2 confirm ----------
$page2=New-Object System.Windows.Forms.Panel
$page2.Dock='Fill';$page2.Padding=New-Object System.Windows.Forms.Padding(20);$page2.Visible=$false
$form.Controls.Add($page2)
$lblWill=New-Object System.Windows.Forms.Label
$lblWill.Text=(TT 'willdel');$lblWill.Font=(New-Object System.Drawing.Font('Microsoft YaHei',13,[System.Drawing.FontStyle]::Bold))
$lblWill.Location=New-Object System.Drawing.Point(20,14);$lblWill.Size=New-Object System.Drawing.Size(660,28)
$lblWill.ForeColor=[System.Drawing.Color]::FromArgb(150,0,0)
$page2.Controls.Add($lblWill)
$lblTip=New-Object System.Windows.Forms.Label
$lblTip.Text=([char[]](0x8BF7,0x9010,0x9879,0x6838,0x5BF9,0xFF0C,0x81EA,0x884C,0x52FE,0x9009,0x8981,0x5220,0x9664,0x7684,0x9879,0x76EE,0xFF0C,0x9ED8,0x8BA4,0x4E0D,0x52FE,0x9009) -join '')
$lblTip.Font=(New-Object System.Drawing.Font('Microsoft YaHei',9))
$lblTip.Location=New-Object System.Drawing.Point(20,42);$lblTip.Size=New-Object System.Drawing.Size(660,20)
$lblTip.ForeColor=[System.Drawing.Color]::FromArgb(0,120,0)
$page2.Controls.Add($lblTip)
$lblSelSize=New-Object System.Windows.Forms.Label
$lblSelSize.Font=(New-Object System.Drawing.Font('Microsoft YaHei',9,[System.Drawing.FontStyle]::Bold))
$lblSelSize.Text=([char]0x5DF2,[char]0x9009,[char]0xFF1A,'0',[char]0x9879,[char]0xFF0C,[char]0x5171,'0','B') -join ''
$lblSelSize.Location=New-Object System.Drawing.Point(440,42);$lblSelSize.Size=New-Object System.Drawing.Size(240,20)
$lblSelSize.ForeColor=[System.Drawing.Color]::FromArgb(0,90,160)
$page2.Controls.Add($lblSelSize)
$clist=New-Object System.Windows.Forms.CheckedListBox
$clist.Font=$fn;$clist.Location=New-Object System.Drawing.Point(20,64);$clist.Size=New-Object System.Drawing.Size(660,204)
$clist.HorizontalScrollbar=$true
$clist.Add_ItemCheck({param($s,$e) Update-SelSize $e.Index $e.NewValue})
$page2.Controls.Add($clist)
$lblLog=New-Object System.Windows.Forms.Label
$lblLog.Text=(TT 'log');$lblLog.Font=$fs;$lblLog.Location=New-Object System.Drawing.Point(20,278);$lblLog.Size=New-Object System.Drawing.Size(660,22)
$page2.Controls.Add($lblLog)
$lstLog=New-Object System.Windows.Forms.ListBox
$lstLog.Font=$fs;$lstLog.Location=New-Object System.Drawing.Point(20,302);$lstLog.Size=New-Object System.Drawing.Size(660,110)
$lstLog.HorizontalScrollbar=$true
$page2.Controls.Add($lstLog)
$ctxLog=New-Object System.Windows.Forms.ContextMenuStrip
$miDel=New-Object System.Windows.Forms.ToolStripMenuItem
$miDel.Text=([char]0x5220+[char]0x9664+[char]0x9009+[char]0x4E2D)
$miDel.Add_Click({while($lstLog.SelectedIndices.Count -gt 0){$lstLog.Items.RemoveAt($lstLog.SelectedIndices[0])}})
$miClear=New-Object System.Windows.Forms.ToolStripMenuItem
$miClear.Text=([char]0x6E05+[char]0x7A7A+[char]0x65E5+[char]0x5FD7)
$miClear.Add_Click({$lstLog.Items.Clear()})
$ctxLog.Items.Add($miDel)|Out-Null;$ctxLog.Items.Add($miClear)|Out-Null
$lstLog.ContextMenuStrip=$ctxLog
$btnConfirm=New-Object System.Windows.Forms.Button
$btnConfirm.Font=(New-Object System.Drawing.Font('Microsoft YaHei',12,[System.Drawing.FontStyle]::Bold))
$btnConfirm.Text=(TT 'confirmdel');$btnConfirm.Location=New-Object System.Drawing.Point(20,424);$btnConfirm.Size=New-Object System.Drawing.Size(210,42)
$btnConfirm.BackColor=[System.Drawing.Color]::FromArgb(255,225,225);$btnConfirm.ForeColor=[System.Drawing.Color]::FromArgb(150,0,0)
$page2.Controls.Add($btnConfirm)
$btnCancel=New-Object System.Windows.Forms.Button
$btnCancel.Font=$fn;$btnCancel.Text=(TT 'cancel');$btnCancel.Location=New-Object System.Drawing.Point(244,424);$btnCancel.Size=New-Object System.Drawing.Size(210,42)
$page2.Controls.Add($btnCancel)
$btnBack=New-Object System.Windows.Forms.Button
$btnBack.Font=$fn;$btnBack.Text=(TT 'back');$btnBack.Location=New-Object System.Drawing.Point(468,424);$btnBack.Size=New-Object System.Drawing.Size(212,42)
$page2.Controls.Add($btnBack)

# ---------- UI helpers ----------
function Log([string]$m){
  $line='[{0}] {1}' -f (Get-Date -Format 'HH:mm:ss'),$m
  $lstLog.Items.Add($line)|Out-Null
  $lstLog.SelectedIndex=$lstLog.Items.Count-1;$lstLog.TopIndex=$lstLog.Items.Count-1
  # Always pump the message queue so long deletes/scans keep repainting instead of
  # freezing on "not responding". Re-entry is blocked by $script:busy in every handler.
  try{[System.Windows.Forms.Application]::DoEvents()}catch{}
}
function Update-SelSize($changeIdx=-1,$newChecked=$false){
  $n=0;$bytes=[long]0
  for($i=0;$i -lt $clist.Items.Count;$i++){
    $checked=if($i -eq $changeIdx){[bool]$newChecked}else{$clist.GetItemChecked($i)}
    if($checked){$n++;$bytes+=[long]$script:items[$i].Bytes}
  }
  # "Selected: {0} items, total {1}" built from char codes (source stays ASCII)
  $fmt=([char]0x5DF2,[char]0x9009,[char]0xFF1A,'{0}',[char]0x9879,[char]0xFF0C,[char]0x5171,'{1}') -join ''
  $lblSelSize.Text=($fmt -f $n,(Format-Size $bytes))
}
function AddItem($t,$n,$d,$strong){
  $script:items+=[PSCustomObject]@{Type=$t;Name=(Clean-Display $n);Data=$d;Strong=[bool]$strong;Bytes=[long]0}
}
function MatchAny($text){
  if(-not $text){return $false}
  $t=([string]$text).ToLowerInvariant()
  foreach($k in $script:kws){if($k -and $t.Contains($k)){return $true}}
  return $false
}

# ============ DATA LAYER ============
function Resolve-Loc($p){
  $reg=$p.InstallLocation;$un=$p.UninstallString;$real=$reg;$moved=$false;$cand=''
  if($un){
    if($un -match '^"([^"]+\.exe)"'){$cand=$Matches[1]}
    elseif($un -match '^([A-Za-z]:\\[^ ]+\.exe)'){$cand=$Matches[1]}
    elseif($un -match '"([A-Za-z]:\\[^"]+)"'){$cand=$Matches[1]}
    if($cand -and (Test-Path -LiteralPath $cand)){$dir=Split-Path -Parent $cand;if($dir){$real=$dir}}
  }
  if($reg -and -not (Test-Path -LiteralPath $reg)){
    $moved=$true
    if(-not $cand){$real=$reg}
  }
  [PSCustomObject]@{Real=$real;Reg=$reg;Moved=$moved}
}
function Get-TreeBytes($root){
  # Sum file bytes WITHOUT following junctions/reparse points (PS 5.1 -Recurse follows them).
  # A junction's own size is 0 - deleting it frees nothing on the target drive.
  $total=[long]0
  $sw=[Diagnostics.Stopwatch]::StartNew()
  $stack=New-Object System.Collections.Stack
  $stack.Push($root)
  while($stack.Count -gt 0){
    # budget: stop after 2s so one huge dir cannot freeze the UI for a minute.
    # The number shown is then a lower bound - deletion is still correct.
    if($sw.ElapsedMilliseconds -gt 2000){break}
    $dir=$stack.Pop()
    try{
      foreach($child in (Get-ChildItem -LiteralPath $dir -Force -ErrorAction SilentlyContinue)){
        if(($child.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0){continue}
        if($child.PSIsContainer){$stack.Push($child.FullName)}
        else{$total+=[long]$child.Length}
      }
    }catch{}
  }
  return $total
}
function Get-ItemBytes($path){
  if(-not $path -or -not(Test-Path -LiteralPath $path)){return [long]0}
  $item=Get-Item -LiteralPath $path -Force -ErrorAction SilentlyContinue
  if(-not $item){return [long]0}
  if(($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0){return [long]0}
  if(-not $item.PSIsContainer){return [long]$item.Length}
  return (Get-TreeBytes $path)
}
function Format-Size([long]$bytes){
  if($bytes -ge 1GB){return ('{0:N2} GB' -f ($bytes/1GB))}
  if($bytes -ge 1MB){return ('{0:N1} MB' -f ($bytes/1MB))}
  if($bytes -ge 1KB){return ('{0:N0} KB' -f ($bytes/1KB))}
  return ("$bytes B")
}
function Get-DirSizeText($path){
  if(-not $path -or -not(Test-Path -LiteralPath $path)){return ''}
  return (Format-Size (Get-ItemBytes $path))
}
function Find-RealLocation([string]$regPath){
  $leaf=Split-Path -Leaf ($regPath.TrimEnd([char]92))
  if($leaf.Length -lt 3){return ''}
  foreach($d in (Get-PSDrive -PSProvider FileSystem)){
    if($d.Root -notmatch '^[A-Z]:\\$'){continue}
    $hit=Get-ChildItem -LiteralPath $d.Root -Directory -Recurse -Depth 3 -Force -ErrorAction SilentlyContinue|
      Where-Object{$_.Name -eq $leaf -and $_.FullName -notmatch '\\\$RECYCLE.BIN\\'}|Select-Object -First 1
    if($hit){return $hit.FullName}
  }
  return ''
}

$script:uninstallRoots=@(
  'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall',
  'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall',
  'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall'
)
function Load-Apps([string]$filter){
  $script:apps=@();$script:totalApps=0
  $all=@()
  foreach($root in $script:uninstallRoots){
    if(-not(Test-Path -LiteralPath $root)){continue}
    foreach($key in (Get-ChildItem -LiteralPath $root -ErrorAction SilentlyContinue)){
      $p=Get-ItemProperty -LiteralPath $key.PSPath -ErrorAction SilentlyContinue
      if(-not $p -or -not $p.DisplayName -or $p.SystemComponent -eq 1){continue}
      $script:totalApps++
      if($filter -and $p.DisplayName -notlike ('*'+$filter+'*')){continue}
      $view=if($key.Name -match 'WOW6432Node'){' [x86]'}elseif($key.Name -match '^HKEY_CURRENT_USER'){' [user]'}else{''}
      $loc=Resolve-Loc $p
      $all+=[PSCustomObject]@{
        Name=$p.DisplayName;Disp=(Clean-Display $p.DisplayName)+$view+$(if($loc.Moved){' '+[string](TT 'moved')}else{''})
        Publisher=$p.Publisher;Version=$p.DisplayVersion;Location=$loc.Real;RegLoc=$loc.Reg
        Moved=$loc.Moved;RealFound=$false;Uninstall=$p.UninstallString;KeyPath=$key.Name
      }
    }
  }
  $script:apps=@($all|Sort-Object Disp)
  $appList.Items.Clear()
  foreach($a in $script:apps){$appList.Items.Add($a.Disp)|Out-Null}
  $lblCount.Text=(TT 'foundCount') -f $script:apps.Count,$script:totalApps
}
function Build-OwnerIndex{
  $script:ownerIndex=@()
  foreach($root in $script:uninstallRoots){
    if(-not(Test-Path -LiteralPath $root)){continue}
    foreach($key in (Get-ChildItem -LiteralPath $root -ErrorAction SilentlyContinue)){
      $p=Get-ItemProperty -LiteralPath $key.PSPath -ErrorAction SilentlyContinue
      if(-not $p -or -not $p.DisplayName){continue}
      $dirs=@()
      if($p.InstallLocation){$d=([string]$p.InstallLocation).TrimEnd([char]92);if($d.Length -gt 3){$dirs+=$d}}
      if($p.UninstallString -and $p.UninstallString -match '^"([^"]+\.exe)"'){
        $d=Split-Path -Parent $Matches[1];if($d -and $d.Length -gt 3){$dirs+=$d}
      }
      foreach($d in $dirs){$script:ownerIndex+=[PSCustomObject]@{Name=$p.DisplayName;Dir=$d}}
    }
  }
}
function Get-OwnerByPath($path){
  if(-not $path){return ''}
  $dir=if(Test-Path -LiteralPath $path -PathType Leaf){Split-Path -Parent $path}else{$path}
  $best='';$bl=0
  foreach($sw in $script:ownerIndex){if((Test-Under $dir $sw.Dir) -and $sw.Dir.Length -gt $bl){$best=$sw.Name;$bl=$sw.Dir.Length}}
  return $best
}
function ConvertTo-RegPath($p){
  # registry provider path -> the format reg.exe understands
  $x=[string]$p
  $x=$x -replace '^Microsoft\.PowerShell\.Core\\Registry::',''
  $x=$x -replace '(?i)^HKEY_LOCAL_MACHINE','HKLM'
  $x=$x -replace '(?i)^HKEY_CURRENT_USER','HKCU'
  $x=$x -replace '(?i)^HKLM:\\','HKLM\'
  $x=$x -replace '(?i)^HKCU:\\','HKCU\'
  return $x.TrimEnd([char]92)
}
function ConvertTo-RegValueData($name,$val,$kind){
  $n=if([string]::IsNullOrEmpty([string]$name)){'@'}else{'"'+(([string]$name) -replace '\\','\\' -replace '"','\"')+'"'}
  switch([string]$kind){
    'String'{return $n+'="'+(([string]$val) -replace '\\','\\' -replace '"','\"')+'"'}
    'ExpandString'{
      $b=[Text.Encoding]::Unicode.GetBytes(([string]$val)+[char]0)
      return $n+'=hex(2):'+((@($b)|ForEach-Object{'{0:x2}' -f $_}) -join ',')
    }
    'DWord'{return $n+'=dword:'+('{0:x8}' -f [int]$val)}
    'QWord'{
      $b=[BitConverter]::GetBytes([int64]$val)
      return $n+'=hex(b):'+((@($b)|ForEach-Object{'{0:x2}' -f $_}) -join ',')
    }
    'Binary'{return $n+'=hex:'+((@([byte[]]$val)|ForEach-Object{'{0:x2}' -f $_}) -join ',')}
    'MultiString'{
      $b=New-Object System.Collections.Generic.List[byte]
      $items=@($val)
      foreach($p in $items){
        foreach($x in [Text.Encoding]::Unicode.GetBytes([string]$p)){$b.Add($x)}
        $b.Add(0);$b.Add(0)
      }
      if($items.Count -eq 0){$b.Add(0);$b.Add(0)}
      return $n+'=hex(7):'+((@($b)|ForEach-Object{'{0:x2}' -f $_}) -join ',')
    }
    default{return $n+'='}
  }
}
function Write-RegKeyNode($key,[string]$fullPath,$sb){
  [void]$sb.AppendLine('['+$fullPath+']')
  foreach($vn in $key.GetValueNames()){
    try{
      $kind=$key.GetValueKind($vn)
      $val=$key.GetValue($vn,$null,[Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
      [void]$sb.AppendLine((ConvertTo-RegValueData $vn $val $kind))
    }catch{}
  }
  [void]$sb.AppendLine('')
  foreach($sk in $key.GetSubKeyNames()){
    try{
      $child=$key.OpenSubKey($sk)
      if($child){Write-RegKeyNode $child ($fullPath+'\'+$sk) $sb;$child.Close()}
    }catch{}
  }
}
function Export-RegKeyTree([string]$regPath,[string]$outFile){
  # reg.exe may be blocked by policy; this pure-PowerShell exporter writes the same
  # .reg 5.00 format so a backup always exists and can be restored with reg import.
  try{
    $rp=ConvertTo-RegPath $regPath
    if(-not($rp -match '^(HKLM|HKCU|HKCR|HKU|HKCC)(\\(.*))?$')){return $false}
    $hive=$Matches[1];$sub=[string]$Matches[3]
    $root=switch($hive){'HKLM'{[Microsoft.Win32.Registry]::LocalMachine};'HKCU'{[Microsoft.Win32.Registry]::CurrentUser};'HKCR'{[Microsoft.Win32.Registry]::ClassesRoot};'HKU'{[Microsoft.Win32.Registry]::Users};'HKCC'{[Microsoft.Win32.Registry]::CurrentConfig}}
    $key=if($sub){$root.OpenSubKey($sub)}else{$root}
    if(-not $key){return $false}
    $sb=New-Object System.Text.StringBuilder
    [void]$sb.AppendLine('Windows Registry Editor Version 5.00')
    [void]$sb.AppendLine('')
    # section names in a .reg file MUST use the long hive name, reg import rejects HKCU
    $hiveFull=switch($hive){'HKLM'{'HKEY_LOCAL_MACHINE'};'HKCU'{'HKEY_CURRENT_USER'};'HKCR'{'HKEY_CLASSES_ROOT'};'HKU'{'HKEY_USERS'};'HKCC'{'HKEY_CURRENT_CONFIG'}}
    $full=if($sub){$hiveFull+'\'+$sub}else{$hiveFull}
    Write-RegKeyNode $key $full $sb
    $key.Close()
    [IO.File]::WriteAllText($outFile,$sb.ToString(),(New-Object Text.UnicodeEncoding($false,$true)))
    return $true
  }catch{return $false}
}
$script:ContainerNames=@('Common Files','steamapps','Microsoft','Windows','Program Files','Program Files (x86)','ProgramData','Users','Steam','SteamLibrary','Games',
  'Ubisoft Game Launcher','Ubisoft','Epic Games','EA Desktop','Electronic Arts','Battle.net','Blizzard Entertainment',
  'GOG Galaxy','Rockstar Games','Riot Games','WeGame','XboxGames','Bethesda.net Launcher','Tencent Games')
function Test-ContainerRoot([string]$path){
  # A folder that holds MANY products (launcher root / shared library) must never be
  # offered as ONE deletable item: deleting it removes the launcher and every game.
  # Steam: steam.exe sits in the library root -> D:\steam looked like a "game folder".
  # Ubisoft: upc.exe sits in D:\Ubisoft\Ubisoft Game Launcher, which also holds games\.
  if(-not $path){return $true}
  $dd=([string]$path).TrimEnd([char]92)
  if(-not $dd){return $true}
  $leaf=Split-Path -Leaf $dd
  if($leaf -and ($script:ContainerNames -contains $leaf)){return $true}
  # Only "steamapps" is specific enough to identify a library root. Generic names like
  # games/common/apps also exist inside ordinary app data folders (a service's data
  # dir can contain "games"), and treating those as containers would hide real leftovers.
  if(Test-Path -LiteralPath (Join-Path $dd 'steamapps') -PathType Container){return $true}
  return $false
}
function Get-ScanRoots{
  # Built from the environment, not from a hard-coded "C:": a machine whose Windows
  # lives on D: (or a relocated Program Files) would otherwise never be scanned.
  # Also cover Program Files on every fixed drive - games install to D:\Program Files.
  $out=@()
  foreach($v in @($env:ProgramFiles,${env:ProgramFiles(x86)},$env:ProgramData,$env:APPDATA,$env:LOCALAPPDATA)){
    if($v){$out+=$v.TrimEnd([char]92)}
  }
  foreach($di in ([IO.DriveInfo]::GetDrives())){
    try{if($di.DriveType -ne [IO.DriveType]::Fixed -or -not $di.IsReady){continue}}catch{continue}
    foreach($nm2 in @('Program Files','Program Files (x86)','ProgramData')){
      $p2=Join-Path $di.RootDirectory.FullName $nm2
      if(Test-Path -LiteralPath $p2){$out+=$p2}
    }
  }
  return @($out|Where-Object{$_}|Sort-Object -Unique)
}
function In-Evidence($path){
  if(-not $path){return $false}
  foreach($d in $script:evidenceDirs){if(Test-Under $path $d){return $true}}
  return $false
}
function Load-Rules{
  $script:ruleData=@(Read-Rules|Where-Object{MatchAny $_.Name})
  if($script:ruleData.Count -gt 0){Log ((TT 'ruleLoaded')+' '+$script:ruleData.Count)}
  if($script:ruleData.Count -gt 1){
    Log (TT 'overlapMsg' -f 1)
  }
}
function Rule-Has($field,$value){
  $look=([string]$value).ToLowerInvariant()
  foreach($r in $script:ruleData){
    $arr=$r.$field
    if(-not $arr){continue}
    foreach($x in (CArray $arr)){
      $n=if($x.Name){$x.Name}elseif($x.Path){$x.Path}elseif($x.Key){$x.Key}else{[string]$x}
      if($n -and ([string]$n).ToLowerInvariant().Contains($look)){return $true}
    }
  }
  return $false
}
function Rule-Dirs{
  $d=@()
  foreach($r in $script:ruleData){foreach($x in (CArray $r.Dirs)){if($x){$d+=[string]$x}}}
  return $d
}
function Clean-Rules([switch]$Startup){
  if(-not(Test-Path -LiteralPath $script:RuleDir)){return}
  Log (TT 'ruleClean')
  foreach($f in (Get-ChildItem -LiteralPath $script:RuleDir -Filter '*.json' -File -ErrorAction SilentlyContinue)){
    $r=Read-JSON $f.FullName
    if(-not $r -or $r -is [array]){continue}
    $alive=$false
    foreach($x in (CArray $r.Dirs)){if($x -and (Test-Path -LiteralPath $x)){$alive=$true;break}}
    if(-not $alive){foreach($x in (CArray $r.Svc)){if($x.Name -and (Get-Service -Name $x.Name -ErrorAction SilentlyContinue)){$alive=$true;break}}}
    if(-not $alive){foreach($x in (CArray $r.Drv)){if($x.Name -and (Get-Service -Name $x.Name -ErrorAction SilentlyContinue)){$alive=$true;break}}}
    if(-not $alive){foreach($x in (CArray $r.Task)){if($x -and (Get-Command Get-ScheduledTask -ErrorAction SilentlyContinue) -and (Get-ScheduledTask -TaskName $x -ErrorAction SilentlyContinue)){$alive=$true;break}}}
    $fresh=$false
    if($r.Recorded){try{$fresh=((Get-Date)-[datetime]$r.Recorded).TotalDays -lt 30}catch{}}
    if($alive -or $fresh){Log ((TT 'ruleKept')+': '+$r.Name)}
    elseif($Startup){}
    else{try{Remove-Item -LiteralPath $f.FullName -Force;Log ((TT 'ruleRemoved')+': '+$r.Name)}catch{}}
  }
}

# ============ SCAN LAYER ============
function Add-Checked($type,$name,$data,$exePath){
  $field=switch($type){'SVC'{'Svc'};'DRV'{'Drv'};default{''}}
  if($field -and (Rule-Has $field $data)){
    AddItem $type ($name+'  <'+(TT 'ruleHit')+'>') $data $true;return
  }
  $owner=Get-OwnerByPath $exePath
  $isSys=Is-SystemPath $exePath
  $inEv=In-Evidence $exePath
  # system binaries are NEVER listed, even when a (possibly bogus) evidence
  # directory happens to contain C:\Windows. Previously "in evidence" lifted the
  # protection, so one registry InstallLocation field could expose every system
  # service for deletion.
  if($isSys){return}
  if($owner){
    if($inEv -or (MatchAny $owner)){AddItem $type ($name+'  <'+(TT 'ownerTarget')+'>') $data $true}
    else{Log ((TT 'ownerOther') -f $owner)}
  }elseif($inEv){AddItem $type ($name+'  <'+(TT 'ownerTarget')+'>') $data $true}
  else{AddItem $type ($name+'  <'+(TT 'ownerUnknown')+'>') $data $false}
}
function Scan-All([string]$kw){
  # Mark busy for the whole scan: Log now pumps messages, so without this a click
  # during a long scan could re-enter Scan-All and produce a mixed result list.
  $wasBusy=$script:busy
  $script:busy=$true
  try{
  $script:items=@();$clist.Items.Clear()
  if(-not $kw){return}
  $script:kws=@($kw -split '\|'|Where-Object{$_ -and $_.Trim()}|ForEach-Object{$_.Trim().ToLowerInvariant()})
  if($script:kws.Count -eq 0){$script:kws=@($kw.ToLowerInvariant())}
  Build-OwnerIndex
  Load-Rules
  $hits=@($script:ownerIndex|Where-Object{MatchAny $_.Name}|ForEach-Object{$_.Name}|Sort-Object -Unique).Count
  if($hits -gt 2){Log ((TT 'kwWarn')+': '+((TT 'kwWarnMsg') -f $hits))}

  # evidence dirs
  $ev=@()
  foreach($root in $script:uninstallRoots){
    if(-not(Test-Path -LiteralPath $root)){continue}
    foreach($key in (Get-ChildItem -LiteralPath $root -ErrorAction SilentlyContinue)){
      $p=Get-ItemProperty -LiteralPath $key.PSPath -ErrorAction SilentlyContinue
      if(-not $p){continue}
      # A display name can be mojibake (a launcher may write garbage bytes). Match on
      # InstallLocation / Uninstall path too, otherwise its real install dir never becomes evidence.
      $unPath=''
      if($p.UninstallString -and $p.UninstallString -match '^"([^"]+\.exe)"'){$unPath=Split-Path -Parent $Matches[1]}
      $nameHit=MatchAny $p.DisplayName
      $pathHit=(MatchAny $p.InstallLocation) -or (MatchAny $unPath) -or (MatchAny $key.PSChildName)
      if(-not $nameHit -and -not $pathHit){continue}
      # Steam games register only "Steam App <id>" with no InstallLocation - resolve via appmanifest
      if($key.PSChildName -match '^Steam App (\d+)$'){
        foreach($gd in (Resolve-SteamApp $Matches[1])){if($gd){$ev+=$gd}}
      }
      $hasLoc=$false
      if($p.InstallLocation){$d=([string]$p.InstallLocation).TrimEnd([char]92);if($d.Length -gt 3){$ev+=$d;$hasLoc=$true}}
      # Fall back to the uninstaller's folder ONLY when the app declares no install
      # location. Launchers keep their own exe in the platform root (Ubisoft: upc.exe,
      # Steam: steam.exe), so that folder must never become a deletable "game folder":
      # for Ubisoft it contains the launcher AND every installed game.
      if(-not $hasLoc -and $unPath -and $unPath.Length -gt 3){$ev+=$unPath}
    }
  }
  foreach($a in $script:apps){
    if(-not(MatchAny $a.Name)){continue}
    if($a.Moved -and -not $a.RealFound){
      $real=Find-RealLocation $a.RegLoc
      if($real){$a.Location=$real;$a.RealFound=$true}
    }
    if($a.Location -and $a.Location.Length -gt 3){$ev+=$a.Location}
  }
  $resolved=@()
  foreach($d in $ev){
    if(-not $d -or -not(Test-Path -LiteralPath $d)){continue}
    $di=Get-Item -LiteralPath $d -Force -ErrorAction SilentlyContinue
    if($di -and ($di.Attributes -band [IO.FileAttributes]::ReparsePoint) -and $di.Target){
      $t=([string]($di.Target|Select-Object -First 1)).TrimEnd([char]92)
      if($t -and (Test-Path -LiteralPath $t)){$resolved+=$t}
    }
  }
  $ev+=$resolved
  $ev+=Rule-Dirs
  # Drop container roots. A Steam game's uninstall string is "D:\steam\steam.exe",
  # so its parent (the whole library) used to become evidence and was offered as a
  # deletable folder - ticking it would wipe every installed game.
  $steamRoots=@(Get-SteamLibraries)
  $finalEv=@()
  foreach($d in $ev){
    if(-not $d){continue}
    $dd=([string]$d).TrimEnd([char]92)
    if(-not $dd){continue}
    if(Test-DangerousSource $dd){continue}
    if(Test-ContainerRoot $dd){continue}
    $isLib=$false
    foreach($sr in $steamRoots){if($sr -and $dd -eq ([string]$sr).TrimEnd([char]92)){$isLib=$true;break}}
    if($isLib){continue}
    $finalEv+=$dd
  }
  $script:evidenceDirs=@($finalEv|Sort-Object -Unique)
  if($script:evidenceDirs.Count -gt 0){Log ((TT 'evidenceDir')+': '+($script:evidenceDirs -join ' ; '))}
  else{Log (TT 'noEvidence')}

  # processes
  Get-CimInstance Win32_Process|Where-Object{(MatchAny $_.Name)-or($_.CommandLine -and (MatchAny $_.CommandLine))}|ForEach-Object{
    Add-Checked 'PROC' ($_.Name+' PID='+$_.ProcessId) $_.ProcessId $_.ExecutablePath
  }
  # services / drivers
  Get-CimInstance Win32_Service|Where-Object{(MatchAny $_.Name)-or($_.DisplayName -and (MatchAny $_.DisplayName))-or($_.PathName -and (MatchAny $_.PathName))-or(Rule-Has 'Svc' $_.Name)}|ForEach-Object{
    Add-Checked 'SVC' ($_.Name+' - '+$_.DisplayName) $_.Name (Get-ExePath $_.PathName)
  }
  Get-CimInstance Win32_SystemDriver|Where-Object{(MatchAny $_.Name)-or($_.PathName -and (MatchAny $_.PathName))-or(Rule-Has 'Drv' $_.Name)}|ForEach-Object{
    Add-Checked 'DRV' ($_.Name+' - '+$_.DisplayName) $_.Name (Get-ExePath $_.PathName)
  }
  # tasks
  # never offer OS-owned tasks: \Microsoft\... backs updates, defrag, maintenance
  # The ScheduledTasks module does not exist on every Windows build (Win7, some
  # stripped/server images); calling it blindly would throw CommandNotFound.
  if(Get-Command Get-ScheduledTask -ErrorAction SilentlyContinue){
    Get-ScheduledTask -ErrorAction SilentlyContinue|Where-Object{$_.TaskPath -notmatch '(?i)^\\Microsoft(\\|$)'}|Where-Object{(MatchAny $_.TaskName)-or(Rule-Has 'Task' $_.TaskName)}|ForEach-Object{
      $rh=Rule-Has 'Task' $_.TaskName
      # Store the FULL path (TaskPath+TaskName) so subfolder tasks can be deleted/verified.
      # Tombstone-Key 'TASK' reduces it to the leaf for revival matching.
      $full=$_.TaskPath+$_.TaskName
      AddItem 'TASK' ($_.TaskName+$(if($rh){' <'+(TT 'ruleHit')+'>'}else{''})) $full $rh
    }
  }else{Log 'ScheduledTasks module not available - task scan skipped'}
  # registry (uninstall + classes)
  # uninstall keys: substring match on the DisplayName is fine
  foreach($r in $script:uninstallRoots){
    if(-not(Test-Path -LiteralPath $r)){continue}
    Get-ChildItem -LiteralPath $r -ErrorAction SilentlyContinue|ForEach-Object{
      $nm=$_.PSChildName;$p=Get-ItemProperty -LiteralPath $_.PSPath -ErrorAction SilentlyContinue
      if((MatchAny $nm)-or($p.DisplayName -and (MatchAny $p.DisplayName))){AddItem 'REG' ($nm+' - '+$p.DisplayName) $_.PSPath $false}
    }
  }
  # Classes keys: EXACT match only. A substring match here is catastrophic - keyword "app"
  # would hit AppID, "Dir" would hit Directory, and deletion is -Recurse on the whole key.
  foreach($r in @('HKLM:\Software\Classes','HKCU:\Software\Classes')){
    if(-not(Test-Path -LiteralPath $r)){continue}
    Get-ChildItem -LiteralPath $r -ErrorAction SilentlyContinue|Where-Object{
      $nm=$_.PSChildName
      $exact=$false
      foreach($k in $script:kws){if($k -and $nm.ToLowerInvariant() -eq $k){$exact=$true;break}}
      if(-not $exact){foreach($k in $script:kws){if($k -and $k.Length -ge 3 -and $nm.ToLowerInvariant().StartsWith($k+'.')){$exact=$true;break}}}
      $exact
    }|ForEach-Object{
      AddItem 'REG' $_.PSChildName $_.PSPath $false
    }
  }
  # Run values (keys from shared contract: $script:RunKeys)
  foreach($rk in (Get-RunKeys)){
    if(-not(Test-Path -LiteralPath $rk)){continue}
    $rp=Get-ItemProperty -LiteralPath $rk -ErrorAction SilentlyContinue
    if(-not $rp){continue}
    $rp.PSObject.Properties|Where-Object{$_.Name -notlike 'PS*'}|ForEach-Object{
      $nm=$_.Name;$cmd=[string]$_.Value
      # Data carries the full hive path: same value name can exist under HKLM and HKCU,
      # and deleting the wrong one (or verifying the wrong one) is a real mismatch.
      if((MatchAny $nm)-or(MatchAny $cmd)){AddItem 'RUN' ($nm+' - '+$cmd) ($rk+'|'+$nm) $false}
    }
  }
  # directories (one level in standard roots)
  $bases=Get-ScanRoots
  # NOTE: never use $b here - PS variables are case-insensitive and $B holds the BLOB;
  # overwriting it makes TT return empty for the whole rest of the function.
  foreach($base in $bases){
    if(-not(Test-Path -LiteralPath $base)){continue}
    Get-ChildItem -LiteralPath $base -Directory -ErrorAction SilentlyContinue|Where-Object{MatchAny $_.Name}|ForEach-Object{
      $d=$_.FullName;$owner=Get-OwnerByPath $d
      # An installed program lives under Program Files; removing it belongs to its own
      # uninstaller. Offering "C:\Program Files (x86)\Ubisoft" as a deletable folder
      # only invites breaking a working install.
      if($d -match '(?i)^[A-Za-z]:\\Program Files( \(x86\))?\\'){return}
      if($owner -and -not(MatchAny $owner) -and -not(In-Evidence $d)){return}
      AddItem 'DIR' $d $d ((In-Evidence $d) -or ($owner -and (MatchAny $owner)))
    }
  }
  # Evidence dirs can live OUTSIDE the standard roots (e.g. D:\MC163launcher\FeverGames).
  # List them directly so a game with a mojibake display name can actually be removed.
  $seenDirs=@($script:items|Where-Object{$_.Type -eq 'DIR'}|ForEach-Object{$_.Data})
  foreach($ed in $script:evidenceDirs){
    if(-not $ed -or ($seenDirs -contains $ed)){continue}
    if(-not(Test-Path -LiteralPath $ed)){continue}
    $di=Get-Item -LiteralPath $ed -Force -ErrorAction SilentlyContinue
    if(-not $di -or -not $di.PSIsContainer){continue}
    if(($di.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0){continue}
    # refuse drive roots / system dirs - deleting those would be catastrophic
    if(Test-DangerousSource $ed){continue}
    # This dir came from THIS software's InstallLocation/Uninstall - it IS the target,
    # regardless of which owner a child exe resolves to. Do not filter by owner here.
    AddItem 'DIR' $ed $ed $true
  }
  # config residue: user AppData / LocalLow / ProgramData (2 levels deep), name match only.
  # Always doubt (never auto-checked) - user confirms whether it belongs to the software.
  $cfgRoots=@(
    (Join-Path $env:APPDATA ''),
    (Join-Path $env:LOCALAPPDATA ''),
    (Join-Path ([Environment]::GetFolderPath('UserProfile')) 'AppData\LocalLow'),
    (Join-Path $env:ProgramData '')
  )
  $cfgBlack=@('Microsoft','Windows','Packages','Temp','Google','Adobe','Common Files','NVIDIA','Intel','Apple','Oracle','CrashDumps')
  $seenCfg=@($script:items|ForEach-Object{$_.Data})
  foreach($cr in $cfgRoots){
    if(-not(Test-Path -LiteralPath $cr)){continue}
    foreach($lv1 in (Get-ChildItem -LiteralPath $cr -Directory -ErrorAction SilentlyContinue)){
      if($cfgBlack -contains $lv1.Name){continue}
      $cands=@($lv1)
      # second level only when the parent name itself does NOT match (e.g. Publisher\AppName)
      if(-not(MatchAny $lv1.Name)){
        $cands+=@(Get-ChildItem -LiteralPath $lv1.FullName -Directory -ErrorAction SilentlyContinue)
      }
      foreach($cd in $cands){
        if(-not(MatchAny $cd.Name)){continue}
        if($seenCfg -contains $cd.FullName){continue}
        $seenCfg+=$cd.FullName
        AddItem 'CFG' $cd.Name $cd.FullName $false
      }
    }
  }

  $seen=@($script:items|Where-Object{$_.Type -eq 'DIR'}|ForEach-Object{$_.Data})
  $blk=@('Common Files','steamapps','Microsoft','Windows','Program Files','Program Files (x86)')
  foreach($d in $script:evidenceDirs){
    if(-not $d -or -not(Test-Path -LiteralPath $d) -or ($seen -contains $d)){continue}
    $leaf=Split-Path -Leaf $d
    if($blk -contains $leaf){continue}
    # same safety gate as the loop above: never list a drive root / system tree as deletable
    if(Test-DangerousSource $d){continue}
    $di=Get-Item -LiteralPath $d -Force -ErrorAction SilentlyContinue
    if(-not $di -or -not $di.PSIsContainer){continue}
    if(($di.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0){continue}
    if(MatchAny $leaf){AddItem 'DIR' $d $d $true}
  }
  # shortcuts
  $sh=New-Object -ComObject WScript.Shell
  $lnkDirs=@(
    (Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs'),
    (Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs'),
    ([Environment]::GetFolderPath('Desktop'))
  )
  foreach($ld in $lnkDirs){
    if(-not(Test-Path -LiteralPath $ld)){continue}
    Get-ChildItem -LiteralPath $ld -Recurse -Filter '*.lnk' -File -ErrorAction SilentlyContinue|ForEach-Object{
      $tgt='';$hit=MatchAny $_.Name
      if(-not $hit){try{$tgt=$sh.CreateShortcut($_.FullName).TargetPath;if($tgt -and (MatchAny $tgt)){$hit=$true}}catch{}}
      if($hit){AddItem 'LNK' $_.FullName $_.FullName (In-Evidence $tgt)}
    }
  }
  # sort + display
  $script:items=@($script:items|Sort-Object {if($_.Strong){0}else{1}},Type)
  $tn=@{PROC=(TT 'proc');SVC=(TT 'svc');DRV=(TT 'drv');TASK=(TT 'task');REG=(TT 'reg');DIR=(TT 'dir');LNK=(TT 'lnk');RUN=(TT 'reg');CFG=(TT 'cfg')}
  for($i=0;$i -lt $script:items.Count;$i++){
    $it=$script:items[$i];$path=[string]$it.Data
    if($it.Type -eq 'REG'){$path=$path -replace '^Microsoft\.PowerShell\.Core\\Registry::','HKLM/HKCU:'}
    $path=Clean-Display $path
    # size: DIR/LNK only. CFG lives under AppData and is often multi-GB - walking it
    # would freeze the UI for seconds per item, so config residue shows no size.
    if($it.Type -in @('DIR','LNK')){
      try{$it.Bytes=Get-ItemBytes $it.Data}catch{$it.Bytes=[long]0}
    }
    $sz=if($it.Bytes -gt 0){' ['+(Format-Size $it.Bytes)+']'}else{''}
    # no recommendation tags: all items shown equally, nothing pre-checked.
    $clist.Items.Add('['+$tn[$it.Type]+'] '+$it.Name+$sz+'  ==>  '+$path)|Out-Null
    $clist.SetItemChecked($i,$false)
  }
  Update-SelSize
  $sn=@($script:items|Where-Object{$_.Strong}).Count
  Log ((TT 'found')+' '+$script:items.Count+' '+(TT 'items')+' ('+(TT 'strong')+'='+$sn+')')
  if($script:items.Count -eq 0){Log (TT 'noitem')}
  }finally{$script:busy=$wasBusy}
}

# ============ DELETE LAYER ============
function Suppress-Guardians($pids){
  Log (TT 'p3')
  $targets=@($pids|Where-Object{$_})
  if($targets.Count -eq 0){return}
  $idNames=@()
  foreach($id in $targets){$pr=Get-Process -Id $id -ErrorAction SilentlyContinue;if($pr){$idNames+=[PSCustomObject]@{Id=$id;Name=$pr.ProcessName}}}
  if($idNames.Count -eq 0){return}
  if(-not (Get-Policy 'AutoKillGuardian')){
    # policy: show recommendation only, do NOT kill
    foreach($e in $idNames){Log ('[RECOMMEND KILL] '+$e.Name+' PID='+$e.Id)}
    return
  }
  $script:guardStop=Join-Path $env:TEMP ('dc_stop_'+$PID+'.flag')
  if(Test-Path -LiteralPath $script:guardStop){Remove-Item -LiteralPath $script:guardStop -Force}
  $script:guardJob=Start-Job -ScriptBlock{
    param($list,$flag)
    while(-not(Test-Path -LiteralPath $flag)){
      foreach($e in $list){$p=Get-Process -Id $e.Id -ErrorAction SilentlyContinue;if($p -and $p.ProcessName -eq $e.Name){Stop-Process -Id $e.Id -Force -ErrorAction SilentlyContinue}}
      Start-Sleep -Milliseconds 400
    }
  }-ArgumentList (,$idNames),$script:guardStop
  foreach($e in $idNames){try{Stop-Process -Id $e.Id -Force;Log ((TT 'killing')+': PID '+$e.Id)}catch{}}
  Start-Sleep -Milliseconds 800
}
function Release-Guardians{
  if($script:guardStop -and -not(Test-Path -LiteralPath $script:guardStop)){New-Item -ItemType File -Path $script:guardStop -Force|Out-Null}
  if($script:guardJob){Stop-Job $script:guardJob -ErrorAction SilentlyContinue;Remove-Job $script:guardJob -Force -ErrorAction SilentlyContinue;$script:guardJob=$null}
  if($script:guardStop -and (Test-Path -LiteralPath $script:guardStop)){Remove-Item -LiteralPath $script:guardStop -Force -ErrorAction SilentlyContinue}
  $script:guardStop=$null
}

# ---------- event handlers ----------
$btnSearch.Add_Click({if($script:busy){return};Load-Apps $txtSearch.Text.Trim()})
$btnRefresh.Add_Click({if($script:busy){return};Load-Apps ''})
$btnDetail.Add_Click({
  if($script:busy){return}
  if($appList.SelectedIndex -lt 0){[System.Windows.Forms.MessageBox]::Show((TT 'pickfirst'),(TT 'title'));return}
  $a=$script:apps[$appList.SelectedIndex]
  $loc=$a.Location
  if($a.Moved -and -not $a.RealFound){$f=Find-RealLocation $a.RegLoc;if($f){$a.Location=$f;$a.RealFound=$true;$loc=$f}else{$loc=(TT 'notfound')+' '+$a.RegLoc}}
  $sz=if($a.Location -and (Test-Path -LiteralPath $a.Location)){Get-DirSizeText $a.Location}else{''}
  $msg=(TT 'name')+': '+$a.Name+"`r`n"+(TT 'pub')+': '+$a.Publisher+"`r`n"+(TT 'ver')+': '+$a.Version+"`r`n"+
       (TT 'loc')+': '+$loc+"`r`n"+(TT 'size')+': '+$sz+"`r`n"+(TT 'regLoc')+': '+$a.RegLoc+"`r`n"+
       (TT 'uninst')+': '+$a.Uninstall+"`r`n"+(TT 'keypath')+': '+$a.KeyPath
  [System.Windows.Forms.MessageBox]::Show($msg,(TT 'detail'))
})
$btnDel.Add_Click({
  if($script:busy){return}
  if($appList.SelectedIndex -lt 0){[System.Windows.Forms.MessageBox]::Show((TT 'pickfirst'),(TT 'title'));return}
  $a=$script:apps[$appList.SelectedIndex];$script:selApp=$a
  $key=$a.Name -replace '\s*\[(x86|user)\]$',''
  $short=$key
  # Extract the real uninstaller exe name, then test THAT name (not the whole command line):
  # a URL like fevergames://uninstall/ contains "uninstall" but the exe is FeverGamesLauncher.exe
  if($a.Uninstall -and $a.Uninstall -match '([A-Za-z0-9][A-Za-z0-9 _-]{2,})\.exe'){$short=$Matches[1]}
  if($short -match '(?i)^(msiexec|setup|uninstall|unins000|uninst)'){$short=''}
  # Steam games: "Steam App <id> - <name>" -> use the real game name as keyword,
  # not "steam" from steam.exe (too broad) and not the whole "Steam App <id> - ..." string.
  # KeyPath is the FULL registry path, so anchor on the last segment (not ^Steam)
  if($a.KeyPath -match '\\Steam App (\d+)$'){
    $appId=$Matches[1]
    $gname=''
    foreach($gd in (Resolve-SteamApp $appId)){$gname=Split-Path -Leaf $gd;break}
    if(-not $gname -and $key -match '^Steam App \d+\s+-\s+(.+)$'){$gname=$Matches[1]}
    if($gname -and $gname.Length -ge 3){
      $key=$gname
      $short=$gname
    }
  }
  $both=$key+'|'+$short
  $script:kw=$both
  $page1.Visible=$false;$page2.Visible=$true
  Scan-All $both
  # nothing pre-checked - the user decides what to delete
  for($i=0;$i -lt $clist.Items.Count;$i++){$clist.SetItemChecked($i,$false)}
})
$btnCancel.Add_Click({$page2.Visible=$false;$page1.Visible=$true})
$btnBack.Add_Click({$page2.Visible=$false;$page1.Visible=$true})
$btnLogView.Add_Click({$logBox.Items.Clear();foreach($it in $lstLog.Items){$logBox.Items.Add($it)|Out-Null};$logForm.ShowDialog($form)|Out-Null})

$btnConfirm.Add_Click({
  if($script:busy){return}
  $sel=@();for($i=0;$i -lt $clist.Items.Count;$i++){if($clist.GetItemChecked($i)){$sel+=$script:items[$i]}}
  if($sel.Count -eq 0){[System.Windows.Forms.MessageBox]::Show((TT 'noitem'),(TT 'title'));return}
  if([System.Windows.Forms.MessageBox]::Show((TT 'confirmask'),(TT 'title'),'YesNo','Warning') -ne [System.Windows.Forms.DialogResult]::Yes){return}
  $script:busy=$true
  $btnConfirm.Enabled=$false;$btnBack.Enabled=$false;$btnCancel.Enabled=$false;$btnDel.Enabled=$false
  try{
    $freedBytes=[long]0;$counted=@();$delOk=@{}
    # 1. backup: REAL .reg exports via reg.exe, so a deleted key can be restored with
    #    "reg import <file>". The old version wrote a plain text list (type|name|path)
    #    with no values at all and no way to restore - a backup in name only.
    #    SVC/DRV are exported too: deleting Services\<name> used to have no backup.
    $bk=Join-Path $PSScriptRoot ([char]0x65E5+[char]0x5FD7)
    if(-not(Test-Path -LiteralPath $bk)){New-Item -ItemType Directory -Force -Path $bk|Out-Null}
    $bkDir=Join-Path $bk ('reg_backup_'+[DateTime]::Now.ToString('yyyyMMdd_HHmmss'))
    $bkCount=0
    foreach($it in $sel){
      $key=''
      switch($it.Type){
        'REG'{$key=ConvertTo-RegPath $it.Data}
        'SVC'{$key='HKLM\SYSTEM\CurrentControlSet\Services\'+$it.Data}
        'DRV'{$key='HKLM\SYSTEM\CurrentControlSet\Services\'+$it.Data}
        'RUN'{$q=[string]$it.Data;if($q.Contains('|')){$q=$q.Substring(0,$q.LastIndexOf('|'))};$key=ConvertTo-RegPath $q}
      }
      if(-not $key){continue}
      if(-not(Test-Path -LiteralPath $bkDir)){New-Item -ItemType Directory -Force -Path $bkDir|Out-Null}
      $bkCount++
      $out=Join-Path $bkDir ('{0:00}_{1}.reg' -f $bkCount,$it.Type)
      $okReg=$false
      try{& reg.exe export $key $out /y 2>$null | Out-Null;if($LASTEXITCODE -eq 0 -and (Test-Path -LiteralPath $out)){$okReg=$true}}catch{}
      if(-not $okReg){$okReg=Export-RegKeyTree $key $out}
      if(-not $okReg){Log ('backup failed: '+$key)}
    }
    if($bkCount -gt 0){Log ((TT 'backup')+': '+$bkDir+' ('+[string]$bkCount+' .reg)')}

    # 2. disable services/drivers
    Log (TT 'p1')
    foreach($it in $sel){if($it.Type -eq 'SVC' -or $it.Type -eq 'DRV'){
      $sp='HKLM:\SYSTEM\CurrentControlSet\Services\'+$it.Data
      try{Set-ItemProperty -LiteralPath $sp -Name Start -Value 4 -ErrorAction Stop}catch{}
      try{Stop-Service -Name $it.Data -Force -ErrorAction SilentlyContinue}catch{}
    }}
    # 3. tasks
    Log (TT 'p2')
    foreach($it in $sel){if($it.Type -eq 'TASK'){
      $tp=Split-Path -Parent $it.Data
      $tn=Split-Path -Leaf $it.Data
      if(-not $tp){$tp='\'}
      # OS tasks live under \Microsoft\... ; deleting them breaks updates/maintenance
      # and there is no restore path. The sentinel already treats them as critical.
      if((([string]$tp).TrimEnd([char]92)+'\'+$tn) -match '(?i)^\\Microsoft(\\|$)'){Log ('SKIP system task: '+$it.Data);continue}
      if(-not(Get-Command Unregister-ScheduledTask -ErrorAction SilentlyContinue)){Log ('no ScheduledTasks module, cannot delete: '+$it.Name);continue}
      try{Unregister-ScheduledTask -TaskPath $tp -TaskName $tn -Confirm:$false -ErrorAction Stop;$delOk[[string]$it.Data]=$true}catch{Log ((TT 'failed')+': '+$it.Name)}
    }}
    # 4. guardians
    $gp=@($sel|Where-Object{$_.Type -eq 'PROC' -and $_.Strong}|ForEach-Object{$_.Data})
    Suppress-Guardians $gp
    # 5. files/dirs
    Log (TT 'p4')
    $rebootList=@()
    foreach($it in $sel){
      if($it.Type -ne 'DIR' -and $it.Type -ne 'LNK' -and $it.Type -ne 'CFG'){continue}
      # last gate before a recursive delete: refuse anything that looks like a
      # system location, a drive root, another user's profile, UNC, Recovery/Boot/EFI.
      if(Test-DangerousSource $it.Data){Log ('SKIP dangerous path: '+$it.Data);continue}
      $ok=$false
      $di=Get-Item -LiteralPath $it.Data -Force -ErrorAction SilentlyContinue
      $isLink=$di -and (($di.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0)
      $realTarget=if($isLink){[string]($di.Target|Select-Object -First 1)}else{''}
      $owned=$false
      if($isLink -and $realTarget){if(-not(Test-DangerousSource $realTarget)){foreach($e in $script:evidenceDirs){if((Test-Under $realTarget $e) -or (([string]$it.Data).TrimEnd([char]92) -eq ([string]$e).TrimEnd([char]92))){$owned=$true;break}}}}
      for($r=0;$r -lt 4;$r++){
        try{
          # Remove-Tree-Safe never follows a junction: PS 5.1 Remove-Item -Recurse DOES,
          # and would delete real data on another drive through a nested link.
          if($isLink){
            if($realTarget -and (Test-Path -LiteralPath $realTarget) -and $owned){Remove-Tree-Safe $realTarget}
            if(Test-Path -LiteralPath $it.Data){[IO.Directory]::Delete($it.Data,$false)}
            if($realTarget -and -not $owned){Log ('SKIP shared target: '+$realTarget)}
          }else{Remove-Tree-Safe $it.Data}
          $still=Test-Path -LiteralPath $it.Data
          $stillTarget=($isLink -and $realTarget -and $owned -and (Test-Path -LiteralPath $realTarget))
          if(-not $still -and -not $stillTarget){$ok=$true;break}
          throw 'still present'
        }catch{
          # Test-Under keeps the path boundary: deleting Foo must NOT kill FooBar's process
          Get-Process -ErrorAction SilentlyContinue|Where-Object{$_.Path -and ((Test-Under $_.Path $it.Data) -or ($realTarget -and (Test-Under $_.Path $realTarget)))}|Stop-Process -Force -ErrorAction SilentlyContinue
          Start-Sleep -Milliseconds 500
        }
      }
      if($ok){Log ((TT 'removing')+': '+$it.Name)}else{$rebootList+=$it.Data;Log ((TT 'failed')+': '+$it.Name)}
    }
    # 6. registry / processes / services
    Log (TT 'p5')
    foreach($it in $sel){
      try{switch($it.Type){
        'PROC'{Stop-Process -Id $it.Data -Force -ErrorAction SilentlyContinue}
        'SVC'{Remove-Item -LiteralPath ('HKLM:\SYSTEM\CurrentControlSet\Services\'+$it.Data) -Recurse -Force -ErrorAction Stop;$delOk[[string]$it.Data]=$true;Log ((TT 'removing')+': '+$it.Name)}
        'DRV'{Remove-Item -LiteralPath ('HKLM:\SYSTEM\CurrentControlSet\Services\'+$it.Data) -Recurse -Force -ErrorAction Stop;$delOk[[string]$it.Data]=$true;Log ((TT 'removing')+': '+$it.Name)}
        'REG'{Remove-Item -LiteralPath $it.Data -Recurse -Force -ErrorAction Stop;Log ((TT 'removing')+': '+$it.Name)}
        'RUN'{
          # Data is "<hive path>|<value name>" - delete exactly that one, not a same-named value
          $rk0='';$vn0=[string]$it.Data
          if($vn0.Contains('|')){$rk0=$vn0.Substring(0,$vn0.LastIndexOf('|'));$vn0=$vn0.Substring($vn0.LastIndexOf('|')+1)}
          $done=$false
          if($rk0){
            if(Test-Path -LiteralPath $rk0){
              $p=Get-ItemProperty -LiteralPath $rk0 -ErrorAction SilentlyContinue
              if($p -and $p.PSObject.Properties[$vn0]){Remove-ItemProperty -LiteralPath $rk0 -Name $vn0 -Force -ErrorAction Stop;$done=$true}
            }
          }else{
            foreach($rk in (Get-RunKeys)){
              if(-not(Test-Path -LiteralPath $rk)){continue}
              $p=Get-ItemProperty -LiteralPath $rk -ErrorAction SilentlyContinue
              if($p -and $p.PSObject.Properties[$vn0]){Remove-ItemProperty -LiteralPath $rk -Name $vn0 -Force -ErrorAction Stop;$done=$true;break}
            }
          }
          if(-not $done){throw 'Run value not found'}
          $delOk[[string]$it.Data]=$true
          Log ((TT 'removing')+': '+$it.Name)
        }
      }}catch{Log ((TT 'failed')+': '+$it.Name+' - '+$_.Exception.Message)}
    }
    # 7. tombstone (AFTER deletion)
    $tentries=@()
    foreach($it in $sel){
      if($it.Type -notin @('SVC','DRV','TASK','RUN')){continue}
      # a tombstone means "this thing is gone". Writing one for a failed delete makes
      # the sentinel report a fake revival the item never left.
      if(-not $delOk.ContainsKey([string]$it.Data)){Log ('no tombstone (delete failed): '+$it.Name);continue}
      $pth=''
      if($it.Type -eq 'SVC' -or $it.Type -eq 'DRV'){
        $svc=Get-CimInstance Win32_Service -Filter ("Name='"+([string]$it.Data -replace "'","''")+"'") -ErrorAction SilentlyContinue
        if(-not $svc){$svc=Get-CimInstance Win32_SystemDriver -Filter ("Name='"+([string]$it.Data -replace "'","''")+"'") -ErrorAction SilentlyContinue}
        if($svc){$pth=[string]$svc.PathName}
      }
      $tentries+=New-TombstoneEntry $it.Type ([string]$it.Data) $it.Name $pth
    }
    if(-not (Write-TombstoneEntries $tentries)){Log 'tombstone write failed (cleanup continues)'}
    Clean-Rules
    if($rebootList.Count -gt 0){
      $pf='HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager'
      $cur=(Get-ItemProperty -LiteralPath $pf -Name PendingFileRenameOperations -ErrorAction SilentlyContinue).PendingFileRenameOperations
      # the value is a list of PAIRS (source,destination); if an odd-length list was
      # left behind by someone else, appending blindly shifts every pair and SMSS
      # misreads it. Rebuild it pair by pair first.
      $new=@()
      if($cur){
        $ca=@($cur)
        for($ci=0;$ci -lt $ca.Count;$ci+=2){
          $cs=[string]$ca[$ci]
          $cd=if(($ci+1) -lt $ca.Count){[string]$ca[$ci+1]}else{''}
          if($cs){$new+=$cs;$new+=$cd}
        }
      }
      foreach($p in $rebootList){$new+=('\??\'+$p);$new+=''}
      Set-ItemProperty -LiteralPath $pf -Name PendingFileRenameOperations -Value $new -Type MultiString -ErrorAction SilentlyContinue
      Log (TT 'reboot')
    }
    # 8. verify: NOT self-referential. Check every selected item's own target is gone.
    Log (TT 'p6')
    $survivors=@()
    foreach($it in $sel){
      $gone=$true
      switch($it.Type){
        'DIR' {if(Test-Path -LiteralPath $it.Data){$gone=$false}}
        'CFG' {if(Test-Path -LiteralPath $it.Data){$gone=$false}}
        'LNK' {if(Test-Path -LiteralPath $it.Data){$gone=$false}}
        'REG' {if(Test-Path -LiteralPath $it.Data){$gone=$false}}
        'SVC' {if(Get-Service -Name $it.Data -ErrorAction SilentlyContinue){$gone=$false}}
        'DRV' {if(Get-Service -Name $it.Data -ErrorAction SilentlyContinue){$gone=$false}}
        'TASK'{if(Get-Command Get-ScheduledTask -ErrorAction SilentlyContinue){$tp=Split-Path -Parent $it.Data;if(-not $tp){$tp='\'};if(Get-ScheduledTask -TaskPath $tp -TaskName (Split-Path -Leaf $it.Data) -ErrorAction SilentlyContinue){$gone=$false}}}
        'RUN' {
          $rk0='';$vn0=[string]$it.Data
          if($vn0.Contains('|')){$rk0=$vn0.Substring(0,$vn0.LastIndexOf('|'));$vn0=$vn0.Substring($vn0.LastIndexOf('|')+1)}
          $keysToCheck=if($rk0){@($rk0)}else{Get-RunKeys}
          foreach($rk in $keysToCheck){if(Test-Path -LiteralPath $rk){$p=Get-ItemProperty -LiteralPath $rk -ErrorAction SilentlyContinue;if($p -and $p.PSObject.Properties[$vn0]){$gone=$false;break}}}
        }
        'PROC'{if(Get-Process -Id $it.Data -ErrorAction SilentlyContinue){$gone=$false}}
      }
      if(-not $gone){$survivors+=$it}
      elseif($it.Type -in @('DIR','CFG','LNK')){
        # Dedupe by normalized path: the same dir can appear as both DIR and CFG,
        # and a parent DIR already contains its child's bytes - count each path once.
        $nf=([string]$it.Data).TrimEnd([char]92).ToLowerInvariant()
        $dup=$false
        foreach($seenF in $counted){if($nf -eq $seenF -or $nf.StartsWith($seenF+'\')){$dup=$true;break}}
        if(-not $dup){$counted+=,$nf;$freedBytes+=[long]$it.Bytes}
      }
    }
    $freedText=if($freedBytes -gt 0){' '+(TT 'freed')+': '+(Format-Size $freedBytes)}else{''}
    Scan-All $script:kw
    for($i=0;$i -lt $clist.Items.Count;$i++){$clist.SetItemChecked($i,$false)}
    Update-SelSize
    if($survivors.Count -gt 0){foreach($s in $survivors){Log ('STILL PRESENT: '+$s.Type+' '+$s.Name+'  ==>  '+$s.Data)}}
    $msg=if($script:items.Count -eq 0 -and $survivors.Count -eq 0){(TT 'clean')+$freedText}else{((TT 'left')+' ('+$survivors.Count+' selected targets still present)')+$freedText}
    [System.Windows.Forms.MessageBox]::Show($msg,(TT 'title'))
  }finally{
    Release-Guardians
    $script:busy=$false
    $btnConfirm.Enabled=$true;$btnBack.Enabled=$true;$btnCancel.Enabled=$true;$btnDel.Enabled=$true
  }
})
$form.Add_FormClosing({param($s,$e) if($script:busy){$e.Cancel=$true;[System.Windows.Forms.MessageBox]::Show((TT 'busyClose'),(TT 'title'),'OK','Warning');return};if($script:guardJob){Release-Guardians}})
$btnExit1.Add_Click({$form.Close()})

Clean-Rules -Startup
Load-Apps ''
[System.Windows.Forms.Application]::Run($form)
