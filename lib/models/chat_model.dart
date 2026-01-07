class ChatMessage {
  final String text;
  final bool isUser; // Biến này không được phép null
  final DateTime time;

  ChatMessage({required this.text, required this.isUser, required this.time});
}
