$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    $a = '-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + $PSCommandPath + '"'
    $psHostExe = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
    Start-Process -FilePath $psHostExe -ArgumentList $a -Verb RunAs -Wait
    exit
}
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

function T($codes) { ($codes | ForEach-Object { [char]$_ }) -join '' }
$T_TITLE  = T @(0x6743,0x9650,0x5F00,0x5173)
$T_STATE  = T @(0x5F53,0x524D,0x72B6,0x6001)
$T_SHOW   = T @(0x5DF2,0x663E,0x793A)
$T_HIDE   = T @(0x5DF2,0x9690,0x85CF)
$T_USER   = T @(0x5F53,0x524D,0x7528,0x6237)
$T_BTNON  = T @(0x767B,0x5F55,0x754C,0x9762,0x663E,0x793A,0x5185,0x7F6E,0x7BA1,0x7406,0x5458)
$T_BTNOFF = T @(0x767B,0x5F55,0x754C,0x9762,0x9690,0x85CF,0x5185,0x7F6E,0x7BA1,0x7406,0x5458)
$T_GRP    = T @(0x8D26,0x6237,0x8BBE,0x7F6E)
$T_HINT   = T @(0x70B9,0x51FB,0x6309,0x94AE,0x5207,0x6362,0x767B,0x5F55,0x754C,0x9762,0x662F,0x5426,0x663E,0x793A,0x5185,0x7F6E,0x8D85,0x7BA1,0x7406,0x5458)
$T_GOTADM = T @(0x6B64,0x7A97,0x53E3,0x5DF2,0x83B7,0x5F97,0x7BA1,0x7406,0x5458,0x6743,0x9650)
$T_NOUAC  = T @(0x7A97,0x53E3,0x5185,0x64CD,0x4F5C,0x4E0D,0x518D,0x5F39,0x51FA,0x0055,0x0041,0x0043)
$T_TIP    = T @(0x63D0,0x793A)
$T_DONE   = T @(0x64CD,0x4F5C,0x5B8C,0x6210)
$T_FAIL   = T @(0x64CD,0x4F5C,0x5931,0x8D25)
$T_REFRESH= T @(0x5237,0x65B0)
$T_EXIT   = T @(0x9000,0x51FA)
$T_ADMIN  = T @(0x7BA1,0x7406,0x5458)
$T_USERN  = T @(0x666E,0x901A,0x7528,0x6237)

$form = New-Object System.Windows.Forms.Form
$form.Text = $T_TITLE
$form.Size = New-Object System.Drawing.Size(880, 620)
$form.StartPosition = 'CenterScreen'
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox = $false
$form.BackColor = [System.Drawing.Color]::FromArgb(248,248,248)
$form.Padding = New-Object System.Windows.Forms.Padding(40)

$fontTitle = New-Object System.Drawing.Font('Microsoft YaHei', 28, [System.Drawing.FontStyle]::Bold)
$fontNormal = New-Object System.Drawing.Font('Microsoft YaHei', 16)
$fontSmall = New-Object System.Drawing.Font('Microsoft YaHei', 13)

$lblTitle = New-Object System.Windows.Forms.Label
$lblTitle.Text = $T_TITLE
$lblTitle.Font = $fontTitle
$lblTitle.Location = New-Object System.Drawing.Point(40, 30)
$lblTitle.Size = New-Object System.Drawing.Size(800, 52)
$form.Controls.Add($lblTitle)

$lblUser = New-Object System.Windows.Forms.Label
$lblUser.Font = $fontNormal
$lblUser.Location = New-Object System.Drawing.Point(40, 92)
$lblUser.Size = New-Object System.Drawing.Size(800, 32)
$form.Controls.Add($lblUser)

$lblPerm = New-Object System.Windows.Forms.Label
$lblPerm.Font = $fontNormal
$lblPerm.Location = New-Object System.Drawing.Point(40, 128)
$lblPerm.Size = New-Object System.Drawing.Size(800, 32)
$lblPerm.ForeColor = [System.Drawing.Color]::FromArgb(60,60,60)
$form.Controls.Add($lblPerm)

$grp = New-Object System.Windows.Forms.GroupBox
$grp.Text = $T_GRP
$grp.Font = $fontNormal
$grp.Location = New-Object System.Drawing.Point(40, 180)
$grp.Size = New-Object System.Drawing.Size(800, 220)
$form.Controls.Add($grp)

