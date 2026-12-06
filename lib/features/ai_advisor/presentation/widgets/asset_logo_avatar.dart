import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/theme/kairo_colors.dart';
import '../../domain/entities/ai_market_insight.dart';

/// Renders official vector logos inside a 100% true smooth circle (`ClipOval`),
/// with zero octagonal clipping or harsh boxy borders.
class AssetLogoAvatar extends StatelessWidget {
  const AssetLogoAvatar({
    super.key,
    required this.insight,
    this.size = 44,
  });

  final AiMarketInsight insight;
  final double size;

  static bool get _canLoadNetworkLogo {
    final scheme = Uri.base.scheme;
    return scheme == 'http' || scheme == 'https';
  }

  static String _resolveLogoUrl(String logoid) {
    final safe = logoid.replaceAll(RegExp(r'[^a-zA-Z0-9/_-]'), '');
    if (Uri.base.host == 'localhost' || Uri.base.host == '127.0.0.1') {
      return Uri.base.resolve('/api/logo?id=${Uri.encodeComponent(safe)}').toString();
    }
    return 'https://s3-symbol-logo.tradingview.com/$safe--big.svg';
  }

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);

    // Dual true-circle overlapping flags for Forex pairs & Thai Gold 96.5%
    if (_canLoadNetworkLogo &&
        insight.baseLogoid != null &&
        insight.quoteLogoid != null &&
        insight.baseLogoid!.isNotEmpty &&
        insight.quoteLogoid!.isNotEmpty) {
      final subSize = size * 0.68;
      return SizedBox(
        width: size,
        height: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            Positioned(
              top: 0,
              left: 0,
              child: _SingleTrueCircleLogo(
                logoid: insight.baseLogoid!,
                fallbackText: insight.symbol.substring(0, 2),
                accentColor: insight.category.accentColor,
                size: subSize,
                borderColor: palette.surface,
              ),
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: _SingleTrueCircleLogo(
                logoid: insight.quoteLogoid!,
                fallbackText: insight.currency.substring(0, 2),
                accentColor: KairoColors.dimeMint,
                size: subSize * 0.88,
                borderColor: palette.surface,
              ),
            ),
          ],
        ),
      );
    }

    if (_canLoadNetworkLogo &&
        insight.logoid != null &&
        insight.logoid!.isNotEmpty) {
      return _SingleTrueCircleLogo(
        logoid: insight.logoid!,
        fallbackText: _cleanMonogram(insight.symbol),
        accentColor: insight.category.accentColor,
        size: size,
        borderColor: palette.border,
      );
    }

    return _TrueCircleMonogram(
      monogram: _cleanMonogram(insight.symbol),
      accentColor: insight.category.accentColor,
      icon: insight.category.icon,
      size: size,
    );
  }

  String _cleanMonogram(String sym) {
    final cleaned = sym.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    if (cleaned.length <= 3) return cleaned.toUpperCase();
    return cleaned.substring(0, 3).toUpperCase();
  }
}

class _SingleTrueCircleLogo extends StatelessWidget {
  const _SingleTrueCircleLogo({
    required this.logoid,
    required this.fallbackText,
    required this.accentColor,
    required this.size,
    required this.borderColor,
  });

  final String logoid;
  final String fallbackText;
  final Color accentColor;
  final double size;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final fallback = _TrueCircleMonogram(
      monogram: fallbackText,
      accentColor: accentColor,
      size: size,
    );

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          ClipOval(
            clipBehavior: Clip.antiAlias,
            child: ColoredBox(
              color: Colors.white,
              child: SvgPicture.network(
                AssetLogoAvatar._resolveLogoUrl(logoid),
                width: size,
                height: size,
                fit: BoxFit.cover,
                placeholderBuilder: (_) => fallback,
                errorBuilder: (_, __, ___) => fallback,
              ),
            ),
          ),
          // Smooth anti-aliased circular rim drawn cleanly on top (never octagonal!)
          IgnorePointer(
            child: CustomPaint(
              painter: _CircleRimPainter(color: borderColor),
            ),
          ),
        ],
      ),
    );
  }
}

class _CircleRimPainter extends CustomPainter {
  const _CircleRimPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 0.8;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..isAntiAlias = true
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _CircleRimPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _TrueCircleMonogram extends StatelessWidget {
  const _TrueCircleMonogram({
    required this.monogram,
    required this.accentColor,
    required this.size,
    this.icon,
  });

  final String monogram;
  final Color accentColor;
  final double size;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        color: accentColor,
        child: monogram.isNotEmpty
            ? Text(
                monogram,
                maxLines: 1,
                style: TextStyle(
                  fontFamily: 'JetBrains Mono',
                  fontSize: size * 0.28,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: -0.3,
                ),
              )
            : Icon(icon ?? Icons.auto_graph_rounded,
                color: Colors.white, size: size * 0.48),
      ),
    );
  }
}
