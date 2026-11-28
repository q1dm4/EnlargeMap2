from pathlib import Path
import os,sys,json,re
sys.path.insert(0,str(Path('native-06-tests').resolve()));from smoke import root,run
os.environ['OPENTTD_TOWN_MATCH_TEST']='1'
source=root/'save/mature-populated.sav';mixed=root/'save/mixed-source.sav';mixed.unlink(missing_ok=True)
c,l=run('mixed-mature','test_mature_towns 15000\nsave mixed-source',source);assert 'Town maturity target reached' in c,c
for f in ['native.cfg','native-plan.json','native.terrain']:(root/f).unlink(missing_ok=True)
c,l=run('mixed-plan','native_plan 1024 1024',mixed);assert 'Native plan prepared' in c
plan=json.loads((root/'native-plan.json').read_text());assert plan['population_min']>=15000 and plan['population_max']>=30000,plan
c,l=run('mixed-donor','native_dump',donor=True,cfg='native.cfg');assert 'Native landscape exported' in c
expanded=root/'save/mixed-expanded.sav';expanded.unlink(missing_ok=True)
c,l=run('mixed-combine','expand_native 1024 1024 mixed-expanded upper-left',mixed);assert 'Expanded copy exported' in c
pop=root/'save/mixed-populated.sav';pop.unlink(missing_ok=True)
c,l=run('mixed-populate','populate_expansion 512 512 4 2 mixed-populated 0 0',expanded);assert 'Separate populated save written' in c,c
rows=re.findall(r'TOWN_MATCH town (\d+) target (\d+) actual (\d+) city (true|false) matched (true|false)',l)
assert len(rows)==4 and all(x[4]=='true' for x in rows),rows
assert min(int(x[1]) for x in rows)>=15000 and max(int(x[1]) for x in rows)>=30000,rows
Path('native-06-tests/mixed-results.json').write_text(json.dumps({'source_populations':[x['population'] for x in plan['towns']],'new_towns':[dict(id=int(x[0]),target=int(x[1]),actual=int(x[2])) for x in rows],'passed':True},indent=2)+'\n')
print('MIXED 15K/30K TOWN POPULATIONS PASSED',rows)
