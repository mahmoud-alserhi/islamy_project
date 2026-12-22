# Adhan notification recording

The prayer notification sound comes from [Adhan.ogg on Wikimedia Commons](https://commons.wikimedia.org/wiki/File:Adhan.ogg). The uploader, Aishatu98, marked the recording as their own work under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). The source was published on 15 July 2026. This provenance is the uploader's declaration; the project does not independently verify authorship.

The original 42.10-second OGG is retained at `third_party/adhan_cc0/source.ogg`. The bundled sound is its first 28.5 seconds with a fade over the final 2.5 seconds, so it fits Apple's custom notification sound limit of under 30 seconds:

- iOS: `ios/Runner/adhan_cc0.caf`, mono 22,050 Hz, 16-bit linear PCM.
- Android: `android/app/src/main/res/raw/adhan_cc0.mp3`, mono 64 kb/s MP3.

SHA-256:

| File | SHA-256 |
| --- | --- |
| `source.ogg` | `FAEB03E4338554FB8B54DBA98ED4949648615B58E991BBD560A89F4837DDE413` |
| `adhan_cc0.caf` | `5408851866AC155D95D5C5982F1DCDF4F62953BC089FEF67A23A929BC8035A25` |
| `adhan_cc0.mp3` | `D7C8C85E22F70D45EF29B3F610A0857590CD3D86624BCDD99E4E2DD970F7F2CB` |

The previous recording, which had no documented redistribution rights, is kept locally in `third_party/legacy_audio/`. That directory is ignored by Git and excluded from the Flutter, iOS, and Android bundles.
