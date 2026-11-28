# Requires Windows PowerShell 5.1. No Python installation needed.
# SPDX-License-Identifier: GPL-2.0-only
[CmdletBinding()]
param([string]$Inspect, [switch]$SelfTest)
Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'
$script:Root = $PSScriptRoot
$script:Engine = Join-Path $script:Root 'openttd.exe'
$script:Inspector = Join-Path $script:Root 'save-inspect.exe'
$script:Utf8 = New-Object System.Text.UTF8Encoding($false)
$script:ExpectedEngineHash = 'F3394FE38C3B2C9809A1C44A9FD18E9A35948C3CB5DACCA3CBAECB81548403E4'

function Assert-CompatibleEngine {
    if (-not [IO.File]::Exists($script:Engine)) { throw 'Extract this utility into the Map-Utility folder containing the native-landscape v0.6 openttd.exe.' }
    $actual = (Get-FileHash -LiteralPath $script:Engine -Algorithm SHA256).Hash
    if ($actual -ne $script:ExpectedEngineHash) { throw 'This launcher requires the native-landscape v0.6 patched openttd.exe. Stock OpenTTD and earlier builds are not supported by this launcher.' }
}

function Quote-NativeArgument([string]$Value) {
    # Windows CRT argument quoting: preserve spaces, quotes and trailing slashes.
    $s = [regex]::Replace($Value, '(\\*)"', '$1$1\"')
    $s = [regex]::Replace($s, '(\\+)$', '$1$1')
    return '"' + $s + '"'
}
function Start-UtilityProcess([string]$Exe, [string[]]$Arguments, [string]$Directory, [hashtable]$Environment=@{}) {
    $info = New-Object System.Diagnostics.ProcessStartInfo
    $info.FileName = $Exe
    $info.Arguments = (($Arguments | ForEach-Object { Quote-NativeArgument $_ }) -join ' ')
    $info.WorkingDirectory = $Directory
    foreach($key in $Environment.Keys){$info.EnvironmentVariables[$key]=[string]$Environment[$key]}
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    $process = New-Object System.Diagnostics.Process
    $process.StartInfo = $info
    if (-not $process.Start()) { throw 'Could not start the utility process.' }
    return @{ Process = $process; Out = $process.StandardOutput.ReadToEndAsync(); Err = $process.StandardError.ReadToEndAsync(); Started = [DateTime]::UtcNow }
}
function Complete-UtilityProcess($Run) {
    $Run.Process.WaitForExit()
    $result = @{ ExitCode = $Run.Process.ExitCode; Output = $Run.Out.GetAwaiter().GetResult(); Error = $Run.Err.GetAwaiter().GetResult() }
    $Run.Process.Dispose()
    return $result
}
function Get-Enlargements($Metadata) {
    $w = [long]$Metadata.width; $h = [long]$Metadata.height
    $options = @(
        @{ Width = 2 * $w; Height = 2 * $h; Name = 'Double both dimensions' },
        @{ Width = 2 * $w; Height = $h; Name = 'Double width only' },
        @{ Width = $w; Height = 2 * $h; Name = 'Double height only' }
    )
    foreach ($o in $options) {
        # Limit proposals to 8192 x 8192 tiles or smaller on either axis.
        if ($o.Width -gt 8192 -or $o.Height -gt 8192 -or $o.Width * $o.Height -gt 67108864) { continue }
        $o.AddedTiles = $o.Width * $o.Height - $w * $h
        $o.Towns = [Math]::Min(2000, [Math]::Round([double]$Metadata.towns * $o.AddedTiles / ($w * $h)))
        $o.Industries = [Math]::Min(10000, [Math]::Round([double]$Metadata.industries * $o.AddedTiles / ($w * $h)))
        $factor = ($o.Width * $o.Height) / ($w * $h)
        $o.Label = '{0} x {1} - {2} ({3}x total area)' -f $o.Width, $o.Height, $o.Name, $factor
        $o
    }
}
function Get-WaterProposal($Metadata, $Choice) {
    if (-not $Metadata.water.available) { return @{ Available=$false; Target=0; Sea=0; Lakes=0; Percent=0 } }
    $p=$Metadata.water
    $interior=([long]$Choice.Width-2)*([long]$Choice.Height-2)
    $oldW=[long]$Metadata.width-1; $oldH=[long]$Metadata.height-1
    if($Choice.Width -eq $Metadata.width){$oldW--};if($Choice.Height -eq $Metadata.height){$oldH--}
    $added=$interior-$oldW*$oldH
    $protectedW=[Math]::Min($Choice.Width-2,$Metadata.width+16)
    $protectedH=[Math]::Min($Choice.Height-2,$Metadata.height+16)
    $available=$interior-$protectedW*$protectedH
    $target=[long][Math]::Min([Math]::Round([double]$p.natural_tiles/[Math]::Max(1,[double]$p.playable_tiles)*$added),[Math]::Floor($available*0.9))
    $share=0.5
    if (($p.sea+$p.lakes) -gt 0) { $share=[double]$p.sea/($p.sea+$p.lakes) }
    $share=[Math]::Max(0.2,[Math]::Min(0.8,$share))
    return @{ Available=$true; Target=$target; Sea=[long][Math]::Round($target*$share); Lakes=$target-[long][Math]::Round($target*$share); Percent=[double]$p.natural_percent }
}
function Set-OriginalCorner($Choice,$Metadata,[string]$Corner) {
    if ($Corner -notin @('upper-left','upper-right','lower-left','lower-right')) { throw 'Invalid original-map corner.' }
    $Choice.Corner=$Corner
    $Choice.OffsetX=0; $Choice.OffsetY=0
    if ($Corner -in @('upper-right','lower-right')) { $Choice.OffsetX=$Choice.Width-$Metadata.width }
    if ($Corner -in @('lower-left','lower-right')) { $Choice.OffsetY=$Choice.Height-$Metadata.height }
}
function Get-ExpansionCommand($Choice) {
    $cmd='expand_native {0} {1} expanded {2}' -f $Choice.Width,$Choice.Height,$Choice.Corner
    if(-not $Choice.Water){$cmd+=' dry'}
    if(-not $Choice.Terrain){$cmd+=' flat'}
    if(-not $Choice.Trees){$cmd+=' no-trees'}
    return $cmd
}
function Start-NativeDonor([string]$Job) {
    $plan=Get-Content -Raw -LiteralPath (Join-Path $Job 'native-plan.json') | ConvertFrom-Json
    Write-EngineStage $Job 'native' 'native_dump'
    return Start-UtilityProcess $script:Engine @('-x','-c',(Join-Path $Job 'native.cfg'),'-g','-G',([string]$plan.seed),'-v','null:ticks=8','-s','null','-m','null') $Job @{OPENTTD_NATIVE_DONOR='1'}
}
function Get-PopulationCommand($Metadata,$Choice) {
    return 'populate_expansion {0} {1} {2} {3} populated {4} {5}' -f $Metadata.width,$Metadata.height,$Choice.Towns,$Choice.Industries,$Choice.OffsetX,$Choice.OffsetY
}
function Write-EngineStage([string]$Job, [string]$Stage, [string]$Command) {
    $scripts = Join-Path $Job 'scripts'
    [void][IO.Directory]::CreateDirectory($scripts)
    $log = (Join-Path $Job ($Stage + '-console.log')).Replace('\', '/')
    # Generated paths cannot contain a quote or a line break on Windows.
    if ($log -match '["\r\n]') { throw 'Unsupported working-folder path.' }
    $text = 'script "' + $log + '"' + "`nmap_report`n" + $Command + "`nmap_report`nexit`n"
    [IO.File]::WriteAllText((Join-Path $scripts 'game_start.scr'), $text, $script:Utf8)
}
function Start-EngineStage([string]$Job, [string]$Save, [string]$Stage, [string]$Command) {
    # -c redirects the engine personal/content_download directory to the job.
    # Stage downloaded NewGRFs at that actual search location.
    $downloads = Join-Path $script:Root 'content_download/newgrf'
    if ([IO.Directory]::Exists($downloads)) {
        $target = Join-Path $Job 'content_download/newgrf'
        [void][IO.Directory]::CreateDirectory($target)
        Get-ChildItem -LiteralPath $downloads -Force | ForEach-Object {
            Copy-Item -LiteralPath $_.FullName -Destination $target -Recurse -Force
        }
    }
    Write-EngineStage $Job $Stage $Command
    return Start-UtilityProcess $script:Engine @('-x', '-d', 'grf=1,misc=3', '-c', (Join-Path $Job 'engine.cfg'), '-g', $Save, '-v', 'null:ticks=8', '-s', 'null', '-m', 'null') $Job
}
function Get-ConsoleStageLog([string]$Job,[string]$Stage) {
 $path=Join-Path $Job ($Stage+'-console.log')
 if([IO.File]::Exists($path)){return [IO.File]::ReadAllText($path)}
 return ''
}
function Get-StageFailure($Result,[string]$Console,[string]$Job) {
    $missing=@(($Result.Error -split '[\r\n]+') | Where-Object { $_ -match 'NewGRF .*not found; checksum' } | Select-Object -First 8)
    if($missing.Count) { return "Required NewGRFs were not found or do not match the save:`r`n"+($missing -join "`r`n")+"`r`nLogs: $Job" }
    if(-not $Console){$Console=$Result.Error}
    $reason=@(($Console -split '[\r\n]+') | Where-Object { $_ -match 'unresolved|Missing|refused|cannot|failed|unsupported|not supported|required|requires|invalid|warning' } | Select-Object -First 4)
    return "Expansion did not complete.`r`n"+($reason -join "`r`n")+"`r`nDetails: $Job\expand-process.log"
}
function Publish-Result([string]$Source, [string]$Destination) {
    # CreateNew makes overwrite protection atomic, including a late file race.
    $inputStream = [IO.File]::OpenRead($Source)
    $outputStream = $null
    try {
        $outputStream = New-Object IO.FileStream($Destination, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::None)
        $inputStream.CopyTo($outputStream)
        $outputStream.Flush($true)
    } catch {
        if ($null -ne $outputStream) { $outputStream.Dispose(); $outputStream = $null; [IO.File]::Delete($Destination) }
        throw
    } finally {
        if ($null -ne $outputStream) { $outputStream.Dispose() }
        $inputStream.Dispose()
    }
}
if ($SelfTest) {
    if ((Quote-NativeArgument 'C:\folder with spaces\save.sav') -ne '"C:\folder with spaces\save.sav"') { throw 'Argument quoting failed.' }
    if ((Quote-NativeArgument 'C:\folder\') -ne '"C:\folder\\"') { throw 'Trailing-slash quoting failed.' }
    $o = @(Get-Enlargements @{ width = 1024; height = 1024; towns = 338; industries = 1705 })
    if ($o.Count -ne 3 -or $o[0].Width -ne 2048 -or $o[0].Towns -ne 1014 -or $o[0].Industries -ne 5115) { throw 'Density proposal failed.' }
    if (@(Get-Enlargements @{ width = 8192; height = 8192; towns = 1; industries = 1 }).Count -ne 0) { throw 'Map limit failed.' }
    $large = @(Get-Enlargements @{ width = 4096; height = 4096; towns = 1; industries = 1 })
    if ($large.Count -ne 3 -or $large[0].Width -ne 8192 -or $large[0].Height -ne 8192) { throw '8192 proposal failed.' }
    if (@(Get-Enlargements @{ width = 8192; height = 4096; towns = 1; industries = 1 }).Count -ne 1) { throw 'Axis limit failed.' }
    'Launcher self-test passed.'
    exit 0
}
if ($Inspect) {
    $r = Complete-UtilityProcess (Start-UtilityProcess $script:Inspector @([IO.Path]::GetFullPath($Inspect)) $script:Root)
    if ($r.ExitCode -ne 0) { throw $r.Error }
    $r.Output
    exit 0
}
if ($env:OS -ne 'Windows_NT') { throw 'The graphical launcher requires Windows.' }
. (Join-Path $PSScriptRoot 'Expand-Save.Gui.ps1')
