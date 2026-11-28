Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[Windows.Forms.Application]::EnableVisualStyles()

$script:Metadata = $null; $script:Options = @(); $script:Run = $null; $script:State = ''; $script:Job = ''; $script:Source = ''; $script:Destination = ''; $script:SourceHash = ''; $script:Choice = $null
$form = New-Object Windows.Forms.Form
$form.Text = 'OpenTTD Save Map Utility 0.6'
$form.ClientSize = New-Object Drawing.Size(760, ([Math]::Min(840,[Windows.Forms.Screen]::PrimaryScreen.WorkingArea.Height-90)))
$form.AutoScroll=$true
$form.AutoScrollMinSize=New-Object Drawing.Size(740,870)
$form.FormBorderStyle = 'FixedDialog'; $form.MaximizeBox = $false
$form.StartPosition = 'CenterScreen'
$form.Font = New-Object Drawing.Font('Segoe UI', 10)
function Add-Label([string]$Text, [int]$X, [int]$Y, [int]$W, [int]$H) {
    $control = New-Object Windows.Forms.Label
    $control.Text = $Text; $control.SetBounds($X, $Y, $W, $H); $form.Controls.Add($control)
    return $control
}
$title = Add-Label 'Enlarge an existing save' 22 18 710 32
$title.Font = New-Object Drawing.Font('Segoe UI', 17, [Drawing.FontStyle]::Bold)
[void](Add-Label 'Choose a save, review the added land, then create a separate copy.' 24 58 710 28)
$pathBox = New-Object Windows.Forms.TextBox
$pathBox.ReadOnly = $true; $pathBox.SetBounds(24, 98, 586, 28); $form.Controls.Add($pathBox)
$browse = New-Object Windows.Forms.Button
$browse.Text = 'Choose save...'; $browse.SetBounds(622, 96, 115, 32); $form.Controls.Add($browse)
$summary = Add-Label 'No save selected.' 24 140 712 54
$waterSummary=Add-Label 'Water analysis will appear after choosing a save.' 24 194 712 54
[void](Add-Label 'Proposed enlargement' 24 250 710 24)
$sizes = New-Object Windows.Forms.ComboBox
$sizes.DropDownStyle = 'DropDownList'; $sizes.SetBounds(24, 280, 712, 32); $sizes.Enabled = $false; $form.Controls.Add($sizes)
$detail = Add-Label '' 24 322 712 44
$water = New-Object Windows.Forms.CheckBox
$water.Text='Native water, lakes and rivers'; $water.Checked=$true
$water.SetBounds(24,370,710,30);$form.Controls.Add($water)
$waterEstimate=Add-Label '' 24 406 712 48
[void](Add-Label 'Original map corner' 24 466 390 24)
$corner=New-Object Windows.Forms.ComboBox
$corner.DropDownStyle='DropDownList';$corner.SetBounds(24,494,390,32)
[void]$corner.Items.AddRange(@('Upper left','Upper right','Lower left','Lower right'));$corner.SelectedIndex=0;$form.Controls.Add($corner)
$cornerNames=@('upper-left','upper-right','lower-left','lower-right')
$preview=New-Object Windows.Forms.Panel
$preview.SetBounds(460,466,274,174);$preview.BackColor=[Drawing.Color]::White;$form.Controls.Add($preview)
$preview.Add_Paint({param($sender,$e)
    $e.Graphics.Clear([Drawing.Color]::FromArgb(217,234,211))
    if($null -eq $script:Metadata -or $sizes.SelectedIndex -lt 0){return}
    $o=$script:Options[$sizes.SelectedIndex];$w=[int](250*$script:Metadata.width/$o.Width);$h=[int](130*$script:Metadata.height/$o.Height)
    $x=12;$y=12
    if($corner.SelectedIndex -in @(1,3)){$x=262-$w}
    if($corner.SelectedIndex -in @(2,3)){$y=142-$h}
    $e.Graphics.FillRectangle([Drawing.Brushes]::SteelBlue,$x,$y,$w,$h)
    $e.Graphics.DrawString('Original map',$form.Font,[Drawing.Brushes]::White,[single]($x+4),[single]($y+4))
    $e.Graphics.DrawString('Grid preview: green = added space',$form.Font,[Drawing.Brushes]::Black,[single]8,[single]150)
})
$corner.Add_SelectedIndexChanged({$preview.Invalidate()})
$terrain = New-Object Windows.Forms.CheckBox
$terrain.Text='Native terrain';$terrain.Checked=$true;$terrain.SetBounds(24,654,350,30);$form.Controls.Add($terrain)
$trees = New-Object Windows.Forms.CheckBox
$trees.Text='Native trees and woodland';$trees.Checked=$true;$trees.SetBounds(384,654,350,30);$form.Controls.Add($trees)
$populate = New-Object Windows.Forms.CheckBox
$populate.Text = 'Populate new land with towns and industries'; $populate.Checked = $true
$populate.SetBounds(24, 540, 420, 30); $form.Controls.Add($populate)
[void](Add-Label 'New towns' 24 582 120 24)
$towns = New-Object Windows.Forms.NumericUpDown
$towns.Minimum = 0; $towns.Maximum = 2000; $towns.SetBounds(160, 577, 120, 30); $form.Controls.Add($towns)
[void](Add-Label 'New industries' 24 622 140 24)
$industries = New-Object Windows.Forms.NumericUpDown
$industries.Minimum = 0; $industries.Maximum = 10000; $industries.SetBounds(160, 617, 120, 30); $form.Controls.Add($industries)
$hint = Add-Label 'Population uses dry land and normal placement rules. Actual additions may be lower.' 24 692 710 32
$create = New-Object Windows.Forms.Button
$create.Text = 'Create enlarged save...'; $create.SetBounds(24, 738, 235, 38); $create.Enabled = $false; $form.Controls.Add($create)
$cancel = New-Object Windows.Forms.Button
$cancel.Text = 'Cancel'; $cancel.SetBounds(274, 738, 110, 38); $cancel.Enabled = $false; $form.Controls.Add($cancel)
$open = New-Object Windows.Forms.Button
$open.Text = 'Open output folder'; $open.SetBounds(500, 738, 236, 38); $open.Enabled = $false; $form.Controls.Add($open)
$status = Add-Label 'Native landscape generation; new town populations follow the original towns.' 24 794 712 64
$timer = New-Object Windows.Forms.Timer
$timer.Interval = 250

