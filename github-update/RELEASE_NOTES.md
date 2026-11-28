# Map Utility 0.6: native landscape and mature towns

Generate enlarged terrain, water and trees with the native JGRPP generator, then preserve and relocate the original map into the selected corner. Grade the added boundary and protect original low land against flooding. Match newly generated towns to the original population distribution using real house growth, with explicit target/actual reporting and retries.

Validation: four corners; terrain/water/tree switches; original tiles and entity coordinates; NewGRFs; sea-level flooding; 15k–30k town targets; 8192 × 8192 generation/composition; unmodified JGRPP 0.73.0 load/save. PowerShell helper workflow tested on Linux. Windows desktop execution remains a user smoke test.

Repository integration: use the full source archive or apply source/engine-0.5-to-0.6.patch against the delivered 0.5 source. Place launcher scripts and reader source in the repository's established layout. Review GPL/dependency notices and avoid committing generated test jobs, private saves or intermediate native.terrain. Attach the complete Windows ZIP to the release. Repository destination has not yet been supplied; nothing has been pushed.
