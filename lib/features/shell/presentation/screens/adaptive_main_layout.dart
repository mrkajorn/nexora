import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/kairo_colors.dart';
import '../../../../core/widgets/editorial_grain_overlay.dart';
import '../../../../core/widgets/nexora_animated_logo.dart';
import '../../../ai_advisor/presentation/providers/ai_insight_providers.dart';
import '../../../forex/presentation/screens/currency_exchange_screen.dart';
import '../../../forex/presentation/screens/fx_gold_timing_screen.dart';
import '../../../market_pulse/presentation/screens/kairo_home_dashboard.dart';
import '../../../portfolio/presentation/screens/my_plan_screen.dart';
import '../providers/navigation_provider.dart';
import '../widgets/kairo_intro_and_settings.dart';
import '../widgets/quick_jump_palette.dart';

/// Tactile Indie Editorial Shell with a Floating Rounded Centered Pill Dock.
///
/// Houses the circular `K` app logo and all 4 destinations (`สำรวจตลาด`,
/// `แลกเงิน & ทอง`, `พอร์ต & AI`, `ออม DCA & เทียบ`) inside an elevated,
/// pill-shaped floating dock centered cleanly at the bottom of the canvas.
class AdaptiveMainLayout extends ConsumerWidget {
  const AdaptiveMainLayout({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = KairoPalette.of(context);
    final destination = ref.watch(selectedDestinationProvider);
    final showIntro = ref.watch(showAppIntroProvider);

    final activeScreen = AnimatedSwitcher(
      duration: const Duration(milliseconds: 280),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (Widget child, Animation<double> animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.015),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: KeyedSubtree(
        key: ValueKey<KairoDestination>(destination),
        child: _buildBody(destination),
      ),
    );

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true): () =>
            QuickJumpCommandPalette.open(context),
        const SingleActivator(LogicalKeyboardKey.keyK, control: true): () =>
            QuickJumpCommandPalette.open(context),
      },
      child: Focus(
        autofocus: true,
        child: EditorialGrainOverlay(
      child: Scaffold(
        backgroundColor: palette.canvas,
        body: Stack(
          children: <Widget>[
            // Main Editorial Scrollable Canvas (extra bottom clearance for floating dock)
            Positioned.fill(
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 72),
                  child: activeScreen,
                ),
              ),
            ),

            // Floating Rounded Centered Pill Navigation Dock
            Positioned(
              left: 16,
              right: 16,
              bottom: 20,
              child: SafeArea(
                top: false,
                child: Center(
                  child: _FloatingCenteredPillDock(
                    selected: destination,
                    onSelect: (KairoDestination next) => ref
                        .read(selectedDestinationProvider.notifier)
                        .state = next,
                  ),
                ),
              ),
            ),
            if (showIntro) const KairoIntroOverlay(),
          ],
        ),
      ),
      ),
      ),
    );
  }

  Widget _buildBody(KairoDestination destination) {
    return switch (destination) {
      KairoDestination.marketExplore => const KairoHomeDashboard(),
      KairoDestination.fxGold => const FxGoldTimingScreen(),
      KairoDestination.currencyExchange => const CurrencyExchangeScreen(),
      KairoDestination.myPortfolio => const MyPlanScreen(),
    };
  }
}

class _KairoBrandMark extends StatelessWidget {
  const _KairoBrandMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return NexoraAnimatedLogo(size: size, showOrbit: false);
  }
}

class _FloatingCenteredPillDock extends ConsumerWidget {
  const _FloatingCenteredPillDock({
    required this.selected,
    required this.onSelect,
  });

