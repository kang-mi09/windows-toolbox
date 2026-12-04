# ============================================================
# Drive Migration - v2 clean rewrite
# Architecture: shared contract (path safety + tree ops) / UI / migrate / restore
# Source is UTF-8 with BOM; Chinese texts are inline string literals.
# ============================================================
$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
  $a = '-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + $PSCommandPath + '"'
  # absolute path: a stripped PATH on another machine must not break the UAC relaunch
  $psHostExe = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
  Start-Process -FilePath $psHostExe -ArgumentList $a -Verb RunAs -Wait
  exit
}
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$sharedDir = '_共享'
. (Join-Path (Split-Path -Parent $PSScriptRoot) ($sharedDir + '\Contract.ps1'))
Init-ToolboxPaths $PSScriptRoot

# NOTE: Remove-Tree-Safe / Measure-Tree / Normalize-Dir / Test-DangerousSource
# all come from the shared contract (dot-sourced above) - do NOT redefine them here.
$T_SYS='Refuse to move a drive root or system directory (Windows/Program Files/User profile).'
$T_ASKJUNC='是否在原位置保留索引（跳转入口）？'
$T_JYNC1='选「是」保留：旧路径照常可用，注册表/启动器不用改'
$T_JYNC2='选「否」彻底搬走：旧路径消失，需自行处理引用'
$T_TITLE='一键换盘'
$T_STEP1='第一步'
$T_STEP2='第二步'
$T_PICKSRC='选择要搬走的文件夹'
$T_PICKDST='选择要搬到的文件夹'
$T_SRC='源'
$T_DST='目标'
$T_START='开始搬迁'
$T_DONE='搬迁完成'
$T_FAIL='搬迁失败'
$T_ASK='确定要搬迁吗'
$T_EXIST='目标已存在同名文件夹'
$T_NOSRC='请先选择源文件夹'
$T_NODST='请先选择目标文件夹'
$T_BADPATH='目标不能是源的子文件夹'
$T_WARN='警告'
$T_JUNC='创建目录联接'
$T_KEEP='原位置保留跳转入口，数据已移至新位置'
$T_WARN2='确认将永久删除原文件夹'
$T_LINK='源是链接或快捷方式，不能搬迁'
$T_INSIDE='目标在源文件夹内部，不能搬迁'
$T_EMPTY='源文件夹为空，取消搬迁'
$T_NOSPACE='目标盘空间不足，请先清理或换盘'
$T_VERIFYFAIL='复制校验失败，原文件夹未删除'
$T_EXIT='退出'
$T_FREE='可用空间'
$T_NAME='文件名'
$T_LAST='最近一次搬迁'
$T_RESTORE='一键恢复'
$T_NOREC='暂无搬迁记录'
$T_RTIME='搬迁时间'
$T_RDONE='恢复完成'
$T_RFAIL='恢复失败'
$T_RASK='确认恢复到原位置'
$T_RHINT='一键恢复会把最近搬迁的文件夹搬回原位置'
$T_RNODST='目标文件夹不存在，无法恢复'
$T_REXIST='原位置已存在文件夹，无法恢复'
$T_RBADREC='记录损坏'
$T_COUNT='文件数'

$script:recFile=Join-Path $script:ToolLogDir 'migrate_last.json'
$script:src='';$script:dst=''

function Get-LastRecord{
  if(-not(Test-Path -LiteralPath $script:recFile)){return $null}
  try{
    $j=[IO.File]::ReadAllText($script:recFile,[Text.Encoding]::UTF8)|ConvertFrom-Json
    if(-not $j -or -not $j.Src -or -not $j.Dst){return $null}
    return $j
  }catch{return $null}
}
function Update-RecordLabel($labelText){
  $r=Get-LastRecord
  if($r){$labelText.Text=($T_RTIME+': '+$r.Time+"`r`n"+$T_SRC+': '+$r.Src+"`r`n"+$T_DST+': '+$r.Dst)}
  else{$labelText.Text=$T_NOREC}
}
function Update-Preview($labelText){
  # Join-Path throws "drive not found" for a path on a missing drive (a target picked
  # on a USB stick that was just unplugged). The preview must never crash the UI.
  try{
    if($script:src -and $script:dst){
      $leaf=Split-Path -Leaf $script:src
      $final=([string]$script:dst).TrimEnd([char]92)+'\'+$leaf
      $labelText.Text=($T_SRC+': '+$script:src+"`r`n"+$T_DST+': '+$final)
    }
    elseif($script:src){$labelText.Text=($T_SRC+': '+$script:src)}
    elseif($script:dst){$labelText.Text=($T_DST+': '+$script:dst)}
    else{$labelText.Text=''}
  }catch{$labelText.Text=([string]$script:src)}
}

