import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:permission_handler/permission_handler.dart';
import '../models/chat_model.dart';
import '../services/weather_service.dart';
import '../models/weather_model.dart';

class ChatScreen extends StatefulWidget {
  final VoidCallback onClose;
  final String weatherContext;

  const ChatScreen({
    super.key,
    required this.onClose,
    required this.weatherContext,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];
  bool _isLoading = false;

  late stt.SpeechToText _speech;
  bool _isListening = false;

  final WeatherService _weatherService = WeatherService();

  // API Key & Cấu hình Groq
  final String _apiKey = "lấy key api bên dưới";
  final String _apiUrl = "https://api.groq.com/openai/v1/chat/completions";
  final String _model = "llama-3.3-70b-versatile";

  // Client mạng
  http.Client _client = http.Client();

  // --- DỮ LIỆU CÀI SẴN (PHAO CỨU SINH) ---
  // Bạn có thể thêm bất cứ thành phố nào vào đây để dùng khi mất mạng/lỗi API
  final Map<String, String> _backupWeatherData = {
    "hanoi": "26°C, Có mây",
    "ha noi": "26°C, Có mây",
    "hochiminh": "33°C, Nắng nóng",
    "sai gon": "33°C, Nắng nóng",
    "tphcm": "33°C, Nắng nóng",
    "danang": "28°C, Nắng đẹp",
    "da nang": "28°C, Nắng đẹp",
    "hue": "25°C, Mưa nhẹ",
    "dalat": "18°C, Se lạnh",
    "london": "12°C, Sương mù",
    "tokyo": "15°C, Trong xanh",
  };

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _messages.add(ChatMessage(
        text:
            "Chào bạn! Mình là Trợ lý AI. Mình có thể xem thời tiết mọi nơi (dù có mạng hay không 😉). Bạn cần giúp gì?",
        isUser: false,
        time: DateTime.now()));
  }

