/// FamilyHub MVP — 1. Gün: "İskeleyi daralt"
///
/// Bu dosya MVP kapsamının tek doğruluk kaynağıdır. Kapsam dışı ekranlar
/// silinmez; sadece bu listedeki rotalar gezinmeden gizlenir ve yönlendirme
/// ile Hub'a düşürülür. Kapsam genişlediğinde (2.-9. günler) buradaki liste
/// daraltılır; `enabled = false` yapılırsa uygulama eski haline döner.
///
/// Kapsam (2 haftalık MVP): okul tatilleri, belediye evrakları,
/// e-postadan takvime ekleme — üç iş, tek akış.
library;

/// Belçika'da okul tatilleri topluluğa göre değişir. Bölge seçimi,
/// 2. günde eklenecek tatil verisinin hangi takvimi göstereceğini belirler.
enum BelgiumRegion {
  flanders('flaman', 'Flaman Topluluğu', 'Vlaanderen · Felemenkçe eğitim'),
  french('fransiz', 'Fransız Topluluğu', 'Fédération Wallonie-Bruxelles · Fransızca eğitim');

  const BelgiumRegion(this.storageValue, this.label, this.description);

  /// Hive'da saklanan değer.
  final String storageValue;

  /// Kullanıcıya gösterilen ad.
  final String label;

  /// Kullanıcıya gösterilen açıklama.
  final String description;

  static BelgiumRegion? fromStorageValue(String? value) {
    if (value == null) return null;
    for (final region in BelgiumRegion.values) {
      if (region.storageValue == value) return region;
    }
    return null;
  }
}

/// MVP kapsam anahtarı ve gizlenen rotalar.
abstract final class MvpConfig {
  /// `false` olursa tüm gizlemeler kalkar, uygulama eski haline döner.
  static const bool enabled = true;

  /// Gezinmeden gizlenen rotalar. Güvenlik / acil durum rotaları
  /// (/safety, /emergency, /sos...) bilinçli olarak bu listede DEĞİLDİR:
  /// alt gezinmede görünmezler ama derin bağlantıyla ulaşılabilir kalırlar.
  static const Set<String> hiddenRoutes = {
    // Ödeme / abonelik
    '/premium',
    '/subscriptions',
    // Sohbet
    '/chat',
    '/mood',
    // Alışveriş ve görevler
    '/shopping',
    '/tasks',
    '/smart-rotation',
    '/routines',
    '/routine/create',
    '/add-task',
    // Bütçe
    '/budget',
    // Fotoğraf paylaşımı ve anılar
    '/gallery',
    '/memories',
    '/album',
    '/memory-create',
    '/growth',
    // Çoklu aile
    '/family-manage',
    '/invite-code',
    '/family-map',
    '/live-location',
    // Mutfak, eğitim, aktiviteler, rozetler
    '/kitchen',
    '/education',
    '/activities',
    '/streak',
    '/leaderboard',
    // Yapay zekâ asistanı
    '/ai-assistant',
    // Arama ve kişiler
    '/call/contact-list',
    '/contacts',
    // Evraklar ekranı (belediye şablonları 4.-5. günde ayrı akışla gelir)
    '/documents',
    // Sağlık ve çocuk gelişimi
    '/family-health',
    '/child-development',
    '/health-card',
    '/health-card/edit',
    // Akıllı hatırlatmalar (tatil/evrak hatırlatmaları 2.-5. günlerde eklenir)
    '/smart-reminders',
    '/smart-reminder/create',
    // Konum ve güvenlik ekstraları
    '/location',
    '/location-tracking-settings',
    '/battery-analytics',
    '/safe-zones',
    '/safe-arrival',
    '/ambient-listening',
    '/flashlight',
    // Eski e-posta senkronu gizli kalır; 7.-9. gün akışı ayrı rotadadır
    // (/e-postadan-takvim, onay ekranlı öneriler).
    '/calendar-sync',
    // Çocuk yönetimi
    '/child-management',
    // Kaza algılama ayarları
    '/crash-settings',
    '/crash-history',
    '/crash-confirmation',
    '/crash-family-alert',
  };

  /// Parametreli rotalar (`/routine/123` gibi) desene göre gizlenir.
  static const List<String> hiddenRoutePrefixes = [
    '/routine/',
    '/smart-reminder/',
    '/child/',
  ];

  static bool isHiddenRoute(String location) {
    if (hiddenRoutes.contains(location)) return true;
    for (final prefix in hiddenRoutePrefixes) {
      if (location.startsWith(prefix)) return true;
    }
    return false;
  }
}