# ---------- UI ----------
$form=New-Object System.Windows.Forms.Form
$form.Text=$T_TITLE;$form.Size=New-Object System.Drawing.Size(768,632)
$form.StartPosition='CenterScreen';$form.FormBorderStyle='FixedDialog';$form.MaximizeBox=$false
$form.BackColor=[System.Drawing.Color]::FromArgb(248,248,248)
$ft=New-Object System.Drawing.Font('Microsoft YaHei',20,[System.Drawing.FontStyle]::Bold)
$fn=New-Object System.Drawing.Font('Microsoft YaHei',12)
$fs=New-Object System.Drawing.Font('Microsoft YaHei',10)
$fh=New-Object System.Drawing.Font('Microsoft YaHei',16,[System.Drawing.FontStyle]::Bold)
function NL($text,$x,$y,$w,$h,$font){$l=New-Object System.Windows.Forms.Label;$l.Text=$text;$l.Font=$font;$l.Location=New-Object System.Drawing.Point($x,$y);$l.Size=New-Object System.Drawing.Size($w,$h);return $l}
function NB($text,$x,$y,$w,$h,$font){$b=New-Object System.Windows.Forms.Button;$b.Text=$text;$b.Font=$font;$b.Location=New-Object System.Drawing.Point($x,$y);$b.Size=New-Object System.Drawing.Size($w,$h);return $b}
$lbl=NL $T_TITLE 40 20 880 44 $ft;$form.Controls.Add($lbl)
$lblS1=NL $T_STEP1 40 80 880 30 $fh;$lblS1.ForeColor=[System.Drawing.Color]::FromArgb(40,90,150);$form.Controls.Add($lblS1)
$lblSrc=NL ($T_SRC+': ') 40 116 880 34 $fn;$lblSrc.BackColor=[System.Drawing.Color]::White;$lblSrc.BorderStyle='FixedSingle';$form.Controls.Add($lblSrc)
$btnPickSrc=NB $T_PICKSRC 40 158 880 50 $fn;$form.Controls.Add($btnPickSrc)
$lblS2=NL $T_STEP2 40 228 880 30 $fh;$lblS2.ForeColor=[System.Drawing.Color]::FromArgb(40,90,150);$form.Controls.Add($lblS2)
$lblDst=NL ($T_DST+': ') 40 264 880 34 $fn;$lblDst.BackColor=[System.Drawing.Color]::White;$lblDst.BorderStyle='FixedSingle';$form.Controls.Add($lblDst)
$btnPickDst=NB $T_PICKDST 40 306 880 50 $fn;$form.Controls.Add($btnPickDst)
$lblPreview=NL '' 40 378 880 60 $fs;$lblPreview.ForeColor=[System.Drawing.Color]::FromArgb(80,80,80);$lblPreview.AutoSize=$false;$form.Controls.Add($lblPreview)
$btnStart=NB $T_START 40 462 540 56 $fh;$btnStart.BackColor=[System.Drawing.Color]::FromArgb(220,235,250);$form.Controls.Add($btnStart)
$btnExit=NB $T_EXIT 600 462 320 56 $fn;$form.Controls.Add($btnExit)
$lblHint=NL $T_KEEP 40 534 880 26 $fs;$lblHint.ForeColor=[System.Drawing.Color]::Gray;$form.Controls.Add($lblHint)
$lblLast=NL $T_LAST 40 572 880 30 $fh;$lblLast.ForeColor=[System.Drawing.Color]::FromArgb(40,90,150);$form.Controls.Add($lblLast)
$lblRec=NL $T_NOREC 40 606 880 54 $fs;$lblRec.BackColor=[System.Drawing.Color]::White;$lblRec.BorderStyle='FixedSingle';$lblRec.AutoSize=$false;$form.Controls.Add($lblRec)
$btnRestore=NB $T_RESTORE 40 670 880 52 $fh;$btnRestore.BackColor=[System.Drawing.Color]::FromArgb(255,235,220);$form.Controls.Add($btnRestore)
$lblRHint=NL $T_RHINT 40 730 880 26 $fs;$lblRHint.ForeColor=[System.Drawing.Color]::Gray;$form.Controls.Add($lblRHint)

