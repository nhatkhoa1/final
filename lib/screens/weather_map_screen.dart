import 'dart:async';
import 'dart:ui' as ui;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:dio/dio.dart';
import '../services/weather_service.dart';

class WeatherMapScreen extends StatefulWidget {
  final double lat;
  final double lon;

  const WeatherMapScreen({super.key, required this.lat, required this.lon});

  @override
  State<WeatherMapScreen> createState() => _WeatherMapScreenState();
}

class _WeatherMapScreenState extends State<WeatherMapScreen> {
  final MapController _mapController = MapController();
  final WeatherService _weatherService = WeatherService();
  String get _apiKey => _weatherService.apiKey;

  String _layerType = "precipitation_new";
  String _layerName = "Lượng Mưa";

  final TextEditingController _searchController = TextEditingController();
  List<dynamic> _searchResults = [];
  bool _isSearching = false;
  Timer? _debounce;

  LatLng? _tappedPoint;
  Map<String, dynamic>? _weatherAtPoint;
  bool _isLoadingPoint = false;

  List<LatLng> _routePoints = [];
  bool _isRouting = false;

  int _mapTypeIndex = 0;
  final List<Map<String, String>> _mapTypes = [
    {
      "name": "Chi tiết",
      "url": "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
      "textColor": "black"
    },
    {
      "name": "Sáng",
      "url": "https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}.png",
      "textColor": "black"
    },
    {
      "name": "Tối",
      "url": "https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}.png",
      "textColor": "white"
    },
  ];

