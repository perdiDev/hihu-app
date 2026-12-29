import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/models/task_priority.dart';
import 'package:hihuu/utils/smart_quick_add_parser.dart';

void main() {
  final fixedNow = DateTime(2026, 12, 29, 10, 0); // Tuesday

  group('SmartQuickAddParser', () {
    test('parses Indonesian date, 24h time, priority, star, and tags', () {
      final parsed = SmartQuickAddParser.parse(
        'Kirim laporan besok 14:00 !p1 !star #kerja #urgent',
        now: fixedNow,
      );

      expect(parsed.title, 'Kirim laporan');
      expect(parsed.due, DateTime(2026, 12, 30));
      expect(parsed.dueTime, '14:00');
      expect(parsed.priority, TaskPriority.high);
      expect(parsed.isStarred, isTrue);
      expect(parsed.tags, ['kerja', 'urgent']);
      expect(parsed.notes, '#kerja #urgent');
      expect(parsed.hasMetadata, isTrue);
    });

    test('parses English tokens and am/pm time', () {
      final parsed = SmartQuickAddParser.parse(
        'Team sync tomorrow 2:30pm !med',
        now: fixedNow,
      );

      expect(parsed.title, 'Team sync');
      expect(parsed.due, DateTime(2026, 12, 30));
      expect(parsed.dueTime, '14:30');
      expect(parsed.priority, TaskPriority.medium);
    });

    test('parses jam prefix and defaults to today when only time is given', () {
      final parsed = SmartQuickAddParser.parse(
        'Minum vitamin jam 9.30 !low',
        now: fixedNow,
      );

      expect(parsed.title, 'Minum vitamin');
      expect(parsed.due, DateTime(2026, 12, 29));
      expect(parsed.dueTime, '09:30');
      expect(parsed.priority, TaskPriority.low);
    });

    test('parses weekday names and ISO dates', () {
      final friday = SmartQuickAddParser.parse(
        'Demo produk jumat',
        now: fixedNow, // Tuesday 29 Dec
      );
      expect(friday.title, 'Demo produk');
      expect(friday.due, DateTime(2027, 1, 1));

      final iso = SmartQuickAddParser.parse(
        'Bayar tagihan 2027-01-15',
        now: fixedNow,
      );
      expect(iso.title, 'Bayar tagihan');
      expect(iso.due, DateTime(2027, 1, 15));
    });

    test('keeps plain text intact when no shortcuts are present', () {
      final parsed = SmartQuickAddParser.parse('Beli susu', now: fixedNow);
      expect(parsed.title, 'Beli susu');
      expect(parsed.hasMetadata, isFalse);
      expect(parsed.due, isNull);
      expect(parsed.dueTime, isNull);
      expect(parsed.priority, TaskPriority.none);
      expect(parsed.isStarred, isFalse);
      expect(parsed.tags, isEmpty);
    });

    test('falls back to raw string when input has only metadata tokens', () {
      final parsed = SmartQuickAddParser.parse('besok !p1', now: fixedNow);
      expect(parsed.title, 'besok !p1');
    });
  });
}
