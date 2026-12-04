$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    $a = '-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + $PSCommandPath + '"'
    $psHostExe = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
    Start-Process -FilePath $psHostExe -ArgumentList $a -Verb RunAs -Wait
    exit
}
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$B=[PSCustomObject]@{
  'title'='一键清理'
  'sub'='清理系统临时文件与缓存 • 释放磁盘空间'
  'scan'='扫描大小'
  'clean'='一键清理'
  'all'='全选'
  'none'='清空选择'
  'exit'='退出'
  'log'='操作日志'
  'userTemp'='用户临时目录'
  'sysTemp'='系统临时目录'
  'wuCache'='Windows 更新缓存'
  'wer'='错误报告'
  'thumb'='缩略图缓存'
  'prefetch'='预取文件'
  'edge'='Edge 缓存'
  'chrome'='Chrome 缓存'
  'recycle'='回收站'
  'dns'='DNS 缓存'
  'size'='大小'
  'scanning'='扫描中'
  'cleaning'='清理中'
  'freed'='已释放'
  'confirm'='确认清理选中项？'
  'warn'='警告：将删除选中的临时文件与缓存，无法撤销。正在运行的程序占用的文件会自动跳过。'
  'skipLocked'='跳过占用文件'
  'done'='清理完成'
  'delSel'='删除选中'
  'clearLog'='清空日志'
  'calc'='计算中'
  'stopSvc'='停止更新服务'
  'startSvc'='恢复更新服务'
  'cleanmgr'='磁盘清理(cleanmgr)'
  'noItems'='没有可清理项'
  'scanDone'='扫描完成'
  'total'='合计'
  'bytes'='字节'
  'mb'='MB'
  'gb'='GB'
  'locked'='被占用'
  'failed'='失败'
  'ok'='完成'
}
function TT($k){[string]$script:B.$k}

$form=New-Object System.Windows.Forms.Form
$form.Text=(TT 'title');$form.Size=New-Object System.Drawing.Size(700,560)
$form.StartPosition='CenterScreen';$form.FormBorderStyle='FixedDialog';$form.MaximizeBox=$false
$form.BackColor=[System.Drawing.Color]::FromArgb(248,248,248)
$fn=New-Object System.Drawing.Font('Microsoft YaHei',11)
$fs=New-Object System.Drawing.Font('Microsoft YaHei',10)
$ft=New-Object System.Drawing.Font('Microsoft YaHei',17,[System.Drawing.FontStyle]::Bold)

$lbl=New-Object System.Windows.Forms.Label
$lbl.Text=(TT 'title');$lbl.Font=$ft;$lbl.Location=New-Object System.Drawing.Point(24,16);$lbl.Size=New-Object System.Drawing.Size(400,32)
$form.Controls.Add($lbl)
$lblSub=New-Object System.Windows.Forms.Label
$lblSub.Text=(TT 'sub');$lblSub.Font=$fs;$lblSub.Location=New-Object System.Drawing.Point(24,48);$lblSub.Size=New-Object System.Drawing.Size(640,24);$lblSub.ForeColor=[System.Drawing.Color]::Gray
$form.Controls.Add($lblSub)

$btnScan=New-Object System.Windows.Forms.Button
$btnScan.Font=$fn;$btnScan.Text=(TT 'scan');$btnScan.Location=New-Object System.Drawing.Point(24,84);$btnScan.Size=New-Object System.Drawing.Size(130,34)
$form.Controls.Add($btnScan)
$btnClean=New-Object System.Windows.Forms.Button
$btnClean.Font=(New-Object System.Drawing.Font('Microsoft YaHei',12,[System.Drawing.FontStyle]::Bold))
$btnClean.Text=(TT 'clean');$btnClean.Location=New-Object System.Drawing.Point(164,84);$btnClean.Size=New-Object System.Drawing.Size(150,34)
$btnClean.BackColor=[System.Drawing.Color]::FromArgb(255,225,225)
$form.Controls.Add($btnClean)
$btnAll=New-Object System.Windows.Forms.Button
$btnAll.Font=$fn;$btnAll.Text=(TT 'all');$btnAll.Location=New-Object System.Drawing.Point(324,84);$btnAll.Size=New-Object System.Drawing.Size(80,34)
$form.Controls.Add($btnAll)
$btnNone=New-Object System.Windows.Forms.Button
$btnNone.Font=$fn;$btnNone.Text=(TT 'none');$btnNone.Location=New-Object System.Drawing.Point(412,84);$btnNone.Size=New-Object System.Drawing.Size(100,34)
$form.Controls.Add($btnNone)
$btnExit=New-Object System.Windows.Forms.Button
$btnExit.Font=$fn;$btnExit.Text=(TT 'exit');$btnExit.Location=New-Object System.Drawing.Point(522,84);$btnExit.Size=New-Object System.Drawing.Size(110,34)
$form.Controls.Add($btnExit)