  // --- LOGIC SEARCH & API ---
  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (query.isNotEmpty) {
        _searchPlaces(query);
      } else {
        setState(() => _searchResults = []);
      }
    });
  }

  Future<void> _searchPlaces(String query) async {
    setState(() => _isSearching = true);
    try {
      final dio = Dio();
      final response = await dio.get(
        'https://api.openweathermap.org/geo/1.0/direct',
        queryParameters: {'q': query, 'limit': 5, 'appid': _apiKey},
      );
      if (response.statusCode == 200) {
        setState(() {
          _searchResults = response.data;
          _isSearching = false;
        });
      }
    } catch (e) {
      setState(() => _isSearching = false);
    }
  }

  void _moveToLocation(double lat, double lon) {
    _mapController.move(LatLng(lat, lon), 13.0);
    _fetchWeatherAtPoint(LatLng(lat, lon));
    setState(() {
      _searchResults = [];
      _searchController.clear();
    });
    FocusScope.of(context).unfocus();
  }

  Future<void> _fetchWeatherAtPoint(LatLng point) async {
    setState(() {
      _tappedPoint = point;
      _isLoadingPoint = true;
      _weatherAtPoint = null;
      _routePoints = [];
    });
    try {
      final dio = Dio();
      final response = await dio.get(
        'https://api.openweathermap.org/data/2.5/weather',
        queryParameters: {
          'lat': point.latitude,
          'lon': point.longitude,
          'appid': _apiKey,
          'units': 'metric',
          'lang': 'vi'
        },
      );
      if (response.statusCode == 200) {
        setState(() {
          _weatherAtPoint = response.data;
          _isLoadingPoint = false;
        });
      }
    } catch (e) {
      setState(() => _isLoadingPoint = false);
    }
  }

  Future<void> _fetchRoute() async {
    if (_tappedPoint == null) return;
    setState(() => _isRouting = true);
    try {
      final start = "${widget.lon},${widget.lat}";
      final end = "${_tappedPoint!.longitude},${_tappedPoint!.latitude}";
      final url =
          "https://router.project-osrm.org/route/v1/driving/$start;$end?overview=full&geometries=geojson";
      final dio = Dio();
      final response = await dio.get(url);
      if (response.statusCode == 200) {
        final data = response.data;
        if (data['routes'] == null || (data['routes'] as List).isEmpty) {
          setState(() => _isRouting = false);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text("Không tìm thấy đường đi bộ/lái xe tới đó!")));
          }
          return;
        }
        final List coordinates = data['routes'][0]['geometry']['coordinates'];
        setState(() {
          _routePoints = coordinates
              .map((coord) => LatLng(coord[1].toDouble(), coord[0].toDouble()))
              .toList();
          _isRouting = false;
        });
      }
    } catch (e) {
      setState(() => _isRouting = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Lỗi kết nối server tìm đường!")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color textColor = _mapTypeIndex == 2 ? Colors.white : Colors.black;
    final Color glassColor = _mapTypeIndex == 2
        ? Colors.white.withOpacity(0.1)
        : Colors.black.withOpacity(0.05);

    return Scaffold(
      extendBodyBehindAppBar: true,
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          // 1. BẢN ĐỒ
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: LatLng(widget.lat, widget.lon),
              initialZoom: 9.0,
              minZoom: 2.0,
              maxZoom: 18.0,
              onTap: (_, point) {
                if (_searchResults.isNotEmpty) {
                  setState(() => _searchResults = []);
                }
                FocusScope.of(context).unfocus();
                _fetchWeatherAtPoint(point);
              },
            ),
            children: [
              TileLayer(
                urlTemplate: _mapTypes[_mapTypeIndex]['url']!,
                subdomains:
                    _mapTypeIndex == 0 ? const [] : const ['a', 'b', 'c'],
              ),
              TileLayer(
                urlTemplate:
                    "https://tile.openweathermap.org/map/$_layerType/{z}/{x}/{y}.png?appid=$_apiKey",
                backgroundColor: Colors.transparent,
              ),
              PolylineLayer(polylines: [
                Polyline(
                    points: _routePoints,
                    strokeWidth: 5.0,
                    color: Colors.blueAccent,
                    isDotted: true)
              ]),
              MarkerLayer(markers: [
                Marker(
                  point: LatLng(widget.lat, widget.lon),
                  width: 60,
                  height: 60,
                  child: const Icon(Icons.my_location,
                      color: Colors.blueAccent, size: 30),
                ),
                if (_tappedPoint != null)
                  Marker(
                    point: _tappedPoint!,
                    width: 260,
                    height: 160,
                    alignment: Alignment.topCenter,
                    child: _buildInfoPopup(),
                  ),
              ]),
            ],
          ),

          // 2. THANH CÔNG CỤ TRÊN CÙNG (Back + Search) - GỘP CHUNG 1 HÀNG
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Column(
                  children: [
                    Row(
                      children: [
                        // Nút Back
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: _buildGlassBox(
                            color: Colors.black.withOpacity(0.5),
                            child: const Icon(Icons.arrow_back,
                                color: Colors.white, size: 20),
                            padding: const EdgeInsets.all(12),
                          ),
                        ),

                        const SizedBox(width: 10), // Khoảng cách

                        // Thanh Tìm Kiếm (Chiếm hết không gian còn lại)
                        Expanded(
                          child: _buildSearchBar(),
                        ),
                      ],
                    ),

                    // Danh sách gợi ý tìm kiếm (Hiện ngay dưới thanh tìm kiếm)
                    if (_searchResults.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(
                            top: 5, left: 50), // Thụt vào để né nút back
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(15),
                            boxShadow: const [
                              BoxShadow(color: Colors.black26, blurRadius: 10)
                            ]),
                        constraints: const BoxConstraints(maxHeight: 200),
                        child: ListView.builder(
                          padding: EdgeInsets.zero,
                          shrinkWrap: true,
                          itemCount: _searchResults.length,
                          itemBuilder: (context, index) {
                            final place = _searchResults[index];
                            return ListTile(
                              dense: true, // Làm item nhỏ gọn hơn
                              leading: const Icon(Icons.location_on,
                                  color: Colors.redAccent, size: 20),
                              title: Text(place['name'],
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black)),
                              subtitle: Text(
                                  "${place['state'] ?? ''}, ${place['country']}",
                                  style: const TextStyle(
                                      color: Colors.grey, fontSize: 12)),
                              onTap: () =>
                                  _moveToLocation(place['lat'], place['lon']),
                            );
                          },
                        ),
                      )
                  ],
                ),
              ),
            ),
          ),

          // 3. THANH CHÚ THÍCH DỌC (BÊN TRÁI - Đẩy lên top: 100)
          Positioned(
            top: 100,
            left: 20,
            child: _buildVerticalLegendBar(),
          ),

          // 4. CỤM NÚT ĐIỀU KHIỂN BÊN PHẢI (Layers + Zoom - Đẩy lên top: 100)
          Positioned(
            top: 100,
            right: 20,
            child: Column(
              children: [
                // Nút Đổi Map (Layers)
                GestureDetector(
                  onTap: () => setState(() =>
                      _mapTypeIndex = (_mapTypeIndex + 1) % _mapTypes.length),
                  child: _buildGlassBox(
                    color: Colors.blueAccent,
                    child: const Icon(Icons.layers, color: Colors.white),
                    padding: const EdgeInsets.all(10),
                  ),
                ),
                const SizedBox(height: 15),

                // Nút Zoom (+)
                _buildZoomBtn(Icons.add, () {
                  _mapController.move(_mapController.camera.center,
                      _mapController.camera.zoom + 1);
                }),
                const SizedBox(height: 10),

                // Nút Zoom (-)
                _buildZoomBtn(Icons.remove, () {
                  _mapController.move(_mapController.camera.center,
                      _mapController.camera.zoom - 1);
                }),
              ],
            ),
          ),

          // 5. THANH ĐIỀU KHIỂN DƯỚI CÙNG
          Positioned(
            bottom: 40,
            left: 20,
            right: 20,
            child: _buildControlPanel(glassColor, textColor),
          ),
        ],
      ),
    );
  }

  // --- CÁC WIDGET CON ---

  Widget _buildVerticalLegendBar() {
    List<Color> colors;
    if (_layerType == 'precipitation_new') {
      colors = [
        Colors.pink,
        Colors.purple,
        Colors.blue,
        Colors.lightBlueAccent,
        Colors.transparent
      ];
    } else if (_layerType == 'temp_new') {
      colors = [
        Colors.red,
        Colors.orange,
        Colors.yellow,
        Colors.green,
        Colors.blue,
        Colors.purple
      ];
    } else {
      colors = [Colors.white, Colors.grey, Colors.transparent];
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.7),
        borderRadius: BorderRadius.circular(25),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10)],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _layerType == 'precipitation_new'
                ? Icons.water_drop
                : (_layerType == 'temp_new' ? Icons.thermostat : Icons.cloud),
            color: Colors.white,
            size: 20,
          ),
          const SizedBox(height: 8),
          Container(
            width: 10,
            height: 100,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              gradient: LinearGradient(
                colors: colors,
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              border: Border.all(color: Colors.white24),
            ),
          ),
          const SizedBox(height: 8),
          const Text("+",
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 48, // Chiều cao cố định để bằng với nút Back
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 5))
        ],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: _onSearchChanged,
        style:
            const TextStyle(color: Colors.black, fontSize: 14), // Chữ vừa phải
        decoration: InputDecoration(
          hintText: "Tìm địa chỉ...",
          hintStyle: const TextStyle(color: Colors.grey),
          prefixIcon: _isSearching
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                      width: 10,
                      height: 10,
                      child: CircularProgressIndicator(strokeWidth: 2)))
              : const Icon(Icons.search, color: Colors.blueAccent),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, color: Colors.grey, size: 18),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchResults = []);
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(vertical: 14), // Canh giữa chữ
        ),
      ),
    );
  }

  Widget _buildInfoPopup() {
    return Column(
      children: [
        Container(
          width: 260,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.95),
            borderRadius: BorderRadius.circular(15),
            boxShadow: const [BoxShadow(blurRadius: 10, color: Colors.black26)],
          ),
          child: _isLoadingPoint
              ? const Center(
                  child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2)))
              : _weatherAtPoint == null
                  ? const Text("Lỗi tải", style: TextStyle(fontSize: 10))
                  : Stack(
                      children: [
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(right: 20, top: 2),
                              child: Text(
                                _weatherAtPoint!['name'] ?? "Vị trí đã chọn",
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 13),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                              ),
                            ),
                            const Divider(height: 15, thickness: 0.5),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _miniInfo(
                                    Icons.thermostat,
                                    "${_weatherAtPoint!['main']['temp'].round()}°",
                                    Colors.orange),
                                _miniInfo(
                                    Icons.water_drop,
                                    "${_weatherAtPoint!['main']['humidity']}%",
                                    Colors.blue),
                                _miniInfo(
                                    Icons.cloud,
                                    "${_weatherAtPoint!['clouds']['all']}%",
                                    Colors.grey),
                              ],
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              height: 30,
                              child: ElevatedButton.icon(
                                onPressed: _isRouting ? null : _fetchRoute,
                                icon: _isRouting
                                    ? const SizedBox(
                                        width: 10,
                                        height: 10,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white))
                                    : const Icon(Icons.directions, size: 14),
                                label: Text(
                                    _isRouting ? "Đang tìm..." : "Chỉ đường",
                                    style: const TextStyle(fontSize: 11)),
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.blueAccent,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10),
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(20))),
                              ),
                            )
                          ],
                        ),
                        Positioned(
                          top: -5,
                          right: -5,
                          child: GestureDetector(
                            onTap: () => setState(() {
                              _tappedPoint = null;
                            }),
                            child: Container(
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: Colors.grey.withOpacity(0.1),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.close,
                                  size: 16, color: Colors.black54),
                            ),
                          ),
                        ),
                      ],
                    ),
        ),
        ClipPath(
          clipper: ArrowClipper(),
          child: Container(
              width: 15, height: 10, color: Colors.white.withOpacity(0.95)),
        )
      ],
    );
  }

  Widget _miniInfo(IconData icon, String val, Color color) {
    return Row(
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 2),
        Text(val,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _buildZoomBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 5)]),
        child: Icon(icon, color: Colors.black87),
      ),
    );
  }

  Widget _buildControlPanel(Color glassColor, Color textColor) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(25),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          decoration: BoxDecoration(
            color: _mapTypeIndex == 2 ? Colors.black54 : Colors.white70,
            borderRadius: BorderRadius.circular(25),
            border: Border.all(color: Colors.white24),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildOptionBtn(
                  Icons.water_drop, "Mưa", "precipitation_new", textColor),
              _buildOptionBtn(Icons.thermostat, "Nhiệt", "temp_new", textColor),
              _buildOptionBtn(Icons.cloud, "Mây", "clouds_new", textColor),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOptionBtn(
      IconData icon, String label, String type, Color textColor) {
    bool isSelected = _layerType == type;
    return GestureDetector(
      onTap: () {
        setState(() {
          _layerType = type;
          _layerName = label == "Mưa"
              ? "Lượng Mưa"
              : (label == "Nhiệt" ? "Nhiệt Độ" : "Độ Phủ Mây");
        });
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isSelected ? Colors.blueAccent : Colors.transparent,
              shape: BoxShape.circle,
              border: Border.all(
                  color: isSelected ? Colors.transparent : Colors.grey),
            ),
            child: Icon(icon,
                color: isSelected ? Colors.white : textColor, size: 24),
          ),
          const SizedBox(height: 5),
          Text(label,
              style: TextStyle(
                  color: textColor, fontSize: 12, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildGlassBox(
      {required Widget child,
      required EdgeInsets padding,
      required Color color}) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10)],
      ),
      child: child,
    );
  }
}

class ArrowClipper extends CustomClipper<ui.Path> {
  @override
  ui.Path getClip(Size size) {
    ui.Path path = ui.Path();
    path.moveTo(0, 0);
    path.lineTo(size.width / 2, size.height);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<ui.Path> oldClipper) => false;
}
