import 'dart:convert';
import 'package:http/http.dart' as http; // Dùng http thay vì dio để đồng bộ
import '../models/weather_model.dart';

class WeatherService {
  // Key API của bạn (giống bên Provider)
  final String apiKey = "lấy key bên dưới";
  Future<Weather> fetchWeather(String cityName) async {
    try {
      final weatherUrl =
          'https://api.openweathermap.org/data/2.5/weather?q=$cityName&appid=$apiKey&units=metric&lang=vi';
      final forecastUrl =
          'https://api.openweathermap.org/data/2.5/forecast?q=$cityName&appid=$apiKey&units=metric&lang=vi';

      final responses = await Future.wait([
        http.get(Uri.parse(weatherUrl)),
        http.get(Uri.parse(forecastUrl)),
      ]);

      if (responses[0].statusCode == 200 && responses[1].statusCode == 200) {
        final weatherData = json.decode(responses[0].body);
        final forecastData = json.decode(responses[1].body);
        return Weather.fromJson(weatherData, forecastData);
      } else {
        throw Exception("Không tìm thấy thành phố: $cityName");
      }
    } catch (e) {
      throw Exception("Lỗi kết nối hoặc sai tên thành phố");
    }
  }
}
