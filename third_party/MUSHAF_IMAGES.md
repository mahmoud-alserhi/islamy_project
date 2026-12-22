# Offline Mushaf page artwork

The reader bundles 604 complete Madani Mushaf pages in Hafs narration.

Pages 3–604 in `assets/data/quran/page_images_kfgqpc/` are 1920-pixel PNGs
rendered from the pinned `v1.1.1` `hafs-kfqc` SVG pages at
`https://cdn.quran.ws/svg/pages/v1.1.1/hafs-kfqc/NNN.svg`.
The [Quran.ws provenance record](https://github.com/quran-ws/quran-svg/blob/main/docs/PROVENANCE.md)
traces these SVG plates to the King Fahd Glorious Quran Printing Complex's
1441H Hafs vector master. Its [license notes](https://quran.ws/docs/reference/licensing/)
distinguish the Complex's underlying artwork from Quran.ws's metadata.

Pages 1 and 2 in `assets/data/quran/opening_pages/` are rendered at 450 dpi
from the Complex's Hafs39 vector files mirrored by
[`MushafAlMadinahVector`](https://github.com/MushafAlMadinahVector/MushafAlMadinahVector).
The opening spread uses larger calligraphy suited to the short surahs.

The [Complex's usage statement](https://dm.qurancomplex.gov.sa/rights/)
permits its digital Mushaf in computer programs without charge. The
Quranic text and page order must not be changed. The images are bundled only
as integral app content. `page_images_kfgqpc/manifest.json` records the
source and output SHA-256 hashes and byte lengths. Run
`python3 tool/verify_kfgqpc_mushaf.py` before packaging.
