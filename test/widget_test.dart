import 'package:flutter_test/flutter_test.dart';
import 'package:safiyah_mobile/main.dart';

void main() {
  testWidgets('SafiyahMobileApp renders login screen when logged out',
      (tester) async {
    await tester.pumpWidget(const SafiyahMobileApp());
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Syafiiyah Mobile'), findsWidgets);
    expect(find.textContaining('Masuk Sekarang'), findsWidgets);
  });
}
