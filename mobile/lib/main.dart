import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api.dart';
import 'community.dart';
import 'live_coach.dart';
import 'models.dart';
import 'progress_coach.dart';
import 'replay_page.dart';
import 'wellness.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const FitnessApp());
}

class InkColors {
  static const bgDeep = Color(0xff060a14);
  static const bg = Color(0xff090e1c);
  static const card = Color(0xdc0f1626);
  static const raised = Color(0xd4172138);
  static const hairline = Color(0x1f93c5fd);
  static const hairlineStrong = Color(0x3893c5fd);
  static const textPrimary = Color(0xfff2f6ff);
  static const textSecondary = Color(0xffb7c5de);
  static const textMuted = Color(0xff8496b8);
  static const accent = Color(0xff3b82f6);
  static const success = Color(0xff4cc38a);
  static const danger = Color(0xffe5484d);
  static const headingFont = 'SpaceGrotesk';
  static const bodyFont = 'BeVietnamPro';
  static const monoFont = 'JetBrainsMono';
}

class FitnessApp extends StatelessWidget {
  const FitnessApp({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = const ColorScheme.dark(
      primary: InkColors.accent,
      onPrimary: Colors.white,
      secondary: InkColors.success,
      onSecondary: InkColors.bgDeep,
      surface: InkColors.card,
      onSurface: InkColors.textPrimary,
      error: InkColors.danger,
      onError: Colors.white,
    );
    return MaterialApp(
      title: 'FitnessLifestyle',
      debugShowCheckedModeBanner: false,
      builder: (context, child) => DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xff0a1530),
              Color(0xff090e1c),
              Color(0xff070c18),
              Color(0xff0b1733),
            ],
            stops: [0.0, 0.36, 0.72, 1.0],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(-0.75, -0.85),
                    radius: 1.05,
                    colors: [Color(0x302563eb), Color(0x002563eb)],
                  ),
                ),
              ),
            ),
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0.85, -0.4),
                    radius: 0.9,
                    colors: [Color(0x1f38bdf8), Color(0x0038bdf8)],
                  ),
                ),
              ),
            ),
            if (child != null) child,
          ],
        ),
      ),
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: InkColors.bodyFont,
        colorScheme: scheme,
        scaffoldBackgroundColor: Colors.transparent,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xd9060a14),
          foregroundColor: InkColors.textPrimary,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          shape: Border(bottom: BorderSide(color: InkColors.hairline)),
          titleTextStyle: TextStyle(
            fontFamily: InkColors.headingFont,
            color: InkColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
          ),
        ),
        cardTheme: CardThemeData(
          color: InkColors.card,
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 10),
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: InkColors.hairline),
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: InkColors.bgDeep,
          surfaceTintColor: Colors.transparent,
          indicatorColor: InkColors.raised,
          height: 64,
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => TextStyle(
              fontSize: 12,
              fontWeight: states.contains(WidgetState.selected) ? FontWeight.w500 : FontWeight.w400,
              color: states.contains(WidgetState.selected) ? InkColors.textPrimary : InkColors.textMuted,
            ),
          ),
          iconTheme: WidgetStateProperty.resolveWith(
            (states) => IconThemeData(
              size: 20,
              color: states.contains(WidgetState.selected) ? InkColors.textPrimary : InkColors.textMuted,
            ),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: InkColors.textPrimary,
            foregroundColor: InkColors.bgDeep,
            minimumSize: const Size(0, 40),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            backgroundColor: InkColors.raised,
            foregroundColor: InkColors.textPrimary,
            minimumSize: const Size(0, 40),
            side: const BorderSide(color: InkColors.hairline),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: InkColors.bgDeep,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: InkColors.hairline),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: InkColors.hairline),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: InkColors.accent),
          ),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: InkColors.raised,
          selectedColor: const Color(0x243b82f6),
          side: const BorderSide(color: InkColors.hairline),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          labelStyle: const TextStyle(color: InkColors.textPrimary, fontSize: 13),
        ),
        textTheme: const TextTheme(
          headlineSmall: TextStyle(
            fontFamily: InkColors.headingFont,
            color: InkColors.textPrimary,
            fontSize: 24,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.3,
          ),
          titleLarge: TextStyle(
            fontFamily: InkColors.headingFont,
            color: InkColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
          ),
          titleMedium: TextStyle(
            fontFamily: InkColors.headingFont,
            color: InkColors.textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
          bodyMedium: TextStyle(
            fontFamily: InkColors.bodyFont,
            color: InkColors.textSecondary,
            fontSize: 14,
          ),
        ),
      ),
      home: const FitnessHome(),
    );
  }
}

