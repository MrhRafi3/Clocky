import 'package:timezone/timezone.dart' as tz;

class CityTimeZone {
  final String id;
  final String cityName;
  final String country;

  /// IANA time zone identifier (e.g. `Europe/London`).
  /// `null` represents the device's local time zone.
  final String? ianaTimeZone;

  const CityTimeZone({
    required this.id,
    required this.cityName,
    required this.country,
    required this.ianaTimeZone,
  });

  /// Returns a wall-clock [DateTime] representing the current local time in
  /// this city, accurate across Daylight Saving Time transitions.
  DateTime currentTime({DateTime? nowUtc}) {
    final referenceUtc = (nowUtc ?? DateTime.now().toUtc()).toUtc();
    if (ianaTimeZone == null) {
      return referenceUtc.toLocal();
    }
    final location = tz.getLocation(ianaTimeZone!);
    final tzTime = tz.TZDateTime.from(referenceUtc, location);
    return DateTime(
      tzTime.year,
      tzTime.month,
      tzTime.day,
      tzTime.hour,
      tzTime.minute,
      tzTime.second,
      tzTime.millisecond,
      tzTime.microsecond,
    );
  }

  /// Returns the current UTC offset duration for this city at [nowUtc].
  Duration utcOffset({DateTime? nowUtc}) {
    final referenceUtc = (nowUtc ?? DateTime.now().toUtc()).toUtc();
    if (ianaTimeZone == null) {
      return referenceUtc.toLocal().timeZoneOffset;
    }
    final location = tz.getLocation(ianaTimeZone!);
    final tzTime = tz.TZDateTime.from(referenceUtc, location);
    return tzTime.timeZoneOffset;
  }

  /// Formats the current UTC offset (e.g. `UTC +06:00`, `UTC -05:00`).
  String formatUtcOffset({DateTime? nowUtc}) {
    final offset = utcOffset(nowUtc: nowUtc);
    final totalMinutes = offset.inMinutes;
    final sign = totalMinutes >= 0 ? '+' : '-';
    final absMinutes = totalMinutes.abs();
    final hours = (absMinutes ~/ 60).toString().padLeft(2, '0');
    final minutes = (absMinutes % 60).toString().padLeft(2, '0');
    return 'UTC $sign$hours:$minutes';
  }

  static CityTimeZone? findById(String id) {
    for (final city in allPopularCities) {
      if (city.id == id) return city;
    }
    return null;
  }
}

const List<CityTimeZone> allPopularCities = [
  CityTimeZone(
    id: 'local',
    cityName: 'LOCAL',
    country: 'Device Time',
    ianaTimeZone: null,
  ),
  CityTimeZone(
    id: 'Asia/Dhaka',
    cityName: 'DHAKA',
    country: 'Bangladesh',
    ianaTimeZone: 'Asia/Dhaka',
  ),
  CityTimeZone(
    id: 'Europe/London',
    cityName: 'LONDON',
    country: 'United Kingdom',
    ianaTimeZone: 'Europe/London',
  ),
  CityTimeZone(
    id: 'America/New_York',
    cityName: 'NEW YORK',
    country: 'United States',
    ianaTimeZone: 'America/New_York',
  ),
  CityTimeZone(
    id: 'America/Chicago',
    cityName: 'CHICAGO',
    country: 'United States',
    ianaTimeZone: 'America/Chicago',
  ),
  CityTimeZone(
    id: 'America/Los_Angeles',
    cityName: 'LOS ANGELES',
    country: 'United States',
    ianaTimeZone: 'America/Los_Angeles',
  ),
  CityTimeZone(
    id: 'America/Toronto',
    cityName: 'TORONTO',
    country: 'Canada',
    ianaTimeZone: 'America/Toronto',
  ),
  CityTimeZone(
    id: 'America/Sao_Paulo',
    cityName: 'SAO PAULO',
    country: 'Brazil',
    ianaTimeZone: 'America/Sao_Paulo',
  ),
  CityTimeZone(
    id: 'Europe/Paris',
    cityName: 'PARIS',
    country: 'France',
    ianaTimeZone: 'Europe/Paris',
  ),
  CityTimeZone(
    id: 'Europe/Berlin',
    cityName: 'BERLIN',
    country: 'Germany',
    ianaTimeZone: 'Europe/Berlin',
  ),
  CityTimeZone(
    id: 'Europe/Istanbul',
    cityName: 'ISTANBUL',
    country: 'Turkey',
    ianaTimeZone: 'Europe/Istanbul',
  ),
  CityTimeZone(
    id: 'Africa/Cairo',
    cityName: 'CAIRO',
    country: 'Egypt',
    ianaTimeZone: 'Africa/Cairo',
  ),
  CityTimeZone(
    id: 'Africa/Johannesburg',
    cityName: 'JOHANNESBURG',
    country: 'South Africa',
    ianaTimeZone: 'Africa/Johannesburg',
  ),
  CityTimeZone(
    id: 'Asia/Riyadh',
    cityName: 'RIYADH',
    country: 'Saudi Arabia',
    ianaTimeZone: 'Asia/Riyadh',
  ),
  CityTimeZone(
    id: 'Asia/Dubai',
    cityName: 'DUBAI',
    country: 'United Arab Emirates',
    ianaTimeZone: 'Asia/Dubai',
  ),
  CityTimeZone(
    id: 'Asia/Kolkata',
    cityName: 'KOLKATA',
    country: 'India',
    ianaTimeZone: 'Asia/Kolkata',
  ),
  CityTimeZone(
    id: 'Asia/Kathmandu',
    cityName: 'KATHMANDU',
    country: 'Nepal',
    ianaTimeZone: 'Asia/Kathmandu',
  ),
  CityTimeZone(
    id: 'Asia/Singapore',
    cityName: 'SINGAPORE',
    country: 'Singapore',
    ianaTimeZone: 'Asia/Singapore',
  ),
  CityTimeZone(
    id: 'Asia/Hong_Kong',
    cityName: 'HONG KONG',
    country: 'China',
    ianaTimeZone: 'Asia/Hong_Kong',
  ),
  CityTimeZone(
    id: 'Asia/Tokyo',
    cityName: 'TOKYO',
    country: 'Japan',
    ianaTimeZone: 'Asia/Tokyo',
  ),
  CityTimeZone(
    id: 'Asia/Seoul',
    cityName: 'SEOUL',
    country: 'South Korea',
    ianaTimeZone: 'Asia/Seoul',
  ),
  CityTimeZone(
    id: 'Australia/Sydney',
    cityName: 'SYDNEY',
    country: 'Australia',
    ianaTimeZone: 'Australia/Sydney',
  ),
  CityTimeZone(
    id: 'Pacific/Auckland',
    cityName: 'AUCKLAND',
    country: 'New Zealand',
    ianaTimeZone: 'Pacific/Auckland',
  ),
];
