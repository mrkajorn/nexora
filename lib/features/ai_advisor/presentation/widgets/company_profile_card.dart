import 'package:flutter/material.dart';

import '../../../../core/theme/kairo_colors.dart';
import '../../domain/entities/ai_engine_type.dart';
import '../../domain/entities/ai_market_insight.dart';
import '../../domain/repositories/ai_advisor_repository.dart';

class _ThaiCompanyBio {
  const _ThaiCompanyBio({
    required this.sectorThai,
    required this.whatTheyDo,
    required this.coreStrengths,
    required this.outlook,
  });

  final String sectorThai;
  final String whatTheyDo;
  final List<String> coreStrengths;
  final String outlook;
}

/// Professional Thai Company Profile & Business Outlook Card for Stocks, ETFs, SET & DRs.
class CompanyProfileEditorialCard extends StatefulWidget {
  const CompanyProfileEditorialCard({
    super.key,
    required this.insight,
    required this.liveDetail,
  });

  final AiMarketInsight insight;
  final AssetLiveDetail? liveDetail;

  @override
  State<CompanyProfileEditorialCard> createState() =>
      _CompanyProfileEditorialCardState();
}

class _CompanyProfileEditorialCardState
    extends State<CompanyProfileEditorialCard> {
  bool _expanded = false;

  AiMarketInsight get insight => widget.insight;
  AssetLiveDetail? get liveDetail => widget.liveDetail;

  static const Map<String, _ThaiCompanyBio> _profiles =
      <String, _ThaiCompanyBio>{
    'NVDA': _ThaiCompanyBio(
      sectorThai: 'เซมิคอนดักเตอร์ & ชิป AI',
      whatTheyDo:
          'ผู้นำโลกด้านชิปประมวลผลกราฟิก (GPU) และโครงสร้างพื้นฐานปัญญาประดิษฐ์ (AI Data Center) ที่บริษัทเทคโนโลยียักษ์ใหญ่ทั่วโลกต้องใช้เทรนและรันโมเดล AI',
      coreStrengths: <String>[
        'ครองส่วนแบ่งตลาดชิป AI Data Center กว่า 80% ทั่วโลก',
        'ระบบซอฟต์แวร์ CUDA สร้างคูเมือง (Moat) ให้ลูกค้าเปลี่ยนค่ายได้ยากมาก',
        'อัตรากำไรขั้นต้นสูงระดับ 70%+ พร้อมกระแสเงินสดแข็งแกร่ง',
      ],
      outlook:
          'แนวทางเติบโตระยะยาวขับเคลื่อนด้วยชิปยุคใหม่ (Blackwell / Rubin), AI ระดับองค์กร, หุ่นยนต์ (Robotics) และระบบขับเคลื่อนอัตโนมัติ',
    ),
    'AAPL': _ThaiCompanyBio(
      sectorThai: 'เทคโนโลยีผู้บริโภค & บริการดิจิทัล',
      whatTheyDo:
          'ผู้ผลิต iPhone, Mac, iPad และ Apple Watch พร้อมระบบนิเวศบริการดิจิทัล (App Store, iCloud, Apple Pay, Apple Music) ที่มีผู้ใช้กว่า 2,200 ล้านเครื่องทั่วโลก',
      coreStrengths: <String>[
        'แบรนด์แข็งแกร่งระดับโลกและฐานลูกค้าภักดีสูงมาก',
        'รายได้ฝั่ง Services เติบโตต่อเนื่องและมีอัตรากำไรสูง',
        'ซื้อหุ้นคืนและจ่ายปันผลสม่ำเสมอ กระแสเงินสดมหาศาล',
      ],
      outlook:
          'มุ่งขยาย Apple Intelligence (AI บนอุปกรณ์), ตลาดอินเดียและตลาดเกิดใหม่ พร้อมดันสัดส่วนรายได้จากบริการให้สูงขึ้นต่อเนื่อง',
    ),
    'MSFT': _ThaiCompanyBio(
      sectorThai: 'คลาวด์ระดับองค์กร & ซอฟต์แวร์ AI',
      whatTheyDo:
          'ยักษ์ใหญ่ด้านระบบคลาวด์ Azure, ซอฟต์แวร์ทำงาน Microsoft 365, Windows, LinkedIn และเป็นพันธมิตรเชิงกลยุทธ์หลักของ OpenAI',
      coreStrengths: <String>[
        'ลูกค้าองค์กรทั่วโลกผูกติดกับ Azure และ Office 365 อย่างเหนียวแน่น',
        'สร้างรายได้จาก AI จริงผ่าน Copilot และบริการคลาวด์ AI',
        'งบดุลระดับ AAA แข็งแกร่งที่สุดแห่งหนึ่งในตลาดหุ้นโลก',
      ],
      outlook:
          'เดินหน้าขยายศูนย์ข้อมูล AI ทั่วโลก ผสาน Copilot เข้าสู่ทุกผลิตภัณฑ์องค์กรเพื่อเพิ่มรายได้ต่อผู้ใช้ (ARPU) ระยะยาว',
    ),
    'GOOGL': _ThaiCompanyBio(
      sectorThai: 'โฆษณาดิจิทัล · YouTube · AI & Cloud',
      whatTheyDo:
          'บริษัทแม่ของ Google Search, YouTube, Android, Google Cloud และห้องวิจัย AI ระดับโลกอย่าง Google DeepMind (ผู้พัฒนา Gemini)',
      coreStrengths: <String>[
        'ครองตลาดค้นหาข้อมูลและวิดีโอออนไลน์ (YouTube) อันดับ 1 ของโลก',
        'มีชิป AI ของตัวเอง (TPU) ลดต้นทุนการประมวลผลระยะยาว',
        'Google Cloud เติบโตเร็วและทำกำไรได้ต่อเนื่อง',
      ],
      outlook:
          'ผสาน Gemini AI เข้ากับ Search, Workspace และ Cloud พร้อมขยายธุรกิจรถยนต์ไร้คนขับ Waymo ที่เริ่มให้บริการเชิงพาณิชย์จริงแล้ว',
    ),
    'AMZN': _ThaiCompanyBio(
      sectorThai: 'อีคอมเมิร์ซ · คลาวด์ AWS · โฆษณา',
      whatTheyDo:
          'ผู้นำอีคอมเมิร์ซอันดับ 1 ของโลกและเจ้าของ AWS (Amazon Web Services) ผู้ให้บริการคลาวด์ที่มีส่วนแบ่งตลาดใหญ่ที่สุดในโลก',
      coreStrengths: <String>[
        'AWS เป็นเครื่องจักรผลิตกำไรหลักของบริษัท',
        'เครือข่ายขนส่ง Logistics และสมาชิก Prime สร้างความได้เปรียบด้านความเร็ว',
        'ธุรกิจโฆษณาบน Amazon เติบโตสูงและมีอัตรากำไรดีมาก',
      ],
      outlook:
          'เน้นเพิ่มประสิทธิภาพคลังสินค้าด้วยหุ่นยนต์, ขยายบริการคลาวด์ AI (Bedrock) และผลักดันอัตรากำไรจากการดำเนินงานให้สูงขึ้นต่อเนื่อง',
    ),
    'TSLA': _ThaiCompanyBio(
      sectorThai: 'รถยนต์ไฟฟ้า · พลังงานสะอาด · หุ่นยนต์ AI',
      whatTheyDo:
          'ผู้บุกเบิกรถยนต์ไฟฟ้า (EV), ระบบกักเก็บพลังงานแบตเตอรี่ขนาดใหญ่ (Megapack), ซอฟต์แวร์ขับขี่อัตโนมัติ (FSD) และหุ่นยนต์ฮิวแมนนอยด์ Optimus',
      coreStrengths: <String>[
        'มีข้อมูลการขับขี่จริงมหาศาลสำหรับเทรนระบบ AI ไร้คนขับ',
        'ธุรกิจพลังงาน (Energy Storage) เติบโตเร็วและมาร์จิ้นสูง',
        'เครือข่ายสถานีชาร์จ Supercharger ครอบคลุมทั่วอเมริกาและยุโรป',
      ],
      outlook:
          'เปลี่ยนผ่านจากผู้ผลิตรถยนต์สู่บริษัท AI & Robotics เต็มตัวผ่านบริการ Robotaxi และหุ่นยนต์ Optimus ในโรงงาน',
    ),
    'PTT': _ThaiCompanyBio(
      sectorThai: 'พลังงานครบวงจร · ปิโตรเคมี · โครงสร้างพื้นฐานไทย',
      whatTheyDo:
          'บริษัทพลังงานแห่งชาติของไทย ดำเนินธุรกิจก๊าซธรรมชาติ, น้ำมัน, สำรวจและผลิตปิโตรเลียม (ผ่าน PTTEP), โรงกลั่น, ค้าปลีก (OR) และพลังงานสะอาด',
      coreStrengths: <String>[
        'เป็นโครงสร้างพื้นฐานพลังงานหลักของประเทศ มีกระแสเงินสดสม่ำเสมอ',
        'จ่ายเงินปันผลระดับสูงต่อเนื่อง เหมาะกับสายรับปันผล',
        'กระจายรายได้หลายกลุ่มธุรกิจทั้งต้นน้ำ กลางน้ำ และปลายน้ำ',
      ],
      outlook:
          'มุ่งปรับพอร์ตสู่พลังงานสะอาด (LNG, พลังงานหมุนเวียน, EV Ecosystem) ควบคู่การควบคุมต้นทุนและรักษาระดับปันผลให้ผู้ถือหุ้น',
    ),
    'ADVANC': _ThaiCompanyBio(
      sectorThai: 'โทรคมนาคม 5G · อินเทอร์เน็ตบ้าน · Data Center',
      whatTheyDo:
          'ผู้ให้บริการเครือข่ายมือถือ 5G และอินเทอร์เน็ตไฟเบอร์บ้าน (AIS Fibre / 3BB) อันดับ 1 ของประเทศไทย',
      coreStrengths: <String>[
        'โครงข่าย 5G ครอบคลุมและมีฐานลูกค้าคุณภาพสูงที่สุดในไทย',
        'การแข่งขันด้านราคาลดความรุนแรงลง ช่วยหนุนรายได้ต่อเลขหมาย (ARPU)',
        'กระแสเงินสดแข็งแกร่งและจ่ายปันผลสม่ำเสมอ',
      ],
      outlook:
          'ต่อยอดสู่ธุรกิจบริการองค์กร, Cloud & AI Data Center ในไทย และสร้าง Synergy จากการควบรวม 3BB',
    ),
    'CPALL': _ThaiCompanyBio(
      sectorThai: 'ค้าปลีกสมัยใหม่ (7-Eleven · Makro · Lotus’s)',
      whatTheyDo:
          'ผู้บริหารร้านสะดวกซื้อ 7-Eleven กว่า 14,500 สาขาทั่วไทย และถือหุ้นใหญ่ในธุรกิจค้าส่ง–ค้าปลีก CPAXT (Makro และ Lotus’s)',
      coreStrengths: <String>[
        'เครือข่ายสาขาครอบคลุมทุกชุมชนทั่วประเทศ เข้าถึงผู้บริโภคทุกวัน',
        'สัดส่วนสินค้าอาหารพร้อมทานและเครื่องดื่มมาร์จิ้นสูงเติบโตดี',
        'ได้อานิสงส์โดยตรงจากการท่องเที่ยวและการบริโภคในประเทศ',
      ],
      outlook:
          'ขยายสาขา 7-Eleven ในไทยและกัมพูชา–ลาว พร้อมเติบโตช่องทาง 7-Delivery และเพิ่มประสิทธิภาพห่วงโซ่อุปทานร่วมกับ Makro/Lotus’s',
    ),
    'VOO': _ThaiCompanyBio(
      sectorThai: 'กองทุน ETF ดัชนี S&P 500 สหรัฐฯ',
      whatTheyDo:
          'กองทุน ETF โดย Vanguard ที่ลงทุนในบริษัทขนาดใหญ่ที่สุด 500 แห่งของสหรัฐฯ ครอบคลุมทั้งกลุ่มเทคโนโลยี การเงิน สุขภาพ และอุปโภคบริโภค',
      coreStrengths: <String>[
        'ค่าธรรมเนียมบริหารต่ำมากเพียง 0.03% ต่อปี',
        'กระจายความเสี่ยงในบริษัทชั้นนำ 500 แห่งโดยอัตโนมัติ (คัดตัวอ่อนออก เติมตัวแกร่งเข้า)',
        'สร้างผลตอบแทนเฉลี่ยระยะยาวที่ชนะกองทุนบริหารเชิงรุกส่วนใหญ่',
      ],
      outlook:
          'เหมาะเป็นแกนหลัก (Core Portfolio) สำหรับการทยอยออม DCA ระยะยาว 5–10 ปีขึ้นไปเพื่อเติบโตไปพร้อมเศรษฐกิจสหรัฐฯ',
    ),
    'QQQ': _ThaiCompanyBio(
      sectorThai: 'กองทุน ETF ดัชนี Nasdaq-100 เทคโนโลยีโลก',
      whatTheyDo:
          'กองทุน ETF ที่ลงทุนในบริษัทที่ไม่ใช่สถาบันการเงินขนาดใหญ่ที่สุด 100 แห่งบนตลาด Nasdaq เน้นผู้นำด้านเทคโนโลยี AI และนวัตกรรมระดับโลก',
      coreStrengths: <String>[
        'รวมผู้นำ AI ระดับโลกไว้ครบในตัวเดียว (Apple, Microsoft, Nvidia, Amazon, Google, Meta)',
        'สภาพคล่องสูงมากและมีการปรับน้ำหนักหุ้นเติบโตตามมูลค่าตลาด',
        'ศักยภาพการเติบโตของกำไรสูงกว่าดัชนีตลาดทั่วไป',
      ],
      outlook:
          'ได้รับแรงหนุนหลักจากวัฏจักรการลงทุนด้าน AI, Cloud และดิจิทัลทั่วโลก (ความผันผวนสูงกว่า S&P 500 ควรทยอยสะสมเป็นไม้)',
    ),
  };

  _ThaiCompanyBio _resolveBio() {
    final sym = insight.symbol.toUpperCase().replaceAll('80', '');
    if (_profiles.containsKey(insight.symbol.toUpperCase())) {
      return _profiles[insight.symbol.toUpperCase()]!;
    }
    if (_profiles.containsKey(sym)) {
      final base = _profiles[sym]!;
      if (insight.category == KairoAssetCategory.thDr) {
        return _ThaiCompanyBio(
          sectorThai: 'DR หุ้นต่างประเทศ · ${base.sectorThai}',
          whatTheyDo:
              'ตราสารแสดงสิทธิในหลักทรัพย์ต่างประเทศ (DR) ที่อ้างอิงหุ้น ${base.sectorThai} ซื้อขายได้ด้วยเงินบาทบนตลาดหลักทรัพย์ไทย — ${base.whatTheyDo}',
          coreStrengths: base.coreStrengths,
          outlook: base.outlook,
        );
      }
      return base;
    }

    // Intelligent fallback based on real category & exchange metadata
    final sector = insight.category.labelThai;
    final industry =
        insight.exchange.isNotEmpty ? ' · ${insight.exchange}' : '';

    return switch (insight.category) {
      KairoAssetCategory.usStock => _ThaiCompanyBio(
          sectorThai: '$sector$industry',
          whatTheyDo:
              '${insight.name} (${insight.symbol}) เป็นบริษัทจดทะเบียนในตลาดหุ้นสหรัฐฯ — ${insight.thaiSubtitle}',
          coreStrengths: <String>[
            'จดทะเบียนในตลาดทุนชั้นนำระดับโลกที่มีสภาพคล่องและมาตรฐานบัญชีสูง',
            'ดำเนินธุรกิจในกลุ่ม $sector ที่เข้าถึงตลาดผู้บริโภคและองค์กรทั่วโลก',
            if (insight.roe != null && insight.roe! > 12)
              'ประสิทธิภาพการทำกำไรต่อส่วนผู้ถือหุ้น (ROE) แข็งแกร่งที่ ${insight.roe!.toStringAsFixed(1)}%',
          ],
          outlook:
              'ติดตามการเติบโตของรายได้รายไตรมาส, อัตรากำไร และแนวโน้มดอกเบี้ยสหรัฐฯ ควบคู่แผนสะสมในกรอบ Entry ของ AI',
        ),
      KairoAssetCategory.usEtf => _ThaiCompanyBio(
          sectorThai: 'กองทุน ETF ต่างประเทศ · $sector',
          whatTheyDo:
              '${insight.name} (${insight.symbol}) กองทุนดัชนีต่างประเทศที่กระจายการลงทุนในกลุ่มสินทรัพย์เป้าหมายหลายสิบถึงหลายร้อยบริษัทในก้อนเดียว — ${insight.thaiSubtitle}',
          coreStrengths: const <String>[
            'ช่วยลดความเสี่ยงจากการกระจุกตัวในหุ้นรายตัว',
            'ค่าธรรมเนียมต่ำและปรับพอร์ตตามดัชนีอัตโนมัติ',
            'เหมาะกับการทยอยออมระยะยาว (DCA)',
          ],
          outlook:
              'เน้นทยอยสะสมเมื่อราคาย่อเข้ากรอบ Entry เพื่อสร้างพอร์ตระยะยาวที่เติบโตตามภาพรวมอุตสาหกรรม',
        ),
      KairoAssetCategory.thStock => _ThaiCompanyBio(
          sectorThai: 'หุ้นไทย SET · $sector',
          whatTheyDo:
              '${insight.name} (${insight.symbol}) บริษัทจดทะเบียนชั้นนำในตลาดหลักทรัพย์แห่งประเทศไทย — ${insight.thaiSubtitle}',
          coreStrengths: <String>[
            'ซื้อขายสะดวกด้วยเงินบาท ไม่มีความเสี่ยงจากอัตราแลกเปลี่ยนโดยตรง',
            if (insight.divYield != null && insight.divYield! > 2)
              'มีประวัติการจ่ายเงินปันผลน่าสนใจประมาณ ${insight.divYield!.toStringAsFixed(2)}% ต่อปี',
            'เป็นธุรกิจใกล้ตัวที่นักลงทุนไทยติดตามข่าวสารและงบการเงินได้ง่าย',
          ],
          outlook:
              'ติดตามผลประกอบการรายไตรมาส, ภาวะเศรษฐกิจไทย และนโยบายดอกเบี้ย พร้อมเน้นสะสมช่วงย่อตัวรับปันผล',
        ),
      KairoAssetCategory.thDr => _ThaiCompanyBio(
          sectorThai: 'DR หุ้นต่างประเทศซื้อขายด้วยเงินบาท',
          whatTheyDo:
              '${insight.name} (${insight.symbol}) ช่วยให้นักลงทุนไทยเป็นเจ้าของหุ้น/กองทุนชั้นนำต่างประเทศผ่านตลาด SET ด้วยเงินบาท — ${insight.thaiSubtitle}',
          coreStrengths: const <String>[
            'ลงทุนหุ้นระดับโลกได้ในเวลาตลาดไทย ไม่ต้องโอนเงินไปต่างประเทศ',
            'เริ่มต้นลงทุนด้วยเงินจำนวนน้อยได้สะดวก',
            'ได้ผลตอบแทนตามราคาหุ้นอ้างอิงต่างประเทศและอัตราแลกเปลี่ยน',
          ],
          outlook:
              'เหมาะสำหรับกระจายพอร์ตออกไปเติบโตกับบริษัทชั้นนำทั่วโลก โดยควรดูทั้งแนวโน้มหุ้นแม่และค่าเงินบาทประกอบ',
        ),
      _ => _ThaiCompanyBio(
          sectorThai: insight.category.labelThai,
          whatTheyDo: '${insight.name} (${insight.symbol}) — ${insight.thaiSubtitle}',
          coreStrengths: const <String>[
            'มีสภาพคล่องสูงในตลาดโลกและซื้อขายได้คล่องตัว',
            'ช่วยกระจายความเสี่ยงออกจากพอร์ตหุ้นแบบดั้งเดิม',
          ],
          outlook:
              'ติดตามปัจจัยมหภาค อัตราดอกเบี้ยโลก และวางแผนบริหารความเสี่ยงด้วย SL / TP ทุกครั้ง',
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final bio = _resolveBio();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: palette.mintAccent.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.business_rounded,
                  size: 18,
                  color: palette.mintAccent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'ข้อมูลบริษัท & แนวทางธุรกิจ (${bio.sectorThai})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: palette.inkPrimary,
                      ),
                    ),
                    Text(
                      'สรุปภาษาไทยเข้าใจง่ายว่าทำอะไร และจะโตต่ออย่างไร',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          TextStyle(fontSize: 11.5, color: palette.inkSubtle),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () => setState(() => _expanded = !_expanded),
                icon: Icon(
                  _expanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  size: 18,
                ),
                label: Text(_expanded ? 'ซ่อน' : 'แสดง'),
              ),
            ],
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: !_expanded
                ? const SizedBox(width: double.infinity, height: 0)
                : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const SizedBox(height: 14),
                Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: palette.surfaceSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: palette.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'ทำธุรกิจเกี่ยวกับอะไร?',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: palette.mintAccent,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  bio.whatTheyDo,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.55,
                    color: palette.inkPrimary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints box) {
              final wide = box.maxWidth >= 680;
              final strengthsBox = Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: palette.surfaceSoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: palette.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'จุดแข็ง & แหล่งรายได้หลัก',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: palette.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...bio.coreStrengths.map(
                      (String s) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Icon(
                              Icons.check_circle_rounded,
                              size: 15,
                              color: palette.mintAccent,
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                s,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  height: 1.45,
                                  color: palette.inkMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );

              final outlookBox = Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: palette.mintSoft.withValues(
                    alpha: palette.isDark ? 0.55 : 0.7,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: palette.mintAccent.withValues(alpha: 0.28),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Icon(
                          Icons.trending_up_rounded,
                          size: 16,
                          color: palette.mintAccent,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'แนวทาง & อนาคตธุรกิจ',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: palette.mintAccent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      bio.outlook,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.52,
                        color: palette.inkPrimary,
                      ),
                    ),
                  ],
                ),
              );

              if (wide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(flex: 6, child: strengthsBox),
                    const SizedBox(width: 12),
                    Expanded(flex: 5, child: outlookBox),
                  ],
                );
              }
              return Column(
                children: <Widget>[
                  strengthsBox,
                  const SizedBox(height: 10),
                  outlookBox,
                ],
              );
            },
          ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
