import 'dart:convert';

import 'package:familyhub/services/email_date_extractor.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// 7.-9. Gün kabul ölçümü: 20 test e-postasında tarih doğru çıkarılmalı
/// (hedef en az %70). Fixture'lar uygulamanın da kullandığı gömülü
/// test e-postalarıdır; gerçek Gmail verisi değildir.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('20 test e-postasında tarih/saat/yer çıkarımı', () async {
    final raw =
        await rootBundle.loadString('assets/data/email_test_fixtures.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final emails = decoded['emails'] as List<dynamic>;
    expect(emails.length, 20);

    var correctDates = 0;
    for (final entry in emails) {
      final email = entry as Map<String, dynamic>;
      final expected = email['expected'] as Map<String, dynamic>;
      final got = EmailDateExtractor.extract(
        subject: email['subject'] as String,
        body: email['body'] as String,
        referenceDate: DateTime.parse(email['received_at'] as String),
      );
      final gotDate = got.date == null
          ? null
          : '${got.date!.year}-${got.date!.month.toString().padLeft(2, '0')}-${got.date!.day.toString().padLeft(2, '0')}';
      if (gotDate == expected['date']) correctDates++;
      expect(gotDate, expected['date'], reason: '${email['id']} tarih');
      expect(got.timeLabel, expected['time'], reason: '${email['id']} saat');
      expect(got.place, expected['place'], reason: '${email['id']} yer');
    }
    // Kabul eşiği: en az %70 (14/20).
    expect(correctDates, greaterThanOrEqualTo(14));
  });
}
