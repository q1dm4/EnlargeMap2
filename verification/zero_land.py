from pathlib import Path
import os,subprocess,shutil,json,struct
s=Path('native-06-tests/smoke.py').read_text();exec(s[:s.index("if __name__=='__main__':")].replace('native-06-tests/game','native-06-tests/zero-land'));native_run=run
src=Path('map-water-tests/run_integration.py').read_text();exec(src[:src.index('\ntry:\n')])
# Build a legitimate dry, flat zero-height source with rail/stations at z=0.
log=root/'fixture.console';log.unlink(missing_ok=True);(root/'scripts/game_start.scr').write_text('script "'+str(log)+'"\nmap_utility_test_fixture\nsave zero-input\nexit\n');source=root/'save/zero-input.sav';source.unlink(missing_ok=True)
env=os.environ.copy();env.update(OPENTTD_MAP_UTILITY_TEST='1',OPENTTD_ZERO_LAND_TEST='1')
p=subprocess.run([str(root/'openttd-linux'),'-X','-x','-c',str(root/'engine.cfg'),'-g','-v','null:ticks=8','-s','null','-m','null'],cwd=root,env=env,capture_output=True,text=True,timeout=120);assert p.returncode==0 and source.exists(),p.stderr[-2000:]
original=chunks(source)
# Stress the border with open sea everywhere in the donor, not just sparse
# naturally generated coasts. The ordinary native generation path is tested separately.
w=h=256;n=w*h;tile=bytes([6<<4,0,0,0,17,0,0,0]);(root/'native.terrain').write_bytes(b'OTTDNAT1'+struct.pack('<III',w,h,0)+tile*n+bytes(n*4))
results=[]
for corner,ox,oy in [('upper-left',0,0),('upper-right',128,0),('lower-left',0,128),('lower-right',128,128)]:
 outpath=root/f'save/zero-{corner}.sav';outpath.unlink(missing_ok=True)
 c,l=native_run(corner,f'expand_native 256 256 zero-{corner} {corner}',source);assert 'Expanded copy exported' in c
 preserved(original,chunks(outpath),128,128,256,ox,oy)
 cfg=(root/'engine.cfg').read_text();(root/'runtime.cfg').write_text(cfg.replace('autosave_on_exit = false','autosave_on_exit = true'))
 (root/'scripts/game_start.scr').write_text('echo Running zero-height flood protection test\n')
 snapshot=root/'save/autosave/exit.sav';snapshot.unlink(missing_ok=True)
 p=subprocess.run([str(root/'openttd-linux'),'-X','-x','-c',str(root/'runtime.cfg'),'-g',str(outpath),'-v','null:ticks=16384','-s','null','-m','null'],cwd=root,capture_output=True,text=True,timeout=180);assert p.returncode==0 and snapshot.exists(),p.stderr[-2000:]
 after=chunks(snapshot)[b'WMAP']
 for x in range(29,67):
  old=original[b'WMAP'][(64*128+x)*8]>>4;new=after[((64+oy)*256+x+ox)*8]>>4
  assert old==new,(corner,x,old,new)
 results.append(dict(corner=corner,native_iterations=16384,original_rail_and_stations_unflooded=True,passed=True));print(corner,'zero-height flood protection passed',flush=True)
Path('native-06-tests/zero-land-results.json').write_text(json.dumps(results,indent=2)+'\n')
