import 'dart:convert';

import 'package:flutter/services.dart';

import '../services/hive_service.dart';

/// 4.-5. Gün — Belediye evrakları (8 şablon).
///
/// Şablon içeriği `assets/data/municipal_paperwork.json` dosyasından gelir.
/// İçerik 11 Aralık 2026'da resmi Belçika kaynaklarından doğrulandı;
/// doğrulanamayan noktalar her şablonda `flags` alanında açıkça işaretlidir
/// ve kullanıcıya da gösterilir. Son tarih veya belge listesi uydurulmaz.
///
/// Kullanıcının eklediği evraklar Hive `settings` kutusunda
/// `mvpPaperworkItems` anahtarıyla JSON olarak saklanır (bölge seçimi ve
/// okulun ek kapalı günleriyle aynı desen). Sunucu yok.
class PaperworkTemplate {
  const PaperworkTemplate({
    required this.id,
    required this.titleTr,
    required this.titleNl,
    required this.titleFr,
    required this.whatTr,
    required this.whereTr,
    required this.deadlineTr,
    required this.documentsTr,
    required this.documentsNoteTr,
    required this.officialLinks,
    required this.flags,
    this.amountsNoteTr,
  });

  factory PaperworkTemplate.fromJson(Map<String, dynamic> json) {
    List<String> strings(String key) =>
        (json[key] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList();
    return PaperworkTemplate(
      id: json['id'] as String,
      titleTr: json['title_tr'] as String,
      titleNl: json['title_nl'] as String? ?? '',
      titleFr: json['title_fr'] as String? ?? '',
      whatTr: json['what_tr'] as String? ?? '',
      whereTr: json['where_tr'] as String? ?? '',
      deadlineTr: json['deadline_tr'] as String? ?? '',
      documentsTr: strings('documents_tr'),
      documentsNoteTr: json['documents_note_tr'] as String? ?? '',
      officialLinks: strings('official_links'),
      flags: strings('flags'),
      amountsNoteTr: json['amounts_note_tr'] as String?,
    );
  }

  final String id;
  final String titleTr;
  final String titleNl;
  final String titleFr;

  /// Sade Türkçe ile ne olduğu.
  final String whatTr;

  /// Nereye başvurulacağı.
  final String whereTr;

  /// Son tarih kuralı (şablon metni; kullanıcının kendi tarihi ayrıca girilir).
  final String deadlineTr;

  final List<String> documentsTr;
  final String documentsNoteTr;
  final List<String> officialLinks;

  /// Doğrulanamayan / dikkat edilmesi gereken noktalar.
  final List<String> flags;

  final String? amountsNoteTr;
}

class PaperworkCatalog {
  PaperworkCatalog._({
    required this.templates,
    required this.disclaimerTr,
    required this.checkedAt,
    required this.reminderDaysBefore,
  });

  static const String assetPath = 'assets/data/municipal_paperwork.json';

  final List<PaperworkTemplate> templates;
  final String disclaimerTr;
  final String checkedAt;
  final List<int> reminderDaysBefore;

  static PaperworkCatalog? _cached;

  static Future<PaperworkCatalog> load() async {
    final cached = _cached;
    if (cached != null) return cached;
    final raw = await rootBundle.loadString(assetPath);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final catalog = PaperworkCatalog._(
      templates: (decoded['templates'] as List<dynamic>? ?? const [])
          .map((e) => PaperworkTemplate.fromJson(e as Map<String, dynamic>))
          .toList(),
      disclaimerTr: decoded['disclaimer_tr'] as String? ??
          'Resmi bilgi değildir, belediyenizden teyit edin.',
      checkedAt: decoded['checked_at'] as String? ?? '',
      reminderDaysBefore:
          (decoded['reminder_schedule_days_before'] as List<dynamic>? ??
                  const [30, 7, 1])
              .map((e) => (e as num).toInt())
              .toList(),
    );
    _cached = catalog;
    return catalog;
  }
}

/// Evrak durumu: Bekliyor — Tamamlandı — Süresi doldu.
enum PaperworkStatus {
  waiting('bekliyor', 'Bekliyor'),
  completed('tamamlandi', 'Tamamlandı'),
  expired('suresi_doldu', 'Süresi doldu');

  const PaperworkStatus(this.storageValue, this.label);

  final String storageValue;
  final String label;

