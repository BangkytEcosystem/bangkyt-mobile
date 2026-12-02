import 'package:bangkyt/features/exercise/presentation/widgets/_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows a black placeholder until the camera is ready', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: SizedBox(
            width: 300,
            child: PosePreview(controller: null, frame: null, mirror: true),
          ),
        ),
      ),
    );

    expect(find.byType(PosePreview), findsOneWidget);
    expect(tester.getSize(find.byType(PosePreview)), const Size(300, 400));
  });
}
