/// 7.-9. Gün — E-postadan tarih/saat/yer çıkarımı (kural tabanlı).
///
/// Okul, belediye ve randevu e-postalarındaki tarih bilgisi öneri olarak
/// çıkarılır; hiçbir şey sessizce takvime eklenmez (onay ekranı ayrıdır).
/// Türkçe, Felemenkçe ve Fransızca ay adları + Belçika'da yaygın sayısal
/// biçimler (23/01/2027, 22.01.2027, 2027-03-11) ve saat biçimleri
/// (saat 18.30, om 19.00 uur, 14u30, à 18h30) desteklenir.
///
/// Bu dosya saf Dart'tır (Flutter importu yok) — birim testiyle ve
/// `assets/data/email_test_fixtures.json` içindeki 20 örnek e-postayla
/// ölçülebilir. Yapay zekâ çıkarımı yalnızca yedek olarak düşünülür,
/// varsayılan değildir; maliyeti ve hatası ölçülmeden açılmaz.
class ExtractedEmailEvent {
  const ExtractedEmailEvent({this.date, this.timeLabel, this.place});

  /// Bulunan gün (saat bilgisi yoksa gün başlangıcı). Bulunamazsa null.
  final DateTime? date;

  /// "18:30" biçiminde saat; bulunamazsa null.
  final String? timeLabel;

  /// "Yer:" / "Locatie:" / "Lieu:" satırından yer; bulunamazsa null.
  final String? place;

  bool get hasDate => date != null;
}

abstract final class EmailDateExtractor {
  static const Map<String, int> _months = {
    'ocak': 1, 'januari': 1, 'janvier': 1, 'jan': 1, 'janv': 1,
    'şubat': 2, 'subat': 2, 'februari': 2, 'février': 2, 'fevrier': 2,
    'feb': 2, 'févr': 2, 'fevr': 2,
    'mart': 3, 'maart': 3, 'mars': 3, 'mrt': 3, 'mar': 3,
    'nisan': 4, 'april': 4, 'avril': 4, 'apr': 4, 'avr': 4,
    'mayıs': 5, 'mayis': 5, 'mei': 5, 'mai': 5,
    'haziran': 6, 'juni': 6, 'juin': 6, 'jun': 6,
    'temmuz': 7, 'juli': 7, 'juillet': 7, 'jul': 7, 'juil': 7,
    'ağustos': 8, 'agustos': 8, 'augustus': 8, 'août': 8, 'aout': 8,
    'aug': 8,
    'eylül': 9, 'eylul': 9, 'september': 9, 'septembre': 9, 'sep': 9,
    'sept': 9,
    'ekim': 10, 'oktober': 10, 'octobre': 10, 'okt': 10, 'oct': 10,
    'kasım': 11, 'kasim': 11, 'november': 11, 'novembre': 11, 'nov': 11,
    'aralık': 12, 'aralik': 12, 'december': 12, 'décembre': 12,
    'decembre': 12, 'dec': 12, 'déc': 12,
  };

  static String get _monthAlt {
    final names = _months.keys.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    return names.join('|');
  }

  /// [subject] + [body] içinden öneriyi çıkar. [referenceDate] e-postanın
  /// geliş günüdür ("yarın/morgen/demain" ve yılsız tarihler buna göre).
  static ExtractedEmailEvent extract({
    required String subject,
    required String body,
    required DateTime referenceDate,
  }) {
    final text = '$subject\n$body';
    return ExtractedEmailEvent(
      date: _findDate(text, referenceDate),
      timeLabel: _findTime(text),
      place: _findPlace(body),
    );
  }

  static String _norm(String s) => s.toLowerCase();

