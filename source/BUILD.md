# Build and integration

Full source: engine-source.tar.gz, based on JGRPP 0.73.0 commit a1a28d11a2ae4569d6d4216b1543996141d8cd36. Incremental patch targets the previously delivered 0.5 engine source, not upstream JGRPP. Prior exporter/population/gateway patches remain included.

Build with CMake/Ninja. Native tests: OPTION_DEDICATED=ON, OPTION_USE_ASSERTS=ON. Windows: MinGW-w64 x86_64 POSIX GCC 14.2, OPTION_DEDICATED=OFF, OPTION_NO_LTO=ON, OPTION_USE_ASSERTS=ON; HOST_BINARY_DIR points to native host tools. Supply static zlib/LZMA libraries and link C++/thread runtimes statically. Reader source and dependencies are included. Reader requires C++20, zlib and LZMA; Windows adds -static -municode.

New module src/map_native_landscape.cpp prepares job-local native.cfg and native-plan.json. Run native_plan WIDTH HEIGHT against input. Start a separate new game using native.cfg, its plan seed (-G), and child-only OPENTTD_NATIVE_DONOR=1. Issue native_dump to write native.terrain. This skips towns/industries/objects/public roads while retaining native terrain, water and trees. Reload original and issue expand_native WIDTH HEIGHT NAME CORNER [dry] [flat] [no-trees]. Optional populate_expansion uses original dimensions and offsets; town matching logs target/actual populations. Final output uses existing JGRPP save fields; private native.terrain is not a savegame format extension.

Core composition: map_expansion.cpp; native growth: town_cmd.cpp; report: map_population.cpp; pipeline: Expand-Save.ps1 and Expand-Save.Gui.ps1. Existing relocation serializers remain unchanged by 0.6. Test fixtures require dedicated build and OPENTTD_MAP_UTILITY_TEST. Mature-town helper additionally requires OPENTTD_TOWN_MATCH_TEST. These helpers are unavailable in the supplied Windows GUI engine.

Verification scripts record local staging paths; adapt them before running elsewhere. Scripts sharing a job directory must run sequentially. Official compatibility binary used: https://github.com/JGRennison/OpenTTD-patches/releases/download/jgrpp-0.73.0/openttd-jgrpp-0.73.0-linux-dedicated-amd64.tar.xz
SHA256 of official executable: 40c9376bea385f3fa14691d643ae96847e1dc4c3043dcbfea7d8e87b81802336
