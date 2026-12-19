import 'dart:convert';

import 'package:bokrah_retailer/app/features/home/data/services/today_information_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('TodayInformationService', () {
    test('maps supported country names to API country codes', () {
      expect(TodayInformationService.countryCodeFor('الأردن'), 'JO');
      expect(
        TodayInformationService.countryCodeFor('المملكة الأردنية الهاشمية'),
        'JO',
      );
      expect(TodayInformationService.countryCodeFor('Saudi Arabia'), 'SA');
      expect(TodayInformationService.countryCodeFor('Unknown'), isNull);
    });

    test('parses current weather forecast', () async {
      final service = TodayInformationService(
        client: MockClient((request) async {
          expect(request.url.host, 'api.met.no');
          expect(request.url.queryParameters['lat'], '31.95');
          return http.Response(
            jsonEncode({
              'properties': {
                'timeseries': [
                  {
                    'data': {
                      'instant': {
                        'details': {'air_temperature': 22.4},
                      },
                      'next_1_hours': {
                        'summary': {'symbol_code': 'partlycloudy_day'},
                      },
                    },
                  },
                ],
              },
            }),
            200,
          );
        }),
      );

      final weather = await service.fetchWeather(
        latitude: 31.95,
        longitude: 35.91,
      );

      expect(weather.temperatureCelsius, 22.4);
      expect(weather.symbolCode, 'partlycloudy_day');
    });

    test(
      'returns the nearest public holiday not before the requested date',
      () async {
        final service = TodayInformationService(
          client: MockClient((request) async {
            expect(request.url.host, 'date.nager.at');
            expect(request.url.path, '/api/v3/PublicHolidays/2026/JO');
            return http.Response(
              jsonEncode([
                {'date': '2026-01-01', 'localName': 'New Year'},
                {'date': '2026-06-15', 'localName': 'Holiday'},
                {'date': '2026-05-01', 'localName': 'Labour Day'},
              ]),
              200,
            );
          }),
        );

        final holiday = await service.fetchNextPublicHoliday(
          countryCode: 'JO',
          fromDate: DateTime(2026, 5, 10),
        );

        expect(holiday?.name, 'Holiday');
        expect(holiday?.date, DateTime(2026, 6, 15));
      },
    );
  });
}