  @override
  void dispose() {
    _client.close();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _stopGeneration() {
    if (_isLoading) {
      _client.close();
      _client = http.Client();
      setState(() {
        _isLoading = false;
        _messages.add(ChatMessage(
            text: "[Đã dừng trả lời]", isUser: false, time: DateTime.now()));
      });
      _scrollToBottom();
    }
  }

  String _removeAccents(String str) {
    var withDia =
        'áàảãạăắằẳẵặâấầẩẫậéèẻẽẹêếềểễệíìỉĩịóòỏõọôốồổỗộơớờởỡợúùủũụưứừửữựýỳỷỹỵđÁÀẢÃẠĂẮẰẲẴẶÂẤẦẨẪẬÉÈẺẼẸÊẾỀỂỄỆÍÌỈĨỊÓÒỎÕỌÔỐỒỔỖỘƠỚỜỞỠỢÚÙỦŨỤƯỨỪỬỮỰÝỲỶỸỴĐ';
    var withoutDia =
        'aaaaaaaaaaaaaaaaaeeeeeeeeeeeiiiiiooooooooooooooooouuuuuuuuuuuyyyyydAAAAAAAAAAAAAAAAAEEEEEEEEEEEIIIIIOOOOOOOOOOOOOOOOOUUUUUUUUUUUYYYYYD';
    for (int i = 0; i < withDia.length; i++) {
      str = str.replaceAll(withDia[i], withoutDia[i]);
    }
    return str;
  }

  Future<void> _sendMessage(
      {String? manualInput, bool isSilent = false}) async {
    String textToSend = manualInput ?? _controller.text.trim();
    if (textToSend.isEmpty || _isLoading) return;

    if (_isListening) {
      _speech.stop();
      setState(() => _isListening = false);
    }

    if (!isSilent) {
      setState(() {
        _messages.add(
            ChatMessage(text: textToSend, isUser: true, time: DateTime.now()));
        _isLoading = true;
      });
      _controller.clear();
      _scrollToBottom();
    }

    try {
      final String systemPrompt = """
      VAI TRÒ: Bạn là một người bạn trợ lý ảo vui tính.
      DỮ LIỆU TẠI CHỖ: ${widget.weatherContext}

      NHIỆM VỤ:
      1. TRÒ CHUYỆN: Chào hỏi, tạm biệt, tán gẫu thân thiện như con người.
      2. THỜI TIẾT:
         - Hỏi "ở đây": Dùng "DỮ LIỆU TẠI CHỖ".
         - Hỏi NƠI KHÁC: Trả về mã lệnh [CHECK: Tên_Thành_Phố].
      """;

      List<Map<String, dynamic>> apiMessages = [];
      apiMessages.add({"role": "system", "content": systemPrompt});

      for (int i = 0; i < _messages.length; i++) {
        if (i == 0 && !_messages[i].isUser) continue;
        if (_messages[i].text.trim().isNotEmpty &&
            _messages[i].text != "[Đã dừng trả lời]") {
          apiMessages.add({
            "role": _messages[i].isUser ? "user" : "assistant",
            "content": _messages[i].text.trim()
          });
        }
      }

      if (isSilent) {
        apiMessages.add({"role": "user", "content": textToSend});
      }

      final response = await _client
          .post(
            Uri.parse(_apiUrl),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $_apiKey',
            },
            body: jsonEncode({
              "model": _model,
              "messages": apiMessages,
              "temperature": 0.7,
              "max_tokens": 800,
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) {
        throw Exception("Lỗi API (${response.statusCode})");
      }

      final data = jsonDecode(utf8.decode(response.bodyBytes));
      String rawText = data['choices'][0]['message']['content'].trim();

      // Bắt lệnh CHECK
      final RegExp checkRegex = RegExp(
          r"(?:\[|\b)CHECK\s*:\s*([^\]\n]+)(?:\]|\b|$)",
          caseSensitive: false);
      final match = checkRegex.firstMatch(rawText);

      if (match != null) {
        try {
          String cityName = match.group(1)!.trim();
          cityName = cityName
              .replaceAll('"', '')
              .replaceAll("'", "")
              .replaceAll(".", "");
          await _handleWeatherCheck(cityName);
          return;
        } catch (e) {
          print("Lỗi parse city: $e");
        }
      }

      if (mounted) {
        setState(() {
          _messages.add(
              ChatMessage(text: rawText, isUser: false, time: DateTime.now()));
          _isLoading = false;
        });
        _scrollToBottom();
      }
    } catch (e) {
      if (!e.toString().contains("ClientException") &&
          !e.toString().contains("closed")) {
        if (mounted) {
          setState(() {
            _messages.add(ChatMessage(
                text:
                    "Mạng đang lỗi, nhưng đừng lo, mình vẫn ở đây! Bạn cần hỏi gì khác không?",
                isUser: false,
                time: DateTime.now()));
            _isLoading = false;
          });
        }
      }
    }
  }

  // --- HÀM XỬ LÝ THÔNG MINH (3 LỚP BẢO VỆ) ---
  Future<void> _handleWeatherCheck(String cityRaw) async {
    String cityClean = _removeAccents(cityRaw).toLowerCase();

    // 1. Cố gắng gọi API thật trước (Timeout 5 giây)
    try {
      if (mounted) setState(() => _isLoading = true);

      Weather w = await _weatherService.fetchWeather(cityClean).timeout(
          const Duration(
              seconds: 5)); // Chờ 5s thôi, lâu quá thì chuyển phương án B

      // NẾU THÀNH CÔNG -> Dùng dữ liệu thật
      String newData =
          "HỆ THỐNG: Đã có dữ liệu thật tại ${w.cityName}: ${w.temperature.round()}°C, ${w.description}. Hãy báo cho người dùng.";
      await _sendMessage(manualInput: newData, isSilent: true);
    } catch (e) {
      // 2. NẾU LỖI API -> TÌM TRONG DANH SÁCH DỰ PHÒNG (_backupWeatherData)
      print("API lỗi, chuyển sang chế độ Dự phòng cho: $cityClean");

      String? backupInfo = _backupWeatherData[cityClean] ??
          _backupWeatherData[
              cityClean.replaceAll(" ", "")]; // Thử cả tên viết liền (hanoi)

      if (backupInfo != null) {
        // Có trong danh sách cài sẵn
        String newData = """
        HỆ THỐNG: Mất kết nối API. Dùng dữ liệu dự phòng cho $cityRaw:
        - Tình trạng: $backupInfo
        YÊU CẦU: Hãy đóng vai người bạn, báo lại thông tin này. Nhớ nói khéo là "Theo dữ liệu gần nhất mình có..."
        """;
        await _sendMessage(manualInput: newData, isSilent: true);
      } else {
        // 3. KHÔNG CÓ TRONG DANH SÁCH -> ĐỂ AI TỰ "CHÉM GIÓ" (Dựa trên kiến thức địa lý)
        String newData = """
        HỆ THỐNG: Không có dữ liệu thời tiết cho $cityRaw.
        YÊU CẦU: Đừng báo lỗi. Hãy dùng kiến thức tổng quát của bạn để dự đoán khí hậu của $cityRaw vào mùa này và trả lời người dùng.
        Ví dụ: "Hiện tại mình không kết nối được trạm khí tượng ở đó, nhưng thường thì mùa này ở $cityRaw khá lạnh..."
        """;
        await _sendMessage(manualInput: newData, isSilent: true);
      }
    }
  }

  void _listen() async {
    if (!_isListening) {
      var status = await Permission.microphone.request();
      if (status != PermissionStatus.granted) return;
      bool available = await _speech.initialize(
        onStatus: (val) {
          if ((val == 'done' || val == 'notListening') && mounted)
            setState(() => _isListening = false);
        },
      );
      if (available) {
        setState(() => _isListening = true);
        _speech.listen(
          localeId: "vi_VN",
          onResult: (val) {
            setState(() {
              _controller.text = val.recognizedWords;
              _controller.selection = TextSelection.fromPosition(
                  TextPosition(offset: _controller.text.length));
            });
          },
        );
      }
    } else {
      setState(() => _isListening = false);
      _speech.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF0F2027).withOpacity(0.95),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
            border: Border.all(color: Colors.white10),
          ),
          child: Column(
            children: [
              const SizedBox(height: 15),
              Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: Colors.white30,
                      borderRadius: BorderRadius.circular(10))),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Row(
                  children: [
                    const Icon(Icons.face, color: Colors.orangeAccent),
                    const SizedBox(width: 10),
                    const Text("Trợ lý AI Thông minh",
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16)),
                    const Spacer(),
                    IconButton(
                        icon: const Icon(Icons.close, color: Colors.white54),
                        onPressed: widget.onClose)
                  ],
                ),
              ),
              const Divider(color: Colors.white10, height: 1),
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 15, vertical: 20),
                  itemCount: _messages.length,
                  itemBuilder: (context, index) =>
                      _buildMessageItem(_messages[index]),
                ),
              ),
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: LinearProgressIndicator(
                      minHeight: 2,
                      color: Colors.orangeAccent,
                      backgroundColor: Colors.transparent),
                ),
              _buildInputSection(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMessageItem(ChatMessage msg) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment:
            msg.isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!msg.isUser)
            const CircleAvatar(
                radius: 14,
                backgroundColor: Colors.orangeAccent,
                child: Icon(Icons.face, color: Colors.white, size: 14)),
          if (!msg.isUser) const SizedBox(width: 8),
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: msg.isUser ? Colors.blueAccent : Colors.white10,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(msg.text,
                  style: const TextStyle(color: Colors.white, fontSize: 15)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputSection() {
    return Container(
      color: Colors.black26,
      padding: const EdgeInsets.fromLTRB(10, 5, 10, 30),
      child: Row(
        children: [
          IconButton(
              onPressed: _listen,
              icon: Icon(_isListening ? Icons.mic : Icons.mic_none,
                  color: _isListening ? Colors.red : Colors.white54)),
          Expanded(
            child: TextField(
              controller: _controller,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                  hintText: "Nhập tin nhắn...",
                  hintStyle: TextStyle(color: Colors.white30),
                  border: InputBorder.none),
              onSubmitted: (_) => _sendMessage(),
            ),
          ),
          _isLoading
              ? IconButton(
                  onPressed: _stopGeneration,
                  icon: const Icon(Icons.stop_circle_outlined,
                      color: Colors.redAccent, size: 30),
                )
              : IconButton(
                  onPressed: () => _sendMessage(),
                  icon: const Icon(Icons.send, color: Colors.orangeAccent),
                ),
        ],
      ),
    );
  }
}
