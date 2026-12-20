import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'api.dart';
import 'community.dart';
import 'models.dart';

class WellnessView extends StatelessWidget {
  const WellnessView({super.key, required this.api, required this.account});
  final FitnessApi api;
  final Account account;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Text('Sức khỏe và dinh dưỡng', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 12),
      Card(
        child: ListTile(
          leading: const Icon(Icons.person_outline, color: Color(0xffb7c5de)),
          title: const Text(
            'Hồ sơ sức khỏe',
            style: TextStyle(fontFamily: 'SpaceGrotesk', color: Color(0xfff2f6ff), fontWeight: FontWeight.w600),
          ),
          subtitle: const Text('Cập nhật ảnh bản thân, chiều cao, cân nặng và mục tiêu TDEE'),
          trailing: const Icon(Icons.chevron_right, color: Color(0xff8496b8)),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => _ProfilePage(api: api, account: account)),
          ),
        ),
      ),
      Card(
        child: ListTile(
          leading: const Icon(Icons.pie_chart_outline, color: Color(0xff3b82f6)),
          title: const Text(
            'Nhật ký dinh dưỡng',
            style: TextStyle(fontFamily: 'SpaceGrotesk', color: Color(0xfff2f6ff), fontWeight: FontWeight.w600),
          ),
          subtitle: const Text('Theo dõi biểu đồ năng lượng, cảnh báo thiếu/dư và ghi bữa ăn'),
          trailing: const Icon(Icons.chevron_right, color: Color(0xff8496b8)),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => NutritionJournalPage(api: api, account: account)),
          ),
        ),
      ),
    ],
  );
}

