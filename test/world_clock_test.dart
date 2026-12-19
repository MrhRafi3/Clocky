import 'package:clocky/models/city_timezone.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_10y.dart' as tz;

void main() {
  setUpAll(() {
    tz.initializeTimeZones();
  });

  group('World Clock IANA & DST accuracy', () {
    test('London switches between GMT (+00:00) and BST (+01:00)', () {
      final london = CityTimeZone.findById('Europe/London')!;
      final winterUtc = DateTime.utc(2026, 12, 19, 12, 0);
      final summerUtc = DateTime.utc(2026, 7, 15, 12, 0);

      expect(london.formatUtcOffset(nowUtc: winterUtc), 'UTC +00:00');
      expect(london.currentTime(nowUtc: winterUtc).hour, 12);

      expect(london.formatUtcOffset(nowUtc: summerUtc), 'UTC +01:00');
      expect(london.currentTime(nowUtc: summerUtc).hour, 13);
    });

    test('New York switches between EST (-05:00) and EDT (-04:00)', () {
      final ny = CityTimeZone.findById('America/New_York')!;
      final winterUtc = DateTime.utc(2026, 12, 19, 12, 0);
      final summerUtc = DateTime.utc(2026, 7, 15, 12, 0);

      expect(ny.formatUtcOffset(nowUtc: winterUtc), 'UTC -05:00');
      expect(ny.currentTime(nowUtc: winterUtc).hour, 7);

      expect(ny.formatUtcOffset(nowUtc: summerUtc), 'UTC -04:00');
      expect(ny.currentTime(nowUtc: summerUtc).hour, 8);
    });

    test(
      'Fractional offsets (Kolkata +05:30, Kathmandu +05:45) format accurately',
      () {
        final kolkata = CityTimeZone.findById('Asia/Kolkata')!;
        final kathmandu = CityTimeZone.findById('Asia/Kathmandu')!;
        final utc = DateTime.utc(2026, 12, 19, 10, 0);

        expect(kolkata.formatUtcOffset(nowUtc: utc), 'UTC +05:30');
        expect(kolkata.currentTime(nowUtc: utc).hour, 15);
        expect(kolkata.currentTime(nowUtc: utc).minute, 30);

        expect(kathmandu.formatUtcOffset(nowUtc: utc), 'UTC +05:45');
        expect(kathmandu.currentTime(nowUtc: utc).hour, 15);
        expect(kathmandu.currentTime(nowUtc: utc).minute, 45);
      },
    );
  });
}
