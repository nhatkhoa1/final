import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../models/weather_model.dart';

class WeatherProvider with ChangeNotifier {
  Weather? _weather;
  bool _isLoading = false;
  String _errorMessage = "";

  Weather? get weather => _weather;
  bool get isLoading => _isLoading;
  String get errorMessage => _errorMessage;

  // KEY API CỦA BẠN
  final String apiKey = "lấy key bên dưới";
  Future<void> fetchWeather(String city) async {
    _isLoading = true;
    _errorMessage = "";
    _weather = null;
    notifyListeners();

    try {
      // API 1: Thời tiết hiện tại (Current Weather)
      final weatherUrl =
          'https://api.openweathermap.org/data/2.5/weather?q=$city&appid=$apiKey&units=metric&lang=vi';
      // API 2: Dự báo 5 ngày (Forecast)
      final forecastUrl =
          'https://api.openweathermap.org/data/2.5/forecast?q=$city&appid=$apiKey&units=metric&lang=vi';

      // Chạy song song 2 API để tiết kiệm thời gian
      final responses = await Future.wait([
        http.get(Uri.parse(weatherUrl)),
        http.get(Uri.parse(forecastUrl)),
      ]);

      if (responses[0].statusCode == 200 && responses[1].statusCode == 200) {
        final weatherData = json.decode(responses[0].body);
        final forecastData = json.decode(responses[1].body);

        // Truyền cả 2 cục dữ liệu vào Model để xử lý
        _weather = Weather.fromJson(weatherData, forecastData);
      } else {
        _errorMessage = "Không tìm thấy thành phố hoặc lỗi API key.";
      }
    } catch (e) {
      _errorMessage = "Lỗi kết nối mạng! Vui lòng kiểm tra internet.";
      print("Error: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
