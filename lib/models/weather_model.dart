class Weather {
  final String cityName;
  final double temperature;
  final String description;
  final String icon;
  final int humidity;
  final double windSpeed;
  final List<DailyForecast> weeklyForecast;
  final double uvi;
  final String uvLevel;
  final double lat;
  final double lon;

  Weather({
    required this.cityName,
    required this.temperature,
    required this.description,
    required this.icon,
    required this.humidity,
    required this.windSpeed,
    required this.weeklyForecast,
    required this.uvi,
    required this.uvLevel,
    required this.lat,
    required this.lon,
  });

  factory Weather.fromJson(
      Map<String, dynamic> currentJson, Map<String, dynamic> forecastJson) {
    // 1. XỬ LÝ DỰ BÁO (FORECAST)
    // Lấy timezone offset (giây) từ API để tính giờ địa phương chính xác
    int timezoneOffset = forecastJson['city']?['timezone'] ?? 0;

    var list = forecastJson['list'] as List? ?? [];
    List<DailyForecast> fullWeek = [];
    Set<String> processedDays = {};

    // Tính ngày hiện tại theo giờ địa phương của thành phố đó
    DateTime nowUtc = DateTime.now().toUtc();
    DateTime nowLocal = nowUtc.add(Duration(seconds: timezoneOffset));
    String todayKey = "${nowLocal.day}-${nowLocal.month}";

    for (var item in list) {
      if (item['dt'] == null) continue;

      // Chuyển timestamp sang giờ UTC rồi cộng offset để ra giờ địa phương
      DateTime dateUtc =
          DateTime.fromMillisecondsSinceEpoch(item['dt'] * 1000, isUtc: true);
      DateTime dateLocal = dateUtc.add(Duration(seconds: timezoneOffset));
      String dayKey = "${dateLocal.day}-${dateLocal.month}";

      // LOGIC: Lọc để mỗi ngày chỉ lấy 1 dòng dự báo
      if (!processedDays.contains(dayKey)) {
        // Tùy chọn: Nếu muốn danh sách bắt đầu từ NGÀY MAI (bỏ qua hôm nay vì đã hiện to đùng ở trên)
        // thì bỏ comment dòng dưới:
        // if (dayKey == todayKey) continue;

        fullWeek.add(DailyForecast.fromJson(item, timezoneOffset));
        processedDays.add(dayKey);
      }
      if (fullWeek.length >= 7) break; // Chỉ lấy tối đa 7 ngày
    }

    // 2. XỬ LÝ UVI
    double uviValue = 0.0;
    if (currentJson['uvi'] != null) {
      uviValue = (currentJson['uvi'] as num).toDouble();
    } else if (currentJson['current'] != null &&
        currentJson['current']['uvi'] != null) {
      uviValue = (currentJson['current']['uvi'] as num).toDouble();
    }

    // 3. TẠO OBJECT
    return Weather(
      cityName: currentJson['name'] ?? "Không xác định",
      // QUAN TRỌNG: Lấy nhiệt độ từ API currentJson (Real-time)
      temperature: (currentJson['main']?['temp'] ?? 0).toDouble(),
      description: currentJson['weather']?[0]?['description'] ?? "",
      icon: currentJson['weather']?[0]?['icon'] ?? "01d",
      humidity: (currentJson['main']?['humidity'] ?? 0).toInt(),
      windSpeed: (currentJson['wind']?['speed'] ?? 0).toDouble(),
      weeklyForecast: fullWeek,
      uvi: uviValue,
      uvLevel: _getUvStatus(uviValue),
      // Lấy tọa độ
      lat: (currentJson['coord']?['lat'] ?? 21.0285).toDouble(),
      lon: (currentJson['coord']?['lon'] ?? 105.8542).toDouble(),
    );
  }

  static String _getUvStatus(double uvi) {
    if (uvi <= 2) return "THẤP";
    if (uvi <= 5) return "TRUNG BÌNH";
    if (uvi <= 7) return "CAO";
    if (uvi <= 10) return "RẤT CAO";
    return "NGUY HIỂM";
  }
}

class DailyForecast {
  final int weekday;
  final double temp;
  final String icon;
  final DateTime dateTime;

  DailyForecast(
      {required this.weekday,
      required this.temp,
      required this.icon,
      required this.dateTime});

  factory DailyForecast.fromJson(
      Map<String, dynamic> json, int timezoneOffset) {
    int timestamp = json['dt'] ?? 0;

    // Convert sang UTC rồi cộng offset để hiển thị đúng thứ/ngày nơi đó
    DateTime dateUtc =
        DateTime.fromMillisecondsSinceEpoch(timestamp * 1000, isUtc: true);
    DateTime localDate = dateUtc.add(Duration(seconds: timezoneOffset));

    return DailyForecast(
      weekday: localDate.weekday,
      dateTime: localDate,
      temp: (json['main']?['temp'] ?? 0).toDouble(),
      icon: (json['weather'] != null && json['weather'].isNotEmpty)
          ? json['weather'][0]['icon']
          : "01d",
    );
  }
}