  static DateTime? _findDate(String text, DateTime reference) {
    final t = _norm(text);
    final candidates = <({int pos, DateTime date})>[];

    void add(int pos, int year, int month, int day) {
      if (month < 1 || month > 12 || day < 1 || day > 31) return;
      final date = DateTime(year, month, day);
      // DateTime taşmayı sessizce düzeltir (örn. 31 Şubat -> 3 Mart);
      // gerçekte olmayan tarihi ele.
      if (date.year != year || date.month != month || date.day != day) return;
      candidates.add((pos: pos, date: date));
    }

    // ISO: 2027-03-11
    for (final m in RegExp(r'\b(20\d{2})-(\d{1,2})-(\d{1,2})\b').allMatches(t)) {
      add(m.start, int.parse(m.group(1)!), int.parse(m.group(2)!),
          int.parse(m.group(3)!));
    }
    // Sayısal gün/ay/yıl: 23/01/2027, 22.01.2027 (Belçika biçimi, gün önce)
    for (final m
        in RegExp(r'\b(\d{1,2})[/.\-](\d{1,2})[/.\-](20\d{2})\b').allMatches(t)) {
      add(m.start, int.parse(m.group(3)!), int.parse(m.group(2)!),
          int.parse(m.group(1)!));
    }
    // Aralık başlangıcı: 12-14 Mayıs 2027
    for (final m in RegExp('\\b(\\d{1,2})\\s*-\\s*\\d{1,2}\\s+($_monthAlt)\\.?\\s+(20\\d{2})\\b')
        .allMatches(t)) {
      add(m.start, int.parse(m.group(3)!), _months[m.group(2)!]!,
          int.parse(m.group(1)!));
    }
    // Gün ay yıl: 15 Ocak 2027 / 16 januari 2027 / 23 janvier 2027
    for (final m in RegExp('\\b(\\d{1,2})(?:er|e|ste)?\\s+($_monthAlt)\\.?\\s+(20\\d{2})\\b')
        .allMatches(t)) {
      add(m.start, int.parse(m.group(3)!), _months[m.group(2)!]!,
          int.parse(m.group(1)!));
    }
    // Yılsız gün ay: 29 Ocak (yıl geliş tarihine göre; geçmişse gelecek yıl)
    for (final m in RegExp('\\b(\\d{1,2})\\s+($_monthAlt)\\.?(?!\\s+20\\d{2})\\b')
        .allMatches(t)) {
      final month = _months[m.group(2)!]!;
      final day = int.parse(m.group(1)!);
      var year = reference.year;
      var candidate = DateTime(year, month, day);
      final refDay = DateTime(reference.year, reference.month, reference.day);
      if (candidate.isBefore(refDay.subtract(const Duration(days: 1)))) {
        year += 1;
        candidate = DateTime(year, month, day);
      }
      add(m.start, year, month, day);
    }
    // Göreli: yarın / morgen / demain
    for (final word in ['yarın', 'yarin', 'morgen', 'demain']) {
      for (final m in RegExp('\\b$word\\b').allMatches(t)) {
        final tomorrow = DateTime(reference.year, reference.month, reference.day)
            .add(const Duration(days: 1));
        candidates.add((pos: m.start, date: tomorrow));
      }
    }

    if (candidates.isEmpty) return null;

    // Puanlama: son başvuru tarihini etkinlik tarihinden ayır.
    // "uiterlijk 20 januari inschrijven ... feest op 28 januari" gibi
    // e-postalarda etkinlik tarihi kazanmalıdır.
    ({int score, int pos, DateTime date})? best;
    final seen = <String>{};
    for (final candidate in candidates) {
      final key = '${candidate.pos}-${candidate.date.toIso8601String()}';
      if (!seen.add(key)) continue;
      final windowStart = candidate.pos - 60 < 0 ? 0 : candidate.pos - 60;
      final before = t.substring(windowStart, candidate.pos);
      final afterEnd =
          candidate.pos + 60 > t.length ? t.length : candidate.pos + 60;
      final after = t.substring(candidate.pos, afterEnd);
      var score = 0;
      if (before.contains('uiterlijk') ||
          before.contains('en geç') ||
          before.contains('avant le') ||
          before.contains('deadline')) {
        score -= 5;
      }
      if (after.contains('kadar')) score -= 3;
      const eventWords = [
        'op ', 'le ', 'tarihinde', 'tarihleri', 'plaats op', 'aura lieu',
        'yapılacaktır', 'gepland', 'prévu', 'prevu', 'açık olacaktır',
      ];
      if (eventWords.any(before.contains)) score += 2;
      if (best == null ||
          score > best.score ||
          (score == best.score && candidate.pos < best.pos)) {
        best = (score: score, pos: candidate.pos, date: candidate.date);
      }
    }
    return best?.date;
  }

  static String? _findTime(String text) {
    final t = _norm(text);
    final patterns = <RegExp>[
      RegExp(r'\bsaati?\s*(\d{1,2})[.:](\d{2})\b'),
      RegExp(r'\b(\d{1,2})u(\d{2})\b'),
      RegExp(r'\b(\d{1,2})h(\d{2})\b'),
      RegExp(r'\bom\s+(\d{1,2})[.:](\d{2})(?:\s*uur)?\b'),
      RegExp(r'\bà\s+(\d{1,2})[.:](\d{2})\b'),
      RegExp(r'\b(\d{1,2})[.:](\d{2})\s*uur\b'),
      RegExp(r'\b(\d{1,2}):(\d{2})\b'),
      RegExp(r'\bsaati?\s*(\d{1,2})\b'),
    ];
    ({int pos, String label})? best;
    for (final pattern in patterns) {
      final m = pattern.firstMatch(t);
      if (m == null) continue;
      final hour = int.parse(m.group(1)!);
      final minute = m.groupCount >= 2 && m.group(2) != null
          ? int.parse(m.group(2)!)
          : 0;
      if (hour > 23 || minute > 59) continue;
      final label =
          '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
      if (best == null || m.start < best.pos) {
        best = (pos: m.start, label: label);
      }
    }
    return best?.label;
  }

  static String? _findPlace(String body) {
    final m = RegExp(
      r'(?:^|\n)\s*(?:yer|adres|locatie|plaats|lieu|adresse)\s*:\s*(.+)',
      caseSensitive: false,
    ).firstMatch(body);
    return m?.group(1)?.trim();
  }
}
