import 'package:flutter/material.dart';

import '../../../../core/theme/kairo_colors.dart';

/// Dual On-Device Quantized AI Engines running locally on background isolates.
enum AiEngineType {
  /// Engine A: หุ้นสหรัฐฯ, กองทุน ETF, หุ้นไทย SET และ DR หุ้นนอก
  stockLongTerm(
    displayName: 'Engine A · Stock & Wealth AI',
    thaiName: 'สมองกลวิเคราะห์หุ้น & กองทุนระยะยาว',
    shortBadge: 'AI หุ้น & ปันผล',
    ggufFileName: 'kairo_stock_q4_k_m.gguf',
    runtimeBackend: 'llama_cpp_dart · Q4_K_M On-Device',
    beginnerDescription:
        'ประเมินความคุ้มค่าของราคา แนวโน้มใหญ่ เงินปันผล และจังหวะทยอยสะสมแบบไม่เสี่ยงไล่ราคา',
  ),

  /// Engine B: ทองคำ, สินค้าโภคภัณฑ์, ค่าเงินโลก/เงินบาท และคริปโต
  forexShortTerm(
    displayName: 'Engine B · Gold, FX & Crypto AI',
    thaiName: 'สมองกลจับจังหวะทองคำ ค่าเงิน & คริปโต',
    shortBadge: 'AI ทอง·ค่าเงิน·คริปโต',
    ggufFileName: 'kairo_forex_q4_k_m.gguf',
    runtimeBackend: 'llama_cpp_dart · Q4_K_M On-Device',
    beginnerDescription:
        'ตรวจจับความผันผวนรายวัน กรอบแนวรับ-แนวต้าน และจังหวะแลกเงิน/สะสมทองคำที่ปลอดภัย',
  );

  const AiEngineType({
    required this.displayName,
    required this.thaiName,
    required this.shortBadge,
    required this.ggufFileName,
    required this.runtimeBackend,
    required this.beginnerDescription,
  });

  final String displayName;
  final String thaiName;
  final String shortBadge;
  final String ggufFileName;
  final String runtimeBackend;
  final String beginnerDescription;
}

/// Complete 7 Asset Categories matching KairoPro + Dime!-style visual badges.
enum KairoAssetCategory {
  usStock(
    wireCode: 'US_STOCK',
    labelThai: 'หุ้นสหรัฐฯ',
    shortThai: 'หุ้นอเมริกา',
    subtitleThai: 'บริษัทยักษ์ใหญ่ระดับโลก เติบโตสูง',
    icon: Icons.rocket_launch_rounded,
    accentColor: KairoColors.catUsStock,
  ),
  usEtf(
    wireCode: 'US_ETF',
    labelThai: 'ETF กองทุนนอก',
    shortThai: 'ETF นอก',
    subtitleThai: 'มัดรวมหุ้นดีหลายร้อยตัวในก้อนเดียว',
    icon: Icons.pie_chart_rounded,
    accentColor: KairoColors.catUsEtf,
  ),
  thStock(
    wireCode: 'TH_STOCK',
    labelThai: 'หุ้นไทย SET',
    shortThai: 'หุ้นไทย',
    subtitleThai: 'หุ้นใหญ่ใกล้ตัว ปันผลสม่ำเสมอเป็นเงินบาท',
    icon: Icons.apartment_rounded,
    accentColor: KairoColors.catThStock,
  ),
  thDr(
    wireCode: 'TH_DR',
    labelThai: 'DR หุ้นนอก',
    shortThai: 'DR บาท',
    subtitleThai: 'ซื้อหุ้นระดับโลกง่าย ๆ ด้วยเงินบาท',
    icon: Icons.currency_exchange_rounded,
    accentColor: KairoColors.catThDr,
  ),
  goldCommodity(
    wireCode: 'GOLD',
    labelThai: 'ทองคำ & แร่โลก',
    shortThai: 'ทอง & แร่',
    subtitleThai: 'ทองคำแท่งไทย ทองโลก แร่เงิน น้ำมัน & เกษตร',
    icon: Icons.workspace_premium_rounded,
    accentColor: KairoColors.catGold,
  ),
  forex(
    wireCode: 'FOREX',
    labelThai: 'ค่าเงิน & เรทแลกเงิน',
    shortThai: 'ค่าเงิน',
    subtitleThai: 'เรทเงินบาท 14 สกุลหลัก & คู่เงินโลก',
    icon: Icons.public_rounded,
    accentColor: KairoColors.catForex,
  ),
  crypto(
    wireCode: 'CRYPTO',
    labelThai: 'คริปโต',
    shortThai: 'คริปโต',
    subtitleThai: 'สินทรัพย์ดิจิทัลชั้นนำ ซื้อขาย 24 ชม.',
    icon: Icons.bolt_rounded,
    accentColor: KairoColors.catCrypto,
  );

  const KairoAssetCategory({
    required this.wireCode,
    required this.labelThai,
    required this.shortThai,
    required this.subtitleThai,
    required this.icon,
    required this.accentColor,
  });

  final String wireCode;
  final String labelThai;
  final String shortThai;
  final String subtitleThai;
  final IconData icon;
  final Color accentColor;

  AiEngineType get defaultEngine {
    return switch (this) {
      KairoAssetCategory.usStock ||
      KairoAssetCategory.usEtf ||
      KairoAssetCategory.thStock ||
      KairoAssetCategory.thDr =>
        AiEngineType.stockLongTerm,
      KairoAssetCategory.goldCommodity ||
      KairoAssetCategory.forex ||
      KairoAssetCategory.crypto =>
        AiEngineType.forexShortTerm,
    };
  }

  static KairoAssetCategory fromWire(String code) {
    for (final item in KairoAssetCategory.values) {
      if (item.wireCode == code) return item;
    }
    return KairoAssetCategory.usStock;
  }
}