$clist=New-Object System.Windows.Forms.CheckedListBox
$clist.Font=$fn;$clist.Location=New-Object System.Drawing.Point(24,130);$clist.Size=New-Object System.Drawing.Size(640,200)
$clist.HorizontalScrollbar=$true
$form.Controls.Add($clist)

$lblLog=New-Object System.Windows.Forms.Label
$lblLog.Text=(TT 'log');$lblLog.Font=$fs;$lblLog.Location=New-Object System.Drawing.Point(24,340);$lblLog.Size=New-Object System.Drawing.Size(640,22)
$form.Controls.Add($lblLog)
$lstLog=New-Object System.Windows.Forms.ListBox
$lstLog.Font=$fs;$lstLog.Location=New-Object System.Drawing.Point(24,364);$lstLog.Size=New-Object System.Drawing.Size(640,120)
$lstLog.HorizontalScrollbar=$true
$form.Controls.Add($lstLog)
$ctx=New-Object System.Windows.Forms.ContextMenuStrip
$miDel=New-Object System.Windows.Forms.ToolStripMenuItem
$miDel.Text=(TT 'delSel')
$miDel.Add_Click({while($lstLog.SelectedIndices.Count -gt 0){$lstLog.Items.RemoveAt($lstLog.SelectedIndices[0])}})
$miClear=New-Object System.Windows.Forms.ToolStripMenuItem
$miClear.Text=(TT 'clearLog')
$miClear.Add_Click({$lstLog.Items.Clear()})
$ctx.Items.Add($miDel)|Out-Null
$ctx.Items.Add($miClear)|Out-Null
$lstLog.ContextMenuStrip=$ctx

$script:logFile=Join-Path $PSScriptRoot ('日志')
if(-not(Test-Path -LiteralPath $script:logFile)){New-Item -ItemType Directory -Force -Path $script:logFile|Out-Null}
$script:logFile=Join-Path $script:logFile 'system_clean_log.txt'
function Log($m){
  $line=('[{0}] {1}' -f (Get-Date -Format 'HH:mm:ss'),$m)
  $lstLog.Items.Add($line)|Out-Null
  $lstLog.SelectedIndex=$lstLog.Items.Count-1
  $lstLog.TopIndex=$lstLog.Items.Count-1
  [IO.File]::AppendAllText($script:logFile,($line+"`r`n"),(New-Object Text.UTF8Encoding($false)))
  [System.Windows.Forms.Application]::DoEvents()
}
function Load-Log {
  if(Test-Path -LiteralPath $script:logFile){
    foreach($ln in [IO.File]::ReadAllLines($script:logFile,(New-Object Text.UTF8Encoding($false)))){ $lstLog.Items.Add($ln)|Out-Null }
  }
}
function FmtSize($b){
  if($b -ge 1GB){return ('{0:N2} '+(TT 'gb')) -f ($b/1GB)}
  if($b -ge 1MB){return ('{0:N1} '+(TT 'mb')) -f ($b/1MB)}
  return $b.ToString()+' '+(TT 'bytes')
}
function DirSize($path){
  if(-not(Test-Path -LiteralPath $path)){return 0}
  $n=0
  Get-ChildItem -LiteralPath $path -Recurse -File -Force -ErrorAction SilentlyContinue | ForEach-Object { $n+=$_.Length }
  return $n
}
function ClearDir($path){
  if(-not(Test-Path -LiteralPath $path)){return 0}
  $before=DirSize $path
  Get-ChildItem -LiteralPath $path -Force -ErrorAction SilentlyContinue | ForEach-Object {
    try{ Remove-Item -LiteralPath $_.FullName -Recurse -Force -ErrorAction Stop }
    catch{}
  }
  $after=DirSize $path
  return ($before-$after)
}

