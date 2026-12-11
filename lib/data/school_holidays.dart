import 'dart:convert';

import 'package:flutter/services.dart';

import '../config/mvp_config.dart';
import '../services/hive_service.dart';

/// 2.-3. Gün — Belçika okul tatilleri (2026-2027 öğretim yılı).
///
/// Veri `assets/data/school_holidays_2026_2027.json` dosyasından gelir —
/// sunucu yok, gömülü veri. Kaynaklar ve kontrol tarihi JSON dosyasının
/// içindedir (Flaman: Vlaanderen.be; Fransız: Fédération
/// Wallonie-Bruxelles / enseignement.be; kontrol: 10 Aralık 2026).
/// Tarih uydurulmaz: kaynağı doğrulanamayan tarih veriye girilmez.
///
/// Okulun kendi ek kapalı günleri ayrı tutulur: Hive `settings` kutusunda
/// `customClosedDays` anahtarıyla JSON olarak saklanır ve resmi tatillerle
/// birlikte gösterilir.
class SchoolHoliday {
  const SchoolHoliday({
    required this.id,
    required this.nameTr,
    required this.nameOriginal,
    required this.start,
    required this.end,
    required this.isBreak,
    this.note,
    this.isCustom = false,
  });

  factory SchoolHoliday.fromJson(Map<String, dynamic> json) {
    return SchoolHoliday(
      id: json['id'] as String,
      nameTr: json['nameTr'] as String,
      nameOriginal: json['nameOriginal'] as String? ?? '',
      start: DateTime.parse(json['start'] as String),
      end: DateTime.parse(json['end'] as String),
      isBreak: json['type'] == 'break',
      note: json['note'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nameTr': nameTr,
        'nameOriginal': nameOriginal,
        'start': _isoDate(start),
        'end': _isoDate(end),
        'type': isBreak ? 'break' : 'single',
      };

  static String _isoDate(DateTime day) =>
      '${day.year}-${day.month.toString().padLeft(2, 0)}-${day.day.toString().padLeft(2, 0)}';

  final String id;

  /// Kullanıcıya gösterilen Türkçe ad.
  final String nameTr;

  /// Kaynaktaki özgün ad (doğrulama için).
  final String nameOriginal;

  /// Başlangıç günü (dahil).
  final DateTime start;

  /// Bitiş günü (dahil).
  final DateTime end;

  /// true: birden fazla gün süren tatil dönemi; false: tek gün.
  final bool isBreak;

  /// Varsa kaynak / belirsizlik notu.
  final String? note;

  /// true: okulun kendi eklediği kapalı gün (resmi takvimde yok).
  final bool isCustom;

  bool get isSingleDay =>
      start.year == end.year &&
      start.month == end.month &&
      start.day == end.day;

  bool contains(DateTime day) {
    final d = DateTime(day.year, day.month, day.day);
    return !d.isBefore(start) && !d.isAfter(end);
  }

  /// Tatil kaç gün sürer (başlangıç ve bitiş dahil).
  int get dayCount => end.difference(start).inDays + 1;
}

class SchoolHolidayCalendar {
  SchoolHolidayCalendar._(this._byRegion);

  static const String assetPath =
      'assets/data/school_holidays_2026_2027.json';

  /// Okulun ek kapalı günleri Hive `settings` kutusunda saklanır.
  static const String _customDaysKey = 'customClosedDays';

  final Map<BelgiumRegion, List<SchoolHoliday>> _byRegion;

  static SchoolHolidayCalendar? _cached;

  static Future<SchoolHolidayCalendar> load() async {
    final cached = _cached;
    if (cached != null) return cached;
    final raw = await rootBundle.loadString(assetPath);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final regions = decoded['regions'] as Map<String, dynamic>;
    final byRegion = <BelgiumRegion, List<SchoolHoliday>>{};
    for (final region in BelgiumRegion.values) {
      final regionJson = regions[region.storageValue] as Map<String, dynamic>?;
      final list = regionJson?['holidays'] as List<dynamic>? ?? [];
      byRegion[region] = list
          .map((e) => SchoolHoliday.fromJson(e as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => a.start.compareTo(b.start));
    }
    final calendar = SchoolHolidayCalendar._(byRegion);
    _cached = calendar;
    return calendar;
  }

  /// Seçili bölgenin resmi tatilleri (sıralı).
  List<SchoolHoliday> holidaysFor(BelgiumRegion region) =>
      List.unmodifiable(_byRegion[region] ?? const []);

  /// Seçili bölgenin resmi tatilleri + okulun ek kapalı günleri.
  List<SchoolHoliday> holidaysWithCustom(BelgiumRegion region) =>
      [...holidaysFor(region), ...customDays]
        ..sort((a, b) => a.start.compareTo(b.start));

  /// Belirli bir günde geçerli tatiller (resmi + okulun ek günleri).
  List<SchoolHoliday> holidaysOn(BelgiumRegion region, DateTime day) =>
      holidaysWithCustom(region).where((h) => h.contains(day)).toList();

  /// `from` gününden itibaren başlayan ilk tatil (bugün başlayan dahil).
  SchoolHoliday? nextHoliday(BelgiumRegion region, {DateTime? from}) {
    final today = from ?? DateTime.now();
    final startOfToday = DateTime(today.year, today.month, today.day);
    for (final holiday in holidaysFor(region)) {
      if (!holiday.end.isBefore(startOfToday)) return holiday;
    }
    return null;
  }

  /// Okulun ek kapalı günleri (tüm bölgeler için ortak — tek okul varsayılır).
  List<SchoolHoliday> get customDays {
    try {
      final raw = HiveService.getSetting(_customDaysKey);
      if (raw == null || raw.isEmpty) return const [];
      final list = jsonDecode(raw) as List<dynamic>;
      return list.map((e) {
        final map = e as Map<String, dynamic>;
        final base = SchoolHoliday.fromJson(map);
        return SchoolHoliday(
          id: base.id,
          nameTr: base.nameTr,
          nameOriginal: base.nameOriginal,
          start: base.start,
          end: base.end,
          isBreak: base.isBreak,
          isCustom: true,
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  /// Seçili günü okulun ek kapalı günü olarak ekle (tek dokunuş).
  /// Aynı gün zaten ekliyse veya resmi tatilse hiçbir şey yapmaz.
  Future<bool> addCustomClosedDay(DateTime day) async {
    final d = DateTime(day.year, day.month, day.day);
    final existing = customDays;
    if (existing.any((h) => h.contains(d))) return false;
    final id = 'custom-${d.year}${d.month.toString().padLeft(2, 0)}${d.day.toString().padLeft(2, 0)}';
    final updated = [
      ...existing,
      SchoolHoliday(
        id: id,
        nameTr: 'Okulun ek kapalı günü',
        nameOriginal: '',
        start: d,
        end: d,
        isBreak: false,
        isCustom: true,
      ),
    ];
    await HiveService.setSetting(
      _customDaysKey,
      jsonEncode(updated.map((h) => h.toJson()).toList()),
    );
    return true;
  }

  /// Okulun ek kapalı gününü kaldır.
  Future<void> removeCustomClosedDay(String id) async {
    final updated = customDays.where((h) => h.id != id).toList();
    await HiveService.setSetting(
      _customDaysKey,
      jsonEncode(updated.map((h) => h.toJson()).toList()),
    );
  }
}
