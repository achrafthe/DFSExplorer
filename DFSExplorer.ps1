#requires -Version 5.1
# DFS Permissions Explorer — Dark UI, AD Group Search, Nested Member Resolution
# Run in Windows PowerShell 5.1 on a domain-connected machine.
# Requires permission to read the DFS paths and Active Directory.

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.DirectoryServices

[System.Windows.Forms.Application]::EnableVisualStyles()

# ---------------- THEME ----------------
$script:Colors = @{
    Form       = [System.Drawing.Color]::FromArgb(24, 27, 33)
    Panel      = [System.Drawing.Color]::FromArgb(31, 35, 43)
    Surface    = [System.Drawing.Color]::FromArgb(39, 44, 54)
    Input      = [System.Drawing.Color]::FromArgb(23, 26, 32)
    Text       = [System.Drawing.Color]::FromArgb(235, 238, 243)
    Muted      = [System.Drawing.Color]::FromArgb(154, 164, 178)
    Accent     = [System.Drawing.Color]::FromArgb(45, 130, 230)
    Accent2    = [System.Drawing.Color]::FromArgb(37, 169, 130)
    Warning    = [System.Drawing.Color]::FromArgb(221, 145, 55)
    Danger     = [System.Drawing.Color]::FromArgb(190, 65, 72)
    Border     = [System.Drawing.Color]::FromArgb(58, 65, 77)
}

$script:FontUI = New-Object System.Drawing.Font("Segoe UI", 9)
$script:FontBold = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
$script:FontTitle = New-Object System.Drawing.Font("Segoe UI", 16, [System.Drawing.FontStyle]::Bold)
$script:FontMono = New-Object System.Drawing.Font("Consolas", 9)

function New-UiButton {
    param(
        [string]$Text,
        [System.Drawing.Color]$BackColor = $script:Colors.Accent,
        [int]$Width = 110,
        [int]$Height = 34
    )
    $button = New-Object System.Windows.Forms.Button
    $button.Text = $Text
    $button.Size = New-Object System.Drawing.Size($Width, $Height)
    $button.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
    $button.FlatAppearance.BorderSize = 0
    $button.BackColor = $BackColor
    $button.ForeColor = $script:Colors.Text
    $button.Font = $script:FontBold
    $button.Cursor = [System.Windows.Forms.Cursors]::Hand
    return $button
}

function Set-Status {
    param([string]$Text)
    if ($statusLabel) {
        $statusLabel.Text = $Text
        [System.Windows.Forms.Application]::DoEvents()
    }
}

