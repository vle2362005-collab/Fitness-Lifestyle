typedef Json = Map<String, Object?>;

Json objectFrom(Object? value) {
  if (value is Json) return value;
  throw const FormatException('Dữ liệu máy chủ không phải đối tượng JSON.');
}

List<Object?> arrayFrom(Object? value) {
  if (value is List<Object?>) return value;
  throw const FormatException('Dữ liệu máy chủ không phải danh sách.');
}

enum MuscleGroup {
  chest('Ngực', 'Nhóm cơ đẩy thân trên'),
  back('Lưng', 'Lưng trên, cơ xô và bả vai'),
  legs('Chân', 'Đùi trước, đùi sau và hông mông'),
  shoulders('Vai', 'Khớp vai trước, giữa và sau'),
  arms('Tay', 'Tay trước Biceps và tay sau Triceps'),
  abs('Bụng', 'Cơ bụng và ổn định trục cột sống');

  const MuscleGroup(this.label, this.subtitle);
  final String label;
  final String subtitle;
}

class Exercise {
  const Exercise(
    this.name,
    this.group,
    this.equipment,
    this.description, {
    required this.coachKey,
    required this.primaryJoint,
    required this.angleGuide,
    this.caloriesPerMin = 4,
  });

  final String name;
  final MuscleGroup group;
  final String equipment;
  final String description;
  final String coachKey;
  final String primaryJoint; // 'knee' | 'elbow' | 'shoulder' | 'hip'
  final String angleGuide;
  final int caloriesPerMin;

  bool get isTimeBased => coachKey == 'plank' || coachKey == 'knee_plank';

  String get imageAsset => 'assets/exercises/$coachKey.png';

  String get defaultServerImage => switch (coachKey) {
    'squat' => '/uploads/exercises/a3b78db5a2a0485aafd2a28cf93436f8.png',
    'pushup' => '/uploads/exercises/ec3d079bf9a6435fb26e768444da8a70.png',
    'plank' => '/uploads/exercises/f25245c248d34c779c18ed689eebeb80.png',
    'wall_slide' => '/uploads/exercises/a4137cda5f914b24b3fe44cf73c60b17.png',
    _ => '/uploads/exercises/$coachKey.png',
  };

  int get plateArgb => switch (coachKey) {
    'squat' => 0xff191919,
    'pushup' => 0xff181818,
    'prone_w_raise' => 0xff27292b,
    'plank' => 0xff555555,
    _ => 0xffffffff,
  };
}

