import '../config/mvp_config.dart';
import 'hive_service.dart';

/// Belçika bölge seçimi (Flaman / Fransız topluluğu).
///
/// Saklama: Hive `settings` kutusu — projede zaten kullanılan yerel depolama.
/// Yeni bağımlılık eklenmez. Bölge seçilmediyse `selectedRegion` null döner;
/// 2. günde eklenecek okul tatili verisi bu seçime göre gösterilir.
class RegionService {
  static const String _regionKey = 'belgiumRegion';
  static const String _dismissedKey = 'regionSelectionDismissed';

  /// Seçili bölge; henüz seçilmediyse null.
  static BelgiumRegion? get selectedRegion {
    try {
      return BelgiumRegion.fromStorageValue(HiveService.getSetting(_regionKey));
    } catch (_) {
      return null;
    }
  }

  /// Bölgeyi kalıcı olarak kaydet.
  static Future<void> saveRegion(BelgiumRegion region) async {
    await HiveService.setSetting(_regionKey, region.storageValue);
    await HiveService.setSetting(_dismissedKey, 'false');
  }

  /// Kullanıcı "Daha sonra" derse ilk açılış yönlendirmesini sustur.
  /// Bölge Ayarlar'dan veya Takvim ekranından yine de seçilebilir.
  static Future<void> dismissRegionPrompt() async {
    await HiveService.setSetting(_dismissedKey, 'true');
  }

  /// "Daha sonra" denmiş mi?
  static bool get isDismissed {
    try {
      return HiveService.getSetting(_dismissedKey) == 'true';
    } catch (_) {
      return false;
    }
  }
}
