# kaanai indirmeleri

[kaanai.site](https://kaanai.site) uygulamalarının APK, EXE ve ZIP dosyaları bu deponun [GitHub Releases](https://github.com/KaanEnnes/kaanai-indir/releases) bölümünde yayımlanır, kaynak kod bu depoda yer almaz.

## Uygulamalar

| Uygulama | Platform | Release etiketi | Sayfa |
| --- | --- | --- | --- |
| Sesli Komut | Meta Quest 3 | `sesli-komut-v*` | [Sesli Komut](https://kaanai.site/sesli-komut/) |
| Kalori | Android | `kalori-v*` (henüz yok) | [Kalori](https://kaanai.site/kalori/) |
| Hey Claude | Windows | `hey-claude-v*` (henüz yok) | [Hey Claude](https://kaanai.site/hey-claude/) |

## Kurallar

- Her uygulama kendi etiket önekini kullanır. Etiket biçimi `<uygulama>-v<sürüm>` (ör. `sesli-komut-v1.0`, `kalori-v1.0.0`).
- Dosya adları sürümden bağımsız olarak sabit kalır (ör. `SesliKomut.apk`, `SesliKomut-Quest.zip`). Böylece site bağlantısında yalnızca etiket değişir.
- Site bağlantısı `https://github.com/KaanEnnes/kaanai-indir/releases/download/<etiket>/<dosya>` biçimindedir.
- Yeni sürümde `kaanai-hub` deposundaki ilgili sayfanın `data-*` özniteliklerinde ve indirme listesinde etiketi güncelle.
- Release notuna her dosyanın SHA-256 değerini yaz.

## Güvenlik

Dosyaları yalnızca bu depodan veya kaanai.site üzerinden indir. Windows ve Android, bilinmeyen kaynak uyarısı verebilir.
