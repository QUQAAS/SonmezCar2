# Sönmez Araç Seçici

AssettoServer **0.0.55-pre44** (.NET SDK 11) için araç değiştirme eklentisi + Assetto Corsa (CSP) oyun uygulaması.

- `SonmezCarSwitchPlugin/` : sunucu eklentisi (C#)
- `client/apps/lua/SonmezAracSecici/` : oyuncu tarafı uygulaması (CSP Lua)

## GitHub'da derleme
Repoyu GitHub'a it. **Actions → Build** otomatik çalışır (elle de başlatabilirsin: *Run workflow*).
Çıktılar *Artifacts* altında:
- `SonmezCarSwitchPlugin-win-x64.zip` / `-linux-x64.zip` → içindeki `SonmezCarSwitchPlugin` klasörünü sunucudaki `plugins/` içine at
- `SonmezAracSecici-oyun-uygulamasi.zip` → oyunculara (içindeki `apps` klasörü AC ana klasörüne)

`v1.3` gibi bir etiket (tag) itersen aynı dosyalar otomatik Release olarak yayınlanır.
Farklı bir AssettoServer sürümü için *Run workflow* ekranında `assettoserver_ref` değerini değiştir.

## Sunucu kurulumu
`extra_cfg.yml`:
```yaml
EnablePlugins:
  - SonmezCarSwitchPlugin
```
(`EnableClientMessages` varsayılan olarak açıktır; kapatılmışsa eklenti hata verir.)
İlk açılışta `cfg/plugin_sonmez_car_switch_cfg.yml` oluşur: `HideTrafficModels: true`.

## Oyuncu kurulumu
`apps` klasörünü `assettocorsa/` ana klasörüne kopyala. Custom Shaders Patch gerekli.
