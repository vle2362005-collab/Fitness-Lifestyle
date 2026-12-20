import 'package:fitness_lifestyle/api.dart';
import 'package:fitness_lifestyle/live_coach.dart';
import 'package:fitness_lifestyle/main.dart';
import 'package:fitness_lifestyle/models.dart';
import 'package:fitness_lifestyle/progress_coach.dart';
import 'package:fitness_lifestyle/wellness.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeProgressApi extends FitnessApi {
  @override
  Future<List<WorkoutEntry>> history(Account account) async {
    final now = DateTime.now();
    return [
      WorkoutEntry(1, 'Squat', 140, 2400, now, accuracy: 92, calories: 340),
      WorkoutEntry(2, 'Push-up', 120, 1800, now, accuracy: 88, calories: 280),
      WorkoutEntry(3, 'Bird Dog', 45, 900, now.subtract(const Duration(days: 1)), accuracy: 90, calories: 160),
    ];
  }

  @override
  Future<Json?> profile(Account account) async => {
        'height': 172,
        'weight': 52,
        'age': 22,
        'gender': 'Male',
        'activityLevel': 'ModeratelyActive',
        'goal': 'MuscleGain',
        'bmi': 17.6,
        'bmr': 1480,
        'tdee': 2100,
        'avatarUrl': null,
      };

  @override
  Future<List<Json>> nutritionLogs(Account account, {String? from, String? to}) async {
    final today = formatDateKey(DateTime.now());
    return [
      {'id': 1, 'date': today, 'calories': 1650, 'protein': 95, 'carbs': 180, 'fat': 45},
    ];
  }
}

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

  testWidgets('progress page switches to registration form cleanly and does not overflow on narrow screens', (tester) async {
    tester.view.physicalSize = const Size(340, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final api = FitnessApi();
    addTearDown(api.close);

    // 1. Logged-out mode: no sync subtitle, switches cleanly to Register form
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ProgressPage(
          api: api,
          revision: 0,
          onAccount: (_) {},
        ),
      ),
    ));

    expect(find.textContaining('đồng bộ dữ liệu'), findsNothing);
    expect(find.text('Tạo tài khoản mới'), findsOneWidget);

    await tester.tap(find.text('Tạo tài khoản mới'));
    await tester.pumpAndSettle();

    expect(find.text('Nhập mật khẩu.'), findsNothing);
    expect(find.text('Email (tùy chọn)'), findsOneWidget);
    expect(find.text('Nhập lại mật khẩu'), findsOneWidget);
    expect(find.text('Đăng ký tài khoản'), findsOneWidget);

    // 2. Logged-in mode on narrow 340px width: zero RenderFlex overflow
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ProgressPage(
          api: api,
          account: const Account('fitness_admin_very_long_username', 'token'),
          revision: 1,
          onAccount: (_) {},
        ),
      ),
    ));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('nutrition journal animated gauge and red alert render without overflow', (tester) async {
    tester.view.physicalSize = const Size(340, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final api = FitnessApi();
    addTearDown(api.close);

    await tester.pumpWidget(MaterialApp(
      home: NutritionJournalPage(
        api: api,
        account: const Account('tester', 'token'),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('Cảnh báo thiếu năng lượng'), findsOneWidget);
    expect(find.text('Đạm (Protein)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('progress page renders Daily overload alert and Overview transformation charts without overflow at 340px', (tester) async {
    tester.view.physicalSize = const Size(340, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final api = _FakeProgressApi();
    addTearDown(api.close);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ProgressPage(
          api: api,
          account: const Account('tester_pro', 'token'),
          revision: 1,
          onAccount: (_) {},
        ),
      ),
    ));
    await tester.pumpAndSettle();

    // Daily mode: shows overload red alert based on BMI 17.6 + MuscleGain + 620 kcal burned
    expect(find.text('Theo ngày'), findsOneWidget);
    expect(find.text('Tổng quan'), findsOneWidget);
    expect(find.textContaining('Cảnh báo tập thừa tải'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Switch to Overview mode: renders avatar/streak hero + dual trend + eating vs training + muscle balance
    await tester.tap(find.text('Tổng quan'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Chuỗi 2 ngày'), findsOneWidget);
    expect(find.textContaining('Biến chuyển 14 ngày'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('all 15 exercise anatomical images load cleanly and ExercisePage renders banner without overflow', (tester) async {
    tester.view.physicalSize = const Size(340, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    expect(exercises.length, 15);
    for (final ex in exercises) {
      final bytes = await rootBundle.load(ex.imageAsset);
      expect(bytes.lengthInBytes, greaterThan(1000), reason: 'Asset ${ex.imageAsset} must be non-empty');
    }

    final api = FitnessApi();
    addTearDown(api.close);

    await tester.pumpWidget(MaterialApp(
      home: ExercisePage(
        exercise: exercises.firstWhere((e) => e.coachKey == 'squat'),
        api: api,
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.byType(ExerciseIllustration), findsOneWidget);
    expect(find.text('Chạm phóng to'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Plank uses time-based hold mode (no reps) and PoseStep parses per-rep alerts', (tester) async {
    // 1. Verify PoseStep parses repAlerts and time-based hold fields
    final repStep = PoseStep.fromJson({
      'sequence': 12,
      'phase': 'ready',
      'tracking': true,
      'completedReps': 3,
      'formOkReps': 2,
      'partialAttempts': 1,
      'angleDegrees': 168.0,
      'feedbackCode': 'incomplete_range',
      'trackingMode': 'reps',
      'repAlerts': [
        {
          'repNumber': 2,
          'issueCode': 'incomplete_range',
          'peakAngle': 122.0,
          'targetAngle': 105.0,
          'message': 'Rep #2 chưa chuẩn: Góc gối mới đạt 122° (cần hạ/gập sâu hơn <= 105°).',
        },
      ],
    });
    expect(repStep.isTimeBased, isFalse);
    expect(repStep.repAlerts.length, 1);
    expect(repStep.repAlerts.first.repNumber, 2);

    final plankStep = PoseStep.fromJson({
      'sequence': 30,
      'phase': 'holding',
      'tracking': true,
      'completedReps': 0,
      'formOkReps': 0,
      'partialAttempts': 0,
      'angleDegrees': 172.0,
      'feedbackCode': 'good_hold',
      'trackingMode': 'time',
      'holdSeconds': 24.5,
      'goodHoldSeconds': 22.0,
    });
    expect(plankStep.isTimeBased, isTrue);
    expect(plankStep.holdSeconds, 24.5);
    expect(plankStep.goodHoldSeconds, 22.0);
    expect(plankStep.phaseLabel, 'Đang giữ tư thế chuẩn');

    // 2. Verify LiveCoachPage on Plank renders time/kcal chips instead of reps
    final api = FitnessApi();
    addTearDown(api.close);
    final plank = exercises.firstWhere((e) => e.coachKey == 'plank');
    await tester.pumpWidget(MaterialApp(
      home: LiveCoachPage(
        exercise: plank,
        api: api,
        account: const Account('tester', 'token'),
        onShare: (_, _) {},
      ),
    ));
    expect(find.text('Giữ 0.0s'), findsOneWidget);
    expect(find.text('0.0 kcal'), findsOneWidget);
    expect(find.text('0 rep'), findsNothing);

    // 3. Verify ExercisePage on Plank asks for hold seconds instead of reps
    await tester.pumpWidget(MaterialApp(
      home: ExercisePage(
        exercise: plank,
        api: api,
        account: const Account('tester', 'token'),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Thời gian giữ tư thế (giây)'), findsOneWidget);
    expect(find.text('Số rep'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
