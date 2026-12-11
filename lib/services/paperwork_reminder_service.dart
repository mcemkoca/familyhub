import '../data/municipal_paperwork.dart';
import 'notification_service.dart';

/// 4.-5. Gün — Belediye evrağı hatırlatmaları.
///
/// Son tarihe **30 / 7 / 1 gün** kala, saat 09.00'da yerel bildirim
/// planlanır. Tatil hatırlatmalarıyla (2.-3. gün) aynı desen: mevcut
/// `NotificationService` kullanılır, yeni bağımlılık ve sunucu yok.
/// İzin verilmediyse bildirim sessizce atlanır; evrak ve son tarihi
/// takvimde ve evrak listesinde uygulama içinden yine görünür.
abstract final class PaperworkReminderService {
  static const List<int> reminderDaysBefore = [30, 7, 1];

  /// Evrak için hatırlatmaları kur; kurulan bildirim id'lerini döner.
  /// Çağıran taraf id'leri evrağa yazıp saklar (iptal için).
  static Future<List<int>> scheduleForItem(PaperworkItem item) async {
    await cancelForItem(item);
    if (item.displayStatus == PaperworkStatus.completed) return const [];
    final ids = <int>[];
    // Evrağa özel, çakışması düşük id aralığı (tatil id'leri 7000+).
    final base = 8100 + (item.createdAt.millisecondsSinceEpoch % 800) * 3;
    for (var i = 0; i < reminderDaysBefore.length; i++) {
      final daysBefore = reminderDaysBefore[i];
      final date = DateTime(
        item.deadline.year,
        item.deadline.month,
        item.deadline.day,
        9,
      ).subtract(Duration(days: daysBefore));
      if (date.isBefore(DateTime.now())) continue;
      final id = base + i;
      try {
        await NotificationService.scheduleNotification(
          id: id,
          title: 'Belediye evrağı: ${item.titleTr}',
          body: daysBefore == 1
              ? 'Yarın son tarih. Evrağı kontrol et.'
              : 'Son tarihe $daysBefore gün kaldı.',
          scheduledDate: date,
          payload: 'paperwork:${item.id}',
        );
        ids.add(id);
      } catch (_) {
        // Bildirim izni yoksa veya planlama başarısızsa atla.
      }
    }
    return ids;
  }

  /// Evrağın daha önce kurulan hatırlatmalarını iptal et.
  static Future<void> cancelForItem(PaperworkItem item) async {
    for (final id in item.notificationIds) {
      try {
        await NotificationService.cancelNotification(id);
      } catch (_) {}
    }
  }
}
