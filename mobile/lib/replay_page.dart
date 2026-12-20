import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api.dart';
import 'models.dart';

double? calcJointAngleDeg(Joint? a, Joint? b, Joint? c, {double minScore = 0.35}) {
  if (a == null || b == null || c == null) return null;
  if (math.min(a.score, math.min(b.score, c.score)) < minScore) return null;
  final abx = a.x - b.x, aby = a.y - b.y;
  final cbx = c.x - b.x, cby = c.y - b.y;
  final mag = math.sqrt(abx * abx + aby * aby) * math.sqrt(cbx * cbx + cby * cby);
  if (mag < 1e-5) return null;
  final cos = ((abx * cbx + aby * cby) / mag).clamp(-1.0, 1.0);
  return math.acos(cos) * 180.0 / math.pi;
}

class ReplayPage extends StatefulWidget {
  const ReplayPage({super.key, required this.exercise, required this.api, this.account});
  final Exercise exercise;
  final FitnessApi api;
  final Account? account;
  @override
  State<ReplayPage> createState() => _ReplayPageState();
}

class _ReplayPageState extends State<ReplayPage> {
  late final Future<List<PoseFixture>> _fixtures;
  PoseFixture? _selected;
  PoseReplay? _result;
  String? _error;
  int _frame = 0;
  bool _busy = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _fixtures = _loadFixtures();
  }

  Future<List<PoseFixture>> _loadFixtures() async {
    final json = jsonDecode(await rootBundle.loadString('assets/pose_fixtures.json'));
    final all = arrayFrom(json).map((e) => PoseFixture.fromJson(objectFrom(e))).toList(growable: false);
    final exact = all.where((e) => e.exercise == widget.exercise.coachKey).toList(growable: false);
    return exact.isNotEmpty ? exact : all;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _run(PoseFixture fixture) async {
    _timer?.cancel();
    setState(() {
      _timer = null;
      _frame = 0;
      _busy = true;
      _error = null;
      _result = null;
    });
    try {
      final result = await widget.api.replay(fixture, widget.account);
      if (!mounted) return;
      setState(() {
        _result = result;
        _frame = result.timeline.length - 1;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error is ApiException ? error.message : 'Không đọc được dữ liệu phản hồi.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _play(int frameCount) {
    if (_timer != null) {
      _timer?.cancel();
      setState(() => _timer = null);
      return;
    }
    setState(() => _frame = 0);
    _timer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (_frame + 1 >= frameCount) {
        timer.cancel();
        setState(() => _timer = null);
      } else {
        setState(() => _frame++);
      }
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('Phát lại mẫu · ${widget.exercise.name}')),
    body: FutureBuilder<List<PoseFixture>>(
      future: _fixtures,
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Text('Không đọc được dữ liệu mẫu'));
        final fixtures = snapshot.data;
        if (fixtures == null) return const Center(child: CircularProgressIndicator());
        if (fixtures.isEmpty) return const Center(child: Text('Chưa có ca phát lại'));
        final fixture = _selected ?? fixtures.first;
        final result = _result;
        final step = result?.timeline[_frame];
        final angle = step?.angle;
        final feedback = step?.feedbackLabel;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Text('Kiểm thử bộ đếm điểm khớp', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text(
              'Dữ liệu mẫu kiểm tra độ chính xác góc khớp và đếm rep từ máy chủ C#, không ghi vào lịch sử thật',
              style: TextStyle(color: Color(0xff7a8296), fontSize: 13),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<PoseFixture>(
              initialValue: fixture,
              isExpanded: true,
              onChanged: _busy ? null : (next) {
                if (next == null) return;
                _timer?.cancel();
                setState(() {
                  _timer = null; _selected = next; _frame = 0; _result = null; _error = null;
                });
              },
              items: [
                for (final item in fixtures)
                  DropdownMenuItem(value: item, child: Text(item.title, overflow: TextOverflow.ellipsis)),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: CustomPaint(
                  painter: SkeletonPainter(
                    fixture.frames[_frame],
                    primaryJoint: fixture.exercise == 'pushup' ? 'elbow' : 'knee',
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
            if (result != null) ...[
              Row(children: [
                IconButton(
                  tooltip: _timer == null ? 'Phát lại' : 'Dừng',
                  onPressed: () => _play(fixture.frames.length),
                  icon: Icon(_timer == null ? Icons.play_arrow_rounded : Icons.pause_rounded),
                ),
                Expanded(child: Slider(
                  value: _frame.toDouble(),
                  max: (fixture.frames.length - 1).toDouble(),
                  onChanged: (value) {
                    _timer?.cancel();
                    setState(() { _timer = null; _frame = value.round(); });
                  },
                )),
                Text(
                  '${_frame + 1}/${fixture.frames.length}',
                  style: const TextStyle(fontFamily: 'JetBrainsMono', fontFeatures: [FontFeature.tabularFigures()], fontSize: 12),
                ),
              ]),
              Text(step?.phaseLabel ?? 'Đang chờ', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                angle == null ? 'Góc khớp chính: —' : 'Góc khớp chính: ${angle.toStringAsFixed(1)}°',
                style: const TextStyle(fontFamily: 'JetBrainsMono', fontFeatures: [FontFeature.tabularFigures()]),
              ),
              if (feedback != null) Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(feedback, style: const TextStyle(color: Color(0xffa3a9b8))),
              ),
              const SizedBox(height: 12),
              if (step?.isTimeBased == true)
                Wrap(spacing: 8, runSpacing: 8, children: [
                  Chip(label: Text('Giữ ${(step?.holdSeconds ?? 0).toStringAsFixed(1)}s')),
                  Chip(label: Text('Chuẩn trục ${(step?.goodHoldSeconds ?? 0).toStringAsFixed(1)}s')),
                ])
              else
                Wrap(spacing: 8, runSpacing: 8, children: [
                  Chip(label: Text('Tổng rep ${step?.completed ?? 0}')),
                  Chip(label: Text('Đạt chuẩn ${step?.formOk ?? 0}')),
                  Chip(label: Text('Cần chỉnh ${(step?.repAlerts.length ?? 0)}')),
                ]),
              if ((step?.repAlerts ?? const <RepAlert>[]).isNotEmpty) ...[
                const SizedBox(height: 8),
                for (final a in step!.repAlerts)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      a.message,
                      style: const TextStyle(color: Color(0xffff9ea1), fontSize: 12.5),
                    ),
                  ),
              ],
              const SizedBox(height: 8),
              Text(
                result.summary.isTimeBased
                    ? 'Tổng kết: Giữ ${result.summary.holdSeconds.toStringAsFixed(1)}s (${result.summary.goodHoldSeconds.toStringAsFixed(1)}s chuẩn) · ${result.engineVersion}'
                    : 'Tổng kết: ${result.summary.completed} rep (${result.summary.formOk} chuẩn) · ${result.trackedFrames}/${result.timeline.length} mẫu · ${result.engineVersion}',
                style: const TextStyle(color: Color(0xff7a8296), fontSize: 12),
              ),
            ],
            const SizedBox(height: 16),
            if (_error != null) ...[
              Text(_error ?? '', style: TextStyle(color: Theme.of(context).colorScheme.error)),
              const SizedBox(height: 10),
            ],
            FilledButton.icon(
              onPressed: _busy ? null : () => _run(fixture),
              icon: Icon(_busy ? Icons.hourglass_top : Icons.analytics_outlined),
              label: Text(_busy ? 'Đang phân tích…' : 'Phân tích bằng backend C#'),
            ),
          ],
        );
      },
    ),
  );
}

class SkeletonPainter extends CustomPainter {
  SkeletonPainter(
    this.frame, {
    this.transparent = false,
    this.mirrorX = false,
    this.primaryJoint = 'knee',
  });

  final PoseFrame frame;
  final bool transparent;
  final bool mirrorX;
  final String primaryJoint;

  static const _connections = [
    ('left_shoulder', 'right_shoulder'),
    ('left_hip', 'right_hip'),
    ('left_shoulder', 'left_elbow'),
    ('left_elbow', 'left_wrist'),
    ('right_shoulder', 'right_elbow'),
    ('right_elbow', 'right_wrist'),
    ('left_shoulder', 'left_hip'),
    ('right_shoulder', 'right_hip'),
    ('left_hip', 'left_knee'),
    ('left_knee', 'left_ankle'),
    ('right_hip', 'right_knee'),
    ('right_knee', 'right_ankle'),
  ];

  static const _angleSpecs = [
    ('elbow', 'Khuỷu', 'shoulder', 'elbow', 'wrist'),
    ('shoulder', 'Vai', 'hip', 'shoulder', 'elbow'),
    ('hip', 'Hông', 'shoulder', 'hip', 'knee'),
    ('knee', 'Gối', 'hip', 'knee', 'ankle'),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (!transparent) {
      canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xff07080d));
    }
    final scale = math.min(size.width / frame.width, size.height / frame.height);
    final w = frame.width * scale, h = frame.height * scale;
    final origin = Offset((size.width - w) / 2, (size.height - h) / 2);

    if (!transparent) {
      final grid = Paint()..color = const Color(0x14eef0f5)..strokeWidth = 1;
      for (var i = 1; i < 10; i++) {
        canvas.drawLine(Offset(size.width * i / 10, 0), Offset(size.width * i / 10, size.height), grid);
      }
      for (var i = 1; i < 6; i++) {
        canvas.drawLine(Offset(0, size.height * i / 6), Offset(size.width, size.height * i / 6), grid);
      }
    }

    Offset pos(Joint j) => origin + Offset((mirrorX ? (1.0 - j.x) : j.x) * w, j.y * h);

    // 1. Vẽ đường xương màu xanh Cobalt chuẩn Ink Dark
    final boneOutline = Paint()
      ..color = const Color(0xc807080d)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final bone = Paint()
      ..color = const Color(0xff3b82f6)
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;

    for (final (a, b) in _connections) {
      final start = frame.joints[a];
      final end = frame.joints[b];
      if (start != null && end != null && start.score >= 0.35 && end.score >= 0.35) {
        final p1 = pos(start), p2 = pos(end);
        canvas.drawLine(p1, p2, boneOutline);
        canvas.drawLine(p1, p2, bone);
      }
    }

    // 2. Vẽ các điểm khớp
    for (final joint in frame.joints.values) {
      if (joint.score < 0.35) continue;
      final p = pos(joint);
      canvas.drawCircle(p, 5.2, Paint()..color = const Color(0xff07080d));
      canvas.drawCircle(p, 3.8, Paint()..color = const Color(0xffeef0f5));
    }

    // 3. Vẽ cung góc và nhãn số độ (°) tại từng khớp (Khuỷu, Vai, Hông, Gối)
    for (final (key, shortLabel, aName, vName, cName) in _angleSpecs) {
      final lA = frame.joints['left_$aName'];
      final lV = frame.joints['left_$vName'];
      final lC = frame.joints['left_$cName'];
      final lDeg = calcJointAngleDeg(lA, lV, lC);

      final rA = frame.joints['right_$aName'];
      final rV = frame.joints['right_$vName'];
      final rC = frame.joints['right_$cName'];
      final rDeg = calcJointAngleDeg(rA, rV, rC);

      final isPrimary = key == primaryJoint;
      final drawList = <(String, double, Offset, Offset, Offset)>[];

      if (lDeg != null && rDeg != null && lV != null && rV != null) {
        final dist = (pos(lV) - pos(rV)).distance;
        if (dist < 42) {
          final lScore = math.min(lA!.score, math.min(lV.score, lC!.score));
          final rScore = math.min(rA!.score, math.min(rV.score, rC!.score));
          if (lScore >= rScore) {
            drawList.add((shortLabel, lDeg, pos(lV), pos(lA), pos(lC)));
          } else {
            drawList.add((shortLabel, rDeg, pos(rV), pos(rA), pos(rC)));
          }
        } else {
          drawList.add(('$shortLabel T', lDeg, pos(lV), pos(lA!), pos(lC!)));
          drawList.add(('$shortLabel P', rDeg, pos(rV), pos(rA!), pos(rC!)));
        }
      } else if (lDeg != null && lV != null && lA != null && lC != null) {
        drawList.add((shortLabel, lDeg, pos(lV), pos(lA), pos(lC)));
      } else if (rDeg != null && rV != null && rA != null && rC != null) {
        drawList.add((shortLabel, rDeg, pos(rV), pos(rA), pos(rC)));
      }

      for (final (label, deg, v, a, c) in drawList) {
        final accent = isPrimary ? const Color(0xff4cc38a) : const Color(0xff3b82f6);
        final ang1 = math.atan2(a.dy - v.dy, a.dx - v.dx);
        final ang2 = math.atan2(c.dy - v.dy, c.dx - v.dx);
        var diff = ang2 - ang1;
        while (diff <= -math.pi) diff += 2 * math.pi;
        while (diff > math.pi) diff -= 2 * math.pi;
        final startAng = diff >= 0 ? ang1 : ang2;
        final sweep = diff.abs();

        final arcRect = Rect.fromCircle(center: v, radius: 18);
        canvas.drawArc(
          arcRect,
          startAng,
          sweep,
          true,
          Paint()..color = accent.withValues(alpha: 0.22),
        );
        canvas.drawArc(
          arcRect,
          startAng,
          sweep,
          false,
          Paint()
            ..color = accent
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8,
        );

        final tp = TextPainter(
          text: TextSpan(
            text: '$label ${deg.round()}°',
            style: TextStyle(
              fontFamily: 'JetBrainsMono',
              color: isPrimary ? const Color(0xff86efac) : const Color(0xfff2f6ff),
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();

        final midAng = startAng + sweep / 2;
        final pillW = tp.width + 10;
        final pillH = tp.height + 6;
        final rawX = v.dx - math.cos(midAng) * 32 - pillW / 2;
        final rawY = v.dy - math.sin(midAng) * 32 - pillH / 2;
        final bx = rawX.clamp(4.0, math.max(4.0, size.width - pillW - 4.0)).toDouble();
        final by = rawY.clamp(4.0, math.max(4.0, size.height - pillH - 4.0)).toDouble();

        final rrect = RRect.fromRectAndRadius(Rect.fromLTWH(bx, by, pillW, pillH), const Radius.circular(5));
        canvas.drawRRect(rrect, Paint()..color = const Color(0xe607080d));
        canvas.drawRRect(
          rrect,
          Paint()
            ..color = accent
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1,
        );
        tp.paint(canvas, Offset(bx + 5, by + 3));
      }
    }
  }

  @override
  bool shouldRepaint(covariant SkeletonPainter oldDelegate) =>
      oldDelegate.frame != frame ||
      oldDelegate.transparent != transparent ||
      oldDelegate.mirrorX != mirrorX ||
      oldDelegate.primaryJoint != primaryJoint;
}
