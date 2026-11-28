from pathlib import Path
import subprocess,sys,json,hashlib
s=Path('native-06-tests/smoke.py').read_text();exec(s[:s.index("if __name__=='__main__':")].replace('native-06-tests/game','native-06-tests/normal-input'));native_run=run
stock=Path('native-06-checkpoint/official/openttd-jgrpp-0.73.0-linux-dedicated-amd64/openttd').resolve()
(root/'engine.cfg').write_text('[difficulty]\nmax_no_competitors = 0\nnumber_towns = 4\nindustry_density = 2\nterrain_type = 2\nquantity_sea_lakes = 1\n[game_creation]\nmap_x = 9\nmap_y = 9\ncustom_town_number = 2\nstarting_year = 2000\nland_generator = 1\ntree_placer = 3\n[gui]\nautosave_on_exit = false\nthreaded_saves = false\n[misc]\nsavegame_format = zlib\n')
source=root/'save/normal-input.sav';source.unlink(missing_ok=True);log=root/'normal-source.console';log.unlink(missing_ok=True)
(root/'scripts/game_start.scr').write_text('script "'+str(log)+'"\nsave normal-input\nexit\n')
p=subprocess.run([str(stock),'-X','-x','-c',str(root/'engine.cfg'),'-g','-G','310826','-v','null:ticks=8','-s','null','-m','null'],cwd=root,capture_output=True,text=True,timeout=180);assert p.returncode==0 and source.exists(),p.stderr[-3000:]
for f in ['native.cfg','native-plan.json','native.terrain']:(root/f).unlink(missing_ok=True)
c,l=native_run('plan','map_report\nnative_plan 1024 1024',source);assert 'Native plan prepared' in c
plan=json.loads((root/'native-plan.json').read_text());c,l=native_run('native','native_dump',donor=True,cfg='native.cfg');assert 'Native landscape exported' in c
expanded=root/'save/normal-expanded.sav';expanded.unlink(missing_ok=True);c,l=native_run('combine','map_report\nexpand_native 1024 1024 normal-expanded upper-right\nmap_report',source);assert 'Expanded copy exported' in c
src=Path('map-water-tests/run_integration.py').read_text();exec(src[:src.index('\ntry:\n')]);expected=fingerprint(c)[0];assert len(set(fingerprint(c)))==1
preserved(chunks(source),chunks(expanded),512,512,1024,512,0)
c,l=native_run('reload','map_report 512 0',expanded);assert fingerprint(c)==[expected]
final=root/'save/normal-final.sav';final.unlink(missing_ok=True);(root/'scripts/game_start.scr').write_text('save normal-final\nexit\n')
p=subprocess.run([str(stock),'-X','-x','-c',str(root/'engine.cfg'),'-g',str(expanded),'-v','null:ticks=8','-s','null','-m','null'],cwd=root,capture_output=True,text=True,timeout=180);assert p.returncode==0 and final.exists(),p.stderr[-2000:]
(root/'normal-final.process.log').write_text(p.stderr+p.stdout)
Path('native-06-tests/normal-input-results.json').write_text(json.dumps({'normal_executable_created_input':True,'input_size':[512,512],'output_size':[1024,1024],'corner':'upper-right','original_tiles_preserved':True,'original_entity_fingerprint_preserved':True,'official_output_loaded_and_saved':True,'source_towns':len(plan['towns']),'source_sea_lake_percent':plan['source_sea_lake_percent'],'passed':True},indent=2)+'\n');print('OFFICIAL JGRPP INPUT / NATIVE EXPANSION / OFFICIAL OUTPUT PASSED')
