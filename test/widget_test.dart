import 'package:flutter_test/flutter_test.dart';
import 'package:safiyah_mobile/main.dart';

void main() {
  testWidgets('SafiyahMobileApp renders login screen when logged out', (tester) async {
    await tester.pumpWidget(const SafiyahMobileApp());
    expect(find.text('Syafiiyah Mobile'), findsOneWidget);
    expect(find.text('Masuk Sekarang'), findsOneWidget);
  });
}