class FitnessHome extends StatefulWidget {
  const FitnessHome({super.key});

  @override
  State<FitnessHome> createState() => _FitnessHomeState();
}

class _FitnessHomeState extends State<FitnessHome> {
  final _api = FitnessApi();
  int _tab = 0;
  MuscleGroup? _group;
  Account? _account;
  int _revision = 0;
  Map<String, String> _remoteImages = const {};

  @override
  void initState() {
    super.initState();
    _api.onUnauthorized = () {
      if (mounted) setState(() { _account = null; _tab = 2; });
    };
  }

  Future<void> _syncExerciseImages() async {
    try {
      final map = await _api.remoteExerciseImages();
      if (mounted && map.isNotEmpty) setState(() => _remoteImages = map);
    } catch (_) {}
  }

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  Future<void> _showExercise(Exercise exercise) async {
    await Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (_) => ExercisePage(
        exercise: exercise,
        api: _api,
        account: _account,
        remoteImageUrl: _api.matchRemoteImage(exercise, _remoteImages),
      ),
    ));
    if (mounted && _account != null) setState(() => _revision++);
  }

  @override
  Widget build(BuildContext context) {
    final account = _account;
    final pages = [
      _landing(),
      _catalog(),
      ProgressPage(
        api: _api,
        account: account,
        revision: _revision,
        onAccount: (value) {
          setState(() => _account = value);
          if (value != null) _syncExerciseImages();
        },
      ),
      if (account != null)
        CommunityView(key: ValueKey(account.username), api: _api, account: account)
      else
        Center(
          child: FilledButton(
            onPressed: () => setState(() => _tab = 2),
            child: const Text('Đăng nhập để vào cộng đồng'),
          ),
        ),
      if (account != null)
        WellnessView(api: _api, account: account)
      else
        Center(
          child: FilledButton(
            onPressed: () => setState(() => _tab = 2),
            child: const Text('Đăng nhập để xem hồ sơ và dinh dưỡng'),
          ),
        ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.architecture, size: 18, color: InkColors.accent),
            SizedBox(width: 8),
            Text('FitnessLifestyle'),
          ],
        ),
        actions: [
          if (account != null)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Text(
                  account.username,
                  style: const TextStyle(color: InkColors.textMuted, fontSize: 13),
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(child: IndexedStack(index: _tab, children: pages)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() => _tab = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Trang chủ'),
          NavigationDestination(icon: Icon(Icons.fitness_center), label: 'Bài tập'),
          NavigationDestination(icon: Icon(Icons.insights_outlined), label: 'Tiến độ'),
          NavigationDestination(icon: Icon(Icons.groups_outlined), label: 'Cộng đồng'),
          NavigationDestination(icon: Icon(Icons.favorite_border), label: 'Sức khỏe'),
        ],
      ),
    );
  }

  Widget _landing() => ListView(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
    children: [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: InkColors.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: InkColors.hairlineStrong),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                CircleAvatar(radius: 3.5, backgroundColor: InkColors.success),
                SizedBox(width: 8),
                Text(
                  'Đo góc khớp 2D · 15 bài tập',
                  style: TextStyle(color: InkColors.textMuted, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Tập đúng biên độ tại nhà với AI Coach',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(height: 1.2),
            ),
            const SizedBox(height: 8),
            const Text(
              'Camera phân tích trực tiếp góc khuỷu, vai, hông và gối, đồng bộ lịch sử cùng khẩu phần TDEE với bản Web.',
              style: TextStyle(color: InkColors.textSecondary, height: 1.45),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(
                  onPressed: () => setState(() => _tab = 1),
                  child: const Text('Mở thư viện bài tập'),
                ),
                if (_account == null)
                  OutlinedButton(
                    onPressed: () => setState(() => _tab = 2),
                    child: const Text('Đăng nhập'),
                  ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      Text('Chọn nhóm cơ', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final group in MuscleGroup.values)
            ActionChip(
              label: Text(group.label),
              onPressed: () => setState(() {
                _group = group;
                _tab = 1;
              }),
            ),
        ],
      ),
      const SizedBox(height: 20),
      Row(
        children: [
          Expanded(
            child: Text('Bài tập nổi bật với AI Coach', style: Theme.of(context).textTheme.titleLarge),
          ),
          const SizedBox(width: 8),
          Text(
            '${exercises.length} bài',
            style: const TextStyle(color: InkColors.textMuted, fontSize: 12),
          ),
        ],
      ),
      const SizedBox(height: 10),
      for (final exercise in exercises.take(6)) _exerciseCard(exercise),
    ],
  );

  Widget _catalog() {
    final activeGroups = _group == null ? MuscleGroup.values : [_group!];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Text('Thư viện tập tại nhà', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 4),
        const Text(
          'Phân chia rõ theo 6 nhóm cơ, tất cả 15 bài đều hỗ trợ chấm góc khớp AI Coach',
          style: TextStyle(color: InkColors.textMuted, fontSize: 13),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            FilterChip(
              label: const Text('Tất cả'),
              selected: _group == null,
              onSelected: (_) => setState(() => _group = null),
            ),
            for (final group in MuscleGroup.values)
              FilterChip(
                label: Text(group.label),
                selected: _group == group,
                onSelected: (selected) => setState(() => _group = selected ? group : null),
              ),
          ],
        ),
        const SizedBox(height: 16),
        for (final group in activeGroups) ...[
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(group.label, style: Theme.of(context).textTheme.titleLarge),
                Text(group.subtitle, style: const TextStyle(color: InkColors.textMuted, fontSize: 12)),
              ],
            ),
          ),
          for (final exercise in exercises.where((item) => item.group == group))
            _exerciseCard(exercise),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _exerciseCard(Exercise exercise) {
    final remoteImg = _api.matchRemoteImage(exercise, _remoteImages);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showExercise(exercise),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ExerciseIllustration(
                exercise: exercise,
                remoteImageUrl: remoteImg,
                width: 84,
                height: 54,
                borderRadius: 8,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exercise.name,
                      style: const TextStyle(
                        fontFamily: InkColors.headingFont,
                        color: InkColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${exercise.group.label} · ${exercise.equipment} · ${exercise.angleGuide}',
                      style: const TextStyle(
                        fontFamily: InkColors.monoFont,
                        color: InkColors.textMuted,
                        fontSize: 11.5,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, size: 18, color: InkColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

class ProgressPage extends StatefulWidget {
  const ProgressPage({super.key, required this.api, required this.onAccount, required this.revision, this.account});
  final FitnessApi api;
  final Account? account;
  final ValueChanged<Account?> onAccount;
  final int revision;

  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage> {
  final _form = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  Future<ProgressBundle>? _bundle;
  String? _error;
  bool _busy = false;
  bool _registerMode = false;
  int _mode = 0; // 0 = Theo ngày, 1 = Tổng quan
  DateTime _selectedDate = DateTime.now();

  Future<ProgressBundle> _loadBundle(Account account) async {
    final now = DateTime.now();
    final to = formatDateKey(now);
    final from = formatDateKey(DateTime(now.year, now.month, now.day - 30));
    final workoutsFuture = widget.api.history(account);
    final profileFuture = widget.api.profile(account).catchError((_) => null);
    final nutriFuture = widget.api.nutritionLogs(account, from: from, to: to).catchError((_) => <Json>[]);
    final workouts = await workoutsFuture;
    final profile = await profileFuture;
    final nutritionLogs = await nutriFuture;
    return ProgressBundle(workouts: workouts, profile: profile, nutritionLogs: nutritionLogs);
  }

  @override
  void initState() {
    super.initState();
    final account = widget.account;
    if (account != null) {
      _bundle = _loadBundle(account);
    }
  }

  @override
  void didUpdateWidget(covariant ProgressPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final account = widget.account;
    if (account != oldWidget.account || widget.revision != oldWidget.revision) {
      _bundle = account == null ? null : _loadBundle(account);
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: now,
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  void _shiftDay(int delta) {
    final next = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day + delta);
    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);
    if (next.isAfter(todayOnly)) return;
    setState(() => _selectedDate = next);
  }

  @override
  void dispose() {
    _username.dispose();
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  void _toggleAuthMode() {
    if (_busy) return;
    _form.currentState?.reset();
    setState(() {
      _registerMode = !_registerMode;
      _error = null;
      _password.clear();
      _confirmPassword.clear();
    });
  }

  Future<void> _submitAuth() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() { _busy = true; _error = null; });
    try {
      var loginId = _username.text.trim();
      final pwd = _password.text;
      if (_registerMode) {
        loginId = await widget.api.register(
          loginId,
          pwd,
          email: _email.text.trim(),
        );
      }
      final account = await widget.api.login(loginId, pwd);
      if (!mounted) return;
      _password.clear();
      _confirmPassword.clear();
      final wasRegister = _registerMode;
      setState(() => _registerMode = false);
      widget.onAccount(account);
      if (wasRegister) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tạo tài khoản và đăng nhập thành công')),
        );
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error is ApiException ? error.message : 'Không kết nối được máy chủ.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _statBox(String label, String value) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: InkColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: InkColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: InkColors.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                fontFamily: InkColors.monoFont,
                color: InkColors.textPrimary,
                fontSize: 19,
                fontWeight: FontWeight.w500,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final account = widget.account;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Text(
          account == null
              ? (_registerMode ? 'Tạo tài khoản mới' : 'Đăng nhập')
              : 'Tiến độ tập luyện',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 12),
        if (account == null) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _username,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: _registerMode ? 'Tên đăng nhập' : 'Tài khoản hoặc email',
                      ),
                      validator: (value) {
                        final v = value?.trim() ?? '';
                        if (v.isEmpty) return _registerMode ? 'Nhập tên đăng nhập.' : 'Nhập tài khoản.';
                        if (_registerMode && v.length < 3) return 'Tên đăng nhập tối thiểu 3 ký tự.';
                        return null;
                      },
                    ),
                    if (_registerMode) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(labelText: 'Email (tùy chọn)'),
                        validator: (value) {
                          final v = value?.trim() ?? '';
                          if (v.isNotEmpty && !v.contains('@')) return 'Email chưa đúng định dạng.';
                          return null;
                        },
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _password,
                      obscureText: true,
                      textInputAction: _registerMode ? TextInputAction.next : TextInputAction.done,
                      decoration: const InputDecoration(labelText: 'Mật khẩu'),
                      validator: (value) {
                        final v = value ?? '';
                        if (v.isEmpty) return 'Nhập mật khẩu.';
                        if (_registerMode && v.length < 6) return 'Mật khẩu tối thiểu 6 ký tự.';
                        return null;
                      },
                      onFieldSubmitted: (_) {
                        if (!_registerMode && !_busy) _submitAuth();
                      },
                    ),
                    if (_registerMode) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _confirmPassword,
                        obscureText: true,
                        textInputAction: TextInputAction.done,
                        decoration: const InputDecoration(labelText: 'Nhập lại mật khẩu'),
                        validator: (value) {
                          if ((value ?? '').isEmpty) return 'Nhập lại mật khẩu.';
                          if (value != _password.text) return 'Mật khẩu nhập lại không khớp.';
                          return null;
                        },
                        onFieldSubmitted: (_) {
                          if (!_busy) _submitAuth();
                        },
                      ),
                    ],
                    const SizedBox(height: 14),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(_error ?? '', style: const TextStyle(color: InkColors.danger)),
                      ),
                    FilledButton(
                      onPressed: _busy ? null : _submitAuth,
                      child: Text(
                        _busy
                            ? 'Đang xử lý…'
                            : (_registerMode ? 'Đăng ký tài khoản' : 'Đăng nhập'),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: _busy ? null : _toggleAuthMode,
                      child: Text(
                        _registerMode
                            ? 'Đã có tài khoản? Đăng nhập'
                            : 'Tạo tài khoản mới',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ] else ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  'Tài khoản: ${account.username}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: InkColors.textMuted, fontSize: 13),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  minimumSize: const Size(0, 36),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => setState(() => _bundle = _loadBundle(account)),
                child: const Text('Làm mới', style: TextStyle(fontSize: 13)),
              ),
              const SizedBox(width: 6),
              TextButton(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  minimumSize: const Size(0, 36),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => widget.onAccount(null),
                child: const Text('Đăng xuất', style: TextStyle(fontSize: 13)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Thanh chuyển rõ 2 chế độ: Theo ngày vs Tổng quan
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: InkColors.bgDeep,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: InkColors.hairlineStrong),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _modeTabButton(
                    selected: _mode == 0,
                    icon: Icons.today_outlined,
                    label: 'Theo ngày',
                    onTap: () => setState(() => _mode = 0),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: _modeTabButton(
                    selected: _mode == 1,
                    icon: Icons.insights_outlined,
                    label: 'Tổng quan',
                    onTap: () => setState(() => _mode = 1),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          FutureBuilder<ProgressBundle>(
            future: _bundle,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                final error = snapshot.error;
                return Text(error is ApiException ? error.message : 'Không đọc được lịch sử.');
              }
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()));
              }
              final data = snapshot.data ?? const ProgressBundle(workouts: []);
              final items = data.workouts;
              final selectedKey = formatDateKey(_selectedDate);
              final todayKey = formatDateKey(DateTime.now());
              final dayWorkouts = items.where((w) => formatDateKey(w.date ?? DateTime.now()) == selectedKey).toList();
              final dayNutrition = data.nutritionLogs
                  .where((n) => parseLogDateKey(n['date'] ?? n['logDate']) == selectedKey)
                  .toList();

              final dailyEval = evaluateDailyLoad(
                dateKey: selectedKey,
                profile: data.profile,
                dayWorkouts: dayWorkouts,
                dayNutrition: dayNutrition,
              );

              if (_mode == 0) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Thanh chọn ngày
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        IconButton.outlined(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _shiftDay(-1),
                          icon: const Icon(Icons.chevron_left, size: 18),
                          tooltip: 'Ngày trước',
                        ),
                        OutlinedButton.icon(
                          onPressed: _pickDate,
                          icon: const Icon(Icons.calendar_today_outlined, size: 14),
                          label: Text(
                            selectedKey,
                            style: const TextStyle(
                              fontFamily: InkColors.monoFont,
                              fontSize: 12.5,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                        IconButton.outlined(
                          visualDensity: VisualDensity.compact,
                          onPressed: selectedKey == todayKey ? null : () => _shiftDay(1),
                          icon: const Icon(Icons.chevron_right, size: 18),
                          tooltip: 'Ngày sau',
                        ),
                        if (selectedKey != todayKey)
                          TextButton(
                            onPressed: () => setState(() => _selectedDate = DateTime.now()),
                            child: const Text('Hôm nay', style: TextStyle(fontSize: 12.5)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    DailyTrainingGaugeCard(eval: dailyEval),
                    const SizedBox(height: 14),
                    Text(
                      'Buổi tập ngày ${shortDateLabel(selectedKey)} (${dayWorkouts.length})',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    if (dayWorkouts.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(14),
                          child: Text(
                            'Chưa có phiên tập nào trong ngày này. Hãy chọn 1 bài tập AI Coach để hoàn thành mục tiêu!',
                            style: TextStyle(color: InkColors.textMuted, fontSize: 13),
                          ),
                        ),
                      )
                    else
                      for (final item in dayWorkouts) _workoutTile(item),
                  ],
                );
              }

              // Chế độ Tổng quan
              final overview = buildOverallTransformation(
                workouts: items,
                nutritionLogs: data.nutritionLogs,
                profile: data.profile,
              );
              final totalReps = items.fold<int>(0, (s, e) => s + e.reps);
              final totalKcal = items.fold<double>(0, (s, e) => s + e.calories).round();
              final avatarUrl = data.profile?['avatarUrl'] as String?;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TransformationHeroCard(
                    username: account.username,
                    avatarUrl: avatarUrl,
                    overview: overview,
                    dailyEval: dailyEval,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _statBox('Phiên tập', '${items.length}'),
                      const SizedBox(width: 8),
                      _statBox('Tổng reps', '$totalReps'),
                      const SizedBox(width: 8),
                      _statBox('Tiêu hao', '$totalKcal kcal'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DualTrendChartCard(days: overview.timeline14),
                  const SizedBox(height: 10),
                  EatingVsTrainingChartCard(
                    days7: overview.timeline7,
                    tdee: dailyEval.tdee,
                    insight: overview.eatingTrainingInsight,
                  ),
                  const SizedBox(height: 10),
                  MuscleBalanceCard(overview: overview),
                  const SizedBox(height: 14),
                  Text('Lịch sử tập gần nhất', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  if (items.isEmpty)
                    const Text('Chưa có phiên tập nào được lưu', style: TextStyle(color: InkColors.textMuted))
                  else
                    for (final item in items.take(15)) _workoutTile(item),
                ],
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _modeTabButton({
    required bool selected,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) =>
      InkWell(
        borderRadius: BorderRadius.circular(7),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 10),
          decoration: BoxDecoration(
            color: selected ? const Color(0x2e3b82f6) : Colors.transparent,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: selected ? const Color(0x663b82f6) : Colors.transparent),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15, color: selected ? const Color(0xffdbeafe) : InkColors.textMuted),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: InkColors.headingFont,
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected ? const Color(0xffdbeafe) : InkColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      );

  Widget _workoutTile(WorkoutEntry item) => Card(
    child: ListTile(
      title: Text(
        item.name,
        style: const TextStyle(
          fontFamily: InkColors.headingFont,
          color: InkColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        item.reps == 0 && item.seconds > 0
            ? 'Giữ ${item.seconds}s · ${item.calories.toStringAsFixed(1)} kcal${item.accuracy > 0 ? ' · ${item.accuracy.round()}% chuẩn' : ''}'
            : '${item.reps} rep · ${item.seconds}s${item.accuracy > 0 ? ' · ${item.accuracy.round()}% form' : ''}',
        style: const TextStyle(
          fontFamily: InkColors.monoFont,
          color: InkColors.textMuted,
          fontSize: 12,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
      trailing: Text(
        item.date?.toString().split(' ').first ?? '—',
        style: const TextStyle(
          fontFamily: InkColors.monoFont,
          color: InkColors.textMuted,
          fontSize: 11.5,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
    ),
  );
}

class ExerciseIllustration extends StatelessWidget {
  const ExerciseIllustration({
    super.key,
    required this.exercise,
    this.remoteImageUrl,
    this.width,
    required this.height,
    this.borderRadius = 10,
  });

  final Exercise exercise;
  final String? remoteImageUrl;
  final double? width;
  final double height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final trimmedRemote = remoteImageUrl?.trim();
    final useCustomRemote = trimmedRemote != null &&
        trimmedRemote.isNotEmpty &&
        trimmedRemote != exercise.defaultServerImage;
    final resolvedRemote = useCustomRemote ? FitnessApi.assetUrl(trimmedRemote) : null;

    return Container(
      width: width,
      height: height,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Color(exercise.plateArgb),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: InkColors.hairlineStrong),
      ),
      clipBehavior: Clip.antiAlias,
      child: resolvedRemote != null
          ? Image.network(
              resolvedRemote,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Image.asset(
                exercise.imageAsset,
                fit: BoxFit.contain,
              ),
            )
          : Image.asset(
              exercise.imageAsset,
              fit: BoxFit.contain,
            ),
    );
  }
}

class ExercisePage extends StatefulWidget {
  const ExercisePage({
    super.key,
    required this.exercise,
    required this.api,
    this.account,
    this.remoteImageUrl,
  });
  final Exercise exercise;
  final FitnessApi api;
  final Account? account;
  final String? remoteImageUrl;
  @override
  State<ExercisePage> createState() => _ExercisePageState();
}

class _ExercisePageState extends State<ExercisePage> {
  final _form = GlobalKey<FormState>();
  final _minutes = TextEditingController(text: '5');
  final _holdSeconds = TextEditingController(text: '60');
  final _reps = TextEditingController(text: '12');
  final _sets = TextEditingController(text: '3');
  bool _busy = false;
  String? _notice;

  @override
  void dispose() {
    _minutes.dispose();
    _holdSeconds.dispose();
    _reps.dispose();
    _sets.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final account = widget.account;
    if (account == null || _busy || !(_form.currentState?.validate() ?? false)) return;
    setState(() { _notice = null; _busy = true; });
    try {
      if (widget.exercise.isTimeBased) {
        final sec = int.parse(_holdSeconds.text.trim());
        final estKcal = (widget.exercise.caloriesPerMin * (sec / 60.0)).toStringAsFixed(1);
        await widget.api.logWorkout(
          widget.exercise,
          account,
          (sec / 60).ceil().clamp(1, 240),
          0,
          1,
          durationSeconds: sec,
        );
        if (mounted) setState(() => _notice = 'Đã lưu phiên giữ ${sec}s (~$estKcal kcal)');
      } else {
        await widget.api.logWorkout(
          widget.exercise,
          account,
          int.parse(_minutes.text.trim()),
          int.parse(_reps.text.trim()),
          int.parse(_sets.text.trim()),
        );
        if (mounted) setState(() => _notice = 'Đã lưu buổi tập thủ công');
      }
    } catch (error) {
      if (mounted) setState(() => _notice = apiError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(String label, TextEditingController controller, int min, int max) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: label),
      validator: (value) {
        final n = int.tryParse(value?.trim() ?? '');
        return n == null || n < min || n > max ? 'Nhập số nguyên từ $min đến $max.' : null;
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    final exercise = widget.exercise;
    final account = widget.account;
    return Scaffold(
      appBar: AppBar(title: Text(exercise.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GestureDetector(
            onTap: () => showDialog<void>(
              context: context,
              builder: (ctx) => Dialog(
                backgroundColor: Color(exercise.plateArgb),
                insetPadding: const EdgeInsets.all(16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                child: Stack(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: InteractiveViewer(
                        minScale: 1,
                        maxScale: 3.5,
                        child: ExerciseIllustration(
                          exercise: exercise,
                          remoteImageUrl: widget.remoteImageUrl,
                          width: double.infinity,
                          height: 280,
                          borderRadius: 10,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: IconButton.filledTonal(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: const Icon(Icons.close, size: 18),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            child: Stack(
              children: [
                ExerciseIllustration(
                  exercise: exercise,
                  remoteImageUrl: widget.remoteImageUrl,
                  width: double.infinity,
                  height: 188,
                  borderRadius: 12,
                ),
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xd6060a14),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: InkColors.hairlineStrong),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.zoom_out_map, size: 12, color: Color(0xffdbeafe)),
                        SizedBox(width: 4),
                        Text(
                          'Chạm phóng to',
                          style: TextStyle(color: Color(0xffdbeafe), fontSize: 11, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              Chip(label: Text(exercise.group.label)),
              Chip(label: Text(exercise.equipment)),
              Chip(label: Text(exercise.angleGuide)),
            ],
          ),
          const SizedBox(height: 12),
          Text(exercise.description, style: const TextStyle(color: InkColors.textPrimary, fontSize: 15, height: 1.5)),
          const SizedBox(height: 16),
          if (account != null) ...[
            FilledButton.icon(
              icon: const Icon(Icons.videocam_outlined),
              label: const Text('Mở camera AI'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => LiveCoachPage(
                    exercise: exercise,
                    api: widget.api,
                    account: account,
                    onShare: (ctx, id) {
                      Navigator.of(ctx).push(
                        MaterialPageRoute(
                          builder: (_) => Scaffold(
                            appBar: AppBar(title: const Text('Chia sẻ buổi tập')),
                            body: CommunityView(api: widget.api, account: account, initialAnalysis: id),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ReplayPage(exercise: exercise, api: widget.api, account: account),
                ),
              ),
              child: const Text('Thử dữ liệu mẫu'),
            ),
          ] else
            const Card(
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Text('Đăng nhập ở mục Tiến độ để mở Camera AI và lưu kết quả tập'),
              ),
            ),
          const SizedBox(height: 16),
          if (account != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        exercise.isTimeBased
                            ? 'Ghi nhanh thời gian giữ (tính calo theo giây)'
                            : 'Ghi nhanh buổi tập thủ công',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      if (exercise.isTimeBased) ...[
                        _field('Thời gian giữ tư thế (giây)', _holdSeconds, 5, 3600),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(
                            'Ước tính tiêu hao: ${exercise.caloriesPerMin} kcal/phút (không tính reps)',
                            style: const TextStyle(color: InkColors.textMuted, fontSize: 12),
                          ),
                        ),
                      ] else ...[
                        _field('Thời gian (phút)', _minutes, 1, 120),
                        _field('Số rep', _reps, 0, 1000),
                        _field('Số hiệp', _sets, 0, 50),
                      ],
                      FilledButton(
                        onPressed: _busy ? null : _save,
                        child: Text(_busy ? 'Đang lưu…' : 'Lưu buổi tập'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (_notice != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_notice ?? '', style: const TextStyle(color: InkColors.success)),
            ),
        ],
      ),
    );
  }
}
