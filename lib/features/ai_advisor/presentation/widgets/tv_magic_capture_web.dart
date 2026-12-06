import 'dart:convert';
import 'dart:js_interop';

@JS('KairoTV.captureMagic')
external JSString _captureMagicJs(JSString assetId, JSString jsonMeta);

@JS('KairoTV.downloadDataUrl')
external void _downloadDataUrlJs(JSString dataUrl, JSString filename);

String captureTradingViewMagicPng(String assetId, Map<String, dynamic> meta) {
  try {
    return _captureMagicJs(assetId.toJS, jsonEncode(meta).toJS).toDart;
  } catch (_) {
    return '';
  }
}

void downloadMagicPng(String dataUrl, String filename) {
  try {
    _downloadDataUrlJs(dataUrl.toJS, filename.toJS);
  } catch (_) {}
}
