from pathlib import Path
import subprocess,json
root=Path('native-06-tests/matrix').resolve();stock=Path('native-06-checkpoint/official/openttd-jgrpp-0.73.0-linux-dedicated-amd64/openttd').resolve();rows=[]
for corner in ['upper-left','upper-right','lower-left','lower-right']:
 source=root/f'save/{corner}-native.sav';dest=root/f'save/{corner}-normal.sav';dest.unlink(missing_ok=True);log=root/(corner+'-normal.console');log.unlink(missing_ok=True)
 (root/'scripts/game_start.scr').write_text('script "'+str(log)+'"\nsave '+corner+'-normal\nexit\n')
 p=subprocess.run([str(stock),'-X','-x','-c',str(root/'engine.cfg'),'-g',str(source),'-v','null:ticks=8','-s','null','-m','null'],cwd=root,capture_output=True,text=True,timeout=120)
 (root/(corner+'-normal.process.log')).write_text(p.stderr+p.stdout)
 assert p.returncode==0 and dest.exists() and 'Map successfully saved' in log.read_text(),(corner,p.stderr[-2000:])
 rows.append(dict(corner=corner,official_jgrpp_073_load_and_save=True));print(corner,'official load/save passed')
Path('native-06-tests/stock-matrix-results.json').write_text(json.dumps(rows,indent=2)+'\n')