  static PaperworkStatus fromStorageValue(String? value) {
    for (final status in PaperworkStatus.values) {
      if (status.storageValue == value) return status;
    }
    return PaperworkStatus.waiting;
  }
}

/// Kullanıcının şablondan eklediği tek evrak (kendi son tarihiyle).
class PaperworkItem {
  const PaperworkItem({
    required this.id,
    required this.templateId,
    required this.titleTr,
    required this.deadline,
    required this.status,
    required this.createdAt,
    this.notificationIds = const [],
  });

  factory PaperworkItem.fromJson(Map<String, dynamic> json) {
    return PaperworkItem(
      id: json['id'] as String,
      templateId: json['templateId'] as String? ?? '',
      titleTr: json['titleTr'] as String? ?? '',
      deadline: DateTime.parse(json['deadline'] as String),
      status: PaperworkStatus.fromStorageValue(json['status'] as String?),
      createdAt: DateTime.parse(json['createdAt'] as String),
      notificationIds: (json['notificationIds'] as List<dynamic>? ?? const [])
          .map((e) => (e as num).toInt())
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'templateId': templateId,
        'titleTr': titleTr,
        'deadline': _isoDate(deadline),
        'status': status.storageValue,
        'createdAt': createdAt.toIso8601String(),
        'notificationIds': notificationIds,
      };

  static String _isoDate(DateTime day) =>
      '${day.year}-${day.month.toString().padLeft(2, 0)}-${day.day.toString().padLeft(2, 0)}';

  final String id;
  final String templateId;
  final String titleTr;

  /// Kullanıcının girdiği son tarih (gün).
  final DateTime deadline;

  /// Saklanan durum (bekliyor / tamamlandi). Süresi doldu hesaplanır.
  final PaperworkStatus status;
  final DateTime createdAt;
  final List<int> notificationIds;

  /// Gösterilecek durum: son tarih geçtiyse ve tamamlanmadıysa süresi doldu.
  PaperworkStatus get displayStatus {
    if (status == PaperworkStatus.completed) return status;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(deadline.year, deadline.month, deadline.day);
    return day.isBefore(today)
        ? PaperworkStatus.expired
        : PaperworkStatus.waiting;
  }

  int get daysLeft {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return DateTime(deadline.year, deadline.month, deadline.day)
        .difference(today)
        .inDays;
  }

  bool isOnDay(DateTime day) =>
      deadline.year == day.year &&
      deadline.month == day.month &&
      deadline.day == day.day;

  PaperworkItem copyWith({
    PaperworkStatus? status,
    List<int>? notificationIds,
  }) {
    return PaperworkItem(
      id: id,
      templateId: templateId,
      titleTr: titleTr,
      deadline: deadline,
      status: status ?? this.status,
      createdAt: createdAt,
      notificationIds: notificationIds ?? this.notificationIds,
    );
  }
}

/// Kullanıcı evraklarının yerel saklaması (Hive `settings`).
abstract final class PaperworkStore {
  static const String _itemsKey = 'mvpPaperworkItems';

  static List<PaperworkItem> get items {
    try {
      final raw = HiveService.getSetting(_itemsKey);
      if (raw == null || raw.isEmpty) return const [];
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => PaperworkItem.fromJson(e as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => a.deadline.compareTo(b.deadline));
    } catch (_) {
      return const [];
    }
  }

  static Future<void> _saveAll(List<PaperworkItem> items) async {
    await HiveService.setSetting(
      _itemsKey,
      jsonEncode(items.map((item) => item.toJson()).toList()),
    );
  }

  static Future<PaperworkItem> add({
    required PaperworkTemplate template,
    required DateTime deadline,
  }) async {
    final now = DateTime.now();
    final item = PaperworkItem(
      id: '${template.id}-${now.millisecondsSinceEpoch}',
      templateId: template.id,
      titleTr: template.titleTr,
      deadline: DateTime(deadline.year, deadline.month, deadline.day),
      status: PaperworkStatus.waiting,
      createdAt: now,
    );
    await _saveAll([...items, item]);
    return item;
  }

  static Future<void> update(PaperworkItem item) async {
    await _saveAll([
      for (final existing in items)
        if (existing.id == item.id) item else existing,
    ]);
  }

  static Future<void> remove(String id) async {
    await _saveAll(items.where((item) => item.id != id).toList());
  }
}
