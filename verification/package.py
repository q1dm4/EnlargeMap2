from pathlib import Path
import tarfile,shutil,hashlib,re,difflib,json,zipfile
r=Path('map-native-release');s=Path('map-water-source')
shutil.copy('map-water-windows-build/openttd.exe',r/'openttd.exe')
p=r/'Expand-Save.ps1';p.write_text(re.sub(r"ExpectedEngineHash = '[A-F0-9]+'","ExpectedEngineHash = '"+hashlib.sha256((r/'openttd.exe').read_bytes()).hexdigest().upper()+"'",p.read_text()))
(r/'README.md').write_text('''# OpenTTD Map Utility 0.6 — Windows 64-bit

Extract the complete folder, then run Launch-Map-Utility.bat. Choose your save, proposed dimensions, original-map corner and population options. Keep your matching NewGRFs installed. The original save is never overwritten.

This release generates the added landscape using OpenTTD/JGRPP's native world generator with the source climate and generation settings. TerraGenesis sea coverage is guided by the source's sea/lake coverage. Native terrain, trees and water replace the earlier artificial ponds. Only added land is graded at the join. A narrow irregular protective strip beside low original land prevents added sea flooding it. Edited maps and imported heightmaps may still show a transition; identical scenery is not guaranteed.

New towns sample the original population distribution, city status and road layouts. Real houses are grown toward each target, rather than changing population counters. The acceptance tolerance is 15% or 150 residents for small towns. Up to five locations are attempted; unsuitable terrain can produce fewer towns than requested. Results and logs report actual counts and populations. Original towns are preserved.

The supplied patched executable is used for conversion. Output was loaded and saved by unmodified JGRPP 0.73.0, including an 8192 × 8192 map. You can play the result using ordinary compatible JGRPP and its matching NewGRFs. This does not promise stock OpenTTD can load JGRPP-specific saves. Saves containing the separate custom teleport-gateway state are refused.

Limits: powers of two up to 8192 on each axis; no shrinking; supported input compression is zlib, LZMA or uncompressed, with the reader's 2 GiB decompression limit. Active AI/GameScript, unresolved NewGRF/load warnings and unsupported vehicle/disaster states may block conversion. Large maps need substantial memory and disk space. Start with a copy.

Verification includes all four corners and option combinations, original-tile preservation, native landscape preservation away from the join, mature 15k–30k towns, NewGRF conversion, flood protection and official JGRPP reload/save. The PowerShell conversion workflow was exercised on Linux; the actual Windows Forms interface and Windows executable were not run on a Windows machine here.

Examples, verification results, full engine source, an incremental source patch and GitHub release notes are included. See source/BUILD.md and github-update/RELEASE_NOTES.md. No repository changes have been published.
''')
for name in ['examples','verification']:
 shutil.rmtree(r/name);(r/name).mkdir()
shutil.copy('native-06-tests/normal-input/save/normal-final.sav',r/'examples/Native-landscape-1024.sav')
shutil.copy('native-06-tests/game/save/mixed-normal.sav',r/'examples/Mature-towns-1024.sav')
for f in Path('native-06-tests').iterdir():
 if f.is_file() and (f.suffix in ['.json','.py','.ps1'] or f.name.endswith('-run.log') or f.name in ['launcher-integration.log','native-preview.png']):shutil.copy(f,r/'verification'/f.name)
with tarfile.open('map-terrain-release/source/engine-source.tar.gz') as old:
 oldfiles={m.name.split('/',1)[1]:old.extractfile(m).read() for m in old.getmembers() if m.isfile() and '/' in m.name}
patch=[]
for f in sorted(s.rglob('*')):
 if not f.is_file():continue
 rel=f.relative_to(s).as_posix();new=f.read_bytes();before=oldfiles.get(rel,b'')
 if before==new:continue
 try:a=before.decode().splitlines(True);b=new.decode().splitlines(True)
 except UnicodeDecodeError:continue
 patch.extend(difflib.unified_diff(a,b,fromfile='a/'+rel if rel in oldfiles else '/dev/null',tofile='b/'+rel))