const exercises = <Exercise>[
  Exercise(
    'Push-up',
    MuscleGroup.chest,
    'Thảm',
    'Chống đẩy chuẩn cho ngực và tay sau, giữ thẳng trục vai – hông – cổ chân.',
    coachKey: 'pushup',
    primaryJoint: 'elbow',
    angleGuide: 'Khuỷu 155° ↔ 105°',
    caloriesPerMin: 9,
  ),
  Exercise(
    'Chống đẩy tường',
    MuscleGroup.chest,
    'Tường',
    'Biến thể dễ để làm quen chuyển động đẩy ngực có kiểm soát.',
    coachKey: 'wall_pushup',
    primaryJoint: 'elbow',
    angleGuide: 'Khuỷu 152° ↔ 105°',
    caloriesPerMin: 4,
  ),
  Exercise(
    'Chống đẩy gối',
    MuscleGroup.chest,
    'Thảm',
    'Biến thể giảm tải trên thảm, giữ thẳng vai – hông – gối.',
    coachKey: 'knee_pushup',
    primaryJoint: 'elbow',
    angleGuide: 'Khuỷu 152° ↔ 102°',
    caloriesPerMin: 5,
  ),
  Exercise(
    'Bird Dog',
    MuscleGroup.back,
    'Thảm',
    'Chống bốn điểm duỗi chân sau và tay đối diện để ổn định lưng.',
    coachKey: 'bird_dog',
    primaryJoint: 'hip',
    angleGuide: 'Hông 112° ↔ 148°',
    caloriesPerMin: 4,
  ),
  Exercise(
    'Prone W Raise',
    MuscleGroup.back,
    'Thảm',
    'Nằm sấp mở vai chữ W để kích hoạt và siết vùng bả vai.',
    coachKey: 'prone_w_raise',
    primaryJoint: 'shoulder',
    angleGuide: 'Vai 42° ↔ 75°',
    caloriesPerMin: 4,
  ),
  Exercise(
    'Squat',
    MuscleGroup.legs,
    'Không dụng cụ',
    'Đứng lên ngồi xuống cho cơ đùi và mông, gối hạ đạt biên độ sâu.',
    coachKey: 'squat',
    primaryJoint: 'knee',
    angleGuide: 'Gối 155° ↔ 105°',
    caloriesPerMin: 8,
  ),
  Exercise(
    'Đứng lên – ngồi xuống',
    MuscleGroup.legs,
    'Ghế chắc',
    'Dùng ghế làm mốc để kiểm soát độ sâu khớp gối an toàn.',
    coachKey: 'sit_to_stand',
    primaryJoint: 'knee',
    angleGuide: 'Gối 155° ↔ 105°',
    caloriesPerMin: 5,
  ),
  Exercise(
    'Nâng hông',
    MuscleGroup.legs,
    'Thảm',
    'Nằm ngửa co gối đẩy hông lên thẳng trục vai – hông – gối.',
    coachKey: 'glute_bridge',
    primaryJoint: 'hip',
    angleGuide: 'Hông 128° ↔ 158°',
    caloriesPerMin: 5,
  ),
  Exercise(
    'Nâng tay ngang',
    MuscleGroup.shoulders,
    'Không dụng cụ',
    'Đứng thẳng nâng tay sang ngang đến ngang vai có kiểm soát.',
    coachKey: 'lateral_raise',
    primaryJoint: 'shoulder',
    angleGuide: 'Vai 32° ↔ 75°',
    caloriesPerMin: 4,
  ),
  Exercise(
    'Trượt tay trên tường',
    MuscleGroup.shoulders,
    'Tường',
    'Áp lưng vào tường trượt tay lên cao để mở khớp vai.',
    coachKey: 'wall_slide',
    primaryJoint: 'shoulder',
    angleGuide: 'Vai 88° ↔ 136°',
    caloriesPerMin: 3,
  ),
  Exercise(
    'Cuốn tay trước',
    MuscleGroup.arms,
    'Chai nước nhẹ',
    'Giữ khuỷu sát thân, gập cẳng tay kích hoạt cơ tay trước.',
    coachKey: 'bicep_curl',
    primaryJoint: 'elbow',
    angleGuide: 'Khuỷu 146° ↔ 68°',
    caloriesPerMin: 4,
  ),
  Exercise(
    'Duỗi tay sau',
    MuscleGroup.arms,
    'Chai nước nhẹ',
    'Cố định cánh tay trên và duỗi thẳng khuỷu tay kiểm soát.',
    coachKey: 'tricep_extension',
    primaryJoint: 'elbow',
    angleGuide: 'Khuỷu 95° ↔ 148°',
    caloriesPerMin: 4,
  ),
  Exercise(
    'Plank',
    MuscleGroup.abs,
    'Thảm',
    'Bài giữ tư thế theo thời gian (không đếm reps): giữ thẳng trục vai – hông – cổ chân, tính calo trực tiếp theo thời gian giữ.',
    coachKey: 'plank',
    primaryJoint: 'hip',
    angleGuide: 'Giữ thời gian · >= 148°',
    caloriesPerMin: 4,
  ),
  Exercise(
    'Dead Bug',
    MuscleGroup.abs,
    'Thảm',
    'Nằm ngửa áp lưng xuống sàn, duỗi chân kiểm soát cơ bụng sâu.',
    coachKey: 'dead_bug',
    primaryJoint: 'hip',
    angleGuide: 'Hông 108° ↔ 146°',
    caloriesPerMin: 4,
  ),
  Exercise(
    'Plank gối',
    MuscleGroup.abs,
    'Thảm',
    'Bài giữ tư thế theo thời gian (không đếm reps): quỳ gối giữ thẳng vai – hông – gối, tính calo theo số giây giữ.',
    coachKey: 'knee_plank',
    primaryJoint: 'hip',
    angleGuide: 'Giữ thời gian · >= 144°',
    caloriesPerMin: 4,
  ),
];

class Joint {
  const Joint(this.x, this.y, this.score);
  final double x;
  final double y;
  final double score;
  factory Joint.fromJson(Json json) => Joint(
    (json['x'] as num).toDouble(),
    (json['y'] as num).toDouble(),
    (json['score'] as num).toDouble(),
  );
}

class PoseFrame {
  const PoseFrame(this.width, this.height, this.joints);
  final int width;
  final int height;
  final Map<String, Joint> joints;
  factory PoseFrame.fromJson(Json json) => PoseFrame(
    json['width'] as int,
    json['height'] as int,
    objectFrom(json['points']).map(
      (key, value) => MapEntry(key, Joint.fromJson(objectFrom(value))),
    ),
  );
}