class _ProfilePage extends StatefulWidget {
  const _ProfilePage({required this.api, required this.account});
  final FitnessApi api;
  final Account account;
  @override
  State<_ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<_ProfilePage> {
  static const genders = {'Male': 'Nam', 'Female': 'Nữ', 'Other': 'Khác'};
  static const activities = {
    'Sedentary': 'Ít vận động',
    'LightlyActive': 'Vận động nhẹ',
    'ModeratelyActive': 'Vận động vừa',
    'VeryActive': 'Vận động nhiều',
    'ExtraActive': 'Rất nhiều',
  };
  static const goals = {'WeightLoss': 'Giảm cân', 'Maintenance': 'Duy trì', 'MuscleGain': 'Tăng cơ'};
  final _form = GlobalKey<FormState>();
  final _height = TextEditingController(), _weight = TextEditingController(), _age = TextEditingController();
  final _picker = ImagePicker();
  String _gender = 'Other', _activity = 'Sedentary', _goal = 'Maintenance';
  String? _message;
  bool _isError = false;
  bool _busy = true, _uploadingAvatar = false, _failedLoad = false;
  int _avatarVersion = 0;
  Json? _profile;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _height.dispose();
    _weight.dispose();
    _age.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _busy = true; _failedLoad = false; _message = null; _isError = false; });
    try {
      final p = await widget.api.profile(widget.account);
      if (!mounted) return;
      if (p != null) {
        _height.text = p['height'].toString();
        _weight.text = p['weight'].toString();
        _age.text = p['age'].toString();
        final g = p['gender'], a = p['activityLevel'], o = p['goal'];
        if (g is String && genders.containsKey(g)) _gender = g;
        if (a is String && activities.containsKey(a)) _activity = a;
        if (o is String && goals.containsKey(o)) _goal = o;
      }
      setState(() => _profile = p);
    } catch (e) {
      if (mounted) setState(() { _failedLoad = true; _isError = true; _message = apiError(e); });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  double? _number(String? value) => double.tryParse((value ?? '').trim().replaceAll(',', '.'));

  Future<void> _pickAvatar(ImageSource source) async {
    if (_busy || _uploadingAvatar) return;
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;
      setState(() {
        _uploadingAvatar = true;
        _message = null;
        _isError = false;
      });
      final updated = await widget.api.uploadProfileAvatar(widget.account, File(picked.path));
      if (!mounted) return;
      setState(() {
        _profile = updated;
        _avatarVersion += 1;
        _message = 'Đã cập nhật ảnh bản thân vào hồ sơ sức khỏe';
        _isError = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isError = true;
          _message = apiError(e);
        });
      }
    } finally {
      if (mounted) setState(() => _uploadingAvatar = false);
    }
  }

  Future<void> _removeAvatar() async {
    if (_busy || _uploadingAvatar) return;
    setState(() {
      _uploadingAvatar = true;
      _message = null;
      _isError = false;
    });
    try {
      final updated = await widget.api.deleteProfileAvatar(widget.account);
      if (!mounted) return;
      setState(() {
        if (updated != null) {
          _profile = updated;
        } else if (_profile != null) {
          _profile = {..._profile!, 'avatarUrl': null};
        }
        _message = 'Đã gỡ ảnh đại diện hồ sơ';
        _isError = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isError = true;
          _message = apiError(e);
        });
      }
    } finally {
      if (mounted) setState(() => _uploadingAvatar = false);
    }
  }

  Future<void> _save() async {
    if (_busy || !(_form.currentState?.validate() ?? false)) return;
    setState(() { _busy = true; _message = null; _isError = false; });
    try {
      final p = await widget.api.saveProfile(widget.account, {
        'height': _number(_height.text),
        'weight': _number(_weight.text),
        'age': _number(_age.text)?.toInt(),
        'gender': _gender,
        'activityLevel': _activity,
        'goal': _goal,
      });
      if (mounted) setState(() { _profile = p; _message = 'Đã lưu hồ sơ sức khỏe'; _isError = false; });
    } catch (e) {
      if (mounted) setState(() { _message = apiError(e); _isError = true; });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(String name, TextEditingController controller, int min, int max, {bool integer = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextFormField(
      controller: controller,
      enabled: !_busy,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: name),
      validator: (text) {
        final value = _number(text);
        return value == null || !value.isFinite || value < min || value > max || (integer && value != value.round())
            ? 'Nhập giá trị phù hợp từ $min đến $max.'
            : null;
      },
    ),
  );

  Widget _select(String label, String value, Map<String, String> choices, ValueChanged<String> change) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: choices.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
      onChanged: _busy ? null : (next) {
        if (next != null) setState(() => change(next));
      },
    ),
  );

  Widget _buildAvatarCard() {
    final rawUrl = _profile?['avatarUrl'] as String?;
    final baseResolved = FitnessApi.assetUrl(rawUrl);
    final resolved = baseResolved == null
        ? null
        : _avatarVersion > 0
            ? '$baseResolved${baseResolved.contains('?') ? '&' : '?'}v=$_avatarVersion'
            : baseResolved;
    final initials = widget.account.username.trim().isEmpty
        ? 'FL'
        : widget.account.username.trim().substring(0, math.min(2, widget.account.username.trim().length)).toUpperCase();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 74,
                  height: 74,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0x663b82f6), width: 2),
                    color: const Color(0xff060a14),
                    boxShadow: const [BoxShadow(color: Color(0x283b82f6), blurRadius: 16)],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: resolved != null
                      ? Image.network(
                          resolved,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Center(
                            child: Text(
                              initials,
                              style: const TextStyle(
                                fontFamily: 'SpaceGrotesk',
                                color: Color(0xff93c5fd),
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        )
                      : Center(
                          child: Text(
                            initials,
                            style: const TextStyle(
                              fontFamily: 'SpaceGrotesk',
                              color: Color(0xff93c5fd),
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Ảnh bản thân & vóc dáng',
                        style: TextStyle(
                          fontFamily: 'SpaceGrotesk',
                          color: Color(0xfff2f6ff),
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Đồng bộ hiển thị ở mục Tiến độ trên cả App và Web để theo dõi hành trình thay đổi.',
                        style: TextStyle(color: Color(0xff8496b8), fontSize: 12.5, height: 1.35),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_uploadingAvatar)
              const Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: LinearProgressIndicator(),
              ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: (_busy || _uploadingAvatar) ? null : () => _pickAvatar(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined, size: 16),
                  label: Text(resolved != null ? 'Đổi ảnh' : 'Chọn ảnh'),
                ),
                OutlinedButton.icon(
                  onPressed: (_busy || _uploadingAvatar) ? null : () => _pickAvatar(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_outlined, size: 16),
                  label: const Text('Chụp ảnh'),
                ),
                if (resolved != null)
                  TextButton.icon(
                    onPressed: (_busy || _uploadingAvatar) ? null : _removeAvatar,
                    icon: const Icon(Icons.delete_outline, size: 16, color: Color(0xffff9ea1)),
                    label: const Text('Gỡ ảnh', style: TextStyle(color: Color(0xffff9ea1))),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = _profile;
    return Scaffold(
      appBar: AppBar(title: const Text('Hồ sơ sức khỏe')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_busy) const LinearProgressIndicator(),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                _message ?? '',
                style: TextStyle(color: _isError ? const Color(0xffff9ea1) : const Color(0xff4cc38a)),
              ),
            ),
          if (_failedLoad)
            OutlinedButton(onPressed: _busy ? null : _load, child: const Text('Tải lại'))
          else ...[
            _buildAvatarCard(),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _field('Chiều cao (cm)', _height, 50, 250),
                      _field('Cân nặng (kg)', _weight, 30, 300),
                      _field('Tuổi', _age, 10, 100, integer: true),
                      _select('Giới tính', _gender, genders, (x) => _gender = x),
                      _select('Mức vận động', _activity, activities, (x) => _activity = x),
                      _select('Mục tiêu', _goal, goals, (x) => _goal = x),
                      const SizedBox(height: 4),
                      FilledButton(onPressed: _busy ? null : _save, child: const Text('Lưu hồ sơ')),
                    ],
                  ),
                ),
              ),
            ),
          ],
          if (p != null) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(label: Text('BMI ${(p['bmi'] as num?)?.toStringAsFixed(1) ?? '—'}')),
                Chip(label: Text('BMR ${(p['bmr'] as num?)?.round() ?? '—'} kcal')),
                Chip(label: Text('TDEE ${(p['tdee'] as num?)?.round() ?? '—'} kcal/ngày')),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _MacroTargets {
  const _MacroTargets({
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.hasProfile,
  });

  final int calories;
  final int protein;
  final int carbs;
  final int fat;
  final bool hasProfile;

  static _MacroTargets fromProfile(Json? profile) {
    final rawTdee = (profile?['tdee'] as num?)?.toDouble() ?? 0;
    final rawWeight = (profile?['weight'] as num?)?.toDouble() ?? 0;
    final hasProfile = rawTdee > 0 && rawWeight > 0;
    final calories = math.max(1200, (hasProfile ? rawTdee : 2000).round());
    final weight = math.max(40.0, hasProfile ? rawWeight : 65.0);
    final goalStr = (profile?['goal']?.toString() ?? '').toLowerCase();
    final isLoss = goalStr.contains('loss') || goalStr == '0';
    final isGain = goalStr.contains('gain') || goalStr == '2';

    final proteinPerKg = isLoss ? 1.8 : (isGain ? 1.9 : 1.6);
    final fatPerKg = isLoss ? 0.75 : (isGain ? 0.85 : 0.8);
    final protein = (weight * proteinPerKg).round();
    final fat = (weight * fatPerKg).round();
    final carbs = math.max(80, ((calories - protein * 4 - fat * 9) / 4).round());

    return _MacroTargets(
      calories: calories,
      protein: protein,
      carbs: carbs,
      fat: fat,
      hasProfile: hasProfile,
    );
  }
}

