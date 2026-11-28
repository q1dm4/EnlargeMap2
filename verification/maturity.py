from pathlib import Path
import os,sys,json
sys.path.insert(0,str(Path('native-06-tests').resolve()))
from smoke import root,run
os.environ['OPENTTD_TOWN_MATCH_TEST']='1'
mature=root/'save/mature-source.sav';mature.unlink(missing_ok=True)
c,l=run('mature','test_mature_towns 15000\nsave mature-source',root/'input.sav');assert 'Town maturity target reached' in c,c
for name in ['native.cfg','native-plan.json','native.terrain']:(root/name).unlink(missing_ok=True)
c,l=run('mature-plan','native_plan 512 512',mature);assert 'Native plan prepared' in c,c
c,l=run('mature-native','native_dump',donor=True,cfg='native.cfg');assert 'Native landscape exported' in c,c
out=root/'save/mature-expanded.sav';out.unlink(missing_ok=True)
c,l=run('mature-combine','expand_native 512 512 mature-expanded lower-right',mature);assert 'Expanded copy exported' in c,c
pop=root/'save/mature-populated.sav';pop.unlink(missing_ok=True)
c,l=run('mature-populate','populate_expansion 128 128 3 0 mature-populated 384 384',out);assert 'Separate populated save written' in c,c
print('MATURE TOWN TEST COMPLETE',json.loads((root/'native-plan.json').read_text())['population_median'])