# define targets: label key, path (dynamic), kind
$script:targets=@(
  @{K='userTemp';P=$env:TEMP;Kind='dir'},
  @{K='sysTemp';P=(Join-Path $env:WINDIR 'Temp');Kind='dir'},
  @{K='wuCache';P=(Join-Path $env:WINDIR 'SoftwareDistribution\Download');Kind='dir'},
  @{K='wer';P=(Join-Path $env:ProgramData 'Microsoft\Windows\WER');Kind='dir'},
  @{K='thumb';P=(Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Explorer');Kind='thumb'},
  @{K='prefetch';P=(Join-Path $env:WINDIR 'Prefetch');Kind='dir'},
  @{K='edge';P=(Join-Path $env:LOCALAPPDATA 'Microsoft\Edge\User Data\Default\Cache');Kind='dir'},
  @{K='chrome';P=(Join-Path $env:LOCALAPPDATA 'Google\Chrome\User Data\Default\Cache');Kind='dir'},
  @{K='recycle';P='';Kind='recycle'},
  @{K='dns';P='';Kind='dns'},
  @{K='cleanmgr';P='';Kind='cleanmgr'}
)
$script:sizes=@()

function Do-Scan {
  Log (TT 'scanning')
  $clist.Items.Clear();$script:sizes=@()
  foreach($t in $script:targets){
    $sz=0
    switch($t.Kind){
      'dir' { $sz=DirSize $t.P }
      'thumb' {
        Get-ChildItem -LiteralPath $t.P -Filter 'thumbcache_*.db' -File -ErrorAction SilentlyContinue | ForEach-Object { $sz+=$_.Length }
      }
    }
    $script:sizes+=$sz
    $clist.Items.Add((TT $t.K)+'  ['+(FmtSize $sz)+']')|Out-Null
  }
  $total=($script:sizes|Measure-Object -Sum).Sum
  Log ((TT 'scanDone')+' '+(TT 'total')+': '+(FmtSize $total))
}

$btnScan.Add_Click({ Do-Scan })
$btnAll.Add_Click({for($i=0;$i -lt $clist.Items.Count;$i++){$clist.SetItemChecked($i,$true)}})
$btnNone.Add_Click({for($i=0;$i -lt $clist.Items.Count;$i++){$clist.SetItemChecked($i,$false)}})

$btnClean.Add_Click({
  $sel=@();for($i=0;$i -lt $clist.Items.Count;$i++){if($clist.GetItemChecked($i)){$sel+=$i}}
  if($sel.Count -eq 0){return}
  $ans=[System.Windows.Forms.MessageBox]::Show((TT 'warn')+"`r`n"+(TT 'confirm'),(TT 'title'),'YesNo','Warning')
  if($ans -ne [System.Windows.Forms.DialogResult]::Yes){return}
  $wuStopped=$false
  Log (TT 'cleaning')
  $freed=0
  foreach($i in $sel){
    $t=$script:targets[$i]
    try{
      switch($t.Kind){
        'dir' {
          if($t.K -eq 'wuCache'){
            foreach($svc in @('wuauserv','bits','cryptsvc')){
              $s=Get-Service -Name $svc -ErrorAction SilentlyContinue
              if($s -and $s.Status -eq 'Running'){Stop-Service -Name $svc -Force -ErrorAction SilentlyContinue;$wuStopped=$true}
            }
            Log (TT 'stopSvc')
          }
          $got=ClearDir $t.P
          $freed+=$got
          Log ((TT $t.K)+': '+(FmtSize $got))
        }
        'thumb' {
          $n=0
          Get-ChildItem -LiteralPath $t.P -Filter 'thumbcache_*.db' -File -ErrorAction SilentlyContinue | ForEach-Object {
            try{$l=$_.Length;Remove-Item -LiteralPath $_.FullName -Force -ErrorAction Stop;$n+=$l}catch{}
          }
          $freed+=$n
          Log ((TT $t.K)+': '+(FmtSize $n))
        }
        'recycle' {
          Clear-RecycleBin -Force -ErrorAction SilentlyContinue
          Log ((TT $t.K)+': '+(TT 'ok'))
        }
        'dns' {
          & ipconfig /flushdns | Out-Null
          Log ((TT $t.K)+': '+(TT 'ok'))
        }
        'cleanmgr' {
          Start-Process -FilePath (Join-Path $env:WINDIR 'System32\cleanmgr.exe') -ArgumentList '/sageset:1' -Wait -ErrorAction SilentlyContinue
          Log ((TT $t.K)+': '+(TT 'ok'))
        }
      }
    }catch{ Log ((TT $t.K)+': '+(TT 'failed')+' - '+$_.Exception.Message) }
  }
  if($wuStopped){
    foreach($svc in @('wuauserv','bits','cryptsvc')){
      Start-Service -Name $svc -ErrorAction SilentlyContinue
    }
    Log (TT 'startSvc')
  }
  Log ((TT 'freed')+': '+(FmtSize $freed))
  [System.Windows.Forms.MessageBox]::Show((TT 'done')+"`r`n"+(TT 'freed')+': '+(FmtSize $freed),(TT 'title'))
  Do-Scan
})

$btnExit.Add_Click({$form.Close()})
Load-Log
Do-Scan
[System.Windows.Forms.Application]::Run($form)