class NutritionJournalPage extends StatefulWidget {
  const NutritionJournalPage({super.key, required this.api, required this.account});
  final FitnessApi api;
  final Account account;
  @override
  State<NutritionJournalPage> createState() => _NutritionJournalPageState();
}

class _NutritionJournalPageState extends State<NutritionJournalPage>
    with SingleTickerProviderStateMixin {
  static const meals = {'Breakfast': 'Sáng', 'Lunch': 'Trưa', 'Dinner': 'Tối', 'Snack': 'Bữa phụ'};
  final _quantity = TextEditingController(text: '1');
  late final AnimationController _pulseController;
  DateTime _day = DateTime.now();
  List<Json> _foods = [];
  Json? _summary;
  Json? _profile;
  int? _food;
  String _meal = 'Breakfast';
  String? _message;
  bool _busy = false;

  String get _date =>
      '${_day.year}-${_day.month.toString().padLeft(2, '0')}-${_day.day.toString().padLeft(2, '0')}';

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
    final h = DateTime.now().hour;
    _meal = h < 11 ? 'Breakfast' : (h < 15 ? 'Lunch' : (h >= 17 && h < 22 ? 'Dinner' : 'Snack'));
    _action(_load);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _quantity.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final results = await Future.wait<Object?>([
      _foods.isEmpty ? widget.api.foods() : Future.value(_foods),
      widget.api.nutrition(widget.account, _date),
      widget.api.profile(widget.account).catchError((_) => null),
    ]);
    if (!mounted) return;
    final loadedFoods = results[0] as List<Json>;
    setState(() {
      _foods = loadedFoods;
      _summary = results[1] as Json?;
      _profile = results[2] as Json?;
      if (_food == null && loadedFoods.isNotEmpty) {
        _food = loadedFoods.first['id'] as int?;
      }
    });
  }

  Future<void> _action(Future<void> Function() work) async {
    if (_busy) return;
    setState(() { _busy = true; _message = null; });
    try {
      await work();
    } catch (e) {
      if (mounted) setState(() => _message = apiError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (!mounted || date == null) return;
    setState(() { _day = date; _summary = null; });
    await _action(_load);
  }

  Future<void> _add() async {
    final id = _food;
    final count = double.tryParse(_quantity.text.trim().replaceAll(',', '.'));
    if (id == null || count == null || !count.isFinite || count <= 0 || count > 30) {
      setState(() => _message = 'Chọn món và nhập số khẩu phần lớn hơn 0 (tối đa 30).');
      return;
    }
    await _action(() async {
      await widget.api.addMeal(widget.account, id, count, _meal, _date);
      await _load();
    });
  }

  Widget _buildAnimatedEnergyDashboard(_MacroTargets targets, double eatenKcal, double protein, double carbs, double fat) {
    final targetKcal = targets.calories.toDouble();
    final diff = (eatenKcal - targetKcal).round(); // âm = thiếu, dương = dư
    final ratio = targetKcal > 0 ? eatenKcal / targetKcal : 0.0;

    // Phân loại trạng thái & Cảnh báo Đỏ
    final bool isOver = diff > (targetKcal * 0.05).round(); // Dư trên 5% -> Cảnh báo đỏ
    final bool isSevereDeficit = ratio < 0.55; // Mới ăn dưới 55% -> Cảnh báo đỏ thiếu hụt lớn
    final bool isBalanced = !isOver && ratio >= 0.90; // 90% - 105% -> Đã ăn đủ (Xanh lá)
    final bool isRedAlert = isOver || isSevereDeficit;

    final Color statusColor = isRedAlert
        ? const Color(0xffe5484d)
        : (isBalanced ? const Color(0xff4cc38a) : const Color(0xfff59e0b));

    final String statusHeadline = isOver
        ? 'Cảnh báo vượt ngưỡng: Dư +$diff kcal'
        : isBalanced
            ? (diff == 0 ? 'Đã nạp vừa đủ mục tiêu ngày' : (diff > 0 ? 'Đã đủ mục tiêu (+$diff kcal)' : 'Đã đạt chuẩn (còn ${diff.abs()} kcal)'))
            : 'Cảnh báo thiếu năng lượng: Thiếu ${diff.abs()} kcal';

    final String statusSubtext = isOver
        ? 'Lượng ăn đã vượt ${((ratio - 1) * 100).round()}% so với mốc $targetKcal kcal. Nên giảm tinh bột/dầu mỡ ở bữa tiếp theo.'
        : isBalanced
            ? 'Năng lượng trong vùng cân bằng tốt (90% – 105% TDEE).'
            : isSevereDeficit
                ? 'Mới đạt ${(ratio * 100).round()}% nhu cầu trong ngày, cơ thể đang thiếu hụt nhiều năng lượng và đạm.'
                : 'Cần bổ sung thêm khoảng ${diff.abs()} kcal để đủ năng lượng phục hồi cơ.';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Khung cảnh báo động (Đỏ nhấp nháy nhẹ khi thiếu nhiều hoặc vượt mức)
            AnimatedBuilder(
              animation: _pulseController,
              builder: (context, _) {
                final borderAlpha = isRedAlert ? (0.35 + _pulseController.value * 0.45) : 0.30;
                final bgAlpha = isRedAlert ? (0.12 + _pulseController.value * 0.08) : 0.12;
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: bgAlpha),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: statusColor.withValues(alpha: borderAlpha), width: isRedAlert ? 1.3 : 1.0),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Icon(
                          isRedAlert
                              ? Icons.warning_amber_rounded
                              : (isBalanced ? Icons.check_circle_outline : Icons.info_outline),
                          size: 18,
                          color: statusColor,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              statusHeadline,
                              style: TextStyle(
                                fontFamily: 'SpaceGrotesk',
                                color: isRedAlert ? const Color(0xffffb4b6) : const Color(0xfff2f6ff),
                                fontWeight: FontWeight.w600,
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              statusSubtext,
                              style: const TextStyle(color: Color(0xffb7c5de), fontSize: 12, height: 1.35),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 16),

            // Đồng hồ vòng cung đồ họa động (Animated Radial Calorie Gauge) + Chi tiết Đã nạp / Mục tiêu / Thiếu-Dư
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: eatenKcal),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (context, animKcal, _) {
                final animRatio = targetKcal > 0 ? animKcal / targetKcal : 0.0;
                final animPct = (animRatio * 100).round();
                return Row(
                  children: [
                    SizedBox(
                      width: 112,
                      height: 112,
                      child: CustomPaint(
                        painter: _CalorieGaugePainter(
                          ratio: animRatio,
                          accentColor: statusColor,
                          isOver: isOver,
                        ),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '$animPct%',
                                style: TextStyle(
                                  fontFamily: 'JetBrainsMono',
                                  color: statusColor,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                              ),
                              Text(
                                isOver ? 'Vượt mức' : (isBalanced ? 'Đạt chuẩn' : 'Còn thiếu'),
                                style: const TextStyle(color: Color(0xff8496b8), fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _metricLine('Đã ăn hôm nay', '${animKcal.round()} kcal', const Color(0xfff2f6ff)),
                          const SizedBox(height: 8),
                          _metricLine(
                            targets.hasProfile ? 'Mục tiêu TDEE' : 'Mục tiêu chuẩn',
                            '${targets.calories} kcal',
                            const Color(0xffb7c5de),
                          ),
                          const SizedBox(height: 8),
                          _metricLine(
                            diff >= 0 ? 'Lượng dư ra' : 'Lượng còn thiếu',
                            diff >= 0 ? '+$diff kcal' : '-${diff.abs()} kcal',
                            statusColor,
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 16),
            const Divider(color: Color(0x1f93c5fd), height: 1),
            const SizedBox(height: 14),

            // 3 Thanh đồ họa động cho Đạm - Tinh bột - Chất béo (tự động báo đỏ khi vượt ngưỡng)
            _animatedMacroBar('Đạm (Protein)', protein, targets.protein.toDouble(), 'g'),
            const SizedBox(height: 10),
            _animatedMacroBar('Tinh bột (Carbs)', carbs, targets.carbs.toDouble(), 'g'),
            const SizedBox(height: 10),
            _animatedMacroBar('Chất béo (Fat)', fat, targets.fat.toDouble(), 'g'),
          ],
        ),
      ),
    );
  }

  Widget _metricLine(String label, String value, Color valueColor) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Color(0xff8496b8), fontSize: 11.5),
      ),
      const SizedBox(height: 2),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          value,
          style: TextStyle(
            fontFamily: 'JetBrainsMono',
            color: valueColor,
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    ],
  );

  Widget _animatedMacroBar(String label, double current, double target, String unit) {
    final diff = (current - target).round();
    final isOver = current > target * 1.10;
    final barColor = isOver
        ? const Color(0xffe5484d)
        : (current >= target * 0.85 ? const Color(0xff4cc38a) : const Color(0xff3b82f6));
    final diffLabel = diff > 0 ? 'dư +$diff$unit' : (diff < 0 ? 'thiếu ${diff.abs()}$unit' : 'đủ');

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: target > 0 ? (current / target).clamp(0.0, 1.0) : 0),
      duration: const Duration(milliseconds: 750),
      curve: Curves.easeOutCubic,
      builder: (context, animPct, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Color(0xffb7c5de), fontSize: 12.5),
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  '${current.toStringAsFixed(current == current.roundToDouble() ? 0 : 1)} / ${target.round()}$unit ($diffLabel)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontFamily: 'JetBrainsMono',
                    color: isOver ? const Color(0xffff9ea1) : const Color(0xfff2f6ff),
                    fontSize: 11.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: animPct,
              minHeight: 7,
              backgroundColor: const Color(0xff060a14),
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final summary = _summary;
    final logs = summary == null ? const <Json>[] : arrayFrom(summary['logs']).map(objectFrom).toList();
    final targets = _MacroTargets.fromProfile(_profile);
    final eatenKcal = (summary?['totalCalories'] as num?)?.toDouble() ?? 0;
    final eatenProtein = (summary?['totalProtein'] as num?)?.toDouble() ?? 0;
    final eatenCarbs = (summary?['totalCarbs'] as num?)?.toDouble() ?? 0;
    final eatenFat = (summary?['totalFat'] as num?)?.toDouble() ?? 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Nhật ký dinh dưỡng')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: _busy ? null : _pickDate,
                icon: const Icon(Icons.calendar_today_outlined, size: 15),
                label: Text(
                  _date,
                  style: const TextStyle(fontFamily: 'JetBrainsMono', fontFeatures: [FontFeature.tabularFigures()]),
                ),
              ),
              TextButton(
                onPressed: _busy ? null : () => _action(_load),
                child: const Text('Tải lại'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_busy)
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: LinearProgressIndicator(),
            ),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(_message ?? '', style: const TextStyle(color: Color(0xffff9ea1))),
            ),

          // Giao diện đồ họa động theo dõi Đủ / Thiếu / Dư + Cảnh báo đỏ
          _buildAnimatedEnergyDashboard(targets, eatenKcal, eatenProtein, eatenCarbs, eatenFat),

          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Thêm món vào nhật ký', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: _foods.any((f) => f['id'] == _food) ? _food : null,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Chọn món ăn'),
                    items: _foods
                        .map((f) => DropdownMenuItem(
                              value: f['id'] as int,
                              child: Text(
                                '${f['name']} (${(f['calories'] as num?)?.round() ?? 0} kcal)',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ))
                        .toList(),
                    onChanged: _busy ? null : (value) => setState(() => _food = value),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _meal,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Bữa ăn'),
                          items: meals.entries
                              .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                              .toList(),
                          onChanged: _busy
                              ? null
                              : (value) {
                                  if (value != null) setState(() => _meal = value);
                                },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _quantity,
                          enabled: !_busy,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Số khẩu phần'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _busy ? null : _add,
                    child: const Text('Lưu món'),
                  ),
                ],
              ),
            ),
          ),

          if (logs.isNotEmpty) ...[
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('Các món đã ăn (${logs.length})', style: Theme.of(context).textTheme.titleMedium),
            ),
          ],
          for (final log in logs)
            Card(
              child: ListTile(
                title: Text(
                  log['foodName'] as String? ?? 'Món ăn',
                  style: const TextStyle(
                    fontFamily: 'SpaceGrotesk',
                    color: Color(0xfff2f6ff),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  '${meals[log['mealType']] ?? 'Bữa phụ'} · ${log['quantity']} phần · ${(log['calories'] as num?)?.round() ?? log['calories']} kcal',
                  style: const TextStyle(
                    fontFamily: 'JetBrainsMono',
                    fontSize: 12,
                    color: Color(0xff8496b8),
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Color(0xffff9ea1)),
                  tooltip: 'Xóa món',
                  onPressed: _busy
                      ? null
                      : () => _action(() async {
                            await widget.api.deleteMeal(widget.account, log['id'] as int);
                            await _load();
                          }),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CalorieGaugePainter extends CustomPainter {
  const _CalorieGaugePainter({
    required this.ratio,
    required this.accentColor,
    required this.isOver,
  });

  final double ratio;
  final Color accentColor;
  final bool isOver;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 8;
    const startAngle = -math.pi * 0.75; // Mở cung 270° hiện đại kiểu đồng hồ thể thao
    const totalSweep = math.pi * 1.5;

    final trackPaint = Paint()
      ..color = const Color(0xff060a14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;

    final borderTrack = Paint()
      ..color = const Color(0x2693c5fd)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11.5
      ..strokeCap = StrokeCap.round;

    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(rect, startAngle, totalSweep, false, borderTrack);
    canvas.drawArc(rect, startAngle, totalSweep, false, trackPaint);

    // Vòng cung tiến độ chính
    final clamped = ratio.clamp(0.0, 1.0);
    if (clamped > 0) {
      final activePaint = Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, startAngle, totalSweep * clamped, false, activePaint);
    }

    // Nếu ăn vượt 100%, vẽ thêm vạch vòng ngoài màu đỏ tươi cảnh báo phần dư
    if (isOver && ratio > 1.0) {
      final overRatio = (ratio - 1.0).clamp(0.0, 0.6) / 0.6;
      final outerRect = Rect.fromCircle(center: center, radius: radius + 6);
      final overPaint = Paint()
        ..color = const Color(0xffff4d57)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(outerRect, startAngle, totalSweep * overRatio, false, overPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CalorieGaugePainter oldDelegate) =>
      oldDelegate.ratio != ratio ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.isOver != isOver;
}
