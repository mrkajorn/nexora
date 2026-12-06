import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/nexora_updater_service.dart';
import '../../../../core/theme/kairo_colors.dart';
import '../../../../core/utils/external_link.dart';
import '../../../../core/widgets/nexora_animated_logo.dart';
import '../../../ai_advisor/presentation/providers/ai_insight_providers.dart';

/// App-wide user preferences managed via Riverpod.
class KairoAppSettings {
  const KairoAppSettings({
    this.defaultLeverage = 500,
    this.defaultRiskPct = 1.0,
    this.autoShowEma = true,
    this.autoShowTradePlan = true,
    this.fontScale = 1.0,
    this.defaultTradingStyle = 'SWING',
    this.aiStrictMode = false,
    this.defaultTimeframe = '3M',
    this.liveRefreshSeconds = 3,
    this.entryAlertEnabled = true,
  });

  final int defaultLeverage;
  final double defaultRiskPct;
  final bool autoShowEma;
  final bool autoShowTradePlan;
  final double fontScale;
  final String defaultTradingStyle; // SCALP, SWING, POSITION
  final bool aiStrictMode;
  final String defaultTimeframe; // 1W, 1M, 3M, 6M, 1Y
  final int liveRefreshSeconds; // 3, 5, 10, 0 (off)
  final bool entryAlertEnabled;

  KairoAppSettings copyWith({
    int? defaultLeverage,
    double? defaultRiskPct,
    bool? autoShowEma,
    bool? autoShowTradePlan,
    double? fontScale,
    String? defaultTradingStyle,
    bool? aiStrictMode,
    String? defaultTimeframe,
    int? liveRefreshSeconds,
    bool? entryAlertEnabled,
  }) {
    return KairoAppSettings(
      defaultLeverage: defaultLeverage ?? this.defaultLeverage,
      defaultRiskPct: defaultRiskPct ?? this.defaultRiskPct,
      autoShowEma: autoShowEma ?? this.autoShowEma,
      autoShowTradePlan: autoShowTradePlan ?? this.autoShowTradePlan,
      fontScale: fontScale ?? this.fontScale,
      defaultTradingStyle: defaultTradingStyle ?? this.defaultTradingStyle,
      aiStrictMode: aiStrictMode ?? this.aiStrictMode,
      defaultTimeframe: defaultTimeframe ?? this.defaultTimeframe,
      liveRefreshSeconds: liveRefreshSeconds ?? this.liveRefreshSeconds,
      entryAlertEnabled: entryAlertEnabled ?? this.entryAlertEnabled,
    );
  }
}

final appSettingsProvider =
    StateProvider<KairoAppSettings>((Ref ref) => const KairoAppSettings());

/// Shows the standalone App Intro splash on initial Web/Desktop launch.
final showAppIntroProvider = StateProvider<bool>((Ref ref) => kIsWeb);

/// Standalone Black · White · Emerald App Intro Overlay.
class KairoIntroOverlay extends ConsumerStatefulWidget {
  const KairoIntroOverlay({super.key});

  @override
  ConsumerState<KairoIntroOverlay> createState() => _KairoIntroOverlayState();
}

