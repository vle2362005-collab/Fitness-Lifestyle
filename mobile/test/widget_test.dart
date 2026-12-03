import 'package:fitness_lifestyle/api.dart';
import 'package:fitness_lifestyle/live_coach.dart';
import 'package:fitness_lifestyle/main.dart';
import 'package:fitness_lifestyle/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('catalog opens and filters back exercises', (tester) async {
    await tester.pumpWidget(const FitnessApp());
    await tester.tap(find.text('Bài tập'));
    await tester.pumpAndSettle();
    expect(find.text('Thư viện tập tại nhà'), findsOneWidget);
    await tester.tap(find.text('Lưng').hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('Bird Dog'), findsOneWidget);
    expect(find.text('Squat'), findsNothing);
  });

  test('server replay fields are mapped without replacing null angles', () {
    final step = PoseStep.fromJson({
      'sequence': 7, 'phase': 'lost', 'tracking': false,
      'completedReps': 1, 'formOkReps': 1, 'partialAttempts': 0,
      'angleDegrees': null, 'feedbackCode': 'tracking_lost',
    });
    expect(step.angle, isNull);
    expect(step.completed, 1);
    expect(step.phaseLabel, 'Mất dấu');
  });

  testWidgets('live coach shows camera controls, lens toggle, and retry on failure', (tester) async {
    final api = FitnessApi();
    addTearDown(api.close);
    await tester.pumpWidget(MaterialApp(
      home: LiveCoachPage(
        exercise: exercises.firstWhere((e) => e.coachKey == 'squat'),
        api: api,
        account: const Account('tester', 'token'),
        onShare: (_, _) {},
      ),
    ));

    expect(find.text('Camera đang tắt'), findsOneWidget);
    expect(find.text('Bắt đầu camera'), findsOneWidget);
    expect(find.text('Camera sau'), findsOneWidget);

    await tester.tap(find.text('Camera sau'));
    await tester.pump();
    expect(find.text('Camera trước'), findsOneWidget);

    await tester.tap(find.text('Bắt đầu camera'));
    await tester.pumpAndSettle();

    expect(find.text('Không thể kết nối camera'), findsOneWidget);
    expect(find.text('Thử lại'), findsOneWidget);
    expect(find.text('Thử dữ liệu mẫu'), findsOneWidget);
  });
}
