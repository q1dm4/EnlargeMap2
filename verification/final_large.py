from pathlib import Path
import shutil,subprocess,os,json
exec(Path('native-06-tests/large.py').read_text().split('import time,hashlib')[0])
shutil.copy('map-water-linux-build/openttd',root/'openttd-linux')
(root/'save/large-native.sav').unlink(missing_ok=True)
c,l=run('final-combine','expand_native 8192 8192 large-native lower-right',root/'input.sav');assert 'Expanded copy exported' in c
c,l=run('final-reload','map_report 8064 8064',root/'save/large-native.sav');assert 'Map 8192x8192' in c
stock=Path('native-06-checkpoint/official/openttd-jgrpp-0.73.0-linux-dedicated-amd64/openttd').resolve()
(root/'scripts/game_start.scr').write_text('save official-large\nexit\n')
p=subprocess.run([str(stock),'-X','-x','-c',str(root/'engine.cfg'),'-g',str(root/'save/large-native.sav'),'-v','null:ticks=8','-s','null','-m','null'],cwd=root,capture_output=True,text=True,timeout=300)
(root/'official-large.process.log').write_text(p.stdout+p.stderr);assert p.returncode==0 and (root/'save/official-large.sav').exists(),p.stderr[-2000:]
f=Path('native-06-tests/large-results.json');r=json.loads(f.read_text());r.update(final_boundary_version_passed=True,official_jgrpp_load_and_save=True);f.write_text(json.dumps(r,indent=2)+'\n');print('FINAL 8192 OFFICIAL LOAD SAVE PASSED')
