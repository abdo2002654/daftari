import 'package:daftari/core/widgets/receipt_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a missing receipt displays a placeholder', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ReceiptImage(fileName: null, width: 48, height: 48),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byIcon(Icons.broken_image_outlined), findsOneWidget);
  });
}