class PoseFixture {
  PoseFixture.fromJson(Json json)
      : title = json['title'] as String,
        exercise = json['exercise'] as String,
        rawFrames = arrayFrom(json['frames']),
        frames = arrayFrom(json['frames'])
            .map((value) => PoseFrame.fromJson(objectFrom(value))).toList(growable: false);
  final String title;
  final String exercise;
  final List<Object?> rawFrames;
  final List<PoseFrame> frames;

  Json toRequest() => {'exercise': exercise, 'frames': rawFrames};
}

class RepAlert {
  const RepAlert({
    required this.repNumber,
    required this.issueCode,
    required this.peakAngle,
    required this.targetAngle,
    required this.message,
  });

  final int repNumber;
  final String issueCode;
  final double peakAngle;
  final double targetAngle;
  final String message;

  factory RepAlert.fromJson(Json json) => RepAlert(
    repNumber: (json['repNumber'] as num?)?.toInt() ?? 0,
    issueCode: json['issueCode'] as String? ?? 'review_alignment',
    peakAngle: (json['peakAngle'] as num?)?.toDouble() ?? 0,
    targetAngle: (json['targetAngle'] as num?)?.toDouble() ?? 0,
    message: json['message'] as String? ?? '',
  );
}

class PoseStep {
  const PoseStep({
    required this.sequence,
    required this.phase,
    required this.tracking,
    required this.completed,
    required this.formOk,
    required this.partial,
    this.angle,
    this.feedback,
    this.trackingMode = 'reps',
    this.holdSeconds = 0,
    this.goodHoldSeconds = 0,
    this.repAlerts = const [],
  });
  final int sequence;
  final String phase;
  final bool tracking;
  final int completed;
  final int formOk;
  final int partial;
  final double? angle;
  final String? feedback;
  final String trackingMode;
  final double holdSeconds;
  final double goodHoldSeconds;
  final List<RepAlert> repAlerts;

  bool get isTimeBased => trackingMode == 'time';

  factory PoseStep.fromJson(Json json) {
    final rawAlerts = json['repAlerts'];
    final parsedAlerts = rawAlerts is List
        ? rawAlerts.map((e) => RepAlert.fromJson(objectFrom(e))).toList(growable: false)
        : const <RepAlert>[];
    return PoseStep(
      sequence: json['sequence'] as int,
      phase: json['phase'] as String,
      tracking: json['tracking'] as bool,
      completed: json['completedReps'] as int,
      formOk: json['formOkReps'] as int,
      partial: json['partialAttempts'] as int,
      angle: (json['angleDegrees'] as num?)?.toDouble(),
      feedback: json['feedbackCode'] as String?,
      trackingMode: json['trackingMode'] as String? ?? 'reps',
      holdSeconds: (json['holdSeconds'] as num?)?.toDouble() ?? 0,
      goodHoldSeconds: (json['goodHoldSeconds'] as num?)?.toDouble() ?? 0,
      repAlerts: parsedAlerts,
    );
  }

  String get phaseLabel => switch (phase) {
    'waiting' => 'Chờ tư thế bắt đầu',
    'ready' => 'Sẵn sàng',
    'descending' => 'Đang thực hiện',
    'depth' => 'Đã vào biên độ rep',
    'holding' => 'Đang giữ tư thế chuẩn',
    'holding_warn' => 'Đang giữ · Cần chỉnh thẳng trục',
    'lost' => 'Mất dấu',
    _ => phase,
  };
  String? get feedbackLabel => switch (feedback) {
    'tracking_lost' => 'Chưa thấy đủ các khớp cần thiết, điều chỉnh góc máy',
    'review_alignment' => isTimeBased
        ? 'Trục thân bị võng hoặc nhô cao — siết bụng giữ thẳng lưng'
        : 'Đã ghi nhận rep nhưng trục thân bị lệch — xem cảnh báo chi tiết bên dưới',
    'incomplete_range' => 'Đã ghi nhận rep nhưng biên độ chưa đủ sâu — xem cảnh báo bên dưới',
    'incomplete_range_and_alignment' => 'Đã ghi nhận rep nhưng vừa thiếu biên độ vừa lệch trục — xem cảnh báo bên dưới',
    'rep_complete' => 'Rep vừa hoàn tất đạt chuẩn kỹ thuật!',
    'good_hold' => 'Tư thế thẳng ổn định — tiếp tục giữ để đốt calo!',
    _ => null,
  };
}

class PoseReplay {
  const PoseReplay(this.engineVersion, this.trackedFrames, this.summary, this.timeline);
  final String engineVersion;
  final int trackedFrames;
  final PoseStep summary;
  final List<PoseStep> timeline;

  factory PoseReplay.fromJson(Json json) => PoseReplay(
    json['engineVersion'] as String,
    json['trackedFrames'] as int,
    PoseStep.fromJson(objectFrom(json['summary'])),
    arrayFrom(json['timeline']).map((value) => PoseStep.fromJson(objectFrom(value)))
        .toList(growable: false),
  );
}

