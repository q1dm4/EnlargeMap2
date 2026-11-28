from pathlib import Path
import os,subprocess,shutil,json,hashlib
root=Path('native-06-tests/large').resolve();root.mkdir(parents=True,exist_ok=True)
for d in ['baseset','lang']:shutil.copytree(Path('map-water-test-game')/d,root/d,dirs_exist_ok=True)
shutil.copy('map-water-linux-build/openttd',root/'openttd-linux');shutil.copy('map-water-test-game/test.cfg',root/'engine.cfg');(root/'scripts').mkdir(exist_ok=True)
source=Path('map-water-test-game/save/fixture.sav').resolve();shutil.copy(source,root/'input.sav')
def run(stage,commands,save=None,donor=False,cfg='engine.cfg'):
 log=root/(stage+'.console');(root/'scripts/game_start.scr').write_text('script "'+str(log)+'"\n'+commands+'\nexit\n')
 env=os.environ.copy();env.pop('OPENTTD_MAP_UTILITY_TEST',None);env.pop('OPENTTD_NATIVE_DONOR',None)
 if donor:env['OPENTTD_NATIVE_DONOR']='1'
 args=[str(root/'openttd-linux'),'-X','-x','-c',str(root/cfg),'-g']+([str(save)] if save else [])+['-v','null:ticks=8','-s','null','-m','null']
 if donor:args+=['-G',str(json.loads((root/'native-plan.json').read_text())['seed'])]
 p=subprocess.run(args,cwd=root,env=env,capture_output=True,text=True,timeout=600);(root/(stage+'.process.log')).write_text(p.stdout+p.stderr)
 c=log.read_text() if log.exists() else '';assert p.returncode==0,(stage,p.stderr[-2500:],c[-2000:]);print(stage,c[-1000:],flush=True);return c,p.stderr

import time,hashlib
for f in ['native.cfg','native-plan.json','native.terrain']:(root/f).unlink(missing_ok=True)
start=time.monotonic();c,l=run('plan','native_plan 8192 8192',root/'input.sav');assert 'Native plan prepared' in c
c,l=run('native','native_dump',donor=True,cfg='native.cfg');assert 'Native landscape exported' in c
(root/'save/large-native.sav').unlink(missing_ok=True)
c,l=run('combine','expand_native 8192 8192 large-native lower-right',root/'input.sav');assert 'Expanded copy exported' in c
c,l=run('reload','map_report 8064 8064',root/'save/large-native.sav');assert 'Map 8192x8192' in c
Path('native-06-tests/large-results.json').write_text(json.dumps({'size':[8192,8192],'corner':'lower-right','native_generation_composition_reload':True,'seconds':time.monotonic()-start,'passed':True},indent=2)+'\n')
print('8192 NATIVE GENERATION AND COMPOSITION PASSED',flush=True)