function Escape-LdapFilterValue {
    param([string]$Value)
    if ($null -eq $Value) { return "" }
    return $Value.Replace('\', '\5c').Replace('*', '\2a').Replace('(', '\28').Replace(')', '\29').Replace([string][char]0, '\00')
}


# ---------------- LIVE THEMES ----------------
$script:ThemePalettes = @{
    "Midnight" = @{
        Form = [System.Drawing.Color]::FromArgb(24,27,33); Panel = [System.Drawing.Color]::FromArgb(31,35,43)
        Surface = [System.Drawing.Color]::FromArgb(39,44,54); Input = [System.Drawing.Color]::FromArgb(23,26,32)
        Text = [System.Drawing.Color]::FromArgb(235,238,243); Muted = [System.Drawing.Color]::FromArgb(154,164,178)
        Accent = [System.Drawing.Color]::FromArgb(45,130,230); Accent2 = [System.Drawing.Color]::FromArgb(37,169,130)
        Warning = [System.Drawing.Color]::FromArgb(221,145,55); Danger = [System.Drawing.Color]::FromArgb(190,65,72)
        Border = [System.Drawing.Color]::FromArgb(58,65,77)
    }
    "DFDS Blue" = @{
        Form = [System.Drawing.Color]::FromArgb(239,245,251); Panel = [System.Drawing.Color]::FromArgb(218,232,246)
        Surface = [System.Drawing.Color]::FromArgb(196,218,239); Input = [System.Drawing.Color]::White
        Text = [System.Drawing.Color]::FromArgb(22,48,76); Muted = [System.Drawing.Color]::FromArgb(83,111,139)
        Accent = [System.Drawing.Color]::FromArgb(0,91,170); Accent2 = [System.Drawing.Color]::FromArgb(0,132,112)
        Warning = [System.Drawing.Color]::FromArgb(190,119,25); Danger = [System.Drawing.Color]::FromArgb(174,52,62)
        Border = [System.Drawing.Color]::FromArgb(166,190,214)
    }
    "Emerald" = @{
        Form = [System.Drawing.Color]::FromArgb(22,35,34); Panel = [System.Drawing.Color]::FromArgb(29,49,46)
        Surface = [System.Drawing.Color]::FromArgb(39,64,59); Input = [System.Drawing.Color]::FromArgb(17,29,28)
        Text = [System.Drawing.Color]::FromArgb(231,245,239); Muted = [System.Drawing.Color]::FromArgb(151,181,169)
        Accent = [System.Drawing.Color]::FromArgb(37,164,125); Accent2 = [System.Drawing.Color]::FromArgb(75,190,145)
        Warning = [System.Drawing.Color]::FromArgb(218,160,67); Danger = [System.Drawing.Color]::FromArgb(190,75,80)
        Border = [System.Drawing.Color]::FromArgb(58,88,79)
    }
    "Gotham Noir" = @{
        Form = [System.Drawing.Color]::FromArgb(19,24,34); Panel = [System.Drawing.Color]::FromArgb(27,35,49)
        Surface = [System.Drawing.Color]::FromArgb(39,49,66); Input = [System.Drawing.Color]::FromArgb(14,19,28)
        Text = [System.Drawing.Color]::FromArgb(232,239,249); Muted = [System.Drawing.Color]::FromArgb(151,169,194)
        Accent = [System.Drawing.Color]::FromArgb(245,190,66); Accent2 = [System.Drawing.Color]::FromArgb(63,151,220)
        Warning = [System.Drawing.Color]::FromArgb(245,190,66); Danger = [System.Drawing.Color]::FromArgb(194,66,78)
        Border = [System.Drawing.Color]::FromArgb(61,76,99)
    }
    "Wakanda Violet" = @{
        Form = [System.Drawing.Color]::FromArgb(24,19,38); Panel = [System.Drawing.Color]::FromArgb(38,28,57)
        Surface = [System.Drawing.Color]::FromArgb(55,39,79); Input = [System.Drawing.Color]::FromArgb(18,14,30)
        Text = [System.Drawing.Color]::FromArgb(244,235,255); Muted = [System.Drawing.Color]::FromArgb(181,160,207)
        Accent = [System.Drawing.Color]::FromArgb(171,111,235); Accent2 = [System.Drawing.Color]::FromArgb(48,190,180)
        Warning = [System.Drawing.Color]::FromArgb(231,176,74); Danger = [System.Drawing.Color]::FromArgb(203,76,106)
        Border = [System.Drawing.Color]::FromArgb(82,62,111)
    }
    "Matrix Terminal" = @{
        Form = [System.Drawing.Color]::FromArgb(8,18,13); Panel = [System.Drawing.Color]::FromArgb(12,30,20)
        Surface = [System.Drawing.Color]::FromArgb(17,45,29); Input = [System.Drawing.Color]::FromArgb(4,12,8)
        Text = [System.Drawing.Color]::FromArgb(205,255,218); Muted = [System.Drawing.Color]::FromArgb(111,183,133)
        Accent = [System.Drawing.Color]::FromArgb(55,220,105); Accent2 = [System.Drawing.Color]::FromArgb(30,170,115)
        Warning = [System.Drawing.Color]::FromArgb(210,190,70); Danger = [System.Drawing.Color]::FromArgb(190,70,75)
        Border = [System.Drawing.Color]::FromArgb(35,92,55)
    }
    "Arrakis Spice" = @{
        Form = [System.Drawing.Color]::FromArgb(39,29,22); Panel = [System.Drawing.Color]::FromArgb(55,41,29)
        Surface = [System.Drawing.Color]::FromArgb(75,54,36); Input = [System.Drawing.Color]::FromArgb(28,21,16)
        Text = [System.Drawing.Color]::FromArgb(250,237,214); Muted = [System.Drawing.Color]::FromArgb(197,166,127)
        Accent = [System.Drawing.Color]::FromArgb(219,139,55); Accent2 = [System.Drawing.Color]::FromArgb(81,157,160)
        Warning = [System.Drawing.Color]::FromArgb(240,184,74); Danger = [System.Drawing.Color]::FromArgb(187,75,53)
        Border = [System.Drawing.Color]::FromArgb(112,79,48)
    }
    "Tokyo Neon" = @{
        Form = [System.Drawing.Color]::FromArgb(20,17,35); Panel = [System.Drawing.Color]::FromArgb(34,25,54)
        Surface = [System.Drawing.Color]::FromArgb(49,34,75); Input = [System.Drawing.Color]::FromArgb(14,12,27)
        Text = [System.Drawing.Color]::FromArgb(248,239,255); Muted = [System.Drawing.Color]::FromArgb(185,160,207)
        Accent = [System.Drawing.Color]::FromArgb(255,74,166); Accent2 = [System.Drawing.Color]::FromArgb(47,220,220)
        Warning = [System.Drawing.Color]::FromArgb(255,190,75); Danger = [System.Drawing.Color]::FromArgb(230,65,95)
        Border = [System.Drawing.Color]::FromArgb(89,58,116)
    }
    "Retro Arcade" = @{
        Form = [System.Drawing.Color]::FromArgb(25,22,48); Panel = [System.Drawing.Color]::FromArgb(37,31,70)
        Surface = [System.Drawing.Color]::FromArgb(55,44,95); Input = [System.Drawing.Color]::FromArgb(16,14,36)
        Text = [System.Drawing.Color]::FromArgb(245,241,255); Muted = [System.Drawing.Color]::FromArgb(174,164,211)
        Accent = [System.Drawing.Color]::FromArgb(255,92,92); Accent2 = [System.Drawing.Color]::FromArgb(75,220,170)
        Warning = [System.Drawing.Color]::FromArgb(255,205,75); Danger = [System.Drawing.Color]::FromArgb(222,70,100)
        Border = [System.Drawing.Color]::FromArgb(78,67,128)
    }
    "Arctic Glass" = @{
        Form = [System.Drawing.Color]::FromArgb(229,240,247); Panel = [System.Drawing.Color]::FromArgb(208,228,239)
        Surface = [System.Drawing.Color]::FromArgb(190,216,231); Input = [System.Drawing.Color]::FromArgb(248,252,255)
        Text = [System.Drawing.Color]::FromArgb(24,48,65); Muted = [System.Drawing.Color]::FromArgb(83,115,134)
        Accent = [System.Drawing.Color]::FromArgb(0,126,167); Accent2 = [System.Drawing.Color]::FromArgb(0,145,126)
        Warning = [System.Drawing.Color]::FromArgb(181,119,32); Danger = [System.Drawing.Color]::FromArgb(177,62,75)
        Border = [System.Drawing.Color]::FromArgb(151,190,210)
    }
    "Crimson Ops" = @{
        Form = [System.Drawing.Color]::FromArgb(29,20,25); Panel = [System.Drawing.Color]::FromArgb(45,28,36)
        Surface = [System.Drawing.Color]::FromArgb(65,37,47); Input = [System.Drawing.Color]::FromArgb(19,13,17)
        Text = [System.Drawing.Color]::FromArgb(250,235,238); Muted = [System.Drawing.Color]::FromArgb(190,151,160)
        Accent = [System.Drawing.Color]::FromArgb(220,65,91); Accent2 = [System.Drawing.Color]::FromArgb(204,139,74)
        Warning = [System.Drawing.Color]::FromArgb(232,170,76); Danger = [System.Drawing.Color]::FromArgb(240,75,85)
        Border = [System.Drawing.Color]::FromArgb(96,57,69)
    }
    "Ocean Depths" = @{
        Form = [System.Drawing.Color]::FromArgb(12,28,42); Panel = [System.Drawing.Color]::FromArgb(18,43,61)
        Surface = [System.Drawing.Color]::FromArgb(27,61,82); Input = [System.Drawing.Color]::FromArgb(7,20,32)
        Text = [System.Drawing.Color]::FromArgb(225,243,250); Muted = [System.Drawing.Color]::FromArgb(137,177,194)
        Accent = [System.Drawing.Color]::FromArgb(46,170,210); Accent2 = [System.Drawing.Color]::FromArgb(48,190,158)
        Warning = [System.Drawing.Color]::FromArgb(231,174,83); Danger = [System.Drawing.Color]::FromArgb(204,81,91)
        Border = [System.Drawing.Color]::FromArgb(43,89,111)
    }
}

function Get-IdentityCategory {
    param([string]$Identity)

    if ([string]::IsNullOrWhiteSpace($Identity)) { return "Default" }
    $value = $Identity.Trim()

    # Built-in Windows identities and service principals are routine ACL entries.
    if ($value -match '^(BUILTIN\\|NT AUTHORITY\\|NT SERVICE\\|APPLICATION PACKAGE AUTHORITY\\|APPLICATION CONTAINER AUTHORITY\\)') {
        return "Default"
    }
    $wellKnown = @(
        'Everyone','CREATOR OWNER','CREATOR GROUP','OWNER RIGHTS',
        'Authenticated Users','INTERACTIVE','NETWORK','LOCAL SERVICE',
        'LOCAL SYSTEM','SYSTEM','ANONYMOUS LOGON','ALL APPLICATION PACKAGES',
        'ALL RESTRICTED APPLICATION PACKAGES','SELF'
    )
    if ($wellKnown -contains $value) { return "Default" }

    # A SID in this format is not a built-in identity; it may be an unresolved
    # domain user/group (deleted object, unavailable DC, or lookup failure).
    if ($value -match '^S-1-5-21-') { return "Unresolved" }

    $name = $value
    if ($value.Contains('\')) { $name = ($value -split '\\', 2)[1] }

    # Common DFDS and Windows file-share group naming conventions.
    if ($name -match '^(?i:P DFS_|G_L(?:[_-]|$)|G_[A-Z0-9]|G-[A-Z0-9])' -or
        $name -match '(?i)(^|[_ -])(group|admins?|file.?share|security)([_ -]|$)' -or
        $name -match '(?i)_ug_sec_') {
        return "Group"
    }

    # Named domain accounts and service accounts are useful to identify,
    # but are not automatically assumed to be security groups.
    if ($value.Contains('\')) { return "Account" }
    return "Other"
}

function Test-IsDefaultSecurityIdentity {
    param([string]$Identity)
    return ((Get-IdentityCategory -Identity $Identity) -eq "Default")
}

function Set-PermissionRowStyle {
    param([System.Windows.Forms.DataGridViewRow]$Row)

    $identity = [string]$Row.Cells[0].Value
    $access = [string]$Row.Cells[2].Value
    $inherited = ([string]$Row.Cells[3].Value -eq "True")
    $category = Get-IdentityCategory -Identity $identity

    # Start with a quiet neutral style for standard Windows ACL entries.
    $Row.DefaultCellStyle.BackColor = [System.Drawing.Color]::FromArgb(43, 49, 60)
    $Row.DefaultCellStyle.ForeColor = [System.Drawing.Color]::FromArgb(205, 213, 224)
    $Row.DefaultCellStyle.Font = $script:FontUI

    switch ($category) {
        "Group" {
            $Row.DefaultCellStyle.BackColor = [System.Drawing.Color]::FromArgb(39, 76, 94)
            $Row.DefaultCellStyle.ForeColor = [System.Drawing.Color]::FromArgb(180, 231, 255)
            $Row.DefaultCellStyle.Font = $script:FontBold
        }
        "Account" {
            $Row.DefaultCellStyle.BackColor = [System.Drawing.Color]::FromArgb(66, 52, 83)
            $Row.DefaultCellStyle.ForeColor = [System.Drawing.Color]::FromArgb(222, 198, 255)
        }
        "Unresolved" {
            $Row.DefaultCellStyle.BackColor = [System.Drawing.Color]::FromArgb(88, 64, 34)
            $Row.DefaultCellStyle.ForeColor = [System.Drawing.Color]::FromArgb(255, 218, 145)
            $Row.DefaultCellStyle.Font = $script:FontBold
        }
        "Other" {
            $Row.DefaultCellStyle.BackColor = [System.Drawing.Color]::FromArgb(55, 65, 76)
            $Row.DefaultCellStyle.ForeColor = [System.Drawing.Color]::FromArgb(220, 226, 234)
        }
    }

    # Deny rules always take priority over identity category.
    if ($access -eq "Deny") {
        $Row.DefaultCellStyle.BackColor = [System.Drawing.Color]::FromArgb(91, 39, 46)
        $Row.DefaultCellStyle.ForeColor = [System.Drawing.Color]::FromArgb(255, 205, 210)
    }
}

function Set-ExplorerTheme {
    param([string]$Name)
    if (-not $script:ThemePalettes.ContainsKey($Name)) { return }
    $script:Colors = $script:ThemePalettes[$Name]
    $form.BackColor = $script:Colors.Form
    $form.ForeColor = $script:Colors.Text
    $form.SuspendLayout()
    $queue = New-Object 'System.Collections.Generic.Queue[System.Windows.Forms.Control]'
    foreach ($control in $form.Controls) { $queue.Enqueue($control) }
    while ($queue.Count -gt 0) {
        $control = $queue.Dequeue()
        foreach ($child in $control.Controls) { $queue.Enqueue($child) }
        if ($control -is [System.Windows.Forms.TabPage] -or $control -is [System.Windows.Forms.Panel]) {
            $control.BackColor = $script:Colors.Form
        }
        elseif ($control -eq $header) { $control.BackColor = $script:Colors.Panel }
        elseif ($control -is [System.Windows.Forms.TextBox] -or $control -is [System.Windows.Forms.ListBox] -or $control -is [System.Windows.Forms.TreeView]) {
            $control.BackColor = $script:Colors.Input; $control.ForeColor = $script:Colors.Text
        }
        elseif ($control -is [System.Windows.Forms.DataGridView]) {
            $control.BackgroundColor = $script:Colors.Input
            $control.GridColor = $script:Colors.Border
            $control.ColumnHeadersDefaultCellStyle.BackColor = $script:Colors.Surface
            $control.ColumnHeadersDefaultCellStyle.ForeColor = $script:Colors.Text
            $control.DefaultCellStyle.BackColor = $script:Colors.Input
            $control.DefaultCellStyle.ForeColor = $script:Colors.Text
            $control.DefaultCellStyle.SelectionBackColor = $script:Colors.Accent
            $control.DefaultCellStyle.SelectionForeColor = [System.Drawing.Color]::White
        }
        elseif ($control -is [System.Windows.Forms.Button]) {
            $control.ForeColor = [System.Drawing.Color]::White
            if ($control.Text -match 'Copy|Refresh|Browse|Clear') { $control.BackColor = $script:Colors.Accent2 }
            elseif ($control.Text -match 'Deep|All P DFS') { $control.BackColor = $script:Colors.Warning }
            else { $control.BackColor = $script:Colors.Accent }
        }
        elseif ($control -is [System.Windows.Forms.Label]) {
            $control.ForeColor = $script:Colors.Text
            if ($control.Text -match 'QUICK FILTERS|FOLDER STRUCTURE|MATCHING GROUPS') { $control.ForeColor = $script:Colors.Muted }
            if ($control.Name -eq 'lblSelectedGroup' -or $control.Name -eq 'lblGroupFullName') { $control.ForeColor = $script:Colors.Accent }
        }
        elseif ($control -is [System.Windows.Forms.TabControl]) {
            $control.BackColor = $script:Colors.Form; $control.ForeColor = $script:Colors.Text
        }
    }
    $header.BackColor = $script:Colors.Panel
    $statusStrip.BackColor = $script:Colors.Surface
    $statusStrip.ForeColor = $script:Colors.Text
    $statusLabel.ForeColor = $script:Colors.Text
    $titleLabel.ForeColor = $script:Colors.Text
    $subtitleLabel.ForeColor = $script:Colors.Muted
    $themeLabel.ForeColor = $script:Colors.Muted
    $themePicker.BackColor = $script:Colors.Input
    $themePicker.ForeColor = $script:Colors.Text

    # Reapply semantic identity colors after every live theme switch.
    foreach ($row in $grid.Rows) {
        if (-not $row.IsNewRow) { Set-PermissionRowStyle -Row $row }
    }
    $form.ResumeLayout($true)
    $form.Refresh()
}

# ---------------- MAIN FORM ----------------
$form = New-Object System.Windows.Forms.Form
$form.Text = "DFS Permissions Explorer"
$form.Size = New-Object System.Drawing.Size(1480, 940)
$form.MinimumSize = New-Object System.Drawing.Size(1120, 720)
$form.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
$form.BackColor = $script:Colors.Form
$form.ForeColor = $script:Colors.Text
$form.Font = $script:FontUI
$form.AutoScaleMode = [System.Windows.Forms.AutoScaleMode]::Dpi
$form.KeyPreview = $true

# Header
$header = New-Object System.Windows.Forms.Panel
$header.Dock = [System.Windows.Forms.DockStyle]::Top
$header.Height = 66
$header.BackColor = $script:Colors.Panel
$form.Controls.Add($header)

$titleLabel = New-Object System.Windows.Forms.Label
$titleLabel.Text = "DFS Permissions Explorer"
$titleLabel.Location = New-Object System.Drawing.Point(20, 10)
$titleLabel.Size = New-Object System.Drawing.Size(430, 30)
$titleLabel.Font = $script:FontTitle
$titleLabel.ForeColor = $script:Colors.Text
$header.Controls.Add($titleLabel)

$subtitleLabel = New-Object System.Windows.Forms.Label
$subtitleLabel.Text = "NTFS permissions  •  Active Directory groups  •  Nested membership"
$subtitleLabel.Location = New-Object System.Drawing.Point(22, 40)
$subtitleLabel.Size = New-Object System.Drawing.Size(650, 18)
$subtitleLabel.ForeColor = $script:Colors.Muted
$header.Controls.Add($subtitleLabel)

$themeLabel = New-Object System.Windows.Forms.Label
$themeLabel.Text = "THEME"
$themeLabel.Size = New-Object System.Drawing.Size(55, 22)
$themeLabel.Location = New-Object System.Drawing.Point(1050, 22)
$themeLabel.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Right
$themeLabel.ForeColor = $script:Colors.Muted
$header.Controls.Add($themeLabel)

$themePicker = New-Object System.Windows.Forms.ComboBox
$themePicker.DropDownStyle = [System.Windows.Forms.ComboBoxStyle]::DropDownList
$themePicker.Size = New-Object System.Drawing.Size(150, 28)
$themePicker.Location = New-Object System.Drawing.Point(1110, 18)
$themePicker.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Right
[void]$themePicker.Items.AddRange(@("Midnight", "DFDS Blue", "Emerald", "Gotham Noir", "Wakanda Violet", "Matrix Terminal", "Arrakis Spice", "Tokyo Neon", "Retro Arcade", "Arctic Glass", "Crimson Ops", "Ocean Depths"))
$themePicker.SelectedItem = "Midnight"
$header.Controls.Add($themePicker)


# Status bar
$statusStrip = New-Object System.Windows.Forms.StatusStrip
$statusStrip.BackColor = $script:Colors.Surface
$statusStrip.ForeColor = $script:Colors.Text
$statusStrip.SizingGrip = $false
$statusLabel = New-Object System.Windows.Forms.ToolStripStatusLabel
$statusLabel.Text = "Ready — connect to a DFS path or search Active Directory."
$statusLabel.Spring = $true
$statusLabel.ForeColor = $script:Colors.Text
$statusStrip.Items.Add($statusLabel) | Out-Null
$form.Controls.Add($statusStrip)

# Tabs
$tabControl = New-Object System.Windows.Forms.TabControl
$tabControl.Dock = [System.Windows.Forms.DockStyle]::Fill
$tabControl.Font = $script:FontBold
$tabControl.Padding = New-Object System.Drawing.Point(14, 6)
$form.Controls.Add($tabControl)
$tabControl.BringToFront()

# ---------------- TAB 1: DFS ----------------
$tabDFS = New-Object System.Windows.Forms.TabPage
$tabDFS.Text = "  DFS Explorer  "
$tabDFS.BackColor = $script:Colors.Form
$tabControl.TabPages.Add($tabDFS) | Out-Null

$dfsSplit = New-Object System.Windows.Forms.SplitContainer
$dfsSplit.Dock = [System.Windows.Forms.DockStyle]::Fill
$dfsSplit.Orientation = [System.Windows.Forms.Orientation]::Vertical
$dfsSplit.SplitterDistance = 390
$dfsSplit.BackColor = $script:Colors.Border
$dfsSplit.Panel1MinSize = 280
$dfsSplit.Panel2MinSize = 500
$tabDFS.Controls.Add($dfsSplit)

# DFS left panel
$dfsLeft = New-Object System.Windows.Forms.Panel
$dfsLeft.Dock = [System.Windows.Forms.DockStyle]::Fill
$dfsLeft.BackColor = $script:Colors.Form
$dfsLeft.Padding = New-Object System.Windows.Forms.Padding(12)
$dfsLeft.AutoScroll = $false
$dfsSplit.Panel1.Controls.Add($dfsLeft)

$dfsPathLabel = New-Object System.Windows.Forms.Label
$dfsPathLabel.Text = "DFS / Folder Path"
$dfsPathLabel.Location = New-Object System.Drawing.Point(12, 12)
$dfsPathLabel.Size = New-Object System.Drawing.Size(300, 22)
$dfsPathLabel.Font = $script:FontBold
$dfsPathLabel.ForeColor = $script:Colors.Text
$dfsLeft.Controls.Add($dfsPathLabel)

$txtDfsPath = New-Object System.Windows.Forms.TextBox
$txtDfsPath.Location = New-Object System.Drawing.Point(12, 40)
$txtDfsPath.Size = New-Object System.Drawing.Size(250, 28)
$txtDfsPath.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right
$txtDfsPath.Text = "\\dk.dfds.root\dfs\"
$txtDfsPath.BackColor = $script:Colors.Input
$txtDfsPath.ForeColor = $script:Colors.Text
$txtDfsPath.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
$dfsLeft.Controls.Add($txtDfsPath)

$btnLoadDfs = New-UiButton -Text "Load" -BackColor $script:Colors.Accent -Width 76
$btnLoadDfs.Location = New-Object System.Drawing.Point(270, 38)
$btnLoadDfs.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Right
$dfsLeft.Controls.Add($btnLoadDfs)

$btnBrowse = New-UiButton -Text "Browse…" -BackColor $script:Colors.Surface -Width 100
$btnBrowse.Location = New-Object System.Drawing.Point(12, 80)
$dfsLeft.Controls.Add($btnBrowse)

$btnRefreshDfs = New-UiButton -Text "Refresh" -BackColor $script:Colors.Surface -Width 100
$btnRefreshDfs.Location = New-Object System.Drawing.Point(120, 80)
$dfsLeft.Controls.Add($btnRefreshDfs)

$treeLabel = New-Object System.Windows.Forms.Label
$treeLabel.Text = "FOLDER STRUCTURE"
$treeLabel.Location = New-Object System.Drawing.Point(12, 132)
$treeLabel.Size = New-Object System.Drawing.Size(300, 22)
$treeLabel.Font = $script:FontBold
$treeLabel.ForeColor = $script:Colors.Muted
$dfsLeft.Controls.Add($treeLabel)

$tree = New-Object System.Windows.Forms.TreeView
$tree.Location = New-Object System.Drawing.Point(12, 158)
$tree.Size = New-Object System.Drawing.Size(350, 660)
$tree.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Bottom -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right
$tree.BackColor = $script:Colors.Input
$tree.ForeColor = $script:Colors.Text
$tree.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
$tree.HideSelection = $false
$tree.ShowLines = $true
$dfsLeft.Controls.Add($tree)

# DFS right panel
$dfsRight = New-Object System.Windows.Forms.Panel
$dfsRight.Dock = [System.Windows.Forms.DockStyle]::Fill
$dfsRight.BackColor = $script:Colors.Form
$dfsRight.Padding = New-Object System.Windows.Forms.Padding(12)
$dfsSplit.Panel2.Controls.Add($dfsRight)

$permTitle = New-Object System.Windows.Forms.Label
$permTitle.Text = "NTFS PERMISSIONS"
$permTitle.Location = New-Object System.Drawing.Point(12, 12)
$permTitle.Size = New-Object System.Drawing.Size(400, 22)
$permTitle.Font = $script:FontBold
$permTitle.ForeColor = $script:Colors.Text
$dfsRight.Controls.Add($permTitle)

$btnCopyFullReport = New-UiButton -Text "Copy Full Report" -BackColor $script:Colors.Accent2 -Width 145 -Height 30
$btnCopyFullReport.Location = New-Object System.Drawing.Point(0, 8)
$btnCopyFullReport.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Right
$dfsRight.Controls.Add($btnCopyFullReport)

$permHint = New-Object System.Windows.Forms.Label
$permHint.Text = "Select an entry to resolve its group members, including nested groups."
$permHint.Location = New-Object System.Drawing.Point(12, 35)
$permHint.Size = New-Object System.Drawing.Size(700, 20)
$permHint.ForeColor = $script:Colors.Muted
$dfsRight.Controls.Add($permHint)

$grid = New-Object System.Windows.Forms.DataGridView
$grid.Location = New-Object System.Drawing.Point(12, 62)
$grid.Size = New-Object System.Drawing.Size(900, 340)
$grid.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right
$grid.BackgroundColor = $script:Colors.Input
$grid.BorderStyle = [System.Windows.Forms.BorderStyle]::None
$grid.GridColor = $script:Colors.Border
$grid.EnableHeadersVisualStyles = $false
$grid.ColumnHeadersDefaultCellStyle.BackColor = $script:Colors.Surface
$grid.ColumnHeadersDefaultCellStyle.ForeColor = $script:Colors.Text
$grid.ColumnHeadersDefaultCellStyle.Font = $script:FontBold
$grid.DefaultCellStyle.BackColor = $script:Colors.Input
$grid.DefaultCellStyle.ForeColor = $script:Colors.Text
$grid.DefaultCellStyle.SelectionBackColor = $script:Colors.Accent
$grid.DefaultCellStyle.SelectionForeColor = [System.Drawing.Color]::White
$grid.RowHeadersVisible = $false
$grid.AllowUserToAddRows = $false
$grid.AllowUserToDeleteRows = $false
$grid.AllowUserToResizeRows = $false
$grid.ReadOnly = $true
$grid.MultiSelect = $true
$grid.ClipboardCopyMode = [System.Windows.Forms.DataGridViewClipboardCopyMode]::EnableAlwaysIncludeHeaderText
$grid.SelectionMode = [System.Windows.Forms.DataGridViewSelectionMode]::CellSelect
$grid.AutoSizeColumnsMode = [System.Windows.Forms.DataGridViewAutoSizeColumnsMode]::Fill
$grid.ColumnCount = 4
$grid.Columns[0].Name = "Identity"
$grid.Columns[0].FillWeight = 145
$grid.Columns[1].Name = "Rights"
$grid.Columns[1].FillWeight = 120
$grid.Columns[2].Name = "Access"
$grid.Columns[2].FillWeight = 55
$grid.Columns[3].Name = "Inherited"
$grid.Columns[3].FillWeight = 55
$grid.Columns[0].MinimumWidth = 170
$grid.Columns[1].MinimumWidth = 150
$grid.Columns[2].MinimumWidth = 75
$grid.Columns[3].MinimumWidth = 85
$dfsRight.Controls.Add($grid)

$membersTitle = New-Object System.Windows.Forms.Label
$membersTitle.Text = "GROUP MEMBERS — INCLUDING NESTED GROUPS"
$membersTitle.Location = New-Object System.Drawing.Point(12, 420)
$membersTitle.Size = New-Object System.Drawing.Size(500, 22)
$membersTitle.Font = $script:FontBold
$membersTitle.ForeColor = $script:Colors.Text
$dfsRight.Controls.Add($membersTitle)

$lblSelectedGroup = New-Object System.Windows.Forms.Label
$lblSelectedGroup.Text = "Selected identity: None"
$lblSelectedGroup.Location = New-Object System.Drawing.Point(12, 445)
$lblSelectedGroup.Size = New-Object System.Drawing.Size(850, 22)
$lblSelectedGroup.ForeColor = $script:Colors.Accent
$dfsRight.Controls.Add($lblSelectedGroup)

$memberList = New-Object System.Windows.Forms.ListBox
$memberList.Location = New-Object System.Drawing.Point(12, 472)
$memberList.Size = New-Object System.Drawing.Size(900, 346)
$memberList.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Bottom -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right
$memberList.BackColor = $script:Colors.Input
$memberList.ForeColor = $script:Colors.Text
$memberList.Font = $script:FontMono
$memberList.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
$memberList.HorizontalScrollbar = $true
$memberList.SelectionMode = [System.Windows.Forms.SelectionMode]::MultiExtended
$dfsRight.Controls.Add($memberList)

# ---------------- TAB 2: AD SEARCH ----------------
$tabAD = New-Object System.Windows.Forms.TabPage
$tabAD.Text = "  AD Group Search  "
$tabAD.BackColor = $script:Colors.Form
$tabControl.TabPages.Add($tabAD) | Out-Null

$adSplit = New-Object System.Windows.Forms.SplitContainer
$adSplit.Dock = [System.Windows.Forms.DockStyle]::Fill
$adSplit.Orientation = [System.Windows.Forms.Orientation]::Vertical
$adSplit.SplitterDistance = 490
$adSplit.BackColor = $script:Colors.Border
$adSplit.Panel1MinSize = 340
$adSplit.Panel2MinSize = 500
$tabAD.Controls.Add($adSplit)

$adLeft = New-Object System.Windows.Forms.Panel
$adLeft.Dock = [System.Windows.Forms.DockStyle]::Fill
$adLeft.BackColor = $script:Colors.Form
$adLeft.Padding = New-Object System.Windows.Forms.Padding(12)
$adLeft.AutoScroll = $true
$adLeft.AutoScrollMinSize = New-Object System.Drawing.Size(0, 850)
$adSplit.Panel1.Controls.Add($adLeft)

$searchTitle = New-Object System.Windows.Forms.Label
$searchTitle.Text = "GROUP SEARCH"
$searchTitle.Location = New-Object System.Drawing.Point(12, 12)
$searchTitle.Size = New-Object System.Drawing.Size(300, 22)
$searchTitle.Font = $script:FontBold
$searchTitle.ForeColor = $script:Colors.Text
$adLeft.Controls.Add($searchTitle)

$lblSearch = New-Object System.Windows.Forms.Label
$lblSearch.Text = "Name or description"
$lblSearch.Location = New-Object System.Drawing.Point(12, 42)
$lblSearch.Size = New-Object System.Drawing.Size(180, 20)
$lblSearch.ForeColor = $script:Colors.Muted
$adLeft.Controls.Add($lblSearch)

$txtADSearch = New-Object System.Windows.Forms.TextBox
$txtADSearch.Location = New-Object System.Drawing.Point(12, 66)
$txtADSearch.Size = New-Object System.Drawing.Size(300, 28)
$txtADSearch.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right
$txtADSearch.BackColor = $script:Colors.Input
$txtADSearch.ForeColor = $script:Colors.Text
$txtADSearch.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
$adLeft.Controls.Add($txtADSearch)

$btnSearch = New-UiButton -Text "Search" -BackColor $script:Colors.Accent -Width 90
$btnSearch.Location = New-Object System.Drawing.Point(320, 63)
$btnSearch.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Right
$adLeft.Controls.Add($btnSearch)

$btnDeepSearch = New-UiButton -Text "Deep Search" -BackColor ([System.Drawing.Color]::FromArgb(128, 83, 170)) -Width 130
$btnDeepSearch.Location = New-Object System.Drawing.Point(12, 108)
$adLeft.Controls.Add($btnDeepSearch)

$btnLoadAllGroups = New-UiButton -Text "Load All P DFS_ Groups" -BackColor $script:Colors.Warning -Width 180
$btnLoadAllGroups.Location = New-Object System.Drawing.Point(152, 108)
$adLeft.Controls.Add($btnLoadAllGroups)

$lblGroupCount = New-Object System.Windows.Forms.Label
$lblGroupCount.Text = "0 groups"
$lblGroupCount.Location = New-Object System.Drawing.Point(342, 115)
$lblGroupCount.Size = New-Object System.Drawing.Size(110, 20)
$lblGroupCount.ForeColor = $script:Colors.Accent2
$adLeft.Controls.Add($lblGroupCount)

$btnCopySelected = New-UiButton -Text "Copy Selected" -BackColor $script:Colors.Accent2 -Width 130
$btnCopySelected.Location = New-Object System.Drawing.Point(12, 153)
$adLeft.Controls.Add($btnCopySelected)

$btnCopyAll = New-UiButton -Text "Copy All" -BackColor $script:Colors.Accent -Width 100
$btnCopyAll.Location = New-Object System.Drawing.Point(152, 153)
$adLeft.Controls.Add($btnCopyAll)

$quickLabel = New-Object System.Windows.Forms.Label
$quickLabel.Text = "QUICK FILTERS"
$quickLabel.Location = New-Object System.Drawing.Point(12, 205)
$quickLabel.Size = New-Object System.Drawing.Size(160, 20)
$quickLabel.Font = $script:FontBold
$quickLabel.ForeColor = $script:Colors.Muted
$adLeft.Controls.Add($quickLabel)

$btnFilterAP = New-UiButton -Text "AP" -BackColor $script:Colors.Surface -Width 55 -Height 30
$btnFilterAP.Location = New-Object System.Drawing.Point(12, 231)
$adLeft.Controls.Add($btnFilterAP)

$btnFilterAR = New-UiButton -Text "AR" -BackColor $script:Colors.Surface -Width 55 -Height 30
$btnFilterAR.Location = New-Object System.Drawing.Point(75, 231)
$adLeft.Controls.Add($btnFilterAR)

$btnFilterGL = New-UiButton -Text "GL" -BackColor $script:Colors.Surface -Width 55 -Height 30
$btnFilterGL.Location = New-Object System.Drawing.Point(138, 231)
$adLeft.Controls.Add($btnFilterGL)

$btnFilterFinance = New-UiButton -Text "Finance" -BackColor $script:Colors.Surface -Width 80 -Height 30
$btnFilterFinance.Location = New-Object System.Drawing.Point(201, 231)
$adLeft.Controls.Add($btnFilterFinance)

$btnFilterOps = New-UiButton -Text "Ops" -BackColor $script:Colors.Surface -Width 60 -Height 30
$btnFilterOps.Location = New-Object System.Drawing.Point(289, 231)
$adLeft.Controls.Add($btnFilterOps)

$groupsLabel = New-Object System.Windows.Forms.Label
$groupsLabel.Text = "MATCHING GROUPS  •  Ctrl/Shift-click to select multiple"
$groupsLabel.Location = New-Object System.Drawing.Point(12, 278)
$groupsLabel.Size = New-Object System.Drawing.Size(440, 20)
$groupsLabel.Font = $script:FontBold
$groupsLabel.ForeColor = $script:Colors.Text
$adLeft.Controls.Add($groupsLabel)

$groupList = New-Object System.Windows.Forms.ListBox
$groupList.Location = New-Object System.Drawing.Point(12, 304)
$groupList.Size = New-Object System.Drawing.Size(430, 514)
$groupList.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Bottom -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right
$groupList.BackColor = $script:Colors.Input
$groupList.ForeColor = $script:Colors.Text
$groupList.Font = $script:FontMono
$groupList.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
$groupList.SelectionMode = [System.Windows.Forms.SelectionMode]::MultiExtended
$groupList.HorizontalScrollbar = $true
$adLeft.Controls.Add($groupList)

# AD details panel
$adRight = New-Object System.Windows.Forms.Panel
$adRight.Dock = [System.Windows.Forms.DockStyle]::Fill
$adRight.BackColor = $script:Colors.Form
$adRight.Padding = New-Object System.Windows.Forms.Padding(12)
$adSplit.Panel2.Controls.Add($adRight)

$detailsTitle = New-Object System.Windows.Forms.Label
$detailsTitle.Text = "GROUP DETAILS"
$detailsTitle.Location = New-Object System.Drawing.Point(12, 12)
$detailsTitle.Size = New-Object System.Drawing.Size(300, 22)
$detailsTitle.Font = $script:FontBold
$detailsTitle.ForeColor = $script:Colors.Text
$adRight.Controls.Add($detailsTitle)

$lblGroupFullName = New-Object System.Windows.Forms.Label
$lblGroupFullName.Text = "Group: —"
$lblGroupFullName.Location = New-Object System.Drawing.Point(12, 44)
$lblGroupFullName.Size = New-Object System.Drawing.Size(850, 24)
$lblGroupFullName.ForeColor = $script:Colors.Accent
$lblGroupFullName.AutoEllipsis = $true
$lblGroupFullName.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right
$adRight.Controls.Add($lblGroupFullName)

$lblDecodedPathAD = New-Object System.Windows.Forms.Label
$lblDecodedPathAD.Text = "Decoded DFS path: —"
$lblDecodedPathAD.Location = New-Object System.Drawing.Point(12, 73)
$lblDecodedPathAD.Size = New-Object System.Drawing.Size(850, 42)
$lblDecodedPathAD.ForeColor = $script:Colors.Text
$lblDecodedPathAD.AutoEllipsis = $true
$lblDecodedPathAD.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right
$adRight.Controls.Add($lblDecodedPathAD)

$lblPermLevelAD = New-Object System.Windows.Forms.Label
$lblPermLevelAD.Text = "Permission level: —"
$lblPermLevelAD.Location = New-Object System.Drawing.Point(12, 120)
$lblPermLevelAD.Size = New-Object System.Drawing.Size(330, 24)
$lblPermLevelAD.Font = $script:FontBold
$lblPermLevelAD.ForeColor = $script:Colors.Accent2
$adRight.Controls.Add($lblPermLevelAD)

$btnCopyPathAD = New-UiButton -Text "Copy Path" -BackColor $script:Colors.Accent -Width 110
$btnCopyPathAD.Location = New-Object System.Drawing.Point(12, 157)
$adRight.Controls.Add($btnCopyPathAD)

$btnNavigateToPath = New-UiButton -Text "Open in DFS tab" -BackColor $script:Colors.Warning -Width 140
$btnNavigateToPath.Location = New-Object System.Drawing.Point(132, 157)
$adRight.Controls.Add($btnNavigateToPath)

$membersTitleAD = New-Object System.Windows.Forms.Label
$membersTitleAD.Text = "GROUP MEMBERS — INCLUDING NESTED GROUPS"
$membersTitleAD.Location = New-Object System.Drawing.Point(12, 215)
$membersTitleAD.Size = New-Object System.Drawing.Size(500, 22)
$membersTitleAD.Font = $script:FontBold
$membersTitleAD.ForeColor = $script:Colors.Text
$adRight.Controls.Add($membersTitleAD)

$lblMemberCount = New-Object System.Windows.Forms.Label
$lblMemberCount.Text = "0 users | 0 nested groups"
$lblMemberCount.Location = New-Object System.Drawing.Point(12, 241)
$lblMemberCount.Size = New-Object System.Drawing.Size(700, 20)
$lblMemberCount.ForeColor = $script:Colors.Muted
$adRight.Controls.Add($lblMemberCount)

$adMemberList = New-Object System.Windows.Forms.ListBox
$adMemberList.Location = New-Object System.Drawing.Point(12, 268)
$adMemberList.Size = New-Object System.Drawing.Size(900, 550)
$adMemberList.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Bottom -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right
$adMemberList.BackColor = $script:Colors.Input
$adMemberList.ForeColor = $script:Colors.Text
$adMemberList.Font = $script:FontMono
$adMemberList.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
$adMemberList.HorizontalScrollbar = $true
$adMemberList.SelectionMode = [System.Windows.Forms.SelectionMode]::MultiExtended
$adRight.Controls.Add($adMemberList)

# ---------------- CACHES / SETTINGS ----------------
$script:groupMembersCache = @{}
$script:allGroupsCache = @{}
$script:allADGroupsLookup = @{}
$script:currentGroupList = @()
$script:MaxNestingDepth = 5

# ---------------- SELECT AND COPY SUPPORT ----------------
function Copy-SelectedListItems {
    param([System.Windows.Forms.ListBox]$List)
    $selected = @($List.SelectedItems | ForEach-Object { [string]$_ })
    if ($selected.Count -eq 0) { return $false }
    try {
        [System.Windows.Forms.Clipboard]::SetText(($selected -join "`r`n"))
        Set-Status "Copied $($selected.Count) selected line(s) to clipboard."
        return $true
    }
    catch {
        Set-Status "Clipboard error: $($_.Exception.Message)"
        return $false
    }
}

function Enable-ListCopy {
    param([System.Windows.Forms.ListBox]$List)
    $List.Add_KeyDown({
        if ($_.Control -and $_.KeyCode -eq [System.Windows.Forms.Keys]::C) {
            if (Copy-SelectedListItems -List $this) { $_.SuppressKeyPress = $true }
        }
    }.GetNewClosure())
}

Enable-ListCopy -List $memberList
Enable-ListCopy -List $groupList
Enable-ListCopy -List $adMemberList

$grid.Add_KeyDown({
    if ($_.Control -and $_.KeyCode -eq [System.Windows.Forms.Keys]::C -and $grid.GetCellCount([System.Windows.Forms.DataGridViewElementStates]::Selected) -gt 0) {
        try {
            $grid.ClipboardCopyMode = [System.Windows.Forms.DataGridViewClipboardCopyMode]::EnableAlwaysIncludeHeaderText
            $data = $grid.GetClipboardContent()
            if ($data) {
                [System.Windows.Forms.Clipboard]::SetDataObject($data, $true)
                Set-Status "Copied selected permission cell(s) to clipboard."
            }
        }
        catch { Set-Status "Clipboard error: $($_.Exception.Message)" }
    }
})

$tree.Add_KeyDown({
    if ($_.Control -and $_.KeyCode -eq [System.Windows.Forms.Keys]::C -and $tree.SelectedNode) {
        try {
            [System.Windows.Forms.Clipboard]::SetText([string]$tree.SelectedNode.Tag)
            Set-Status "Copied selected DFS folder path to clipboard."
            $_.SuppressKeyPress = $true
        }
        catch { Set-Status "Clipboard error: $($_.Exception.Message)" }
    }
})

# ---------------- AD / GROUP FUNCTIONS ----------------
function Find-ADGroup {
    param([string]$IdentityName)

    $cleanName = ($IdentityName -replace '^.*\\', '').Trim()
    if ([string]::IsNullOrWhiteSpace($cleanName)) { return $null }

    $escaped = Escape-LdapFilterValue $cleanName
    $filters = @(
        "(&(objectCategory=group)(sAMAccountName=$escaped))",
        "(&(objectCategory=group)(name=$escaped))",
        "(&(objectCategory=group)(sAMAccountName=*$escaped*))",
        "(&(objectCategory=group)(name=*$escaped*))"
    )

    foreach ($filter in $filters) {
        $searcher = $null
        try {
            $searcher = New-Object System.DirectoryServices.DirectorySearcher
            $searcher.Filter = $filter
            $searcher.PageSize = 1
            $searcher.CacheResults = $false
            @("name", "distinguishedName", "samAccountName", "description") |
                ForEach-Object { [void]$searcher.PropertiesToLoad.Add($_) }

            $result = $searcher.FindOne()
            if ($result) {
                return [PSCustomObject]@{
                    Name = if ($result.Properties["name"].Count) { [string]$result.Properties["name"][0] } else { $cleanName }
                    DistinguishedName = if ($result.Properties["distinguishedname"].Count) { [string]$result.Properties["distinguishedname"][0] } else { "" }
                    SamAccountName = if ($result.Properties["samaccountname"].Count) { [string]$result.Properties["samaccountname"][0] } else { "" }
                    Description = if ($result.Properties["description"].Count) { [string]$result.Properties["description"][0] } else { "" }
                }
            }
        }
        catch {
            # Try the next search pattern.
        }
        finally {
            if ($searcher) { $searcher.Dispose() }
        }
    }
    return $null
}

function Get-GroupDirectMembers {
    param([Parameter(Mandatory)][string]$DistinguishedName)

    $searcher = $null
    $results = $null
    try {
        $entry = New-Object System.DirectoryServices.DirectoryEntry("LDAP://$DistinguishedName")
        $searcher = New-Object System.DirectoryServices.DirectorySearcher($entry)
        $searcher.Filter = "(objectClass=group)"
        $searcher.PageSize = 1
        $searcher.CacheResults = $false
        [void]$searcher.PropertiesToLoad.Add("member")

        $result = $searcher.FindOne()
        if (-not $result -or -not $result.Properties["member"]) { return @() }

        $members = New-Object System.Collections.Generic.List[object]

        foreach ($memberDN in $result.Properties["member"]) {
            $memberSearch = $null
            try {
                $escapedDN = Escape-LdapFilterValue ([string]$memberDN)
                $memberSearch = New-Object System.DirectoryServices.DirectorySearcher
                $memberSearch.Filter = "(distinguishedName=$escapedDN)"
                $memberSearch.PageSize = 1
                $memberSearch.CacheResults = $false
                @("name", "objectClass", "sAMAccountName", "distinguishedName") |
                    ForEach-Object { [void]$memberSearch.PropertiesToLoad.Add($_) }

                $memberResult = $memberSearch.FindOne()
                if (-not $memberResult) { continue }

                $classes = @($memberResult.Properties["objectclass"] | ForEach-Object { [string]$_ })
                $isGroup = $classes -contains "group"

                $members.Add([PSCustomObject]@{
                    Name = if ($memberResult.Properties["name"].Count) { [string]$memberResult.Properties["name"][0] } else { [string]$memberDN }
                    SamAccountName = if ($memberResult.Properties["samaccountname"].Count) { [string]$memberResult.Properties["samaccountname"][0] } else { "" }
                    DistinguishedName = if ($memberResult.Properties["distinguishedname"].Count) { [string]$memberResult.Properties["distinguishedname"][0] } else { [string]$memberDN }
                    IsGroup = $isGroup
                })
            }
            catch {
                # An inaccessible or deleted member is skipped.
            }
            finally {
                if ($memberSearch) { $memberSearch.Dispose() }
            }
        }

        return @($members | Sort-Object @{ Expression = { -not $_.IsGroup } }, Name)
    }
    catch {
        return @()
    }
    finally {
        if ($results) { $results.Dispose() }
        if ($searcher) { $searcher.Dispose() }
    }
}

function Get-GroupMembersRecursive {
    param(
        [Parameter(Mandatory)][string]$DistinguishedName,
        [int]$Depth = 0,
        [string[]]$VisitedGroups = @()
    )

    $lines = New-Object System.Collections.Generic.List[string]
    $userCount = 0
    $groupCount = 0

    if ($VisitedGroups -contains $DistinguishedName) {
        $lines.Add((" " * ($Depth * 3)) + "⚠ Circular reference skipped")
        return [PSCustomObject]@{ Lines = @($lines); Users = 0; Groups = 0 }
    }

    $nextVisited = @($VisitedGroups) + @($DistinguishedName)
    $members = @(Get-GroupDirectMembers -DistinguishedName $DistinguishedName)

    if ($members.Count -eq 0) {
        if ($Depth -eq 0) { $lines.Add("(No members found or empty group)") }
        return [PSCustomObject]@{ Lines = @($lines); Users = 0; Groups = 0 }
    }

    for ($i = 0; $i -lt $members.Count; $i++) {
        $member = $members[$i]
        $isLast = ($i -eq ($members.Count - 1))
        $connector = if ($isLast) { "└── " } else { "├── " }
        $prefix = (" " * ($Depth * 3)) + $connector

        if ($member.IsGroup) {
            $groupCount++
            if ($Depth -ge $script:MaxNestingDepth) {
                $lines.Add("$prefix[GROUP] $($member.Name) — nesting limit reached")
                continue
            }

            $lines.Add("$prefix[GROUP] $($member.Name)")
            $nested = Get-GroupMembersRecursive -DistinguishedName $member.DistinguishedName -Depth ($Depth + 1) -VisitedGroups $nextVisited

            foreach ($nestedLine in $nested.Lines) {
                $continuation = if ($isLast) { "    " } else { "│   " }
                $lines.Add(((" " * ($Depth * 3)) + $continuation) + $nestedLine)
            }
            $userCount += $nested.Users
            $groupCount += $nested.Groups
        }
        else {
            $userCount++
            $lines.Add("$prefix[USER] $($member.Name)")
        }
    }

    return [PSCustomObject]@{ Lines = @($lines); Users = $userCount; Groups = $groupCount }
}

function Get-PermissionLevel {
    param([string]$GroupName)

    if ($GroupName -match '_{1,2}([RMOU])(?:_|$)') {
        switch ($matches[1]) {
            "R" { return "READ ONLY" }
            "M" { return "MODIFY" }
            "O" { return "OWNER / FULL CONTROL" }
            "U" { return "UPDATE" }
        }
    }
    return "CUSTOM / UNKNOWN"
}

function Get-DecodedPath {
    param([string]$GroupName)

    $cleanPath = $GroupName -replace '^P DFS_', ''
    $cleanPath = $cleanPath -replace '\^', '\'
    $cleanPath = $cleanPath -replace '_{1,2}[RMOU]$', ''
    $cleanPath = $cleanPath -replace '_{1,2}[RMOU]_', '_'

    if ([string]::IsNullOrWhiteSpace($cleanPath)) { return $GroupName }
    return "\\dk.dfds.root\dfs\$cleanPath"
}

function Copy-GroupsToClipboard {
    param([object[]]$GroupsToCopy, [string]$CopyType = "selected")

    if (-not $GroupsToCopy -or $GroupsToCopy.Count -eq 0) {
        Set-Status "No groups to copy. Search for groups first."
        return
    }

    $lines = New-Object System.Collections.Generic.List[string]
    $lines.Add("# Active Directory groups — $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
    $lines.Add("# Total groups: $($GroupsToCopy.Count)")
    $lines.Add("")

    foreach ($group in $GroupsToCopy) {
        $lines.Add("Group: $($group.Name)")
        $lines.Add("  Path: $(Get-DecodedPath -GroupName $group.Name)")
        $lines.Add("  Permission: $(Get-PermissionLevel -GroupName $group.Name)")
        if ($group.Description) { $lines.Add("  Description: $($group.Description)") }
        $lines.Add("")
    }

    try {
        [System.Windows.Forms.Clipboard]::SetText(($lines -join "`r`n"))
        Set-Status "Copied $($GroupsToCopy.Count) $CopyType group(s) to clipboard."
    }
    catch {
        Set-Status "Clipboard error: $($_.Exception.Message)"
    }
}

function Copy-FullExplorerReport {
    $lines = New-Object System.Collections.Generic.List[string]
    $lines.Add("DFS PERMISSIONS EXPLORER — FULL REPORT")
    $lines.Add("Generated: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
    $lines.Add("")

    $dfsPath = [string]$txtDfsPath.Text
    $lines.Add("============================================================")
    $lines.Add("DFS LOCATION AND NTFS PERMISSIONS")
    $lines.Add("============================================================")
    $lines.Add("Path: $dfsPath")
    $lines.Add("Permission entries: $($grid.Rows.Count)")
    $lines.Add("")

    if ($grid.Rows.Count -gt 0) {
        foreach ($row in $grid.Rows) {
            if ($row.IsNewRow) { continue }
            $identity = [string]$row.Cells[0].Value
            $rights = [string]$row.Cells[1].Value
            $access = [string]$row.Cells[2].Value
            $inherited = [string]$row.Cells[3].Value
            $lines.Add("Identity: $identity")
            $lines.Add("  Rights: $rights")
            $lines.Add("  Access: $access")
            $lines.Add("  Inherited: $inherited")
            if ($identity -and $script:groupMembersCache.ContainsKey($identity)) {
                $lines.Add("  Resolved members (cached):")
                foreach ($member in $script:groupMembersCache[$identity]) {
                    $lines.Add("    $member")
                }
            }
            $lines.Add("")
        }
    }
    else {
        $lines.Add("(No DFS permission entries are currently loaded.)")
        $lines.Add("")
    }

    $lines.Add("============================================================")
    $lines.Add("ACTIVE DIRECTORY SECURITY GROUPS")
    $lines.Add("============================================================")
    $lines.Add("Groups included: $($script:currentGroupList.Count)")
    $lines.Add("Note: includes the groups currently loaded in the AD Group Search tab.")
    $lines.Add("Use 'Load All P DFS_ Groups' before copying if you need the complete P DFS_ group list.")
    $lines.Add("")

    foreach ($group in @($script:currentGroupList | Sort-Object Name)) {
        $lines.Add("Group: $($group.Name)")
        if ($group.SamAccountName) { $lines.Add("  SamAccountName: $($group.SamAccountName)") }
        if ($group.DistinguishedName) { $lines.Add("  Distinguished Name: $($group.DistinguishedName)") }
        $lines.Add("  DFS Path: $(Get-DecodedPath -GroupName $group.Name)")
        $lines.Add("  Permission: $(Get-PermissionLevel -GroupName $group.Name)")
        if ($group.Description) { $lines.Add("  Description: $($group.Description)") }
        $lines.Add("")
    }

    $report = $lines -join "`r`n"
    try {
        [System.Windows.Forms.Clipboard]::SetText($report)
        Set-Status "Copied full report: $($grid.Rows.Count) permission row(s), $($script:currentGroupList.Count) loaded AD group(s)."
    }
    catch {
        Set-Status "Could not copy report: $($_.Exception.Message)"
    }
}

function Set-GroupList {
    param([object[]]$Groups)

    $groupList.BeginUpdate()
    try {
        $groupList.Items.Clear()
        $script:allGroupsCache.Clear()

        foreach ($group in $Groups) {
            $display = [string]$group.Name
            if ($group.Description) {
                $shortDescription = [string]$group.Description
                if ($shortDescription.Length -gt 70) {
                    $shortDescription = $shortDescription.Substring(0, 70) + "..."
                }
                $display += "  —  $shortDescription"
            }
            [void]$groupList.Items.Add($display)
            $script:allGroupsCache[$display] = $group
        }
    }
    finally {
        $groupList.EndUpdate()
    }

    $script:currentGroupList = @($Groups)
    $lblGroupCount.Text = "$($Groups.Count) groups"
    if ($Groups.Count -eq 0) {
        [void]$groupList.Items.Add("(No matching groups found)")
    }
}

function Search-ADGroups {
    param(
        [string]$SearchTerm,
        [bool]$Deep = $false,
        [bool]$Wildcard = $false
    )

    if ([string]::IsNullOrWhiteSpace($SearchTerm)) {
        Set-Status "Enter a search term first."
        return
    }

    Set-Status "Searching Active Directory…"
    $form.Cursor = [System.Windows.Forms.Cursors]::WaitCursor
    $groupList.Items.Clear()
    [void]$groupList.Items.Add("Searching…")
    [System.Windows.Forms.Application]::DoEvents()

    $searcher = $null
    $results = $null
    try {
        $term = $SearchTerm.Trim()
        if ($Wildcard) {
            $escapedTerm = $term.Replace('\', '\5c').Replace('(', '\28').Replace(')', '\29')
        }
        else {
            $escapedTerm = Escape-LdapFilterValue $term
        }

        if ($Deep) {
            $filter = "(&(objectCategory=group)(name=P DFS_*)(|(name=*$escapedTerm*)(description=*$escapedTerm*)))"
        }
        else {
            $filter = "(&(objectCategory=group)(name=P DFS_*)(name=*$escapedTerm*))"
        }

        $searcher = New-Object System.DirectoryServices.DirectorySearcher
        $searcher.Filter = $filter
        $searcher.PageSize = 1000
        $searcher.CacheResults = $false
        @("name", "distinguishedName", "description", "samAccountName") |
            ForEach-Object { [void]$searcher.PropertiesToLoad.Add($_) }

        $results = $searcher.FindAll()
        $groups = New-Object System.Collections.Generic.List[object]

        foreach ($result in $results) {
            if (-not $result.Properties["name"].Count -or -not $result.Properties["distinguishedname"].Count) { continue }

            $group = [PSCustomObject]@{
                Name = [string]$result.Properties["name"][0]
                DistinguishedName = [string]$result.Properties["distinguishedname"][0]
                Description = if ($result.Properties["description"].Count) { [string]$result.Properties["description"][0] } else { "" }
                SamAccountName = if ($result.Properties["samaccountname"].Count) { [string]$result.Properties["samaccountname"][0] } else { "" }
            }

            $groups.Add($group)
            $script:allADGroupsLookup[$group.Name] = $group.DistinguishedName
            if ($group.SamAccountName) { $script:allADGroupsLookup[$group.SamAccountName] = $group.DistinguishedName }
        }

        $sortedGroups = @($groups | Sort-Object Name)
        Set-GroupList -Groups $sortedGroups
        Set-Status "Found $($sortedGroups.Count) matching group(s)."
    }
    catch {
        $groupList.Items.Clear()
        [void]$groupList.Items.Add("Search failed.")
        $script:currentGroupList = @()
        $lblGroupCount.Text = "Search error"
        Set-Status "AD search error: $($_.Exception.Message)"
    }
    finally {
        if ($results) { $results.Dispose() }
        if ($searcher) { $searcher.Dispose() }
        $form.Cursor = [System.Windows.Forms.Cursors]::Default
    }
}

function Load-AllGroups {
    Set-Status "Loading all P DFS_ groups from Active Directory…"
    $form.Cursor = [System.Windows.Forms.Cursors]::WaitCursor
    $groupList.Items.Clear()
    [void]$groupList.Items.Add("Loading groups…")
    [System.Windows.Forms.Application]::DoEvents()

    $searcher = $null
    $results = $null
    try {
        $searcher = New-Object System.DirectoryServices.DirectorySearcher
        $searcher.Filter = "(&(objectCategory=group)(name=P DFS_*))"
        $searcher.PageSize = 2000
        $searcher.CacheResults = $false
        @("name", "distinguishedName", "description", "samAccountName") |
            ForEach-Object { [void]$searcher.PropertiesToLoad.Add($_) }

        $results = $searcher.FindAll()
        $groups = New-Object System.Collections.Generic.List[object]

        foreach ($result in $results) {
            if (-not $result.Properties["name"].Count -or -not $result.Properties["distinguishedname"].Count) { continue }

            $group = [PSCustomObject]@{
                Name = [string]$result.Properties["name"][0]
                DistinguishedName = [string]$result.Properties["distinguishedname"][0]
                Description = if ($result.Properties["description"].Count) { [string]$result.Properties["description"][0] } else { "" }
                SamAccountName = if ($result.Properties["samaccountname"].Count) { [string]$result.Properties["samaccountname"][0] } else { "" }
            }

            $groups.Add($group)
            $script:allADGroupsLookup[$group.Name] = $group.DistinguishedName
            if ($group.SamAccountName) { $script:allADGroupsLookup[$group.SamAccountName] = $group.DistinguishedName }
        }

        $sortedGroups = @($groups | Sort-Object Name)
        Set-GroupList -Groups $sortedGroups
        Set-Status "Loaded $($sortedGroups.Count) P DFS_ group(s)."
    }
    catch {
        $groupList.Items.Clear()
        [void]$groupList.Items.Add("Unable to load groups.")
        $script:currentGroupList = @()
        $lblGroupCount.Text = "Load error"
        Set-Status "AD load error: $($_.Exception.Message)"
    }
    finally {
        if ($results) { $results.Dispose() }
        if ($searcher) { $searcher.Dispose() }
        $form.Cursor = [System.Windows.Forms.Cursors]::Default
    }
}

function Show-GroupDetails {
    param($Group)

    if (-not $Group) { return }

    $lblGroupFullName.Text = "Group: $($Group.Name)"
    $decodedPath = Get-DecodedPath -GroupName $Group.Name
    $lblDecodedPathAD.Text = "Decoded DFS path: $decodedPath"
    $lblPermLevelAD.Text = "Permission level: $(Get-PermissionLevel -GroupName $Group.Name)"
    $adMemberList.Items.Clear()
    [void]$adMemberList.Items.Add("Resolving direct and nested members…")
    $lblMemberCount.Text = "Loading…"
    $form.Cursor = [System.Windows.Forms.Cursors]::WaitCursor
    [System.Windows.Forms.Application]::DoEvents()

    try {
        $result = Get-GroupMembersRecursive -DistinguishedName $Group.DistinguishedName -Depth 0 -VisitedGroups @()
        $adMemberList.Items.Clear()

        if (-not $result.Lines -or $result.Lines.Count -eq 0) {
            [void]$adMemberList.Items.Add("(No members found or empty group)")
        }
        else {
            foreach ($line in $result.Lines) { [void]$adMemberList.Items.Add($line) }
        }

        $lblMemberCount.Text = "$($result.Users) users  |  $($result.Groups) nested groups  |  Max depth $($script:MaxNestingDepth)"
        Set-Status "Resolved members for $($Group.Name)."
    }
    catch {
        $adMemberList.Items.Clear()
        [void]$adMemberList.Items.Add("Could not resolve group members.")
        Set-Status "Member resolution error: $($_.Exception.Message)"
    }
    finally {
        $form.Cursor = [System.Windows.Forms.Cursors]::Default
    }
}

function Show-GroupMembersForIdentity {
    param([string]$Identity)

    $lblSelectedGroup.Text = "Selected identity: $Identity"
    $memberList.Items.Clear()
    [void]$memberList.Items.Add("Searching Active Directory…")
    $form.Cursor = [System.Windows.Forms.Cursors]::WaitCursor
    [System.Windows.Forms.Application]::DoEvents()

    try {
        if ($script:groupMembersCache.ContainsKey($Identity)) {
            $cached = $script:groupMembersCache[$Identity]
            $memberList.Items.Clear()
            if (-not $cached -or $cached.Count -eq 0) {
                [void]$memberList.Items.Add("(No members found or empty group)")
            }
            else {
                foreach ($line in $cached) { [void]$memberList.Items.Add($line) }
            }
            Set-Status "Displayed cached members for $Identity."
            return
        }

        $group = Find-ADGroup -IdentityName $Identity
        $memberList.Items.Clear()

        if (-not $group) {
            [void]$memberList.Items.Add("(Group not found in Active Directory)")
            [void]$memberList.Items.Add("The identity may be from another domain, renamed, or not a group.")
            Set-Status "Could not find this identity as an AD group: $Identity"
            return
        }

        $result = Get-GroupMembersRecursive -DistinguishedName $group.DistinguishedName -Depth 0 -VisitedGroups @()
        $script:groupMembersCache[$Identity] = @($result.Lines)

        if (-not $result.Lines -or $result.Lines.Count -eq 0) {
            [void]$memberList.Items.Add("(No members found or empty group)")
        }
        else {
            foreach ($line in $result.Lines) { [void]$memberList.Items.Add($line) }
        }

        Set-Status "Resolved $($result.Users) users across $($result.Groups) nested groups for $($group.Name)."
    }
    catch {
        $memberList.Items.Clear()
        [void]$memberList.Items.Add("Could not resolve group members.")
        Set-Status "Member lookup error: $($_.Exception.Message)"
    }
    finally {
        $form.Cursor = [System.Windows.Forms.Cursors]::Default
    }
}

# ---------------- DFS FUNCTIONS ----------------
function Load-Permissions {
    param([string]$Path)

    $grid.Rows.Clear()
    $memberList.Items.Clear()
    $lblSelectedGroup.Text = "Selected identity: None"

    if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
        [void]$grid.Rows.Add("Path not accessible: $Path", "—", "—", "—")
        Set-Status "Path not accessible: $Path"
        return
    }

    try {
        Set-Status "Reading permissions for $Path…"
        $acl = Get-Acl -LiteralPath $Path -ErrorAction Stop

        foreach ($access in $acl.Access) {
            $identity = $access.IdentityReference.ToString()
            $rowIndex = $grid.Rows.Add(
                $identity,
                $access.FileSystemRights.ToString(),
                $access.AccessControlType.ToString(),
                $access.IsInherited.ToString()
            )
            $grid.Rows[$rowIndex].Tag = $identity

            Set-PermissionRowStyle -Row $grid.Rows[$rowIndex]
        }

        $grid.ClearSelection()
        $grid.CurrentCell = $null
        Set-Status "Loaded $($acl.Access.Count) permission entr$(if ($acl.Access.Count -eq 1) {'y'} else {'ies'}) for $Path."
    }
    catch {
        [void]$grid.Rows.Add("Error: $($_.Exception.Message)", "—", "—", "—")
        Set-Status "Could not read permissions: $($_.Exception.Message)"
    }
}

function Add-DirectoryPlaceholder {
    param([System.Windows.Forms.TreeNode]$Node)

    try {
        $dirs = @(Get-ChildItem -LiteralPath $Node.Tag -Directory -ErrorAction Stop)
        foreach ($dir in $dirs) {
            $child = New-Object System.Windows.Forms.TreeNode($dir.Name)
            $child.Tag = $dir.FullName
            [void]$child.Nodes.Add("Loading…")
            [void]$Node.Nodes.Add($child)
        }
    }
    catch {
        [void]$Node.Nodes.Add("(Unable to enumerate folders)")
    }
}

function Load-DfsTree {
    param([string]$Path)

    $tree.BeginUpdate()
    try {
        $tree.Nodes.Clear()

        if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
            Set-Status "Path not accessible: $Path"
            return
        }

        $root = New-Object System.Windows.Forms.TreeNode($Path)
        $root.Tag = $Path
        Add-DirectoryPlaceholder -Node $root
        [void]$tree.Nodes.Add($root)
        $root.Expand()
        $tree.SelectedNode = $root
        Load-Permissions -Path $Path
    }
    finally {
        $tree.EndUpdate()
    }
}

# ---------------- EVENT HANDLERS ----------------
$btnLoadDfs.Add_Click({
    $form.Cursor = [System.Windows.Forms.Cursors]::WaitCursor
    try { Load-DfsTree -Path $txtDfsPath.Text }
    finally { $form.Cursor = [System.Windows.Forms.Cursors]::Default }
})

$btnBrowse.Add_Click({
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    $dialog.Description = "Choose a DFS folder or local folder"
    $dialog.ShowNewFolderButton = $false
    if (Test-Path -LiteralPath $txtDfsPath.Text) { $dialog.SelectedPath = $txtDfsPath.Text }

    if ($dialog.ShowDialog($form) -eq [System.Windows.Forms.DialogResult]::OK) {
        $txtDfsPath.Text = $dialog.SelectedPath
        $form.Cursor = [System.Windows.Forms.Cursors]::WaitCursor
        try { Load-DfsTree -Path $dialog.SelectedPath }
        finally { $form.Cursor = [System.Windows.Forms.Cursors]::Default }
    }
    $dialog.Dispose()
})

$btnRefreshDfs.Add_Click({
    if ($tree.SelectedNode -and $tree.SelectedNode.Tag) {
        Load-DfsTree -Path ([string]$tree.SelectedNode.Tag)
    }
    elseif ($txtDfsPath.Text) {
        Load-DfsTree -Path $txtDfsPath.Text
    }
})

$tree.Add_BeforeExpand({
    param($sender, $e)
    $node = $e.Node
    if ($node.Nodes.Count -eq 1 -and $node.Nodes[0].Text -eq "Loading…") {
        $node.Nodes.Clear()
        $form.Cursor = [System.Windows.Forms.Cursors]::WaitCursor
        try { Add-DirectoryPlaceholder -Node $node }
        finally { $form.Cursor = [System.Windows.Forms.Cursors]::Default }
    }
})

$tree.Add_AfterSelect({
    param($sender, $e)
    if ($e.Node -and $e.Node.Tag) {
        Load-Permissions -Path ([string]$e.Node.Tag)
    }
})

$grid.Add_CellClick({
    param($sender, $e)
    if ($e.RowIndex -ge 0) {
        $identity = $grid.Rows[$e.RowIndex].Tag
        if ($identity) { Show-GroupMembersForIdentity -Identity ([string]$identity) }
    }
})

$btnCopyFullReport.Add_Click({ Copy-FullExplorerReport })

$btnSearch.Add_Click({ Search-ADGroups -SearchTerm $txtADSearch.Text -Deep $false })
$btnDeepSearch.Add_Click({ Search-ADGroups -SearchTerm $txtADSearch.Text -Deep $true })
$btnLoadAllGroups.Add_Click({ Load-AllGroups })

$btnCopyAll.Add_Click({
    Copy-GroupsToClipboard -GroupsToCopy @($script:currentGroupList) -CopyType "all"
})

$btnCopySelected.Add_Click({
    if ($groupList.SelectedItems.Count -eq 0) {
        [System.Windows.Forms.MessageBox]::Show(
            $form,
            "Select one or more groups first. Use Ctrl-click or Shift-click for multiple selections.",
            "Nothing selected",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Information
        ) | Out-Null
        return
    }

    $selectedGroups = New-Object System.Collections.Generic.List[object]
    foreach ($selectedItem in $groupList.SelectedItems) {
        $display = [string]$selectedItem
        if ($script:allGroupsCache.ContainsKey($display)) {
            $selectedGroups.Add($script:allGroupsCache[$display])
        }
    }
    Copy-GroupsToClipboard -GroupsToCopy @($selectedGroups) -CopyType "selected"
})

$btnFilterAP.Add_Click({ Search-ADGroups -SearchTerm "AP" -Deep $true })
$btnFilterAR.Add_Click({ Search-ADGroups -SearchTerm "AR" -Deep $true })
$btnFilterGL.Add_Click({ Search-ADGroups -SearchTerm "GL" -Deep $true })
$btnFilterFinance.Add_Click({ Search-ADGroups -SearchTerm "Finance" -Deep $true })
$btnFilterOps.Add_Click({ Search-ADGroups -SearchTerm "Operations" -Deep $true })

$groupList.Add_SelectedIndexChanged({
    if ($groupList.SelectedItems.Count -eq 1) {
        $display = [string]$groupList.SelectedItem
        if ($script:allGroupsCache.ContainsKey($display)) {
            Show-GroupDetails -Group $script:allGroupsCache[$display]
        }
    }
    elseif ($groupList.SelectedItems.Count -gt 1) {
        Set-Status "$($groupList.SelectedItems.Count) groups selected. Use Copy Selected to copy them."
    }
})

$btnCopyPathAD.Add_Click({
    $path = $lblDecodedPathAD.Text -replace '^Decoded DFS path:\s*', ''
    if ($path -and $path -ne "—") {
        try {
            [System.Windows.Forms.Clipboard]::SetText($path)
            Set-Status "Copied path to clipboard."
        }
        catch { Set-Status "Clipboard error: $($_.Exception.Message)" }
    }
})

$btnNavigateToPath.Add_Click({
    $path = $lblDecodedPathAD.Text -replace '^Decoded DFS path:\s*', ''
    if (-not $path -or $path -eq "—") { return }

    if (Test-Path -LiteralPath $path) {
        $txtDfsPath.Text = $path
        $tabControl.SelectedTab = $tabDFS
        $form.Cursor = [System.Windows.Forms.Cursors]::WaitCursor
        try { Load-DfsTree -Path $path }
        finally { $form.Cursor = [System.Windows.Forms.Cursors]::Default }
    }
    else {
        Set-Status "Decoded path is not accessible: $path"
    }
})

$txtADSearch.Add_KeyDown({
    param($sender, $e)
    if ($e.KeyCode -eq [System.Windows.Forms.Keys]::Enter) {
        $e.SuppressKeyPress = $true
        Search-ADGroups -SearchTerm $txtADSearch.Text -Deep $false
    }
})

$txtDfsPath.Add_KeyDown({
    param($sender, $e)
    if ($e.KeyCode -eq [System.Windows.Forms.Keys]::Enter) {
        $e.SuppressKeyPress = $true
        Load-DfsTree -Path $txtDfsPath.Text
    }
})

$themePicker.Add_SelectedIndexChanged({
    if ($themePicker.SelectedItem) { Set-ExplorerTheme -Name ([string]$themePicker.SelectedItem) }
})

function Update-ResponsiveLayout {
    if (-not $form.IsHandleCreated) { return }

    # Keep the DFS tree wide and leave enough room for the permissions grid.
    $dfsWidth = $tabDFS.ClientSize.Width
    if ($dfsWidth -gt 0) {
        $target = [int]($dfsWidth * 0.42)
        $target = [Math]::Max($dfsSplit.Panel1MinSize, [Math]::Min($target, $dfsWidth - $dfsSplit.Panel2MinSize - $dfsSplit.SplitterWidth))
        if ($target -gt 0 -and $dfsSplit.SplitterDistance -ne $target) { $dfsSplit.SplitterDistance = $target }
    }

    $leftWidth = $dfsSplit.Panel1.ClientSize.Width
    $leftHeight = $dfsSplit.Panel1.ClientSize.Height
    if ($leftWidth -gt 0) {
        $txtDfsPath.Width = [Math]::Max(120, $leftWidth - 112)
        $btnLoadDfs.Location = New-Object System.Drawing.Point(($leftWidth - 88), 38)
        $tree.Width = [Math]::Max(180, $leftWidth - 24)
        $tree.Height = [Math]::Max(220, $leftHeight - 174)
    }

    $rightWidth = $dfsSplit.Panel2.ClientSize.Width
    $rightHeight = $dfsSplit.Panel2.ClientSize.Height
    if ($rightWidth -gt 0 -and $rightHeight -gt 0) {
        $contentWidth = [Math]::Max(250, $rightWidth - 24)
        $btnCopyFullReport.Location = New-Object System.Drawing.Point([Math]::Max(410, $rightWidth - 157), 8)
        $grid.Width = $contentWidth
        $grid.Height = [Math]::Max(170, [int]($rightHeight * 0.43))
        $membersTop = $grid.Bottom + 18
        $membersTitle.Top = $membersTop
        $lblSelectedGroup.Top = $membersTop + 25
        $memberList.Top = $membersTop + 52
        $memberList.Width = $contentWidth
        $memberList.Height = [Math]::Max(100, $rightHeight - $memberList.Top - 12)
        $permHint.Width = $contentWidth
    }

    $adWidth = $tabAD.ClientSize.Width
    if ($adWidth -gt 0) {
        $adTarget = [int]($adWidth * 0.40)
        $adTarget = [Math]::Max($adSplit.Panel1MinSize, [Math]::Min($adTarget, $adWidth - $adSplit.Panel2MinSize - $adSplit.SplitterWidth))
        if ($adTarget -gt 0 -and $adSplit.SplitterDistance -ne $adTarget) { $adSplit.SplitterDistance = $adTarget }
    }
}

$form.Add_Shown({
    Update-ResponsiveLayout
})

$form.Add_SizeChanged({
    if ($form.WindowState -ne [System.Windows.Forms.FormWindowState]::Minimized) {
        Update-ResponsiveLayout
    }
})

$dfsSplit.Add_SizeChanged({ Update-ResponsiveLayout })
$adSplit.Add_SizeChanged({ Update-ResponsiveLayout })

$form.Add_FormClosed({
    $form.Dispose()
})

# ---------------- RUN ----------------
Set-ExplorerTheme -Name 'Midnight'
[void]$form.ShowDialog()
