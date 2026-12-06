import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 4 Clean, Balanced Navigation Tabs inside the Floating Pill Dock.
/// (`ออม DCA & เทียบ` and `หลายกราฟ` live cleanly inside `พอร์ต & AI`.)
enum KairoDestination {
  marketExplore(
    label: 'สำรวจตลาด',
    subtitle: 'ครบ 7 หมวด & สแกน AI',
    icon: Icons.explore_outlined,
    activeIcon: Icons.explore_rounded,
  ),
  fxGold(
    label: 'ฟอเร็กซ์ & ทอง',
    subtitle: 'คู่เงินโลก & ทองคำ',
    icon: Icons.candlestick_chart_outlined,
    activeIcon: Icons.candlestick_chart_rounded,
  ),
  currencyExchange(
    label: 'อัตราแลกเปลี่ยน',
    subtitle: 'คำนวณ & เช็กวันแลกคุ้ม',
    icon: Icons.currency_exchange_rounded,
    activeIcon: Icons.currency_exchange_rounded,
  ),
  myPortfolio(
    label: 'พอร์ต & AI',
    subtitle: 'พอร์ต · DCA · หลายกราฟ',
    icon: Icons.pie_chart_outline_rounded,
    activeIcon: Icons.pie_chart_rounded,
  );

  const KairoDestination({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.activeIcon,
  });

  final String label;
  final String subtitle;
  final IconData icon;
  final IconData activeIcon;
}

final selectedDestinationProvider = StateProvider<KairoDestination>((Ref ref) {
  return KairoDestination.marketExplore;
});

/// Sub-tab inside `พอร์ต & AI` Workspace:
/// 0 = พอร์ต & บันทึกเทรด, 1 = ออม DCA & เทียบ, 2 = หลายกราฟพร้อมกัน
final portfolioWorkspaceTabProvider = StateProvider<int>((Ref ref) => 0);
