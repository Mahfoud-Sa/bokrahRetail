import 'package:bokrah_retailer/app/features/home/data/services/today_information_service.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class TodayInformationCubit extends Cubit<TodayInformationState> {
  final TodayInformationService _service;

  TodayInformationCubit({required TodayInformationService service})
    : _service = service,
      super(const TodayInformationLoading());

  Future<void> load({
    double? latitude,
    double? longitude,
    required String? countryCode,
  }) async {
    emit(const TodayInformationLoading());

    WeatherToday? weather;
    PublicHolidayInfo? holiday;
    var weatherUnavailable = latitude == null || longitude == null;
    var holidayUnavailable = countryCode == null;

    if (!weatherUnavailable) {
      try {
        weather = await _service.fetchWeather(
          latitude: latitude,
          longitude: longitude,
        );
      } catch (_) {
        weatherUnavailable = true;
      }
    }
    if (countryCode != null) {
      try {
        holiday = await _service.fetchNextPublicHoliday(
          countryCode: countryCode,
          fromDate: DateTime.now(),
        );
      } catch (_) {
        holidayUnavailable = true;
      }
    }

    emit(
      TodayInformationLoaded(
        weather: weather,
        nextHoliday: holiday,
        weatherUnavailable: weatherUnavailable,
        holidayUnavailable: holidayUnavailable,
      ),
    );
  }

  @override
  Future<void> close() {
    _service.close();
    return super.close();
  }
}

sealed class TodayInformationState extends Equatable {
  const TodayInformationState();

  @override
  List<Object?> get props => [];
}

class TodayInformationLoading extends TodayInformationState {
  const TodayInformationLoading();
}

class TodayInformationLoaded extends TodayInformationState {
  final WeatherToday? weather;
  final PublicHolidayInfo? nextHoliday;
  final bool weatherUnavailable;
  final bool holidayUnavailable;

  const TodayInformationLoaded({
    required this.weather,
    required this.nextHoliday,
    required this.weatherUnavailable,
    required this.holidayUnavailable,
  });

  @override
  List<Object?> get props => [
    weather,
    nextHoliday,
    weatherUnavailable,
    holidayUnavailable,
  ];
}
