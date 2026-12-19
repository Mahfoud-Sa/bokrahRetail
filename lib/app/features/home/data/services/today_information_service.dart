import 'dart:convert';

import 'package:http/http.dart' as http;

class WeatherToday {
  final double temperatureCelsius;
  final String symbolCode;

  const WeatherToday({
    required this.temperatureCelsius,
    required this.symbolCode,
  });

  @override
  bool operator ==(Object other) =>
      other is WeatherToday &&
      other.temperatureCelsius == temperatureCelsius &&
      other.symbolCode == symbolCode;

  @override
  int get hashCode => Object.hash(temperatureCelsius, symbolCode);
}

class PublicHolidayInfo {
  final DateTime date;
  final String name;

  const PublicHolidayInfo({required this.date, required this.name});

  @override
  bool operator ==(Object other) =>
      other is PublicHolidayInfo && other.date == date && other.name == name;

  @override
  int get hashCode => Object.hash(date, name);
}

/// Fetches public, non-sensitive daily information for the main page.
class TodayInformationService {
  final http.Client _client;
  final bool _ownsClient;

  TodayInformationService({http.Client? client})
    : _client = client ?? http.Client(),
      _ownsClient = client == null;

  void close() {
    if (_ownsClient) _client.close();
  }

  static const _userAgent =
      'BokrahRetail/1.0 (https://github.com/Mahfoud-Sa/bokrahRetail)';

  Future<WeatherToday> fetchWeather({
    required double latitude,
    required double longitude,
  }) async {
    final uri = Uri.https(
      'api.met.no',
      '/weatherapi/locationforecast/2.0/compact',
      {'lat': '$latitude', 'lon': '$longitude'},
    );
    final response = await _client
        .get(
          uri,
          headers: const {
            'Accept': 'application/json',
            'User-Agent': _userAgent,
          },
        )
        .timeout(const Duration(seconds: 12));

    if (response.statusCode != 200) {
      throw StateError('Weather API returned ${response.statusCode}.');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final properties = decoded['properties'] as Map<String, dynamic>;
    final timeSeries = properties['timeseries'] as List<dynamic>;
    if (timeSeries.isEmpty) throw const FormatException('Missing forecast.');

    final firstEntry = timeSeries.first as Map<String, dynamic>;
    final data = firstEntry['data'] as Map<String, dynamic>;
    final instant = data['instant'] as Map<String, dynamic>;
    final details = instant['details'] as Map<String, dynamic>;
    final temperature = details['air_temperature'] as num?;
    final next =
        (data['next_1_hours'] ?? data['next_6_hours'] ?? data['next_12_hours'])
            as Map<String, dynamic>?;
    final summary = next?['summary'] as Map<String, dynamic>?;
    final symbolCode = summary?['symbol_code']?.toString();

    if (temperature == null || symbolCode == null) {
      throw const FormatException('Incomplete forecast response.');
    }

    return WeatherToday(
      temperatureCelsius: temperature.toDouble(),
      symbolCode: symbolCode,
    );
  }

  Future<PublicHolidayInfo?> fetchNextPublicHoliday({
    required String countryCode,
    required DateTime fromDate,
  }) async {
    final uri = Uri.https(
      'date.nager.at',
      '/api/v3/PublicHolidays/${fromDate.year}/$countryCode',
    );
    final response = await _client
        .get(uri, headers: const {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) {
      throw StateError('Holiday API returned ${response.statusCode}.');
    }

    final decoded = jsonDecode(response.body) as List<dynamic>;
    final today = DateTime(fromDate.year, fromDate.month, fromDate.day);
    final holidays =
        decoded
            .whereType<Map<String, dynamic>>()
            .map((entry) {
              final date = DateTime.parse(entry['date'] as String);
              final name = (entry['localName'] ?? entry['name'] ?? '')
                  .toString()
                  .trim();
              return PublicHolidayInfo(date: date, name: name);
            })
            .where(
              (holiday) => !DateTime(
                holiday.date.year,
                holiday.date.month,
                holiday.date.day,
              ).isBefore(today),
            )
            .toList()
          ..sort((a, b) => a.date.compareTo(b.date));

    return holidays.isEmpty ? null : holidays.first;
  }

  static String? countryCodeFor(String country) {
    final normalized = country
        .trim()
        .toLowerCase()
        .replaceAll('ـ', '')
        .replaceAll(RegExp(r'\s+'), ' ');
    const countries = <String, String>{
      'jordan': 'JO',
      'الأردن': 'JO',
      'المملكة الأردنية الهاشمية': 'JO',
      'yemen': 'YE',
      'اليمن': 'YE',
      'الجمهورية اليمنية': 'YE',
      'saudi arabia': 'SA',
      'السعودية': 'SA',
      'المملكة العربية السعودية': 'SA',
      'united arab emirates': 'AE',
      'uae': 'AE',
      'الإمارات': 'AE',
      'الإمارات العربية المتحدة': 'AE',
      'egypt': 'EG',
      'مصر': 'EG',
      'جمهورية مصر العربية': 'EG',
      'oman': 'OM',
      'سلطنة عمان': 'OM',
      'qatar': 'QA',
      'قطر': 'QA',
      'bahrain': 'BH',
      'البحرين': 'BH',
      'kuwait': 'KW',
      'الكويت': 'KW',
      'iraq': 'IQ',
      'العراق': 'IQ',
      'lebanon': 'LB',
      'لبنان': 'LB',
      'palestine': 'PS',
      'فلسطين': 'PS',
      'morocco': 'MA',
      'المغرب': 'MA',
      'tunisia': 'TN',
      'تونس': 'TN',
      'algeria': 'DZ',
      'الجزائر': 'DZ',
      'libya': 'LY',
      'ليبيا': 'LY',
    };
    return countries[normalized];
  }
}
