$ErrorActionPreference='Stop'
$root=(Resolve-Path 'map-native-release').Path
$s=Get-Content -Raw (Join-Path $root 'Expand-Save.ps1')
Invoke-Expression ($s.Substring(0,$s.IndexOf('if ($SelfTest)')).Replace('$PSScriptRoot',("'"+$root+"'")))
foreach($file in @('Expand-Save.ps1','Expand-Save.Gui.ps1')){$tokens=$null;$errors=$null;[void][Management.Automation.Language.Parser]::ParseFile((Join-Path $root $file),[ref]$tokens,[ref]$errors);if($errors.Count){throw $errors[0]}}
$m=@{width=4096;height=4096;towns=10;industries=10}
foreach($corner in @('upper-left','upper-right','lower-left','lower-right')){
 $o=@(Get-Enlargements $m)[0];Set-OriginalCorner $o $m $corner;$o.Water=$true;$o.Terrain=$true;$o.Trees=$true
 if((Get-ExpansionCommand $o) -ne "expand_native 8192 8192 expanded $corner"){throw 'Native command failed'}
 $o.Water=$false;$o.Terrain=$false;$o.Trees=$false
 if((Get-ExpansionCommand $o) -ne "expand_native 8192 8192 expanded $corner dry flat no-trees"){throw 'Disabled option command failed'}
}
$job=Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString());[void][IO.Directory]::CreateDirectory($job)
try{
 [IO.File]::WriteAllText((Join-Path $job 'native-plan.json'),'{"seed":1234}')
 function Start-UtilityProcess($Exe,$Arguments,$Directory,$Environment){
  if($Environment.OPENTTD_NATIVE_DONOR -ne '1' -or $Arguments -ccontains '-X' -or $Arguments -notcontains '-G' -or $Arguments -notcontains '1234' -or $Directory -ne $job){throw 'Donor invocation failed'}
  return 'mock'
 }
 if((Start-NativeDonor $job) -ne 'mock'){throw 'Native stage failed'}
 $script=Get-Content -Raw (Join-Path $job 'scripts/game_start.scr');if($script -notmatch 'native_dump'){throw 'Native dump script missing'}
}finally{Remove-Item -LiteralPath $job -Recurse -Force}
'Native launcher syntax, four-corner options, isolated donor environment and seed checks passed.'