(r/'source/engine-0.5-to-0.6.patch').write_text(''.join(patch))
with tarfile.open(r/'source/engine-source.tar.gz','w:gz') as t:t.add(s,arcname='openttd-map-utility-0.6-source',filter=lambda x: None if '/.git/' in x.name else x)
(r/'source/BUILD.md').write_text('''# Build and integration

Full source: engine-source.tar.gz, based on JGRPP 0.73.0 commit a1a28d11a2ae4569d6d4216b1543996141d8cd36. Incremental patch targets the previously delivered 0.5 engine source, not upstream JGRPP. Prior exporter/population/gateway patches remain included.

Build with CMake/Ninja. Native tests: OPTION_DEDICATED=ON, OPTION_USE_ASSERTS=ON. Windows: MinGW-w64 x86_64 POSIX GCC 14.2, OPTION_DEDICATED=OFF, OPTION_NO_LTO=ON, OPTION_USE_ASSERTS=ON; HOST_BINARY_DIR points to native host tools. Supply static zlib/LZMA libraries and link C++/thread runtimes statically. Reader source and dependencies are included. Reader requires C++20, zlib and LZMA; Windows adds -static -municode.

New module src/map_native_landscape.cpp prepares job-local native.cfg and native-plan.json. Run native_plan WIDTH HEIGHT against input. Start a separate new game using native.cfg, its plan seed (-G), and child-only OPENTTD_NATIVE_DONOR=1. Issue native_dump to write native.terrain. This skips towns/industries/objects/public roads while retaining native terrain, water and trees. Reload original and issue expand_native WIDTH HEIGHT NAME CORNER [dry] [flat] [no-trees]. Optional populate_expansion uses original dimensions and offsets; town matching logs target/actual populations. Final output uses existing JGRPP save fields; private native.terrain is not a savegame format extension.

Core composition: map_expansion.cpp; native growth: town_cmd.cpp; report: map_population.cpp; pipeline: Expand-Save.ps1 and Expand-Save.Gui.ps1. Existing relocation serializers remain unchanged by 0.6. Test fixtures require dedicated build and OPENTTD_MAP_UTILITY_TEST. Mature-town helper additionally requires OPENTTD_TOWN_MATCH_TEST. These helpers are unavailable in the supplied Windows GUI engine.

Verification scripts record local staging paths; adapt them before running elsewhere. Scripts sharing a job directory must run sequentially. Official compatibility binary used: https://github.com/JGRennison/OpenTTD-patches/releases/download/jgrpp-0.73.0/openttd-jgrpp-0.73.0-linux-dedicated-amd64.tar.xz
SHA256 of official executable: 40c9376bea385f3fa14691d643ae96847e1dc4c3043dcbfea7d8e87b81802336
''')
(r/'github-update').mkdir(exist_ok=True)
(r/'github-update/RELEASE_NOTES.md').write_text('''# Map Utility 0.6: native landscape and mature towns

Generate enlarged terrain, water and trees with the native JGRPP generator, then preserve and relocate the original map into the selected corner. Grade the added boundary and protect original low land against flooding. Match newly generated towns to the original population distribution using real house growth, with explicit target/actual reporting and retries.

Validation: four corners; terrain/water/tree switches; original tiles and entity coordinates; NewGRFs; sea-level flooding; 15k–30k town targets; 8192 × 8192 generation/composition; unmodified JGRPP 0.73.0 load/save. PowerShell helper workflow tested on Linux. Windows desktop execution remains a user smoke test.

Repository integration: use the full source archive or apply source/engine-0.5-to-0.6.patch against the delivered 0.5 source. Place launcher scripts and reader source in the repository's established layout. Review GPL/dependency notices and avoid committing generated test jobs, private saves or intermediate native.terrain. Attach the complete Windows ZIP to the release. Repository destination has not yet been supplied; nothing has been pushed.
''')
manifest=[]
for f in sorted(r.rglob('*')):
 if f.is_file() and f.name!='SHA256SUMS.txt':manifest.append(hashlib.sha256(f.read_bytes()).hexdigest()+'  '+f.relative_to(r).as_posix())
(r/'SHA256SUMS.txt').write_text('\n'.join(manifest)+'\n')
out=Path('OpenTTD-Map-Utility-0.6-windows64.zip')
with zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED,compresslevel=6) as z:
 for f in sorted(r.rglob('*')):
  if f.is_file():z.write(f,'OpenTTD-Map-Utility-0.6/'+f.relative_to(r).as_posix())
with zipfile.ZipFile(out) as z:assert z.testzip() is None
assert out.stat().st_size<50*1024*1024
print(out.resolve(),out.stat().st_size,hashlib.sha256(out.read_bytes()).hexdigest())