function Set-Busy([bool]$Busy) {
    $browse.Enabled = -not $Busy
    $sizes.Enabled = (-not $Busy -and $null -ne $script:Metadata -and $sizes.Items.Count -gt 0)
    $create.Enabled = $sizes.Enabled
    $terrain.Enabled = -not $Busy
    $trees.Enabled = -not $Busy
    $populate.Enabled = -not $Busy
    $corner.Enabled = -not $Busy
    $water.Enabled = -not $Busy
    $towns.Enabled = (-not $Busy -and $populate.Checked)
    $industries.Enabled = $towns.Enabled
    $cancel.Enabled = $Busy
}
function Show-UtilityError([string]$Text) {
    $message=$Text
    if ($script:Job -and [IO.Directory]::Exists($script:Job)) {
        [IO.File]::WriteAllText((Join-Path $script:Job 'error-report.txt'),$Text,$script:Utf8)
        if ($message.Length -gt 1800) { $message=$message.Substring(0,1800)+"`r`nFull details: "+(Join-Path $script:Job 'error-report.txt') }
    }
    $status.Text = $message
    [void][Windows.Forms.MessageBox]::Show($form, $message, 'Map utility', 'OK', 'Error')
}
function Finish-Job([bool]$Success, [string]$Message) {
    $timer.Stop(); $script:Run = $null; $script:State = ''
    Set-Busy $false
    $status.Text = $Message
    $open.Enabled = $Success
    if ($Success) { [void][Windows.Forms.MessageBox]::Show($form, $Message, 'Enlarged save created', 'OK', 'Information') }
}
function Update-WaterEstimate {
 $waterEstimate.Text='Native generation uses the save''s stored landscape settings, with native sea level guided by existing water coverage. Towns target the original population distribution.'
}
$water.Add_CheckedChanged({Update-WaterEstimate})
$sizes.Add_SelectedIndexChanged({
    if ($sizes.SelectedIndex -lt 0) { return }
    $o = $script:Options[$sizes.SelectedIndex]
    Update-WaterEstimate
    $preview.Invalidate()
    $towns.Value = [decimal]$o.Towns; $industries.Value = [decimal]$o.Industries
    $detail.Text = ('Adds {0:N0} tiles. New map tile data alone: {1:N0} MiB; game memory will be higher.' -f $o.AddedTiles, ($o.Width * $o.Height * 12 / 1MB))
})
$populate.Add_CheckedChanged({ $towns.Enabled = $populate.Checked; $industries.Enabled = $populate.Checked })
$browse.Add_Click({
    try {
        $dialog = New-Object Windows.Forms.OpenFileDialog
        $dialog.Title = 'Choose an OpenTTD or JGRPP save'; $dialog.Filter = 'OpenTTD saves (*.sav)|*.sav'; $dialog.CheckFileExists = $true
        if ($dialog.ShowDialog($form) -ne 'OK') { return }
        $script:Source = $dialog.FileName; $pathBox.Text = $script:Source
        $script:Metadata = $null; $sizes.Items.Clear(); $open.Enabled = $false
        $summary.Text = 'Reading map dimensions and population counts...'
        $status.Text = 'Inspecting the selected save. No changes are being made.'
        Set-Busy $true
        $script:Run = Start-UtilityProcess $script:Inspector @($script:Source) $script:Root
        $script:State = 'inspect'; $timer.Start()
    } catch { Set-Busy $false; Show-UtilityError $_.Exception.Message }
})
$create.Add_Click({
    try {
        Assert-CompatibleEngine
        $script:Choice = $script:Options[$sizes.SelectedIndex].Clone()
        Set-OriginalCorner $script:Choice $script:Metadata $cornerNames[$corner.SelectedIndex]
        $script:Choice.Water=$water.Checked
        $script:Choice.Terrain=$terrain.Checked
        $script:Choice.Trees=$trees.Checked
        $script:Choice.WaterProposal=Get-WaterProposal $script:Metadata $script:Choice
        $script:Choice.Populate = ($populate.Checked -and ($towns.Value + $industries.Value -gt 0))
        $script:Choice.Towns = [int]$towns.Value; $script:Choice.Industries = [int]$industries.Value
        $dialog = New-Object Windows.Forms.SaveFileDialog
        $dialog.Title = 'Choose a new output save'; $dialog.Filter = 'OpenTTD saves (*.sav)|*.sav'; $dialog.DefaultExt = 'sav'; $dialog.AddExtension = $true
        $dialog.InitialDirectory = [IO.Path]::GetDirectoryName($script:Source)
        $dialog.FileName = [IO.Path]::GetFileNameWithoutExtension($script:Source) + '-' + $script:Choice.Width + 'x' + $script:Choice.Height + '-' + $script:Choice.Corner + '-native' + $(if($script:Choice.Water){'-water'}else{'-land'}) + '.sav'
        $dialog.OverwritePrompt = $false
        if ($dialog.ShowDialog($form) -ne 'OK') { return }
        $script:Destination = $dialog.FileName
        if ([IO.File]::Exists($script:Destination)) { throw 'That file already exists. Choose a new output filename.' }
        $script:Job = Join-Path (Join-Path $env:LOCALAPPDATA 'OpenTTD-Map-Utility\jobs') ([guid]::NewGuid().ToString('N'))
        [void][IO.Directory]::CreateDirectory($script:Job)
        [IO.File]::WriteAllText((Join-Path $script:Job 'request.json'), (@{ Source = $script:Source; Destination = $script:Destination; Original = $script:Metadata; Enlargement = $script:Choice } | ConvertTo-Json -Depth 5), $script:Utf8)
        [IO.File]::Copy($script:Source, (Join-Path $script:Job 'input.sav'), $false)
        # Reinspect the immutable job copy: a selected save may have changed since browsing.
        $script:SourceHash = (Get-FileHash -LiteralPath (Join-Path $script:Job 'input.sav') -Algorithm SHA256).Hash
        [IO.File]::WriteAllText((Join-Path $script:Job 'engine.cfg'), "[gui]`nautosave_on_exit = false`nthreaded_saves = false`n[misc]`nsavegame_format = zlib`n", $script:Utf8)
        $open.Enabled = $false; Set-Busy $true
        $script:Run = Start-UtilityProcess $script:Inspector @((Join-Path $script:Job 'input.sav')) $script:Root
        $script:State = 'preflight'; $status.Text = 'Checking the saved input copy...'; $timer.Start()
    } catch { Set-Busy $false; Show-UtilityError $_.Exception.Message }
})
$timer.Add_Tick({
    try {
        if ($null -eq $script:Run) { return }
        if (-not $script:Run.Process.HasExited) {
            if (([DateTime]::UtcNow - $script:Run.Started).TotalMinutes -gt 30) {
                $script:Run.Process.Kill()
                throw 'The engine did not finish within thirty minutes. Your original save is unchanged. Check that all required NewGRFs are available. Job logs: ' + $script:Job
            }
            return
        }
        $result = Complete-UtilityProcess $script:Run
        $script:Run = $null
        if ($script:State -ne 'inspect' -and $script:Job) {
            [IO.File]::WriteAllText((Join-Path $script:Job ($script:State + '-process.log')), ($result.Output + "`n" + $result.Error), $script:Utf8)
        }
        if ($result.ExitCode -ne 0) { throw ('The process failed: ' + $result.Error.Trim()) }
        if ($script:State -eq 'inspect') {
            $script:Metadata = $result.Output | ConvertFrom-Json
            $script:Options = @(Get-Enlargements $script:Metadata)
            if($script:Metadata.water.available){
                $p=$script:Metadata.water
                $waterSummary.Text=('Open water: {0:N2}% natural coverage. Sea {1:N0}; enclosed water {2:N0}; rivers {3:N0}; canals {4:N0}.' -f $p.natural_percent,$p.sea,$p.lakes,$p.rivers,$p.canals)
            }else{$waterSummary.Text='Water analysis unavailable; native generation can still add water.'}
            $summary.Text = ('Current map: {0} x {1} tiles. Towns: {2:N0}. Industries: {3:N0}.' -f $script:Metadata.width, $script:Metadata.height, $script:Metadata.towns, $script:Metadata.industries)
            foreach ($o in $script:Options) { [void]$sizes.Items.Add($o.Label) }
            if ($sizes.Items.Count -gt 0) { $sizes.SelectedIndex = 0; Finish-Job $false 'Choose an enlargement and adjust the added population if desired.' }
            else { Finish-Job $false 'No larger proposal fits this launcher version: maximum 8192 x 8192 tiles.' }
            return
        }
        if ($script:State -eq 'preflight') {
            $m = $result.Output | ConvertFrom-Json
            if ($m.width -ne $script:Metadata.width -or $m.height -ne $script:Metadata.height -or $m.towns -ne $script:Metadata.towns -or $m.industries -ne $script:Metadata.industries) { throw 'The selected save changed after inspection. Choose it again to update the proposal.' }
            $cmd='native_plan {0} {1}' -f $script:Choice.Width,$script:Choice.Height
            $script:Run=Start-EngineStage $script:Job (Join-Path $script:Job 'input.sav') 'plan' $cmd
            $script:State='plan';$status.Text='Reading native generation settings and town population targets...'
            return
        }
        if($script:State -eq 'plan'){
            if(-not [IO.File]::Exists((Join-Path $script:Job 'native-plan.json'))){throw (Get-StageFailure $result (Get-ConsoleStageLog $script:Job $script:State) $script:Job)}
            $plan=Get-Content -Raw -LiteralPath (Join-Path $script:Job 'native-plan.json') | ConvertFrom-Json
            $script:Run=Start-NativeDonor $script:Job;$script:State='native'
            $status.Text=('Generating native terrain, water and trees. Original town median: {0:N0}; upper tenth: {1:N0} residents.' -f $plan.population_median,$plan.population_p90)
            return
        }
        if($script:State -eq 'native'){
            if(-not [IO.File]::Exists((Join-Path $script:Job 'native.terrain'))){throw (Get-StageFailure $result (Get-ConsoleStageLog $script:Job $script:State) $script:Job)}
            $script:Run=Start-EngineStage $script:Job (Join-Path $script:Job 'input.sav') 'expand' (Get-ExpansionCommand $script:Choice)
            $script:State='expand';$status.Text='Combining the native landscape with the original map and blending the boundary...'
            return
        }
        $logPath = Join-Path $script:Job ($script:State + '-console.log')
        $log = if ([IO.File]::Exists($logPath)) { [IO.File]::ReadAllText($logPath) } else { '' }
        if ($script:State -eq 'expand') {
            $expanded = Join-Path $script:Job 'save\expanded.sav'
            if (-not [IO.File]::Exists($expanded) -or $log -notmatch 'Expanded copy exported') { throw (Get-StageFailure $result $log $script:Job) }
            if ($script:Choice.Populate) {
                $cmd = Get-PopulationCommand $script:Metadata $script:Choice
                $script:Run = Start-EngineStage $script:Job $expanded 'populate' $cmd
                $script:State = 'populate'; $status.Text = 'Adding towns and growing them toward the original population distribution...'
                return
            }
            $script:ResultSave = $expanded
        } elseif ($script:State -eq 'populate') {
            $script:ResultSave = Join-Path $script:Job 'save\populated.sav'
            if (-not [IO.File]::Exists($script:ResultSave) -or $log -notmatch 'Separate populated save written') { throw ('Population did not complete. No output was published. ' + $log + ' Logs: ' + $script:Job) }
            $matches=@([regex]::Matches($result.Error,'TOWN_MATCH town \d+ target (\d+) actual (\d+) city (?:true|false) matched (true|false)'))
            if(@($matches | Where-Object {$_.Groups[3].Value -eq 'false'}).Count -gt 0){throw ('Some new towns could not reach their population targets. No output was published. Try fewer towns. Details: '+$script:Job+'\populate-process.log')}
            $script:PopulationMessage = ([regex]::Match($log, 'Created [^\r\n]+')).Value
        } elseif ($script:State -eq 'verify') {
            $m = $result.Output | ConvertFrom-Json
            if ($m.width -ne $script:Choice.Width -or $m.height -ne $script:Choice.Height) { throw 'Output dimension verification failed. No output was published.' }
            $hash = (Get-FileHash -LiteralPath (Join-Path $script:Job 'input.sav') -Algorithm SHA256).Hash
            if ($hash -ne $script:SourceHash) { throw 'Input-copy verification failed. No output was published.' }
            Publish-Result $script:ResultSave $script:Destination
            $message = 'Created ' + $script:Destination + "`r`n" + $m.width + ' x ' + $m.height + ' tiles; ' + $m.towns + ' towns; ' + $m.industries + ' industries.'
            if ($script:Choice.Water -and $m.water.available){$message+="`r`n"+('Final natural open water: {0:N0} tiles ({1:N2}%).' -f $m.water.natural_tiles,$m.water.natural_percent)}
            if ($script:Choice.Populate) { $message += "`r`n" + $script:PopulationMessage }
            Finish-Job $true $message
            return
        }
        $script:Run = Start-UtilityProcess $script:Inspector @($script:ResultSave) $script:Root
        $script:State = 'verify'; $status.Text = 'Verifying the completed save before writing your chosen output...'
    } catch {
        $timer.Stop()
        if ($null -ne $script:Run) {
            try { if (-not $script:Run.Process.HasExited) { $script:Run.Process.Kill() }; [void](Complete-UtilityProcess $script:Run) } catch { }
        }
        $script:Run = $null; $script:State = ''; Set-Busy $false
        Show-UtilityError $_.Exception.Message
    }
})
$cancel.Add_Click({
    if ($null -ne $script:Run) {
        try { if (-not $script:Run.Process.HasExited) { $script:Run.Process.Kill() }; [void](Complete-UtilityProcess $script:Run) } catch { }
    }
    Finish-Job $false 'Cancelled. Your original save is unchanged; no output was published.'
})
$open.Add_Click({ if ($script:Destination) { [void][Diagnostics.Process]::Start('explorer.exe', ('/select,' + (Quote-NativeArgument $script:Destination))) } })
$form.Add_FormClosing({
    if ($null -ne $script:Run) {
        try { if (-not $script:Run.Process.HasExited) { $script:Run.Process.Kill() }; [void](Complete-UtilityProcess $script:Run) } catch { }
    }
    $timer.Stop()
})
try {
    if (-not [IO.File]::Exists($script:Inspector)) { throw 'save-inspect.exe is missing. Extract the complete utility package first.' }
    [void]$form.ShowDialog()
} catch { [void][Windows.Forms.MessageBox]::Show($_.Exception.Message, 'Map utility', 'OK', 'Error') }
finally { $timer.Dispose(); $form.Dispose() }
