import 'dart:convert';

import 'package:flutter/services.dart';

import '../services/email_date_extractor.dart';
import '../services/hive_service.dart';

/// 7.-9. Gün — E-postadan takvime: öneri, onay ve yerel saklama.
///
/// Akış: e-posta gelir -> tarih/saat/yer önerisi çıkarılır -> kullanıcı
/// öneriyi görür, onaylar veya düzeltir -> ancak o zaman etkinlik aile
/// takvimine girer. Hiçbir şey sessizce eklenmez. Yanlış çıkarımda tek
/// dokunuşla "bu bir etkinlik değil" işareti konur ve öneri bir daha
/// gösterilmez.
///
/// Gmail bağlantısı bu sürümde STUB'dır (aşağıya bakın): canlı Gmail
/// senkronu yoktur, onay ekranı gömülü 20 test e-postasıyla çalışır.
/// Onaylanan etkinlikler ve reddedilen öneriler Hive `settings`
/// kutusunda saklanır (bölge/evraklarla aynı desen), sunucu yok.
class EmailSuggestion {
  const EmailSuggestion({
    required this.id,
    required this.from,
    required this.subject,
    required this.body,
    required this.receivedAt,
    required this.extracted,
  });

  final String id;
  final String from;
  final String subject;
  final String body;
  final DateTime receivedAt;
  final ExtractedEmailEvent extracted;

  String get title => subject;
}

/// Kullanıcının onayladığı, takvime giren etkinlik.
class ApprovedEmailEvent {
  const ApprovedEmailEvent({
    required this.id,
    required this.sourceSuggestionId,
    required this.title,
    required this.date,
    this.timeLabel,
    this.place,
  });

  factory ApprovedEmailEvent.fromJson(Map<String, dynamic> json) {
    return ApprovedEmailEvent(
      id: json['id'] as String,
      sourceSuggestionId: json['sourceSuggestionId'] as String? ?? '',
      title: json['title'] as String? ?? '',
      date: DateTime.parse(json['date'] as String),
      timeLabel: json['timeLabel'] as String?,
      place: json['place'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'sourceSuggestionId': sourceSuggestionId,
        'title': title,
        'date':
            '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
        'timeLabel': timeLabel,
        'place': place,
      };

  final String id;
  final String sourceSuggestionId;
  final String title;
  final DateTime date;
  final String? timeLabel;
  final String? place;

  bool isOnDay(DateTime day) =>
      date.year == day.year && date.month == day.month && date.day == day.day;
}

/// E-posta önerilerinin kaynağı. Canlı Gmail bağlandığında bu arayüzün
/// gerçek uygulaması yazılır; onay ekranı değişmez.
abstract interface class EmailSuggestionSource {
  /// Kaynağın kullanıcıya gösterilecek adı.
  String get labelTr;

  /// true ise canlı hesap bağlı değildir (test verisi gösterilir).
  bool get isStub;

  Future<List<EmailSuggestion>> fetchSuggestions();
}

/// STUB kaynak: Gmail OAuth henüz bağlı değil. Gömülü 20 test e-postasını
/// (okul + belediye, TR/NL/FR) öneri olarak sunar; böylece onay akışı
/// gerçek hesap olmadan test edilebilir. Bu bir senkron değildir ve
/// ekranda açıkça "test e-postaları" diye etiketlenir.
class StubEmailSuggestionSource implements EmailSuggestionSource {
  static const String assetPath = 'assets/data/email_test_fixtures.json';

  @override
  String get labelTr => 'Test e-postaları (Gmail henüz bağlı değil)';

  @override
  bool get isStub => true;

  @override
  Future<List<EmailSuggestion>> fetchSuggestions() async {
    final raw = await rootBundle.loadString(assetPath);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final emails = decoded['emails'] as List<dynamic>? ?? const [];
    return emails.map((e) {
      final map = e as Map<String, dynamic>;
      final subject = map['subject'] as String? ?? '';
      final body = map['body'] as String? ?? '';
      final receivedAt =
          DateTime.tryParse(map['received_at'] as String? ?? '') ??
              DateTime.now();
      return EmailSuggestion(
        id: map['id'] as String,
        from: map['from'] as String? ?? '',
        subject: subject,
        body: body,
        receivedAt: receivedAt,
        extracted: EmailDateExtractor.extract(
          subject: subject,
          body: body,
          referenceDate: receivedAt,
        ),
      );
    }).toList();
  }
}

/// Onaylanan etkinliklerin ve "bu bir etkinlik değil" işaretlerinin
/// yerel saklaması (Hive `settings`).
abstract final class EmailEventStore {
  static const String _approvedKey = 'mvpEmailEvents';
  static const String _dismissedKey = 'mvpEmailDismissedIds';

  static List<ApprovedEmailEvent> get approved {
    try {
      final raw = HiveService.getSetting(_approvedKey);
      if (raw == null || raw.isEmpty) return const [];
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => ApprovedEmailEvent.fromJson(e as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => a.date.compareTo(b.date));
    } catch (_) {
      return const [];
    }
  }

  static Set<String> get dismissedIds {
    try {
      final raw = HiveService.getSetting(_dismissedKey);
      if (raw == null || raw.isEmpty) return const {};
      final list = jsonDecode(raw) as List<dynamic>;
      return list.map((e) => e.toString()).toSet();
    } catch (_) {
      return const {};
    }
  }

  static Future<ApprovedEmailEvent> approve({
    required EmailSuggestion suggestion,
    required String title,
    required DateTime date,
    String? timeLabel,
    String? place,
  }) async {
    final event = ApprovedEmailEvent(
      id: 'email-${suggestion.id}-${DateTime.now().millisecondsSinceEpoch}',
      sourceSuggestionId: suggestion.id,
      title: title,
      date: DateTime(date.year, date.month, date.day),
      timeLabel: timeLabel,
      place: place,
    );
    final updated = [
      ...approved.where((e) => e.sourceSuggestionId != suggestion.id),
      event,
    ];
    await HiveService.setSetting(
      _approvedKey,
      jsonEncode(updated.map((e) => e.toJson()).toList()),
    );
    return event;
  }

  /// "Bu bir etkinlik değil": öneriyi bir daha gösterme.
  static Future<void> dismiss(String suggestionId) async {
    final updated = {...dismissedIds, suggestionId};
    await HiveService.setSetting(_dismissedKey, jsonEncode(updated.toList()));
  }

  static Future<void> removeApproved(String eventId) async {
    final updated = approved.where((e) => e.id != eventId).toList();
    await HiveService.setSetting(
      _approvedKey,
      jsonEncode(updated.map((e) => e.toJson()).toList()),
    );
  }
}
