$ErrorActionPreference='Stop'
$root=(Resolve-Path 'map-native-release').Path
$s=Get-Content -Raw (Join-Path $root 'Expand-Save.ps1')
Invoke-Expression ($s.Substring(0,$s.IndexOf('if ($SelfTest)')).Replace('$PSScriptRoot',("'"+$root+"'")))
$script:Engine=(Resolve-Path 'map-water-linux-build/openttd').Path
$script:Inspector=(Resolve-Path 'map-water-tests/save-inspect-large').Path
$job=Join-Path ([IO.Path]::GetTempPath()) ('OpenTTD native job with spaces '+[guid]::NewGuid().ToString())
[void][IO.Directory]::CreateDirectory($job)
$source=(Resolve-Path 'map-water-test-game/save/fixture.sav').Path
[IO.File]::Copy($source,(Join-Path $job 'input.sav'))
[IO.File]::WriteAllText((Join-Path $job 'engine.cfg'),"[gui]`nautosave_on_exit = false`nthreaded_saves = false`n[misc]`nsavegame_format = zlib`n",$script:Utf8)
# Native engine is outside the staged release folder: make the same graphics
# reachable from the isolated job, without changing the real package.
Copy-Item -Recurse (Join-Path $root 'baseset') (Join-Path $job 'baseset')
Copy-Item -Recurse (Join-Path $root 'lang') (Join-Path $job 'lang')
function Check-Stage($Result,$Name,$Expected){if($Result.ExitCode -ne 0){throw $Result.Error};$log=Get-ConsoleStageLog $job $Name;if($log -notmatch $Expected){throw (Get-StageFailure $Result $log $job)}}
$r=Complete-UtilityProcess (Start-EngineStage $job (Join-Path $job 'input.sav') 'plan' 'native_plan 256 256');Check-Stage $r 'plan' 'Native plan prepared'
$r=Complete-UtilityProcess (Start-NativeDonor $job);Check-Stage $r 'native' 'Native landscape exported'
$choice=@{Width=256;Height=256;Corner='lower-right';Water=$true;Terrain=$true;Trees=$true;Towns=2;Industries=0;OffsetX=128;OffsetY=128}
$r=Complete-UtilityProcess (Start-EngineStage $job (Join-Path $job 'input.sav') 'expand' (Get-ExpansionCommand $choice));Check-Stage $r 'expand' 'Expanded copy exported'
$expanded=Join-Path $job 'save/expanded.sav'
$r=Complete-UtilityProcess (Start-EngineStage $job $expanded 'populate' (Get-PopulationCommand @{width=128;height=128} $choice));Check-Stage $r 'populate' 'Separate populated save written'
$r=Complete-UtilityProcess (Start-UtilityProcess $script:Inspector @((Join-Path $job 'save/populated.sav')) $job)
if($r.ExitCode -ne 0){throw $r.Error};$m=$r.Output|ConvertFrom-Json;if($m.width -ne 256 -or $m.height -ne 256){throw 'Dimensions failed'}
if((Get-FileHash -LiteralPath $source).Hash -ne (Get-FileHash -LiteralPath (Join-Path $job 'input.sav')).Hash){throw 'Source copy changed'}
if($env:OPENTTD_NATIVE_DONOR){throw 'Donor environment leaked into parent'}
'Actual launcher plan/donor/combine/populate/inspect pipeline passed with spaces in job paths.'