$btnPickSrc.Add_Click({
  $dlg=New-Object System.Windows.Forms.FolderBrowserDialog
  $dlg.Description=$T_PICKSRC
  if($dlg.ShowDialog($form) -eq [System.Windows.Forms.DialogResult]::OK){
    $script:src=Normalize-Dir $dlg.SelectedPath
    $lblSrc.Text=($T_SRC+': '+$script:src)
    Update-Preview $lblPreview
  }
})
$btnPickDst.Add_Click({
  $dlg=New-Object System.Windows.Forms.FolderBrowserDialog
  $dlg.Description=$T_PICKDST
  if($dlg.ShowDialog($form) -eq [System.Windows.Forms.DialogResult]::OK){
    $script:dst=Normalize-Dir $dlg.SelectedPath
    $lblDst.Text=($T_DST+': '+$script:dst)
    Update-Preview $lblPreview
  }
})

$btnStart.Add_Click({
  if(-not $script:src){[System.Windows.Forms.MessageBox]::Show($T_NOSRC,$T_WARN);return}
  if(-not $script:dst){[System.Windows.Forms.MessageBox]::Show($T_NODST,$T_WARN);return}
  $si=Get-Item -LiteralPath $script:src -Force -ErrorAction SilentlyContinue
  if(-not $si){[System.Windows.Forms.MessageBox]::Show($T_NOSRC,$T_WARN);return}
  if(($si.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0){[System.Windows.Forms.MessageBox]::Show($T_LINK,$T_WARN);return}
  if(Test-DangerousSource $script:src){[System.Windows.Forms.MessageBox]::Show($T_SYS,$T_WARN);return}
  $di=Get-Item -LiteralPath $script:dst -Force -ErrorAction SilentlyContinue
  if($di -and (($di.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0)){[System.Windows.Forms.MessageBox]::Show($T_LINK,$T_WARN);return}
  $nm=Split-Path -Leaf $script:src
  # string join, not Join-Path: a typed-in path on a missing drive must fail the
  # dangerous-path check below, not throw an unhandled exception here
  $final=([string]$script:dst).TrimEnd([char]92)+'\'+$nm
  # the TARGET was never checked: picking C:\Windows as destination copied a whole
  # tree into the system folder and then removed the source.
  if(Test-DangerousSource $final){[System.Windows.Forms.MessageBox]::Show($T_SYS,$T_WARN);return}
  if($script:src -eq $script:dst){[System.Windows.Forms.MessageBox]::Show($T_BADPATH,$T_WARN);return}
  if($final.StartsWith($script:src+'\',[StringComparison]::OrdinalIgnoreCase)){[System.Windows.Forms.MessageBox]::Show($T_INSIDE,$T_WARN);return}
  if($script:src.StartsWith($script:dst+'\',[StringComparison]::OrdinalIgnoreCase)){[System.Windows.Forms.MessageBox]::Show($T_INSIDE,$T_WARN);return}
  if(Test-Path -LiteralPath $final){[System.Windows.Forms.MessageBox]::Show($T_EXIST,$T_WARN);return}
  $stat0=Measure-Tree $script:src
  if($stat0.Files -eq 0){[System.Windows.Forms.MessageBox]::Show($T_EMPTY,$T_WARN);return}
  # disk-space precheck: fail fast instead of copying 1GB into a full drive
  $dstRoot=([IO.Path]::GetPathRoot($script:dst)).TrimEnd([char]92)
  if($dstRoot.Length -ge 2){
    $drv=Get-PSDrive -Name $dstRoot.Substring(0,1) -ErrorAction SilentlyContinue
    if($drv -and $drv.Free -lt ($stat0.Bytes + 16MB)){
      [System.Windows.Forms.MessageBox]::Show(($T_NOSPACE+' ('+(Format-Size ([long]$stat0.Bytes))+' / '+(Format-Size ([long]$drv.Free))+')'),$T_WARN);return
    }
  }
  $r=[System.Windows.Forms.MessageBox]::Show(($T_SRC+': '+$script:src+"`r`n"+$T_DST+': '+$final+"`r`n"+$T_ASK+"`r`n"+$T_WARN2),$T_START,'YesNo','Warning')
  if($r -ne [System.Windows.Forms.DialogResult]::Yes){return}
  $r2=[System.Windows.Forms.MessageBox]::Show(($T_ASKJUNC+"`r`n`r`n"+$T_JYNC1+"`r`n"+$T_JYNC2),$T_ASKJUNC,'YesNo','Question')
  $keepJunc=($r2 -eq [System.Windows.Forms.DialogResult]::Yes)
  $renamed=$null;$linkMade=$false;$destCreated=$false
  $btnStart.Enabled=$false;$btnRestore.Enabled=$false
  try{
    $destCreated=(-not(Test-Path -LiteralPath $final))
    New-Item -ItemType Directory -Force -Path $final|Out-Null
    $rc=Join-Path $env:WINDIR 'System32\robocopy.exe'
    & $rc $script:src $final '/E' '/COPY:DAT' '/DCOPY:DAT' '/XJ' '/R:1' '/W:1' '/NFL' '/NDL' '/NP' '/NJH' '/NJS'|Out-Null
    if($LASTEXITCODE -ge 8){throw ('robocopy exit '+$LASTEXITCODE)}
    $sStat=Measure-Tree $script:src
    $dStat=Measure-Tree $final
    if($dStat.Files -eq 0 -or $dStat.Files -ne $sStat.Files -or $dStat.Bytes -ne $sStat.Bytes){throw ('verify mismatch '+$sStat.Files+'/'+$sStat.Bytes+' vs '+$dStat.Files+'/'+$dStat.Bytes)}
    $srcClean=([string]$script:src).TrimEnd([char]92)
    $renamed=$srcClean+'.migrating_'+[DateTime]::Now.ToString('yyyyMMdd_HHmmss')
    Rename-Item -LiteralPath $srcClean -NewName (Split-Path -Leaf $renamed) -ErrorAction Stop
    if(-not(Test-Path -LiteralPath $renamed)){throw 'source rename failed'}
    if($keepJunc){
      New-Item -ItemType Junction -Path $srcClean -Target $final -ErrorAction Stop|Out-Null
      if(-not(Test-Path -LiteralPath $srcClean)){throw 'junction creation failed'}
      $linkMade=$true
    }
    $now=[DateTime]::Now
    $log=Join-Path $script:ToolLogDir ('migrate_'+$now.ToString('yyyyMMdd_HHmmss')+'.log')
    $logKeep=if($keepJunc){$T_KEEP}else{$T_JYNC2}
    [IO.File]::WriteAllText($log,($T_SRC+'='+$srcClean+"`r`n"+$T_DST+'='+$final+"`r`n"+$logKeep),(New-Object Text.UTF8Encoding($false)))
    $rec=[PSCustomObject]@{Src=$srcClean;Dst=$final;Time=$now.ToString('yyyy-MM-dd HH:mm:ss');Count=$dStat.Files;Junction=$keepJunc}
    Write-JSON-Atomic $script:recFile $rec 3|Out-Null
    if(-not(Test-Path -LiteralPath $script:recFile)){throw 'record write failed'}
    Remove-Tree-Safe $renamed
    $delPending=(Test-Path -LiteralPath $renamed)
    $msg=$T_DONE+"`r`n"+$log
    if($delPending){$msg+="`r`n"+'Old folder could not be fully removed; please delete it manually: '+$renamed}
    [System.Windows.Forms.MessageBox]::Show($msg,$T_DONE)
    Update-RecordLabel $lblRec
    $script:src='';$script:dst=''
    $lblSrc.Text=($T_SRC+': ');$lblDst.Text=($T_DST+': ');$lblPreview.Text=''
  }catch{
    if($linkMade -and (Test-Path -LiteralPath $srcClean)){try{[IO.Directory]::Delete($srcClean,$false)}catch{}}
    if($renamed -and (Test-Path -LiteralPath $renamed) -and -not(Test-Path -LiteralPath $srcClean)){try{Rename-Item -LiteralPath $renamed -NewName (Split-Path -Leaf $srcClean) -ErrorAction Stop}catch{}}
    if($destCreated -and (Test-Path -LiteralPath $final)){try{Remove-Tree-Safe $final}catch{}}
    [System.Windows.Forms.MessageBox]::Show(($T_FAIL+': '+$_.Exception.Message),$T_WARN)
  }finally{$btnStart.Enabled=$true;$btnRestore.Enabled=$true}
})

$btnRestore.Add_Click({
  $r=Get-LastRecord
  if(-not $r){[System.Windows.Forms.MessageBox]::Show($T_NOREC,$T_WARN);return}
  $from=[string]$r.Dst;$to=[string]$r.Src
  try{
    foreach($pp in @($r.Src,$r.Dst)){
      if(-not [IO.Path]::IsPathRooted($pp)){throw 'invalid record path'}
      $ppClean=([string]$pp).TrimEnd([char]92)
      if([IO.Path]::GetPathRoot($ppClean+'\') -eq ($ppClean+'\')){throw 'record points to a drive root'}
      if((Test-Path -LiteralPath $pp) -and (Test-DangerousSource $pp)){throw 'record points to a system directory'}
    }
  }catch{[System.Windows.Forms.MessageBox]::Show(($T_FAIL+': invalid migration record'),$T_WARN);return}
  $di=Get-Item -LiteralPath $from -Force -ErrorAction SilentlyContinue
  if(-not $di){[System.Windows.Forms.MessageBox]::Show($T_RNODST,$T_WARN);return}
  if(($di.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0){[System.Windows.Forms.MessageBox]::Show($T_LINK,$T_WARN);return}
  $toIsLink=$false
  $ti=Get-Item -LiteralPath $to -Force -ErrorAction SilentlyContinue
  if($ti -and (($ti.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0)){$toIsLink=$true}
  if((Test-Path -LiteralPath $to) -and -not $toIsLink){[System.Windows.Forms.MessageBox]::Show($T_REXIST,$T_WARN);return}
  $ans=[System.Windows.Forms.MessageBox]::Show(($T_SRC+': '+$from+"`r`n"+$T_DST+': '+$to+"`r`n"+$T_RASK),$T_RESTORE,'YesNo','Warning')
  if($ans -ne [System.Windows.Forms.DialogResult]::Yes){return}
  $btnStart.Enabled=$false;$btnRestore.Enabled=$false
  try{
    if($toIsLink){
      [IO.Directory]::Delete($to,$false)
      if(Test-Path -LiteralPath $to){& cmd.exe /c rmdir "`"$to`"" 2>&1|Out-Null}
      if(Test-Path -LiteralPath $to){throw 'junction removal failed - aborted to protect data'}
    }
    $parent=Split-Path -Parent $to
    if(-not(Test-Path -LiteralPath $parent)){New-Item -ItemType Directory -Force -Path $parent|Out-Null}
    $tChk=Get-Item -LiteralPath $to -Force -ErrorAction SilentlyContinue
    if($tChk -and (($tChk.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0)){throw 'old path is still a junction - aborted'}
    $rc=Join-Path $env:WINDIR 'System32\robocopy.exe'
    & $rc $from $to '/E' '/COPY:DAT' '/DCOPY:DAT' '/XJ' '/R:1' '/W:1' '/NFL' '/NDL' '/NP' '/NJH' '/NJS'|Out-Null
    if($LASTEXITCODE -ge 8){throw ('robocopy exit '+$LASTEXITCODE)}
    $sStat=Measure-Tree $from;$tStat=Measure-Tree $to
    if($tStat.Files -eq 0 -or $sStat.Files -ne $tStat.Files -or $sStat.Bytes -ne $tStat.Bytes){throw ('verify mismatch '+$sStat.Files+'/'+$sStat.Bytes+' vs '+$tStat.Files+'/'+$tStat.Bytes)}
    Remove-Tree-Safe $from
    if(Test-Path -LiteralPath $from){throw 'target removal failed'}
    Remove-Item -LiteralPath $script:recFile -Force
    [System.Windows.Forms.MessageBox]::Show(($T_RDONE+"`r`n"+$T_SRC+': '+$to),$T_RDONE)
    Update-RecordLabel $lblRec
  }catch{[System.Windows.Forms.MessageBox]::Show(($T_RFAIL+': '+$_.Exception.Message),$T_WARN)}
  finally{$btnStart.Enabled=$true;$btnRestore.Enabled=$true}
})

$btnExit.Add_Click({$form.Close()})
Update-RecordLabel $lblRec
$S=0.8
foreach($c in $form.Controls){
  $c.Location=New-Object System.Drawing.Point([int]($c.Location.X*$S),[int]($c.Location.Y*$S))
  $c.Size=New-Object System.Drawing.Size([int]($c.Size.Width*$S),[int]($c.Size.Height*$S))
}
[System.Windows.Forms.Application]::Run($form)
