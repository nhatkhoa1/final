import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart'; // Đừng quên import lottie
import 'weather_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  double _opacity = 0.0;
  double _scale = 0.8; // Bắt đầu hơi nhỏ một chút để phóng to ra

  @override
  void initState() {
    super.initState();

    // Kích hoạt hiệu ứng sau 100ms
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) {
        setState(() {
          _opacity = 1.0;
          _scale = 1.0; // Phóng to về kích thước chuẩn
        });
      }
    });

    // Chuyển màn hình sau 3.5 giây
    Timer(const Duration(milliseconds: 3500), () {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            transitionDuration: const Duration(milliseconds: 800),
            pageBuilder: (_, __, ___) => const WeatherScreen(),
            transitionsBuilder: (_, animation, __, child) {
              // Hiệu ứng Fade chuyển cảnh mượt mà
              return FadeTransition(opacity: animation, child: child);
            },
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // 1. NỀN GRADIENT TỐI (Sang trọng hơn màu đen tuyền)
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF0F2027), // Đen xanh thẫm
                  Color(0xFF203A43), // Xanh than
                  Color(0xFF2C5364), // Xám xanh
                ],
              ),
            ),
          ),

          // 2. NỘI DUNG CHÍNH
          Center(
            child: AnimatedContainer(
              duration: const Duration(seconds: 2),
              curve: Curves.easeOutExpo, // Hiệu ứng bung ra rất mượt
              transform: Matrix4.identity()..scale(_scale), // Hiệu ứng Zoom
              child: AnimatedOpacity(
                duration: const Duration(seconds: 1),
                opacity: _opacity,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // LOGO ĐỘNG (Dùng luôn file sunny.json hoặc file logo riêng của bạn)
                    SizedBox(
                      height: 180,
                      width: 180,
                      child: Lottie.asset(
                        'assets/lottie/sunny.json', // Đảm bảo bạn có file này
                        fit: BoxFit.contain,
                      ),
                    ),

                    const SizedBox(height: 10),

                    // TÊN APP - PHONG CÁCH TYPOGRAPHY
                    RichText(
                      text: const TextSpan(
                        style: TextStyle(
                          fontFamily: 'Arial', // Hoặc font mặc định
                          color: Colors.white,
                          height: 1.0,
                        ),
                        children: [
                          TextSpan(
                            text: "AI ",
                            style: TextStyle(
                                fontSize: 40,
                                fontWeight: FontWeight.w900, // Chữ AI cực đậm
                                letterSpacing: 2),
                          ),
                          TextSpan(
                            text: "WEATHER",
                            style: TextStyle(
                                fontSize: 40,
                                fontWeight:
                                    FontWeight.w100, // Chữ Weather cực mảnh
                                letterSpacing: -1),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 15),

                    // SLOGAN
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 15, vertical: 5),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.white24),
                        borderRadius: BorderRadius.circular(20),
                        color: Colors.white.withOpacity(0.05),
                      ),
                      child: const Text(
                        "FORECAST INTELLIGENCE",
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 4.0, // Giãn chữ rộng
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 3. Loading Indicator & Version (Dưới cùng)
          Positioned(
            bottom: 50,
            left: 0,
            right: 0,
            child: AnimatedOpacity(
              duration: const Duration(seconds: 1),
              opacity: _opacity,
              child: Column(
                children: [
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white54,
                      strokeWidth: 2,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    "Version 1.0.0",
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.3),
                      fontSize: 10,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
