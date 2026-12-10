import '../config/mvp_config.dart';
import '../data/school_holidays.dart';
import 'hive_service.dart';
import 'notification_service.dart';

/// 2.-3. Gün — Okul tatili hatırlatmaları.
///
/// Her tatil başlamadan **14 gün** ve **3 gün** önce, saat 09.00'da tek bir
/// yerel bildirim planlanır. Bildirimler mevcut `NotificationService`
/// (flutter_local_notifications, main.dart'ta zaten başlatılıyor)
/// üzerinden gönderilir; yeni bağımlılık ve sunucu yok.
///
/// Planlama idempotenttir: aynı bölge + öğretim yılı için bir kez yapılır,
/// bölge değişirse eski hatırlatmalar iptal edilip yenileri kurulur.
/// İzin verilmediyse bildirim sessizce atlanır; yaklaşan hatırlatmalar
/// takvim ekranında uygulama içinden de gösterilir.
class HolidayReminderService {
  static const String _scheduledForKey = 'holidayRemindersScheduledFor';
  static const String _scheduledIdsKey = 'holidayReminderIds';
  static const String _schoolYear = '2026-2027';

  /// Hatırlatma günleri: tatil başlamadan kaç gün önce.
  static const List<int> reminderDaysBefore = [14, 3];

  /// Seçili bölge için hatırlatmaları kur (gerekirse eski planı yenile).
  /// Takvim ekranı açıldığında çağrılır; kullanıcı bir şey yapmaz.
  static Future<void> scheduleForRegion(
    BelgiumRegion region,
    List<SchoolHoliday> holidays,
  ) async {
    try {
      final marker = '${region.storageValue}:$_schoolYear';
      if (HiveService.getSetting(_scheduledForKey) == marker) return;
      await cancelScheduled();
      final ids = <int>[];
      var index = 0;
      for (final holiday in holidays) {
        for (final daysBefore in reminderDaysBefore) {
          final date = DateTime(
            holiday.start.year,
            holiday.start.month,
            holiday.start.day,
            9,
          ).subtract(Duration(days: daysBefore));
          if (date.isBefore(DateTime.now())) continue;
          final id = 7000 + index;
          index++;
          try {
            await NotificationService.scheduleNotification(
              id: id,
              title: 'Okul tatili yaklaşıyor',
              body:
                  '${holiday.nameTr} ${daysBefore == 14 ? '2 hafta' : '3 gün'} sonra başlıyor.',
              scheduledDate: date,
              payload: 'holiday:${holiday.id}',
            );
            ids.add(id);
          } catch (_) {
            // Bildirim izni yoksa veya planlama başarısızsa atla;
            // takvim ekranındaki uygulama içi liste yine görünür.
          }
        }
      }
      await HiveService.setSetting(_scheduledForKey, marker);
      await HiveService.setSetting(
        _scheduledIdsKey,
        ids.map((id) => id.toString()).join(','),
      );
    } catch (_) {
      // Hatırlatma kurulumu asla uygulamanın açılmasını engellemez.
    }
  }

  /// Daha önce kurulan tatil hatırlatmalarını iptal et.
  static Future<void> cancelScheduled() async {
    try {
      final raw = HiveService.getSetting(_scheduledIdsKey);
      if (raw != null && raw.isNotEmpty) {
        for (final part in raw.split(',')) {
          final id = int.tryParse(part);
          if (id != null) {
            try {
              await NotificationService.cancelNotification(id);
            } catch (_) {}
          }
        }
      }
      await HiveService.setSetting(_scheduledForKey, '');
      await HiveService.setSetting(_scheduledIdsKey, '');
    } catch (_) {}
  }

  /// Yaklaşan hatırlatmalar (uygulama içi gösterim için).
  static List<({SchoolHoliday holiday, int daysBefore, DateTime date})>
      upcomingReminders(
    List<SchoolHoliday> holidays, {
    DateTime? from,
  }) {
    final now = from ?? DateTime.now();
    final result = <({SchoolHoliday holiday, int daysBefore, DateTime date})>[];
    for (final holiday in holidays) {
      for (final daysBefore in reminderDaysBefore) {
        final date = DateTime(
          holiday.start.year,
          holiday.start.month,
          holiday.start.day,
          9,
        ).subtract(Duration(days: daysBefore));
        if (!date.isBefore(now)) {
          result.add((holiday: holiday, daysBefore: daysBefore, date: date));
        }
      }
    }
    result.sort((a, b) => a.date.compareTo(b.date));
    return result;
  }
}