$lblState = New-Object System.Windows.Forms.Label
$lblState.Font = (New-Object System.Drawing.Font('Microsoft YaHei', 18, [System.Drawing.FontStyle]::Bold))
$lblState.Location = New-Object System.Drawing.Point(30, 34)
$lblState.Size = New-Object System.Drawing.Size(740, 40)
$grp.Controls.Add($lblState)

$btnToggle = New-Object System.Windows.Forms.Button
$btnToggle.Font = (New-Object System.Drawing.Font('Microsoft YaHei', 22, [System.Drawing.FontStyle]::Bold))
$btnToggle.Location = New-Object System.Drawing.Point(30, 92)
$btnToggle.Size = New-Object System.Drawing.Size(740, 90)
$grp.Controls.Add($btnToggle)

$lblHint = New-Object System.Windows.Forms.Label
$lblHint.Font = $fontSmall
$lblHint.Location = New-Object System.Drawing.Point(40, 420)
$lblHint.Size = New-Object System.Drawing.Size(800, 30)
$lblHint.ForeColor = [System.Drawing.Color]::Gray
$lblHint.Text = $T_HINT
$form.Controls.Add($lblHint)

$lblNote = New-Object System.Windows.Forms.Label
$lblNote.Font = $fontSmall
$lblNote.Location = New-Object System.Drawing.Point(40, 452)
$lblNote.Size = New-Object System.Drawing.Size(800, 30)
$lblNote.ForeColor = [System.Drawing.Color]::Gray
$lblNote.Text = $T_NOUAC
$form.Controls.Add($lblNote)

$btnRefresh = New-Object System.Windows.Forms.Button
$btnRefresh.Font = $fontNormal
$btnRefresh.Text = $T_REFRESH
$btnRefresh.Location = New-Object System.Drawing.Point(40, 510)
$btnRefresh.Size = New-Object System.Drawing.Size(380, 56)
$form.Controls.Add($btnRefresh)

$btnExit = New-Object System.Windows.Forms.Button
$btnExit.Font = $fontNormal
$btnExit.Text = $T_EXIT
$btnExit.Location = New-Object System.Drawing.Point(460, 510)
$btnExit.Size = New-Object System.Drawing.Size(380, 56)
$form.Controls.Add($btnExit)

$script:adminName = 'Administrator'
$script:refreshing = $false

function Get-AdminState {
  $a = Get-CimInstance Win32_UserAccount -Filter "LocalAccount=True and SID like '%-500'" -ErrorAction SilentlyContinue
  if ($a) { $script:adminName = $a.Name; return [bool]$a.Disabled }
  return $true
}

function Refresh-State {
  $script:refreshing = $true
  $disabled = Get-AdminState
  $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
  $permText = if ($isAdmin) { $T_ADMIN } else { $T_USERN }
  $stateText = if ($disabled) { $T_HIDE } else { $T_SHOW }
  $btnText = if ($disabled) { $T_BTNON } else { $T_BTNOFF }
  $lblUser.Text = ($T_USER + ': ' + [Security.Principal.WindowsIdentity]::GetCurrent().Name)
  $lblPerm.Text = ($T_GOTADM + ' - ' + $permText)
  $lblState.Text = ($T_STATE + ': ' + $stateText)
  $btnToggle.Text = $btnText
  if ($disabled) { $btnToggle.BackColor = [System.Drawing.Color]::FromArgb(255,228,228); $btnToggle.ForeColor = [System.Drawing.Color]::FromArgb(150,0,0) }
  else { $btnToggle.BackColor = [System.Drawing.Color]::FromArgb(220,242,220); $btnToggle.ForeColor = [System.Drawing.Color]::FromArgb(0,110,0) }
  $script:refreshing = $false
}

$btnToggle.Add_Click({
  if ($script:refreshing) { return }
  $disabled = Get-AdminState
  $act = if ($disabled) { '/active:yes' } else { '/active:no' }
  $out = net user $script:adminName $act 2>&1
  if ($LASTEXITCODE -ne 0) {
    [System.Windows.Forms.MessageBox]::Show(($T_FAIL + ': ' + ($out -join ' ')), $T_TIP)
  } else {
    [System.Windows.Forms.MessageBox]::Show($T_DONE, $T_TIP)
  }
  Refresh-State
})

$btnRefresh.Add_Click({ Refresh-State })
$btnExit.Add_Click({ $form.Close() })

Refresh-State
[System.Windows.Forms.Application]::Run($form)
