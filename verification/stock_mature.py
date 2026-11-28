from pathlib import Path
import subprocess,sys,json,os
sys.path.insert(0,str(Path('native-06-tests').resolve()));from smoke import root,run
stock=Path('native-06-checkpoint/official/openttd-jgrpp-0.73.0-linux-dedicated-amd64/openttd').resolve();source=root/'save/mixed-populated.sav';dest=root/'save/mixed-normal.sav';dest.unlink(missing_ok=True);log=root/'mixed-normal.console'
(root/'scripts/game_start.scr').write_text('script "'+str(log)+'"\nsave mixed-normal\nexit\n')
p=subprocess.run([str(stock),'-X','-x','-c',str(root/'engine.cfg'),'-g',str(source),'-v','null:ticks=8','-s','null','-m','null'],cwd=root,capture_output=True,text=True,timeout=120)
(root/'mixed-normal.process.log').write_text(p.stderr+p.stdout);assert p.returncode==0 and dest.exists(),p.stderr[-2500:]
for f in ['native.cfg','native-plan.json']:(root/f).unlink(missing_ok=True)
c,l=run('normal-profile','native_plan 1024 1024',dest);assert 'Native plan prepared' in c
profile=json.loads((root/'native-plan.json').read_text());result=json.loads(Path('native-06-tests/mixed-results.json').read_text());pops={x['id']:x['population'] for x in profile['towns']}
for row in result['new_towns']:assert pops[row['id']]==row['actual'],(row,pops)
for i,pop in enumerate(result['source_populations']):assert pops[i]==pop,(i,pop,pops)
result.update(official_jgrpp_load_and_save=True,source_populations_preserved=True,new_populations_persisted=True,stock_towns=profile['towns']);Path('native-06-tests/mixed-results.json').write_text(json.dumps(result,indent=2)+'\n');print('OFFICIAL JGRPP preserved all original and new mature-town populations')