class _KairoIntroOverlayState extends ConsumerState<KairoIntroOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final AnimationController _bootCtrl;
  late final AnimationController _bgCtrl;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();
    _bootCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2100),
    )..forward();
    _bgCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    )..repeat();
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(_fade);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _bootCtrl.dispose();
    _bgCtrl.dispose();
    super.dispose();
  }

  void _enterApp() {
    ref.read(showAppIntroProvider.notifier).state = false;
  }

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final isDark = palette.isDark;

    return Positioned.fill(
      child: Material(
        color: isDark ? const Color(0xFF050A08) : const Color(0xFFF3F8F6),
        child: Stack(
          children: <Widget>[
            // Animated Motion-Graphics Kinetic Background Mesh
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _bgCtrl,
                builder: (BuildContext context, Widget? child) {
                  return CustomPaint(
                    painter: _KineticIntroBackdropPainter(
                      t: _bgCtrl.value,
                      isDark: isDark,
                    ),
                  );
                },
              ),
            ),
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: FadeTransition(
                  opacity: _fade,
                  child: SlideTransition(
                    position: _slide,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 600),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 34,
                          vertical: 32,
                        ),
                        decoration: BoxDecoration(
                          color: palette.surface.withValues(
                            alpha: isDark ? 0.90 : 0.94,
                          ),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(
                            color: KairoColors.dimeMint.withValues(alpha: 0.32),
                            width: 1.3,
                          ),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: KairoColors.dimeMint.withValues(
                                alpha: isDark ? 0.16 : 0.10,
                              ),
                              blurRadius: 48,
                              spreadRadius: 2,
                              offset: const Offset(0, 18),
                            ),
                            BoxShadow(
                              color: Colors.black.withValues(
                                alpha: isDark ? 0.55 : 0.08,
                              ),
                              blurRadius: 32,
                              offset: const Offset(0, 14),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            // Hero Next-Gen Motion Graphics Logo with Orbital Ring
                            const NexoraAnimatedLogo(size: 86, showOrbit: true),
                            const SizedBox(height: 12),
                            Text(
                              'NEXORA · AI MARKET INTELLIGENCE',
                              style: TextStyle(
                                fontFamily: 'JetBrains Mono',
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 2.2,
                                color: palette.mintAccent,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'วิเคราะห์การลงทุน & เทรดระดับมืออาชีพ',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 26,
                                height: 1.24,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.4,
                                color: palette.inkPrimary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'รองรับคลังสินทรัพย์จริง 10,400+ รายการทั่วโลก · กราฟ TradingView สดต่อเนื่อง · สมอง AI 9 เทคนิค SMC & แพทเทิร์นกราฟ',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13.5,
                                height: 1.55,
                                color: palette.inkMuted,
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Animated Preload Readiness Bar (Motion Graphics Boot Sequence)
                            AnimatedBuilder(
                              animation: _bootCtrl,
                              builder: (BuildContext context, Widget? child) {
                                final p = Curves.easeOutCubic
                                    .transform(_bootCtrl.value);
                                final pct = (p * 100).round();
                                final stageText = p < 0.30
                                    ? 'กำลังเชื่อมต่อฟีดราคาตลาดโลก (TradingView · Yahoo Live)…'
                                    : p < 0.65
                                        ? 'กำลังโหลดคลังสินทรัพย์จริง 10,409 รายการทั่วโลก…'
                                        : p < 0.96
                                            ? 'กำลังเปิดสมอง Local AI 9 เทคนิค SMC & แพทเทิร์นกราฟ…'
                                            : 'ระบบ NEXORA พร้อมใช้งาน 100%';
                                return Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 11,
                                  ),
                                  decoration: BoxDecoration(
                                    color: palette.canvas,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: palette.border),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Row(
                                        children: <Widget>[
                                          Icon(
                                            pct >= 100
                                                ? Icons.check_circle_rounded
                                                : Icons.bolt_rounded,
                                            size: 15,
                                            color: KairoColors.dimeMint,
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              stageText,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w600,
                                                color: palette.inkPrimary,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            '$pct%',
                                            style: const TextStyle(
                                              fontFamily: 'JetBrains Mono',
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                              color: KairoColors.dimeMint,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      ClipRRect(
                                        borderRadius:
                                            BorderRadius.circular(999),
                                        child: LinearProgressIndicator(
                                          value: p,
                                          minHeight: 5,
                                          backgroundColor: palette.border,
                                          valueColor:
                                              const AlwaysStoppedAnimation<
                                                  Color>(KairoColors.dimeMint),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 18),

                            const Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              alignment: WrapAlignment.center,
                              children: <Widget>[
                                _IntroFeaturePill(
                                  icon: Icons.public_rounded,
                                  label: '10,400+ สินทรัพย์ทั่วโลก',
                                ),
                                _IntroFeaturePill(
                                  icon: Icons.candlestick_chart_rounded,
                                  label: 'TradingView สด + 13 อินดิเคเตอร์',
                                ),
                                _IntroFeaturePill(
                                  icon: Icons.psychology_rounded,
                                  label: 'AI 9 เทคนิค SMC & แพทเทิร์น',
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),

                            // Quick Day / Night selector right on the Intro screen
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              alignment: WrapAlignment.center,
                              children: <Widget>[
                                _ThemeChoiceChip(
                                  label: 'โหมดกลางวัน (ขาว–เขียว)',
                                  icon: Icons.light_mode_rounded,
                                  active: !isDark,
                                  onTap: () => ref
                                      .read(themeModeProvider.notifier)
                                      .state = ThemeMode.light,
                                ),
                                _ThemeChoiceChip(
                                  label: 'โหมดกลางคืน (ดำ–เขียว)',
                                  icon: Icons.dark_mode_rounded,
                                  active: isDark,
                                  onTap: () => ref
                                      .read(themeModeProvider.notifier)
                                      .state = ThemeMode.dark,
                                ),
                              ],
                            ),
                            const SizedBox(height: 22),
                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: FilledButton(
                                onPressed: _enterApp,
                                style: FilledButton.styleFrom(
                                  backgroundColor: KairoColors.dimeMint,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                child: const Text(
                                  'เข้าสู่แอป NEXORA →',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KineticIntroBackdropPainter extends CustomPainter {
  const _KineticIntroBackdropPainter({
    required this.t,
    required this.isDark,
  });

  final double t;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final angle = t * 2 * math.pi;
    final orb1 = Offset(
      size.width * (0.25 + 0.10 * math.cos(angle)),
      size.height * (0.28 + 0.08 * math.sin(angle)),
    );
    final orb2 = Offset(
      size.width * (0.76 + 0.09 * math.sin(angle)),
      size.height * (0.72 + 0.08 * math.cos(angle)),
    );

    canvas.drawCircle(
      orb1,
      math.min(size.width, size.height) * 0.36,
      Paint()
        ..color = KairoColors.dimeMint.withValues(alpha: isDark ? 0.14 : 0.11)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 90),
    );
    canvas.drawCircle(
      orb2,
      math.min(size.width, size.height) * 0.30,
      Paint()
        ..color = const Color(0xFF0EA5E9).withValues(alpha: isDark ? 0.10 : 0.07)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 90),
    );

    // Subtle architectural grid lines
    final gridPaint = Paint()
      ..color = (isDark ? Colors.white : Colors.black).withValues(alpha: 0.03)
      ..strokeWidth = 1;
    const step = 48.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _KineticIntroBackdropPainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.isDark != isDark;
}

class _IntroFeaturePill extends StatelessWidget {
  const _IntroFeaturePill({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: palette.surfaceSoft,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: palette.mintAccent),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: palette.inkPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeChoiceChip extends StatelessWidget {
  const _ThemeChoiceChip({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: active ? palette.mintSoft : palette.surfaceSoft,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active ? palette.mintAccent : palette.border,
            width: active ? 1.4 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              icon,
              size: 15,
              color: active ? palette.mintAccent : palette.inkMuted,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: active ? palette.mintAccent : palette.inkPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Comprehensive Pro App Settings Modal (Display, Font Scale, AI Engine, Chart, System).
class KairoSettingsModal extends ConsumerStatefulWidget {
  const KairoSettingsModal({super.key});

  static Future<void> open(BuildContext context) {
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (_) => const KairoSettingsModal(),
    );
  }

  @override
  ConsumerState<KairoSettingsModal> createState() => _KairoSettingsModalState();
}

class _KairoSettingsModalState extends ConsumerState<KairoSettingsModal> {
  int _tab = 0; // 0 = แสดงผล, 1 = AI & ความเสี่ยง, 2 = กราฟ & ข้อมูลสด, 3 = ระบบ
  bool _checkingUpdate = false;
  NexoraUpdateInfo? _updateInfo;
  late final TextEditingController _repoCtrl;

  @override
  void initState() {
    super.initState();
    _repoCtrl = TextEditingController(text: kNexoraDefaultGithubRepo);
  }

  @override
  void dispose() {
    _repoCtrl.dispose();
    super.dispose();
  }

  Future<void> _runUpdateCheck() async {
    setState(() => _checkingUpdate = true);
    final info = await NexoraUpdaterService.checkForUpdates(
      githubRepo: _repoCtrl.text,
    );
    if (!mounted) return;
    setState(() {
      _checkingUpdate = false;
      _updateInfo = info;
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final themeMode = ref.watch(themeModeProvider);
    final displayInThb = ref.watch(displayInThbProvider);
    final privacy = ref.watch(privacyModeProvider);
    final settings = ref.watch(appSettingsProvider);
    final lastSync = ref.watch(lastSyncedAtProvider);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 720),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: palette.border, width: 1.2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // Header
              Row(
                children: <Widget>[
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: palette.mintSoft,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.tune_rounded,
                      size: 20,
                      color: palette.mintAccent,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'ตั้งค่าแอป NEXORA ระดับมืออาชีพ',
                          style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                            color: palette.inkPrimary,
                          ),
                        ),
                        Text(
                          'ปรับธีม ขนาดอักษร สมอง AI ความเสี่ยง กราฟ และการซิงก์ข้อมูลสด',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: palette.inkSubtle,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 4-Section Category Switcher
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: palette.canvas,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: palette.border),
                ),
                child: Row(
                  children: <Widget>[
                    _SettingsTabPill(
                      icon: Icons.palette_outlined,
                      label: 'การแสดงผล',
                      active: _tab == 0,
                      onTap: () => setState(() => _tab = 0),
                    ),
                    _SettingsTabPill(
                      icon: Icons.psychology_outlined,
                      label: 'AI & ความเสี่ยง',
                      active: _tab == 1,
                      onTap: () => setState(() => _tab = 1),
                    ),
                    _SettingsTabPill(
                      icon: Icons.candlestick_chart_outlined,
                      label: 'กราฟ & ข้อมูล',
                      active: _tab == 2,
                      onTap: () => setState(() => _tab = 2),
                    ),
                    _SettingsTabPill(
                      icon: Icons.settings_suggest_outlined,
                      label: 'ระบบ',
                      active: _tab == 3,
                      onTap: () => setState(() => _tab = 3),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Tab Body
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      if (_tab == 0) ...<Widget>[
                        const _SettingsGroupHeader(
                          title: 'ธีมการแสดงผล (ดำ · ขาว · เขียว)',
                          subtitle: 'เลือกโหมดสีที่สบายตาสำหรับกลางวันหรือกลางคืน',
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            _ThemeChoiceChip(
                              label: 'กลางวัน (ขาว–เขียว)',
                              icon: Icons.light_mode_rounded,
                              active: themeMode == ThemeMode.light,
                              onTap: () => ref
                                  .read(themeModeProvider.notifier)
                                  .state = ThemeMode.light,
                            ),
                            _ThemeChoiceChip(
                              label: 'กลางคืน (ดำ–เขียว)',
                              icon: Icons.dark_mode_rounded,
                              active: themeMode == ThemeMode.dark,
                              onTap: () => ref
                                  .read(themeModeProvider.notifier)
                                  .state = ThemeMode.dark,
                            ),
                            _ThemeChoiceChip(
                              label: 'ตามระบบเครื่อง',
                              icon: Icons.brightness_auto_rounded,
                              active: themeMode == ThemeMode.system,
                              onTap: () => ref
                                  .read(themeModeProvider.notifier)
                                  .state = ThemeMode.system,
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        _SettingsGroupHeader(
                          title: 'ขนาดตัวอักษรทั้งแอป (${(settings.fontScale * 100).round()}%)',
                          subtitle: 'ปรับขนาดอักษรให้เหมาะกับขนาดหน้าจอของคุณทันที',
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <(double, String)>[
                            (0.92, 'กะทัดรัด (92%)'),
                            (1.0, 'มาตรฐาน (100%)'),
                            (1.10, 'อ่านง่ายใหญ่ขึ้น (110%)'),
                          ].map(((double scale, String label) opt) {
                            final active =
                                (settings.fontScale - opt.$1).abs() < 0.01;
                            return ChoiceChip(
                              label: Text(opt.$2),
                              selected: active,
                              onSelected: (_) => ref
                                  .read(appSettingsProvider.notifier)
                                  .state = settings.copyWith(fontScale: opt.$1),
                            );
                          }).toList(growable: false),
                        ),
                        const SizedBox(height: 14),
                        Divider(height: 1, color: palette.border),
                        const SizedBox(height: 8),
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'แสดงราคาเป็นเงินบาท (฿ THB)',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            'แปลงราคาสินทรัพย์สหรัฐฯ และทองคำโลกเป็นบาทอัตโนมัติ',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: palette.inkSubtle,
                            ),
                          ),
                          activeThumbColor: KairoColors.dimeMint,
                          value: displayInThb,
                          onChanged: (bool v) =>
                              ref.read(displayInThbProvider.notifier).state = v,
                        ),
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'โหมดความเป็นส่วนตัว (ซ่อนยอดเงินพอร์ต)',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            'ปิดบังตัวเลขมูลค่าพอร์ตเมื่อเปิดใช้งานในที่สาธารณะ',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: palette.inkSubtle,
                            ),
                          ),
                          activeThumbColor: KairoColors.dimeMint,
                          value: privacy,
                          onChanged: (bool v) =>
                              ref.read(privacyModeProvider.notifier).state = v,
                        ),
                      ] else if (_tab == 1) ...<Widget>[
                        const _SettingsGroupHeader(
                          title: 'สไตล์การเทรดเริ่มต้นของ AI',
                          subtitle: 'ใช้เป็นแผนเริ่มต้นเมื่อเปิดดูสินทรัพย์ทุกตัว',
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <(String, String)>[
                            ('SCALP', 'สายสั้น (Scalp / Day)'),
                            ('SWING', 'สายกลาง (Swing ถือตามเทรนด์)'),
                            ('POSITION', 'สายยาว (Position / DCA)'),
                          ].map(((String key, String label) opt) {
                            return ChoiceChip(
                              label: Text(opt.$2),
                              selected: settings.defaultTradingStyle == opt.$1,
                              onSelected: (_) => ref
                                  .read(appSettingsProvider.notifier)
                                  .state = settings.copyWith(
                                defaultTradingStyle: opt.$1,
                              ),
                            );
                          }).toList(growable: false),
                        ),
                        const SizedBox(height: 18),
                        _SettingsGroupHeader(
                          title:
                              'ความเสี่ยงต่อไม้เริ่มต้น (${settings.defaultRiskPct.toStringAsFixed(1)}% ของพอร์ต)',
                          subtitle: 'ใช้คำนวณขนาด Lot / เงินลงทุนอัตโนมัติอย่างมีวินัย',
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: const <double>[0.5, 1.0, 2.0, 3.0]
                              .map((double r) {
                            return ChoiceChip(
                              label: Text('${r.toStringAsFixed(1)}%'),
                              selected:
                                  (settings.defaultRiskPct - r).abs() < 0.05,
                              onSelected: (_) => ref
                                  .read(appSettingsProvider.notifier)
                                  .state = settings.copyWith(defaultRiskPct: r),
                            );
                          }).toList(growable: false),
                        ),
                        const SizedBox(height: 18),
                        _SettingsGroupHeader(
                          title:
                              'เลเวอเรจ Forex เริ่มต้น (1:${settings.defaultLeverage})',
                          subtitle: 'ใช้คำนวณ Margin ในหน้าจำลอง Forex & ทองคำ',
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: const <int>[50, 100, 200, 500, 1000, 2000]
                              .map((int lv) {
                            return ChoiceChip(
                              label: Text('1:$lv'),
                              selected: settings.defaultLeverage == lv,
                              onSelected: (_) => ref
                                  .read(appSettingsProvider.notifier)
                                  .state =
                                  settings.copyWith(defaultLeverage: lv),
                            );
                          }).toList(growable: false),
                        ),
                        const SizedBox(height: 14),
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'โหมดคัดกรอง AI เข้มงวด (High-Conviction Only)',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            'เน้นเฉพาะจังหวะที่ปัจจัยเทคนิคและ SMC สอดคล้องกันสูง',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: palette.inkSubtle,
                            ),
                          ),
                          activeThumbColor: KairoColors.dimeMint,
                          value: settings.aiStrictMode,
                          onChanged: (bool v) => ref
                              .read(appSettingsProvider.notifier)
                              .state = settings.copyWith(aiStrictMode: v),
                        ),
                      ] else if (_tab == 2) ...<Widget>[
                        _SettingsGroupHeader(
                          title: 'ไทม์เฟรมเริ่มต้นของกราฟ (${settings.defaultTimeframe})',
                          subtitle: 'ช่วงเวลาย้อนหลังเริ่มต้นเมื่อเปิดกราฟ TradingView',
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: const <String>['1W', '1M', '3M', '6M', '1Y']
                              .map((String tf) {
                            return ChoiceChip(
                              label: Text(tf),
                              selected: settings.defaultTimeframe == tf,
                              onSelected: (_) => ref
                                  .read(appSettingsProvider.notifier)
                                  .state =
                                  settings.copyWith(defaultTimeframe: tf),
                            );
                          }).toList(growable: false),
                        ),
                        const SizedBox(height: 18),
                        const _SettingsGroupHeader(
                          title: 'ความถี่อัปเดตราคาสด',
                          subtitle: 'ปรับความเร็วการดึงราคาเรียลไทม์เพื่อประหยัดแบต/เน็ต',
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <(int, String)>[
                            (3, 'เร็วมาก (3 วิ)'),
                            (5, 'สมดุล (5 วิ)'),
                            (10, 'ประหยัด (10 วิ)'),
                            (0, 'หยุดอัปเดตอัตโนมัติ'),
                          ].map(((int sec, String label) opt) {
                            return ChoiceChip(
                              label: Text(opt.$2),
                              selected: settings.liveRefreshSeconds == opt.$1,
                              onSelected: (_) => ref
                                  .read(appSettingsProvider.notifier)
                                  .state = settings.copyWith(
                                liveRefreshSeconds: opt.$1,
                              ),
                            );
                          }).toList(growable: false),
                        ),
                        const SizedBox(height: 12),
                        Divider(height: 1, color: palette.border),
                        const SizedBox(height: 6),
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'เปิดเส้น EMA 20 · 50 · 200 บนกราฟอัตโนมัติ',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          activeThumbColor: KairoColors.dimeMint,
                          value: settings.autoShowEma,
                          onChanged: (bool v) => ref
                              .read(appSettingsProvider.notifier)
                              .state = settings.copyWith(autoShowEma: v),
                        ),
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'เปิดเส้นแผนเทรด SL / Entry / TP บนกราฟอัตโนมัติ',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          activeThumbColor: KairoColors.dimeMint,
                          value: settings.autoShowTradePlan,
                          onChanged: (bool v) => ref
                              .read(appSettingsProvider.notifier)
                              .state = settings.copyWith(autoShowTradePlan: v),
                        ),
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'แจ้งเตือนเมื่อราคาเข้าใกล้โซน Entry',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          activeThumbColor: KairoColors.dimeMint,
                          value: settings.entryAlertEnabled,
                          onChanged: (bool v) => ref
                              .read(appSettingsProvider.notifier)
                              .state = settings.copyWith(entryAlertEnabled: v),
                        ),
                      ] else ...<Widget>[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: palette.canvas,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: palette.border),
                          ),
                          child: Row(
                            children: <Widget>[
                              const NexoraAnimatedLogo(size: 40),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      'NEXORA v$kNexoraAppVersion · Local AI Engine',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: palette.inkPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      'ข้อมูลพอร์ตและบันทึกเทรดเก็บเฉพาะในเครื่อง 100% · อัปเดตตลาดล่าสุด: ${lastSync != null ? '${lastSync.hour.toString().padLeft(2, '0')}:${lastSync.minute.toString().padLeft(2, '0')} น.' : 'กำลังซิงก์…'}',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: palette.inkMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // GitHub Releases In-App Auto-Updater Card
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: palette.surfaceSoft,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: KairoColors.dimeMint.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  const Icon(
                                    Icons.system_update_alt_rounded,
                                    size: 18,
                                    color: KairoColors.dimeMint,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'อัปเดตแอป NEXORA จาก GitHub Releases',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: palette.inkPrimary,
                                      ),
                                    ),
                                  ),
                                  FilledButton.icon(
                                    onPressed: _checkingUpdate
                                        ? null
                                        : _runUpdateCheck,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: KairoColors.dimeMint,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                    ),
                                    icon: _checkingUpdate
                                        ? const SizedBox(
                                            width: 14,
                                            height: 14,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.cloud_download_outlined,
                                            size: 16,
                                          ),
                                    label: Text(
                                      _checkingUpdate
                                          ? 'กำลังตรวจสอบ…'
                                          : 'ตรวจสอบอัปเดต',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              TextField(
                                controller: _repoCtrl,
                                style: const TextStyle(
                                  fontFamily: 'JetBrains Mono',
                                  fontSize: 12,
                                ),
                                decoration: InputDecoration(
                                  labelText: 'GitHub Repository (owner/repo)',
                                  isDense: true,
                                  filled: true,
                                  fillColor: palette.surface,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                              if (_updateInfo != null) ...<Widget>[
                                const SizedBox(height: 10),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: palette.surface,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: palette.border),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        _updateInfo!.errorMessage != null
                                            ? _updateInfo!.errorMessage!
                                            : _updateInfo!.hasUpdate
                                                ? '🎉 พบเวอร์ชันใหม่ v${_updateInfo!.latestVersion} (ของคุณ v${_updateInfo!.currentVersion})'
                                                : '✅ คุณกำลังใช้เวอร์ชันล่าสุดแล้ว (v${_updateInfo!.currentVersion})',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: _updateInfo!.hasUpdate
                                              ? KairoColors.buyEmerald
                                              : palette.inkPrimary,
                                        ),
                                      ),
                                      if (_updateInfo!.releaseNotes.isNotEmpty) ...<Widget>[
                                        const SizedBox(height: 4),
                                        Text(
                                          _updateInfo!.releaseNotes,
                                          maxLines: 3,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: palette.inkMuted,
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: <Widget>[
                                          if (_updateInfo!.macDmgUrl != null)
                                            FilledButton.icon(
                                              onPressed: () => openExternalUrl(
                                                _updateInfo!.macDmgUrl!,
                                              ),
                                              icon: const Icon(
                                                Icons.laptop_mac_rounded,
                                                size: 15,
                                              ),
                                              label: const Text(
                                                'ดาวน์โหลด macOS (.dmg)',
                                                style: TextStyle(fontSize: 11.5),
                                              ),
                                            ),
                                          if (_updateInfo!.winZipUrl != null)
                                            FilledButton.icon(
                                              onPressed: () => openExternalUrl(
                                                _updateInfo!.winZipUrl!,
                                              ),
                                              icon: const Icon(
                                                Icons.desktop_windows_rounded,
                                                size: 15,
                                              ),
                                              label: const Text(
                                                'ดาวน์โหลด Windows (.zip)',
                                                style: TextStyle(fontSize: 11.5),
                                              ),
                                            ),
                                          OutlinedButton.icon(
                                            onPressed: () => openExternalUrl(
                                              _updateInfo!.releaseUrl,
                                            ),
                                            icon: const Icon(
                                              Icons.open_in_new_rounded,
                                              size: 14,
                                            ),
                                            label: const Text(
                                              'เปิดหน้า GitHub Releases',
                                              style: TextStyle(fontSize: 11.5),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: <Widget>[
                            OutlinedButton.icon(
                              onPressed: () {
                                ref
                                    .read(universeBundleProvider.notifier)
                                    .refreshUniverse();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'กำลังรีเฟรชข้อมูลตลาดสดทั้งหมด…',
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.refresh_rounded, size: 17),
                              label: const Text('รีเฟรชราคาตลาดสดทันที'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () {
                                Navigator.of(context).pop();
                                ref.read(showAppIntroProvider.notifier).state =
                                    true;
                              },
                              icon: const Icon(
                                Icons.play_circle_outline_rounded,
                                size: 17,
                              ),
                              label: const Text('ดูหน้าอินโทรอีกครั้ง'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () {
                                ref.read(appSettingsProvider.notifier).state =
                                    const KairoAppSettings();
                                ref.read(themeModeProvider.notifier).state =
                                    ThemeMode.light;
                                ref.read(displayInThbProvider.notifier).state =
                                    false;
                                ref.read(privacyModeProvider.notifier).state =
                                    false;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'รีเซ็ตการตั้งค่าทั้งหมดกลับค่าเริ่มต้นแล้ว',
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(
                                Icons.restore_rounded,
                                size: 17,
                                color: KairoColors.sellCoral,
                              ),
                              label: const Text(
                                'รีเซ็ตการตั้งค่าทั้งหมด',
                                style: TextStyle(color: KairoColors.sellCoral),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),
              Divider(height: 1, color: palette.border),
              const SizedBox(height: 14),

              // Footer
              Row(
                children: <Widget>[
                  Text(
                    'บันทึกอัตโนมัติทันที',
                    style: TextStyle(fontSize: 11.5, color: palette.inkSubtle),
                  ),
                  const Spacer(),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: FilledButton.styleFrom(
                      backgroundColor: KairoColors.dimeMint,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('เสร็จสิ้น'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsTabPill extends StatelessWidget {
  const _SettingsTabPill({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            color: active ? palette.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: active ? palette.border : Colors.transparent,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(
                icon,
                size: 15,
                color: active ? palette.mintAccent : palette.inkMuted,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                    color: active ? palette.inkPrimary : palette.inkMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsGroupHeader extends StatelessWidget {
  const _SettingsGroupHeader({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          title,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: palette.inkPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: TextStyle(fontSize: 11.5, color: palette.inkSubtle),
        ),
      ],
    );
  }
}
