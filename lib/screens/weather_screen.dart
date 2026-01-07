import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lottie/lottie.dart';
// Đảm bảo các đường dẫn import này đúng với project của bạn
import '../providers/weather_provider.dart';
import '../models/weather_model.dart';
import 'chat_screen.dart';

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  bool _isChatOpen = false;

  final List<String> _vietnamProvinces = [
    "An Giang",
    "Bà Rịa - Vũng Tàu",
    "Bạc Liêu",
    "Bắc Giang",
    "Bắc Kạn",
    "Bắc Ninh",
    "Bến Tre",
    "Bình Dương",
    "Bình Định",
    "Bình Phước",
    "Bình Thuận",
    "Cà Mau",
    "Cao Bằng",
    "Cần Thơ",
    "Đà Nẵng",
    "Đắk Lắk",
    "Đắk Nông",
    "Điện Biên",
    "Đồng Nai",
    "Đồng Tháp",
    "Gia Lai",
    "Hà Giang",
    "Hà Nam",
    "Hà Nội",
    "Hà Tĩnh",
    "Hải Dương",
    "Hải Phòng",
    "Hậu Giang",
    "Hòa Bình",
    "Hưng Yên",
    "Khánh Hòa",
    "Kiên Giang",
    "Kon Tum",
    "Lai Châu",
    "Lạng Sơn",
    "Lào Cai",
    "Lâm Đồng",
    "Long An",
    "Nam Định",
    "Nghệ An",
    "Ninh Bình",
    "Ninh Thuận",
    "Phú Thọ",
    "Phú Yên",
    "Quảng Bình",
    "Quảng Nam",
    "Quảng Ngãi",
    "Quảng Ninh",
    "Quảng Trị",
    "Sóc Trăng",
    "Sơn La",
    "Tây Ninh",
    "Thái Bình",
    "Thái Nguyên",
    "Thanh Hóa",
    "Huế",
    "Tiền Giang",
    "TP Hồ Chí Minh",
    "Trà Vinh",
    "Tuyên Quang",
    "Vĩnh Long",
    "Vĩnh Phúc",
    "Yên Bái"
  ];

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration.zero, () {
      context.read<WeatherProvider>().fetchWeather("Huế");
    });
  }

  void _showComingSoonDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.info_outline, color: Colors.blue),
            SizedBox(width: 10),
            Text("Thông báo"),
          ],
        ),
        content: const Text(
            "Tính năng Bản đồ vệ tinh đang được phát triển. Vui lòng đợi bản cập nhật sau!"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Xác nhận",
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final weatherProvider = context.watch<WeatherProvider>();
    final w = weatherProvider.weather;
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: const Color(0xFF081B25),
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          // SỬA ĐỔI 1: Truyền icon thay vì description để lấy màu nền chuẩn
          _buildBackgroundGradient(w?.icon),
          SafeArea(
            child: weatherProvider.isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Colors.white))
                : Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      children: [
                        const SizedBox(height: 10),
                        _buildSearchBox(weatherProvider),
                        const SizedBox(height: 20),
                        Text(
                          (w?.cityName ?? "").toUpperCase(),
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 5),
                        ),
                        Text(
                          (w?.description ?? "").toUpperCase(),
                          style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 13,
                              letterSpacing: 3),
                        ),
                        Expanded(
                          flex: 3,
                          child: Center(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                FittedBox(
                                  child: Text(
                                    "${w?.temperature.round() ?? 0}°",
                                    style: const TextStyle(
                                        fontSize: 120,
                                        fontWeight: FontWeight.w100,
                                        color: Colors.white,
                                        height: 1),
                                  ),
                                ),
                                const SizedBox(width: 15),
                                Flexible(
                                  // SỬA ĐỔI 2: Truyền icon để lấy hình động chuẩn
                                  child: Lottie.asset(
                                    _getLottieAsset(w?.icon),
                                    fit: BoxFit.contain,
                                    height: size.height * 0.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        _buildMetricsCard(w),
                        const SizedBox(height: 15),
                        _buildWeeklyForecastStrip(w),
                        const SizedBox(height: 20),
                        GestureDetector(
                          onTap: _showComingSoonDialog,
                          child: Container(
                            height: 55,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(18),
                              gradient: const LinearGradient(colors: [
                                Color(0xFF434343),
                                Color(0xFF000000),
                              ]),
                              boxShadow: [
                                BoxShadow(
                                    color: Colors.black.withOpacity(0.3),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4))
                              ],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: const [
                                Icon(Icons.lock_outline,
                                    color: Colors.white60, size: 20),
                                SizedBox(width: 10),
                                Text("BẢN ĐỒ VỆ TINH (SẮP CÓ)",
                                    style: TextStyle(
                                        color: Colors.white60,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 1.5)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildAIButton(),
                        const SizedBox(height: 10),
                      ],
                    ),
                  ),
          ),
          _buildChatOverlay(size, w),
        ],
      ),
    );
  }

  // --- CÁC WIDGET CON ---

  Widget _buildSearchBox(WeatherProvider provider) {
    return RawAutocomplete<String>(
      optionsBuilder: (v) => v.text.isEmpty
          ? []
          : _vietnamProvinces
              .where((s) => s.toLowerCase().contains(v.text.toLowerCase())),
      fieldViewBuilder: (context, controller, focus, onSubmitted) {
        return Container(
          decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.08),
              borderRadius: BorderRadius.circular(20)),
          child: TextField(
            controller: controller,
            focusNode: focus,
            onSubmitted: (v) => provider.fetchWeather(v),
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: "Tìm thành phố...",
              hintStyle: TextStyle(color: Colors.white24),
              prefixIcon: Icon(Icons.location_on, color: Colors.blueAccent),
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(vertical: 15),
            ),
          ),
        );
      },
      optionsViewBuilder: (ctx, onSelected, options) => Align(
        alignment: Alignment.topLeft,
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: MediaQuery.of(ctx).size.width - 40,
            margin: const EdgeInsets.only(top: 5),
            decoration: BoxDecoration(
                color: const Color(0xFF13252F),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: Colors.white12)),
            child: ListView.builder(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              itemCount: options.length,
              itemBuilder: (c, i) => ListTile(
                title: Text(options.elementAt(i),
                    style: const TextStyle(color: Colors.white)),
                onTap: () => onSelected(options.elementAt(i)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMetricsCard(Weather? w) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _metricColumn(Icons.water_drop_outlined, "${w?.humidity}%", "Độ ẩm"),
          _metricColumn(Icons.air, "${w?.windSpeed.round()}m/s", "Gió"),
          _metricColumn(
              Icons.wb_sunny_outlined, w?.uvLevel ?? "N/A", "UV Index"),
        ],
      ),
    );
  }

  Widget _metricColumn(IconData icon, String val, String label) {
    return Column(
      children: [
        Icon(icon, color: Colors.blueAccent, size: 24),
        const SizedBox(height: 5),
        Text(val,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold)),
        Text(label,
            style: const TextStyle(color: Colors.white38, fontSize: 10)),
      ],
    );
  }

  Widget _buildWeeklyForecastStrip(Weather? w) {
    if (w == null) return const SizedBox();
    return Container(
      height: 110,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.3),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: Colors.white10),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Container(
          constraints: BoxConstraints(
            minWidth: MediaQuery.of(context).size.width - 40,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: w.weeklyForecast.map((f) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _getVNWeekday(f.dateTime.weekday),
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Image.network(
                      "https://openweathermap.org/img/wn/${f.icon}.png",
                      width: 35,
                      height: 35,
                      errorBuilder: (_, __, ___) =>
                          const Icon(Icons.cloud, color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "${f.temp.round()}°",
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildAIButton() {
    return GestureDetector(
      onTap: () => setState(() => _isChatOpen = true),
      child: Container(
        height: 55,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(colors: [
            Color.fromARGB(255, 60, 78, 83),
            Color.fromARGB(255, 110, 125, 143)
          ]),
          boxShadow: [
            BoxShadow(
                color: const Color.fromARGB(255, 44, 59, 72).withOpacity(0.3),
                blurRadius: 10,
                offset: const Offset(0, 4))
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.auto_awesome, color: Colors.white),
            SizedBox(width: 10),
            Text("TRỢ LÝ AI",
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5)),
          ],
        ),
      ),
    );
  }

  String _getVNWeekday(int d) =>
      {1: "T2", 2: "T3", 3: "T4", 4: "T5", 5: "T6", 6: "T7", 7: "CN"}[d] ?? "";

  // --- LOGIC MỚI: DÙNG ICON CODE THAY VÌ MÔ TẢ ---
  String _getLottieAsset(String? iconCode) {
    if (iconCode == null) return 'assets/lottie/sunny.json';

    // 09, 10, 11: Mưa, Dông, Mưa rào
    if (iconCode.contains('09') ||
        iconCode.contains('10') ||
        iconCode.contains('11')) {
      return 'assets/lottie/rainy.json';
    }
    // 02, 03, 04, 50: Mây, Sương mù (Mist)
    if (iconCode.contains('02') ||
        iconCode.contains('03') ||
        iconCode.contains('04') ||
        iconCode.contains('50')) {
      return 'assets/lottie/Weather-windy.json';
    }
    // Còn lại là Nắng (01)
    return 'assets/lottie/sunny.json';
  }

  List<Color> _getGradientColors(String? iconCode) {
    if (iconCode == null)
      return const [Color.fromARGB(255, 40, 71, 92), Color(0xFF6DD5FA)];

    // Mưa hoặc Dông -> Màu tối
    if (iconCode.contains('09') ||
        iconCode.contains('10') ||
        iconCode.contains('11')) {
      return const [Color(0xFF203A43), Color(0xFF2C5364)];
    }
    // Mây hoặc Sương mù -> Màu xám
    if (iconCode.contains('02') ||
        iconCode.contains('03') ||
        iconCode.contains('04') ||
        iconCode.contains('50')) {
      return const [Color(0xFF304352), Color(0xFFd7d2cc)];
    }
    // Nắng -> Màu xanh sáng
    return const [Color.fromARGB(255, 40, 71, 92), Color(0xFF6DD5FA)];
  }

  Widget _buildBackgroundGradient(String? iconCode) {
    final colors = _getGradientColors(iconCode);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 1000),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
          stops: const [0.2, 0.9],
        ),
      ),
      child: const SizedBox.expand(),
    );
  }

  Widget _buildChatOverlay(Size size, Weather? w) {
    final double chatHeight = size.height * 0.55;
    String contextInfo = "Chưa có dữ liệu thời tiết.";
    if (w != null) {
      contextInfo =
          "Thành phố: ${w.cityName}. Mô tả: ${w.description}. Nhiệt độ: ${w.temperature}°C. Độ ẩm: ${w.humidity}%. Gió: ${w.windSpeed}m/s. UV Index: ${w.uvLevel}.";
    }

    return IgnorePointer(
      ignoring: !_isChatOpen,
      child: Stack(
        children: [
          AnimatedOpacity(
            duration: const Duration(milliseconds: 300),
            opacity: _isChatOpen ? 1.0 : 0.0,
            child: GestureDetector(
              onTap: () => setState(() => _isChatOpen = false),
              child: Container(color: Colors.black.withOpacity(0.6)),
            ),
          ),
          Center(
            child: AnimatedScale(
              scale: _isChatOpen ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeOutBack,
              child: AnimatedOpacity(
                opacity: _isChatOpen ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 200),
                child: Container(
                  width: size.width * 0.9,
                  height: chatHeight,
                  margin: EdgeInsets.only(
                      bottom: MediaQuery.of(context).viewInsets.bottom),
                  child: ChatScreen(
                    weatherContext: contextInfo,
                    onClose: () => setState(() => _isChatOpen = false),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
