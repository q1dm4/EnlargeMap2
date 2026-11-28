from pathlib import Path
import json,re,hashlib,numpy as np
s=Path('native-06-tests/smoke.py').read_text();exec(s[:s.index("if __name__=='__main__':")].replace("native-06-tests/game","native-06-tests/matrix"));native_run=run
src=Path('map-water-tests/run_integration.py').read_text();exec(src[:src.index('\ntry:\n')]);original=chunks(source);before=hashlib.sha256(source.read_bytes()).hexdigest();results=[]
for f in ['native.cfg','native-plan.json','native.terrain']:(root/f).unlink(missing_ok=True)
c,l=native_run('plan','native_plan 256 256',root/'input.sav');assert 'Native plan prepared' in c
c,l=native_run('native','native_dump',donor=True,cfg='native.cfg');assert 'Native landscape exported' in c
donor=(root/'native.terrain').read_bytes()[20:]
for corner,ox,oy in [('upper-left',0,0),('upper-right',128,0),('lower-left',0,128),('lower-right',128,128)]:
 for opts in ['', 'dry', 'flat', 'no-trees', 'dry flat no-trees']:
  name=corner+'-'+(opts.replace(' ','-') or 'native');out=root/'save'/f'{name}.sav';out.unlink(missing_ok=True)
  c,l=native_run(name,f'map_report\nexpand_native 256 256 {name} {corner} {opts}\nmap_report',root/'input.sav');assert 'Expanded copy exported' in c and len(set(fingerprint(c)))==1,c
  data=chunks(out);preserved(original,data,128,128,256,ox,oy);b=data[b'WMAP'];a=np.frombuffer(b,dtype=np.uint8,count=256*256*8).reshape(256,256,8);heights=a[:,:,1].astype(np.int16)
  assert np.abs(np.diff(heights,axis=0)).max()<=1 and np.abs(np.diff(heights,axis=1)).max()<=1,('slope',corner,opts)
  exact=0
  for y in range(1,255):
   for x in range(1,255):
    if ox<=x<ox+128 and oy<=y<oy+128:continue
    i=y*256+x;k=b[i*8]>>4
    if 'dry' in opts:assert k!=6
    if 'no-trees' in opts:assert k!=4
    distance=max(ox-x,0,x-ox-127)+max(oy-y,0,y-oy-127)
    if not opts and distance>64:
     assert b[i*8:i*8+8]==donor[i*8:i*8+8],('native-copy',corner,x,y);exact+=1
  if not opts:assert exact>1000
  c,l=native_run(name+'-reload',f'map_report {ox} {oy}',out);assert 'Map 256x256' in c and fingerprint(c)==['e3a9f89837a47a0f'],c
  results.append(dict(corner=corner,options=opts,original_preserved=True,slopes_valid=True,native_exact_far_tiles=exact,reload_passed=True))
 out=root/'save'/f'{corner}-pop.sav';out.unlink(missing_ok=True)
 initial=root/'save'/f'{corner}-native.sav';checksum=region_hash(chunks(initial),256,ox,oy)
 c,l=native_run(corner+'-populate',f'populate_expansion 128 128 3 2 {corner}-pop {ox} {oy}',initial);assert 'Separate populated save written' in c,c
 assert region_hash(chunks(out),256,ox,oy)==checksum
 results.append(dict(case='population-'+corner,original_preserved=True,report=c.splitlines()[-2]))
assert hashlib.sha256(source.read_bytes()).hexdigest()==before
Path('native-06-tests/matrix-results.json').write_text(json.dumps(results,indent=2)+'\n');print('ALL 24 NATIVE COMPOSITION CASES PASSED')
