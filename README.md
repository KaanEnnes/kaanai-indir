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

## Yeni sürüm yayınlama

Dosya adlarını sürümler arasında sabit tut. Windows PowerShell 5.1'de depo klasöründen önce kuru çalıştır:

```powershell
.\yayinla.ps1 -Uygulama sesli-komut -Surum 1.1 -Kod 2 -Dosya @{android='..\SesliKomut.apk'; quest='..\SesliKomut-Quest.zip'} -Notlar 'Otomatik güncelleme eklendi.' -Kuru
```

Çıktıyı kontrol ettikten sonra temiz bir depoda aynı komutu `-Kuru` olmadan çalıştır. Betik önce GitHub Release'i ve dosyalarını yayımlar, ardından `surumler.json` değişikliğini commit edip gönderir. Yol listesinde APK Android, EXE/MSI/ZIP Windows olarak algılanır. Quest için hashtable kullan.

Betik yalnızca türle uyumlu APK, EXE, MSI ve ZIP dosyalarını ve ASCII harf veya rakamla başlayan, devamında yalnızca ASCII harf, rakam, nokta, alt çizgi ve kısa çizgi bulunan adları kabul eder. APK’ların (ZIP içindekiler dahil) paket adı ve versionCode’u `aapt2` ile okunur; `-Kod` verilmezse APK’dan alınır, verilirse eşleşmesi ve önceki sürümden büyük olması gerekir. `-Kuru` dahil ZIP ve APK içerikleri gizli bilgiler için taranır, kişisel yollar uyarı verir ve `-GizliTaramayiAtla` taramayı uyarıyla devre dışı bırakır.

## Güvenlik

Dosyaları yalnızca bu depodan veya kaanai.site üzerinden indir. Windows ve Android, bilinmeyen kaynak uyarısı verebilir.
