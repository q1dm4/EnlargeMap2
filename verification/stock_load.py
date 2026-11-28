from pathlib import Path
import subprocess,json,hashlib
root=Path('native-06-tests/game').resolve();stock=Path('native-06-checkpoint/official/openttd-jgrpp-0.73.0-linux-dedicated-amd64/openttd').resolve()
source=root/'save/native-smoke.sav';log=root/'stock.console';out=root/'save/stock-roundtrip.sav';out.unlink(missing_ok=True)
(root/'scripts/game_start.scr').write_text('script "'+str(log)+'"\nsave stock-roundtrip\nexit\n')
p=subprocess.run([str(stock),'-X','-x','-c',str(root/'engine.cfg'),'-g',str(source),'-v','null:ticks=8','-s','null','-m','null'],cwd=root,capture_output=True,text=True,timeout=120)
(root/'stock.process.log').write_text(p.stderr+p.stdout);c=log.read_text() if log.exists() else ''
assert p.returncode==0 and out.exists() and 'Map successfully saved' in c,(p.returncode,c,p.stderr[-3000:])
print('OFFICIAL UNMODIFIED JGRPP LOAD AND SAVE PASSED',hashlib.sha256(stock.read_bytes()).hexdigest())
