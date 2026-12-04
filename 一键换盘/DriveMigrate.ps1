# ============================================================
# Drive Migration - v2 clean rewrite
# Architecture: shared contract (path safety + tree ops) / UI / migrate / restore
# Source is pure ASCII; Chinese texts come from char-code arrays.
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

$sharedDir = '_' + [char]0x5171 + [char]0x4EAB
. (Join-Path (Split-Path -Parent $PSScriptRoot) ($sharedDir + '\Contract.ps1'))
Init-ToolboxPaths $PSScriptRoot

function T($c){ ($c|ForEach-Object{[char]$_}) -join '' }
# NOTE: Remove-Tree-Safe / Measure-Tree / Normalize-Dir / Test-DangerousSource
# all come from the shared contract (dot-sourced above) - do NOT redefine them here.
$T_SYS='Refuse to move a drive root or system directory (Windows/Program Files/User profile).'
$T_ASKJUNC=T @(0x662F,0x5426,0x5728,0x539F,0x4F4D,0x7F6E,0x4FDD,0x7559,0x7D22,0x5F15,0xFF08,0x8DF3,0x8F6C,0x5165,0x53E3,0xFF09,0xFF1F)
$T_JYNC1=T @(0x9009,0x300C,0x662F,0x300D,0x4FDD,0x7559,0xFF1A,0x65E7,0x8DEF,0x5F84,0x7167,0x5E38,0x53EF,0x7528,0xFF0C,0x6CE8,0x518C,0x8868,0x002F,0x542F,0x52A8,0x5668,0x4E0D,0x7528,0x6539)
$T_JYNC2=T @(0x9009,0x300C,0x5426,0x300D,0x5F7B,0x5E95,0x642C,0x8D70,0xFF1A,0x65E7,0x8DEF,0x5F84,0x6D88,0x5931,0xFF0C,0x9700,0x81EA,0x884C,0x5904,0x7406,0x5F15,0x7528)
$T_TITLE=T @(0x4E00,0x952E,0x6362,0x76D8)
$T_STEP1=T @(0x7B2C,0x4E00,0x6B65)
$T_STEP2=T @(0x7B2C,0x4E8C,0x6B65)
$T_PICKSRC=T @(0x9009,0x62E9,0x8981,0x642C,0x8D70,0x7684,0x6587,0x4EF6,0x5939)
$T_PICKDST=T @(0x9009,0x62E9,0x8981,0x642C,0x5230,0x7684,0x6587,0x4EF6,0x5939)
$T_SRC=T @(0x6E90)
$T_DST=T @(0x76EE,0x6807)
$T_START=T @(0x5F00,0x59CB,0x642C,0x8FC1)
$T_DONE=T @(0x642C,0x8FC1,0x5B8C,0x6210)
$T_FAIL=T @(0x642C,0x8FC1,0x5931,0x8D25)
$T_ASK=T @(0x786E,0x5B9A,0x8981,0x642C,0x8FC1,0x5417)
$T_EXIST=T @(0x76EE,0x6807,0x5DF2,0x5B58,0x5728,0x540C,0x540D,0x6587,0x4EF6,0x5939)
$T_NOSRC=T @(0x8BF7,0x5148,0x9009,0x62E9,0x6E90,0x6587,0x4EF6,0x5939)
$T_NODST=T @(0x8BF7,0x5148,0x9009,0x62E9,0x76EE,0x6807,0x6587,0x4EF6,0x5939)
$T_BADPATH=T @(0x76EE,0x6807,0x4E0D,0x80FD,0x662F,0x6E90,0x7684,0x5B50,0x6587,0x4EF6,0x5939)
$T_WARN=T @(0x8B66,0x544A)
$T_JUNC=T @(0x521B,0x5EFA,0x76EE,0x5F55,0x8054,0x63A5)
$T_KEEP=T @(0x539F,0x4F4D,0x7F6E,0x4FDD,0x7559,0x8DF3,0x8F6C,0x5165,0x53E3,0xFF0C,0x6570,0x636E,0x5DF2,0x79FB,0x81F3,0x65B0,0x4F4D,0x7F6E)
$T_WARN2=T @(0x786E,0x8BA4,0x5C06,0x6C38,0x4E45,0x5220,0x9664,0x539F,0x6587,0x4EF6,0x5939)
$T_LINK=T @(0x6E90,0x662F,0x94FE,0x63A5,0x6216,0x5FEB,0x6377,0x65B9,0x5F0F,0xFF0C,0x4E0D,0x80FD,0x642C,0x8FC1)
$T_INSIDE=T @(0x76EE,0x6807,0x5728,0x6E90,0x6587,0x4EF6,0x5939,0x5185,0x90E8,0xFF0C,0x4E0D,0x80FD,0x642C,0x8FC1)
$T_EMPTY=T @(0x6E90,0x6587,0x4EF6,0x5939,0x4E3A,0x7A7A,0xFF0C,0x53D6,0x6D88,0x642C,0x8FC1)
$T_NOSPACE=T @(0x76EE,0x6807,0x76D8,0x7A7A,0x95F4,0x4E0D,0x8DB3,0xFF0C,0x8BF7,0x5148,0x6E05,0x7406,0x6216,0x6362,0x76D8)
$T_VERIFYFAIL=T @(0x590D,0x5236,0x6821,0x9A8C,0x5931,0x8D25,0xFF0C,0x539F,0x6587,0x4EF6,0x5939,0x672A,0x5220,0x9664)
$T_EXIT=T @(0x9000,0x51FA)
$T_FREE=T @(0x53EF,0x7528,0x7A7A,0x95F4)
$T_NAME=T @(0x6587,0x4EF6,0x540D)
$T_LAST=T @(0x6700,0x8FD1,0x4E00,0x6B21,0x642C,0x8FC1)
$T_RESTORE=T @(0x4E00,0x952E,0x6062,0x590D)
$T_NOREC=T @(0x6682,0x65E0,0x642C,0x8FC1,0x8BB0,0x5F55)
$T_RTIME=T @(0x642C,0x8FC1,0x65F6,0x95F4)
$T_RDONE=T @(0x6062,0x590D,0x5B8C,0x6210)
$T_RFAIL=T @(0x6062,0x590D,0x5931,0x8D25)
$T_RASK=T @(0x786E,0x8BA4,0x6062,0x590D,0x5230,0x539F,0x4F4D,0x7F6E)
$T_RHINT=T @(0x4E00,0x952E,0x6062,0x590D,0x4F1A,0x628A,0x6700,0x8FD1,0x642C,0x8FC1,0x7684,0x6587,0x4EF6,0x5939,0x642C,0x56DE,0x539F,0x4F4D,0x7F6E)
$T_RNODST=T @(0x76EE,0x6807,0x6587,0x4EF6,0x5939,0x4E0D,0x5B58,0x5728,0xFF0C,0x65E0,0x6CD5,0x6062,0x590D)
$T_REXIST=T @(0x539F,0x4F4D,0x7F6E,0x5DF2,0x5B58,0x5728,0x6587,0x4EF6,0x5939,0xFF0C,0x65E0,0x6CD5,0x6062,0x590D)
$T_RBADREC=T @(0x8BB0,0x5F55,0x635F,0x574F)
$T_COUNT=T @(0x6587,0x4EF6,0x6570)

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