  final KairoDestination selected;
  final ValueChanged<KairoDestination> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = KairoPalette.of(context);
    final displayInThb = ref.watch(displayInThbProvider);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isCompact = screenWidth < 720;

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: isCompact ? 8 : 12,
            vertical: isCompact ? 6 : 8,
          ),
          decoration: BoxDecoration(
            color: palette.surface.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: palette.border,
              width: 1.3,
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: palette.isDark ? 0.45 : 0.11,
                ),
                blurRadius: 28,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
              // Animated Geometric NEXORA Logo inside Floating Dock
              Tooltip(
                message: 'NEXORA · แพลตฟอร์มวิเคราะห์ AI 10,400+ สินทรัพย์',
                child: Padding(
                  padding: EdgeInsets.only(left: 2, right: isCompact ? 6 : 10),
                  child: _KairoBrandMark(size: isCompact ? 34 : 38),
                ),
              ),

              Container(
                width: 1,
                height: 24,
                color: palette.border,
              ),
              SizedBox(width: isCompact ? 4 : 8),

              // 4 Navigation Pills
              ...KairoDestination.values.map((KairoDestination item) {
                final active = item == selected;
                final shortLabel = switch (item) {
                  KairoDestination.marketExplore => 'สำรวจ',
                  KairoDestination.fxGold => 'ฟอเร็กซ์',
                  KairoDestination.currencyExchange => 'แลกเงิน',
                  KairoDestination.myPortfolio => 'พอร์ต',
                };

                return Padding(
                  padding: EdgeInsets.symmetric(horizontal: isCompact ? 2 : 3),
                  child: InkWell(
                    onTap: () => onSelect(item),
                    borderRadius: BorderRadius.circular(999),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      padding: EdgeInsets.symmetric(
                        horizontal: isCompact ? (active ? 10 : 8) : 14,
                        vertical: isCompact ? 8 : 9,
                      ),
                      decoration: BoxDecoration(
                        color: active ? palette.mintAccent : Colors.transparent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            active ? item.activeIcon : item.icon,
                            size: isCompact ? 18 : 17,
                            color: active ? Colors.white : palette.inkMuted,
                          ),
                          if (!isCompact || active) ...<Widget>[
                            const SizedBox(width: 6),
                            Text(
                              isCompact ? shortLabel : item.label,
                              style: TextStyle(
                                fontSize: isCompact ? 12 : 13,
                                fontWeight:
                                    active ? FontWeight.w700 : FontWeight.w600,
                                color: active ? Colors.white : palette.inkMuted,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              }),

              if (!isCompact) ...<Widget>[
                const SizedBox(width: 6),
                Container(
                  width: 1,
                  height: 24,
                  color: palette.border,
                ),
                const SizedBox(width: 8),

                // Quick Jump Search (Cmd+K) Button
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'ค้นหาสินทรัพย์ด่วน (Cmd+K)',
                  onPressed: () => QuickJumpCommandPalette.open(context),
                  icon: Icon(
                    Icons.search_rounded,
                    size: 19,
                    color: palette.inkPrimary,
                  ),
                ),

                // Currency Toggle Pill
                InkWell(
                  onTap: () => ref.read(displayInThbProvider.notifier).state =
                      !displayInThb,
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: displayInThb ? palette.mintSoft : palette.canvas,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: palette.border),
                    ),
                    child: Text(
                      displayInThb ? '฿ บาท' : '\$ / ฿',
                      style: TextStyle(
                        fontFamily: 'JetBrains Mono',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: displayInThb
                            ? palette.mintAccent
                            : palette.inkPrimary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),

                // Eye-Care Dark Mode Button
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip:
                      palette.isDark ? 'เปลี่ยนเป็นโหมดสว่าง' : 'โหมดถนอมสายตา',
                  onPressed: () {
                    final cur = ref.read(themeModeProvider);
                    ref.read(themeModeProvider.notifier).state =
                        cur == ThemeMode.dark
                            ? ThemeMode.light
                            : ThemeMode.dark;
                  },
                  icon: Icon(
                    palette.isDark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                    size: 19,
                    color: palette.inkMuted,
                  ),
                ),

                // App Settings Button
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'ตั้งค่าแอป NEXORA & อัปเดต',
                  onPressed: () => KairoSettingsModal.open(context),
                  icon: Icon(
                    Icons.settings_outlined,
                    size: 19,
                    color: palette.inkMuted,
                  ),
                ),
              ],
            ],
          ),
          ),
        ),
      ),
    );
  }
}
