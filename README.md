# OpenTTD Map Utility 0.6 — Windows 64-bit

Extract the complete folder, then run Launch-Map-Utility.bat. Choose your save, proposed dimensions, original-map corner and population options. Keep your matching NewGRFs installed. The original save is never overwritten.

This release generates the added landscape using OpenTTD/JGRPP's native world generator with the source climate and generation settings. TerraGenesis sea coverage is guided by the source's sea/lake coverage. Native terrain, trees and water replace the earlier artificial ponds. Only added land is graded at the join. A narrow irregular protective strip beside low original land prevents added sea flooding it. Edited maps and imported heightmaps may still show a transition; identical scenery is not guaranteed.

New towns sample the original population distribution, city status and road layouts. Real houses are grown toward each target, rather than changing population counters. The acceptance tolerance is 15% or 150 residents for small towns. Up to five locations are attempted; unsuitable terrain can produce fewer towns than requested. Results and logs report actual counts and populations. Original towns are preserved.

The supplied patched executable is used for conversion. Output was loaded and saved by unmodified JGRPP 0.73.0, including an 8192 × 8192 map. You can play the result using ordinary compatible JGRPP and its matching NewGRFs. This does not promise stock OpenTTD can load JGRPP-specific saves. Saves containing the separate custom teleport-gateway state are refused.

Limits: powers of two up to 8192 on each axis; no shrinking; supported input compression is zlib, LZMA or uncompressed, with the reader's 2 GiB decompression limit. Active AI/GameScript, unresolved NewGRF/load warnings and unsupported vehicle/disaster states may block conversion. Large maps need substantial memory and disk space. Start with a copy.

Verification includes all four corners and option combinations, original-tile preservation, native landscape preservation away from the join, mature 15k–30k towns, NewGRF conversion, flood protection and official JGRPP reload/save. The PowerShell conversion workflow was exercised on Linux; the actual Windows Forms interface and Windows executable were not run on a Windows machine here.

Examples, verification results, full engine source, an incremental source patch and GitHub release notes are included. See source/BUILD.md and github-update/RELEASE_NOTES.md. No repository changes have been published.
