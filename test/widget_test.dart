import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_final/main.dart'; // Đã đổi thành flutter_final

void main() {
  testWidgets('Kiểm tra app khởi động', (WidgetTester tester) async {
    // Build app và kích hoạt một frame.
    await tester.pumpWidget(const MyApp());

    // Kiểm tra xem MyApp có tồn tại không
    expect(find.byType(MyApp), findsOneWidget);
  });
}
