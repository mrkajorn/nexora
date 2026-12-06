import 'dart:convert';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import 'tv_chart_config.dart';

@JS('KairoTV.mount')
external void _tvMount(JSString containerId, JSString jsonStr);

@JS('KairoTV.update')
external void _tvUpdate(JSString containerId, JSString jsonStr);

@JS('KairoTV.unmount')
external void _tvUnmount(JSString containerId);

class KairoTradingViewChart extends StatefulWidget {
  const KairoTradingViewChart({
    super.key,
    required this.config,
  });

  final KairoTvChartConfig config;

  @override
  State<KairoTradingViewChart> createState() => _KairoTradingViewChartState();
}

class _KairoTradingViewChartState extends State<KairoTradingViewChart>
    with AutomaticKeepAliveClientMixin {
  static int _seq = 0;
  late final String _viewType;
  late final String _domId;
  bool _mounted = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _seq++;
    _domId = 'kairo-tv-$_seq';
    _viewType = 'kairo-tv-view-$_seq';

    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int viewId) {
      final div = web.document.createElement('div') as web.HTMLDivElement;
      div.id = _domId;
      div.style.width = '100%';
      div.style.height = '100%';
      div.style.minHeight = '320px';
      div.style.overflow = 'hidden';
      div.style.borderRadius = '12px';

      void mountNow() {
        if (!mounted) return;
        _tvMount(_domId.toJS, jsonEncode(widget.config.toJson()).toJS);
        _mounted = true;
      }

      WidgetsBinding.instance.addPostFrameCallback((_) {
        mountNow();
        // Re-sync after platform view settles in DOM
        Future<void>.delayed(const Duration(milliseconds: 80), () {
          if (mounted) {
            _tvUpdate(_domId.toJS, jsonEncode(widget.config.toJson()).toJS);
          }
        });
      });
      return div;
    });
  }

  @override
  void didUpdateWidget(covariant KairoTradingViewChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _tvUpdate(_domId.toJS, jsonEncode(widget.config.toJson()).toJS);
      });
    }
  }

  @override
  void dispose() {
    if (_mounted) {
      try {
        _tvUnmount(_domId.toJS);
      } catch (_) {}
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: HtmlElementView(viewType: _viewType),
    );
  }
}