class Account {
  const Account(this.username, this.token);
  final String username;
  final String token;
  factory Account.fromJson(Json json) {
    final token = json['token'];
    if (token is! String || token.trim().isEmpty) {
      throw const FormatException('Máy chủ không trả token đăng nhập.');
    }
    return Account(json['username'] as String? ?? 'Người tập', token);
  }
}

class WorkoutEntry {
  const WorkoutEntry(this.id, this.name, this.reps, this.seconds, this.date,
      {this.workoutId, this.isAnalysis = true, this.accuracy = 0, this.calories = 0});
  final int id;
  final String name;
  final int reps;
  final int seconds;
  final DateTime? date;
  final int? workoutId;
  final bool isAnalysis;
  final double accuracy;
  final double calories;
  factory WorkoutEntry.fromJson(Json json, {bool analysis = true}) {
    final date = json['createdAt'] ?? json['performedAt'] ?? json['date'];
    return WorkoutEntry(
      json['id'] as int,
      json['exerciseName'] as String? ?? 'Buổi tập',
      ((json['totalReps'] ?? json['reps']) as num?)?.toInt() ?? 0,
      (json['durationInSeconds'] as num?)?.round() ?? 0,
      utcDate(date),
      workoutId: json['workoutSessionId'] as int?,
      isAnalysis: analysis,
      accuracy: (json['accuracyScore'] as num?)?.toDouble() ?? 0,
      calories: (json['caloriesBurned'] as num?)?.toDouble() ?? 0,
    );
  }
}

DateTime? utcDate(Object? value) {
  if (value is! String) return null;
  final zoned = RegExp(r'(Z|[+-]\d\d:\d\d)$').hasMatch(value);
  return DateTime.tryParse(zoned ? value : '${value}Z')?.toLocal();
}

class SavedWorkout {
  const SavedWorkout(
    this.analysisId,
    this.result, {
    this.durationSeconds = 0,
    this.caloriesBurned = 0,
    this.feedbackSummary,
  });
  final int analysisId;
  final PoseStep result;
  final double durationSeconds;
  final double caloriesBurned;
  final String? feedbackSummary;
  factory SavedWorkout.fromJson(Json json) => SavedWorkout(
    json['analysisId'] as int,
    PoseStep.fromJson(objectFrom(json['result'])),
    durationSeconds: (json['durationSeconds'] as num?)?.toDouble() ?? 0,
    caloriesBurned: (json['caloriesBurned'] as num?)?.toDouble() ?? 0,
    feedbackSummary: json['feedbackSummary'] as String?,
  );
}

class FeedPost {
  const FeedPost({
    required this.id, required this.author, required this.content, required this.isMine,
    required this.liked, required this.likeCount, required this.commentCount,
    this.imageUrl, this.createdAt, this.updatedAt, this.exerciseName, this.reps, this.durationSeconds,
  });
  final int id;
  final String author;
  final String content;
  final String? imageUrl;
  final bool isMine;
  final bool liked;
  final int likeCount;
  final int commentCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? exerciseName;
  final int? reps;
  final int? durationSeconds;
  factory FeedPost.fromJson(Json json) => FeedPost(
    id: json['id'] as int, author: json['author'] as String, content: json['content'] as String? ?? '',
    imageUrl: json['imageUrl'] as String?,
    isMine: json['isMine'] == true, liked: json['liked'] == true,
    likeCount: json['likeCount'] as int, commentCount: json['commentCount'] as int,
    createdAt: utcDate(json['createdAt']), updatedAt: utcDate(json['updatedAt']),
    exerciseName: json['exerciseName'] as String?, reps: json['reps'] as int?,
    durationSeconds: (json['durationSeconds'] as num?)?.round(),
  );
}
class FeedComment {
  const FeedComment(this.id, this.author, this.content, this.isMine, this.isSuggestion);
  final int id;
  final String author;
  final String content;
  final bool isMine;
  final bool isSuggestion;
  factory FeedComment.fromJson(Json json) => FeedComment(
    json['id'] as int, json['author'] as String, json['content'] as String,
    json['isMine'] == true, json['isSuggestion'] == true,
  );
}
class PageResult<T> {
  const PageResult(this.items, this.nextBefore);
  final List<T> items;
  final int? nextBefore;
  factory PageResult.fromJson(Json json, T Function(Json) parse) => PageResult<T>(
    arrayFrom(json['items']).map((e) => parse(objectFrom(e))).toList(growable: false),
    json['nextBefore'] as int?,
  );
}
