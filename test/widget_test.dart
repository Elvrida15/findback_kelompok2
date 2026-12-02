import 'package:flutter_test/flutter_test.dart';
import 'package:findback/main.dart';

void main() {
  testWidgets('FindBack app berhasil dibuka', (WidgetTester tester) async {
    await tester.pumpWidget(const FindBackApp());

    expect(find.text('FindBack'), findsOneWidget);
    expect(find.text('Halo, Selamat Datang!'), findsOneWidget);
    expect(find.text('Buat Laporan'), findsOneWidget);
  });
}
