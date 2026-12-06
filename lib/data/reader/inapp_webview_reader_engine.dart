// Serving approach: the reader HTML/JS, foliate-js modules, bundled fonts and
// the book file itself are served to the WebView over the custom scheme
// `moodreader://app/...` via `onLoadResourceWithCustomScheme`, which the plugin
// implements on both Android (inside shouldInterceptRequest) and iOS
// (WKURLSchemeHandler). A non-file origin is required because ES modules are
// blocked on file:// URLs (CORS, null origin), and a custom scheme avoids
// both cleartext traffic flags and running a localhost server. Book bytes are
// read once into memory on first request (books are local files of a few MB),
// so large books never travel the async JS bridge as base64 strings and the
// UI is not blocked by chunk transfers.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:mood/application/reader/reader_engine.dart';
import 'package:mood/domain/entities/reader_settings.dart';
import 'package:mood/presentation/theme/reader_theme_tokens.dart';

class InAppWebViewReaderEngine implements ReaderEngineController {
  InAppWebViewReaderEngine();

  // Android WebView cannot fetch()/load ES modules from custom schemes, so
  // there the same virtual origin is served over https via
  // shouldInterceptRequest; iOS keeps the WKURLSchemeHandler custom scheme.
  static const _androidHost = 'moodreader.local';
  static final origin = Platform.isAndroid
      ? 'https://$_androidHost'
      : 'moodreader://app';

  final _relocations = StreamController<ReaderRelocateEvent>.broadcast();
  final _readyEvents = StreamController<ReaderReadyEvent>.broadcast();
  final _errors = StreamController<ReaderEngineException>.broadcast();
  final _centerTaps = StreamController<void>.broadcast();
  final _selections = StreamController<ReaderSelection?>.broadcast();
  final _highlightTaps = StreamController<String>.broadcast();
  final _searchResults = StreamController<ReaderSearchResultBatch>.broadcast();
  final _searchDone = StreamController<ReaderSearchDone>.broadcast();

  InAppWebViewController? _controller;
  bool _bridgeReady = false;
  String? _pendingOpenCfi;
  String? _bookPath;
  List<int>? _bookBytes;
  ReaderSettings? _settings;
  ReaderThemeTokens? _theme;
  List<ReaderHighlight> _highlights = const [];
  bool _openRequested = false;
  bool _disposed = false;
  DateTime? _openStartedAt;

  @override
  Stream<ReaderRelocateEvent> get relocations => _relocations.stream;

  @override
  Stream<ReaderReadyEvent> get readyEvents => _readyEvents.stream;

  @override
  Stream<ReaderEngineException> get errors => _errors.stream;

  @override
  Stream<void> get centerTaps => _centerTaps.stream;

  @override
  Stream<ReaderSelection?> get selections => _selections.stream;

  @override
  Stream<String> get highlightTaps => _highlightTaps.stream;

  @override
  Stream<ReaderSearchResultBatch> get searchResults => _searchResults.stream;

  @override
  Stream<ReaderSearchDone> get searchDoneEvents => _searchDone.stream;

  @override
  Future<void> openBook(
    ReaderBookSource source, {
    String? initialCfi,
    required ReaderSettings settings,
    required ReaderThemeTokens theme,
  }) async {
    final validationError = await _validateBookFile(source.filePath);
    if (validationError != null) {
      if (!_errors.isClosed) {
        _errors.add(ReaderEngineException(validationError));
      }
      return;
    }
    _bookPath = source.filePath;
    _bookBytes = null;
    _pendingOpenCfi = initialCfi;
    _settings = settings;
    _theme = theme;
    _openRequested = true;
    await _flushOpen();
  }

  Future<void> _flushOpen() async {
    final controller = _controller;
    if (!_bridgeReady || controller == null || !_openRequested || _disposed) {
      return;
    }
    _openRequested = false;
    final settings = _settings ?? ReaderSettings.initial;
    final theme = _theme ?? ReaderThemeTokens.light;
    await _applyWebViewScrollSettings(settings);
    await _evaluate(
      'window.moodReader && window.moodReader.setStyle'
      '(${jsonEncode(_styleConfig(settings, theme))})',
    );
    final cfi = _pendingOpenCfi;
    _openStartedAt = DateTime.now();
    await _evaluate(
      'window.moodReader && window.moodReader.open('
      '${jsonEncode(<String, Object?>{'cfi': cfi})})',
    );
    // Bookmark streams often emit before the module bridge is ready. The last
    // highlight set is therefore cached in Dart and replayed after open rather
    // than relying on a JS call that optional-chaining could have dropped.
    await _flushHighlights();
  }

  Map<String, Object?> _styleConfig(
    ReaderSettings settings,
    ReaderThemeTokens theme,
  ) {
    return <String, Object?>{
      'fontSize': settings.fontSize,
      'fontFamily': settings.fontFamily.name,
      'lineHeight': settings.lineHeight.value,
      'themeKind': settings.themeKind.name,
      'readingMode': settings.readingMode.name,
      'background': _hexColor(theme.background),
      'text': _hexColor(theme.textPrimary),
      'primary': _hexColor(theme.primary),
    };
  }

  static String _hexColor(Color color) {
    final r = (color.r * 255).round().toRadixString(16).padLeft(2, '0');
    final g = (color.g * 255).round().toRadixString(16).padLeft(2, '0');
    final b = (color.b * 255).round().toRadixString(16).padLeft(2, '0');
    return '#$r$g$b'.toUpperCase();
  }

  InAppWebViewSettings _webViewSettings(ReaderReadingMode readingMode) {
    // The plugin implements disabled scrolling by rewriting or consuming the
    // native move events before they reach the DOM. That is harmless in the
    // paginated mode (where foliate owns horizontal paging), but it would make
    // foliate's inner scrolled container impossible to move. Keep the outer
    // WebView locked only for page mode; the document itself is viewport-sized
    // in both modes, so enabling these flags for scroll mode does not make the
    // outer page scroll instead of the reader container.
    final lockOuterScroll = readingMode == ReaderReadingMode.pages;
    return InAppWebViewSettings(
      resourceCustomSchemes: const ['moodreader'],
      useShouldInterceptRequest: Platform.isAndroid,
      transparentBackground: true,
      disableVerticalScroll: lockOuterScroll,
      disableHorizontalScroll: lockOuterScroll,
      supportZoom: false,
      isInspectable: kDebugMode,
      javaScriptEnabled: true,
      domStorageEnabled: false,
      // All reader resources are local and are served through
      // shouldInterceptRequest. Blocking network loads also keeps the
      // release WebView independent of the INTERNET permission: Android
      // otherwise throws while applying the plugin default
      // blockNetworkLoads=false, leaving the EPUB surface blank.
      blockNetworkLoads: true,
      // The reader draws its own selection pill in Flutter. Android's
      // native floating action mode would otherwise cover that pill;
      // disabling the WebView context menu keeps the DOM selection itself
      // (and therefore selectionchange/CFI reporting) intact while
      // suppressing the system Copy/Share toolbar.
      disableContextMenu: true,
      disabledActionModeMenuItems:
          ActionModeMenuItem.MENU_ITEM_SHARE |
          ActionModeMenuItem.MENU_ITEM_WEB_SEARCH |
          ActionModeMenuItem.MENU_ITEM_PROCESS_TEXT,
    );
  }

  Future<void> _applyWebViewScrollSettings(ReaderSettings settings) async {
    try {
      await _controller?.setSettings(
        settings: _webViewSettings(settings.readingMode),
      );
    } catch (_) {
      // Older platform implementations may not support updating every setting
      // dynamically. The JS flow attribute is still applied; Android release
      // builds use the current implementation where this is supported.
    }
  }

  Future<void> _evaluate(String source) async {
    try {
      await _controller?.evaluateJavascript(source: source);
    } catch (_) {
      // webview not ready yet or already gone
    }
  }

  @override
  Future<void> applySettings(
    ReaderSettings settings,
    ReaderThemeTokens theme,
  ) async {
    _settings = settings;
    _theme = theme;
    await _applyWebViewScrollSettings(settings);
    if (_bridgeReady) {
      await _evaluate(
        'window.moodReader && window.moodReader.setStyle'
        '(${jsonEncode(_styleConfig(settings, theme))})',
      );
    }
  }

  @override
  Future<void> next() => _evaluate('window.moodReader?.next()');

  @override
  Future<void> prev() => _evaluate('window.moodReader?.prev()');

  @override
  Future<void> goToCfi(String cfi) =>
      _evaluate('window.moodReader?.goToCfi(${jsonEncode(cfi)})');

  @override
  Future<void> goToHref(String href) =>
      _evaluate('window.moodReader?.goToHref(${jsonEncode(href)})');

  @override
  Future<void> goToFraction(double fraction) =>
      _evaluate('window.moodReader?.goToFraction($fraction)');

  @override
  Future<void> setHighlights(List<ReaderHighlight> highlights) {
    _highlights = List.of(highlights);
    return _flushHighlights();
  }

  Future<void> _flushHighlights() async {
    if (!_bridgeReady || _disposed) {
      return;
    }
    final payload = jsonEncode([
      for (final highlight in _highlights)
        <String, Object?>{
          'id': highlight.id,
          'cfi': highlight.cfi,
          'color': highlight.color,
        },
    ]);
    await _evaluate('window.moodReader?.setHighlights($payload)');
  }

  @override
  Future<void> clearSelection() =>
      _evaluate('window.moodReader?.clearSelection()');

  void _onWebViewCreated(InAppWebViewController controller) {
    _controller = controller;
    controller.addJavaScriptHandler(
      handlerName: 'bridgeReady',
      callback: (args) {
        _bridgeReady = true;
        unawaited(_flushHighlights());
        unawaited(_flushOpen());
      },
    );
    controller.addJavaScriptHandler(
      handlerName: 'ready',
      callback: (args) {
        final payload = _payload(args);
        if (payload == null) {
          return;
        }
        final toc = <ReaderTocItem>[];
        final rawToc = payload['toc'];
        if (rawToc is List) {
          for (final item in rawToc) {
            if (item is Map) {
              toc.add(
                ReaderTocItem(
                  label: item['label']?.toString() ?? '',
                  href: item['href']?.toString() ?? '',
                  depth: _intValue(item['depth']),
                  id: _nullableIntValue(item['id']),
                ),
              );
            }
          }
        }
        final openStartedAt = _openStartedAt;
        if (openStartedAt != null) {
          final timing = payload['timing'];
          final timingSuffix = timing is Map
              ? ' fetchMs=${_intValue(timing['fetchMs'])}'
                    ' bookOpenMs=${_intValue(timing['bookOpenMs'])}'
                    ' firstRenderMs=${_intValue(timing['firstRenderMs'])}'
                    ' jsTotalMs=${_intValue(timing['totalMs'])}'
                    ' bytes=${_intValue(timing['bytes'])}'
              : '';
          debugPrint(
            'MoodReaderTiming readyMs='
            '${DateTime.now().difference(openStartedAt).inMilliseconds} '
            'sections=${_intValue(payload['sectionCount'])}$timingSuffix',
          );
          _openStartedAt = null;
        }
        _readyEvents.add(
          ReaderReadyEvent(
            title: payload['title']?.toString() ?? '',
            author: payload['author']?.toString() ?? '',
            sectionCount: _intValue(payload['sectionCount']),
            toc: toc,
          ),
        );
      },
    );
    controller.addJavaScriptHandler(
      handlerName: 'relocate',
      callback: (args) {
        final payload = _payload(args);
        if (payload == null) {
          return;
        }
        _relocations.add(
          ReaderRelocateEvent(
            cfi: payload['cfi']?.toString() ?? '',
            fraction: _doubleValue(payload['fraction']),
            chapterIndex: _intValue(payload['chapterIndex']),
            chapterCount: _intValue(payload['chapterCount']),
            chapterTitle: payload['chapterTitle']?.toString() ?? '',
            tocItemId: _nullableIntValue(payload['tocItemId']),
            page: _intValue(payload['page']),
            totalPages: _intValue(payload['totalPages']),
            chapterPage: _nullableIntValue(payload['chapterPage']),
            chapterTotalPages: _nullableIntValue(payload['chapterTotalPages']),
          ),
        );
      },
    );
    controller.addJavaScriptHandler(
      handlerName: 'error',
      callback: (args) {
        final payload = _payload(args);
        _errors.add(
          ReaderEngineException(payload?['message']?.toString() ?? 'error'),
        );
      },
    );
    controller.addJavaScriptHandler(
      handlerName: 'tapCenter',
      callback: (args) {
        _centerTaps.add(null);
      },
    );
    controller.addJavaScriptHandler(
      handlerName: 'selection',
      callback: (args) {
        final payload = _payload(args);
        if (payload == null) {
          return;
        }
        final cfi = payload['cfi']?.toString() ?? '';
        final text = payload['text']?.toString() ?? '';
        if (cfi.isEmpty || text.isEmpty) {
          return;
        }
        _selections.add(
          ReaderSelection(
            cfi: cfi,
            text: text,
            chapterIndex: _intValue(payload['chapterIndex']),
            chapterTitle: payload['chapterTitle']?.toString(),
            tocItemId: _nullableIntValue(payload['tocItemId']),
            rect: _selectionRectValue(payload['rect']),
          ),
        );
      },
    );
    controller.addJavaScriptHandler(
      handlerName: 'selectionCleared',
      callback: (args) {
        _selections.add(null);
      },
    );
    controller.addJavaScriptHandler(
      handlerName: 'highlightTap',
      callback: (args) {
        final payload = _payload(args);
        final id = payload?['id']?.toString() ?? '';
        if (id.isNotEmpty) {
          _highlightTaps.add(id);
        }
      },
    );
    controller.addJavaScriptHandler(
      handlerName: 'searchResult',
      callback: (args) {
        final payload = _payload(args);
        if (payload == null) {
          return;
        }
        final items = <ReaderSearchItem>[];
        final rawItems = payload['items'];
        if (rawItems is List) {
          for (final item in rawItems) {
            if (item is Map) {
              items.add(
                ReaderSearchItem(
                  cfi: item['cfi']?.toString() ?? '',
                  pre: item['pre']?.toString() ?? '',
                  match: item['match']?.toString() ?? '',
                  post: item['post']?.toString() ?? '',
                ),
              );
            }
          }
        }
        if (items.isNotEmpty) {
          _searchResults.add(
            ReaderSearchResultBatch(
              sectionIndex: _intValue(payload['sectionIndex']),
              chapterTitle: payload['chapterTitle']?.toString() ?? '',
              items: items,
            ),
          );
        }
      },
    );
    controller.addJavaScriptHandler(
      handlerName: 'searchDone',
      callback: (args) {
        final payload = _payload(args);
        _searchDone.add(
          ReaderSearchDone(
            count: _intValue(payload?['count']),
            capped: payload?['capped'] == true,
          ),
        );
      },
    );
  }

  @override
  Future<void> startSearch(String query) async {
    await _evaluate(
      'window.moodReader && window.moodReader.search(${jsonEncode(query)})',
    );
  }

  @override
  Future<void> cancelSearch() async {
    await _evaluate('window.moodReader && window.moodReader.cancelSearch()');
  }

  @override
  Future<void> goToSearchResult(String cfi) async {
    await _evaluate(
      'window.moodReader && window.moodReader.goToSearchResult(${jsonEncode(cfi)})',
    );
  }

  @override
  Future<void> clearSearchHighlight() async {
    await _evaluate(
      'window.moodReader && window.moodReader.clearSearchHighlight()',
    );
  }

  Map<dynamic, dynamic>? _payload(List<dynamic> args) {
    if (args.isEmpty) {
      return null;
    }
    final first = args.first;
    return first is Map ? first : null;
  }

  int _intValue(Object? value) {
    if (value is int) {
      return value;
    }
    if (value is double) {
      return value.round();
    }
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  int? _nullableIntValue(Object? value) {
    if (value == null) {
      return null;
    }
    return _intValue(value);
  }

  ReaderSelectionRect? _selectionRectValue(Object? value) {
    if (value is! Map) {
      return null;
    }
    double? number(Object? raw) {
      if (raw is num && raw.isFinite) {
        return raw.toDouble();
      }
      return double.tryParse(raw?.toString() ?? '');
    }

    final left = number(value['left']);
    final top = number(value['top']);
    final right = number(value['right']);
    final bottom = number(value['bottom']);
    if (left == null || top == null || right == null || bottom == null) {
      return null;
    }
    if (right <= left || bottom <= top) {
      return null;
    }
    return ReaderSelectionRect(
      left: left,
      top: top,
      right: right,
      bottom: bottom,
    );
  }

  double _doubleValue(Object? value) {
    if (value is double) {
      return value;
    }
    if (value is int) {
      return value.toDouble();
    }
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  Future<CustomSchemeResponse?> _onCustomScheme(
    WebResourceRequest request,
  ) async {
    final resource = await _resolveResource(request);
    if (resource == null) {
      return null;
    }
    final (contentType, bytes) = resource;
    return CustomSchemeResponse(
      contentType: contentType,
      data: bytes is Uint8List ? bytes : Uint8List.fromList(bytes),
    );
  }

  Future<WebResourceResponse?> _onInterceptRequest(
    WebResourceRequest request,
  ) async {
    final resource = await _resolveResource(request);
    if (resource == null) {
      return null;
    }
    final (contentType, bytes) = resource;
    return WebResourceResponse(
      contentType: contentType,
      contentEncoding: 'utf-8',
      statusCode: 200,
      reasonPhrase: 'OK',
      headers: const {'Access-Control-Allow-Origin': '*'},
      data: bytes is Uint8List ? bytes : Uint8List.fromList(bytes),
    );
  }

  Future<(String, List<int>)?> _resolveResource(
    WebResourceRequest request,
  ) async {
    final url = request.url;
    final isVirtualHost = url.scheme == 'https' && url.host == _androidHost;
    if (url.scheme != 'moodreader' && !isVirtualHost) {
      return null;
    }
    final path = url.path.isEmpty ? '/reader.html' : url.path;
    try {
      if (path == '/book') {
        final bytes = await _readBookBytes();
        if (bytes == null) {
          return null;
        }
        return ('application/epub+zip', bytes);
      }
      final assetKey = _assetKey(path);
      if (assetKey == null) {
        return null;
      }
      final data = await rootBundle.load(assetKey);
      return (_contentType(path), data.buffer.asUint8List());
    } catch (_) {
      return null;
    }
  }

  Future<String?> _validateBookFile(String path) async {
    try {
      final file = File(path);
      if (!await file.exists()) {
        return 'EPUB file is missing: $path';
      }
      final length = await file.length();
      if (length <= 0) {
        return 'EPUB file is empty (0 bytes): $path';
      }
      final header = await file
          .openRead(0, 4)
          .expand((chunk) => chunk)
          .toList();
      if (header.length < 2 || header[0] != 0x50 || header[1] != 0x4B) {
        final hex = header
            .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
            .join(' ');
        return 'EPUB file has an invalid ZIP signature '
            '($length bytes, header: $hex): $path';
      }
    } catch (error) {
      return 'EPUB file validation failed for $path: $error';
    }
    return null;
  }

  Future<List<int>?> _readBookBytes() async {
    final cached = _bookBytes;
    if (cached != null) {
      return cached;
    }
    final path = _bookPath;
    if (path == null) {
      return null;
    }
    try {
      final watch = Stopwatch()..start();
      final bytes = await File(path).readAsBytes();
      debugPrint(
        'MoodReaderTiming readBookBytesMs=${watch.elapsedMilliseconds} '
        'bytes=${bytes.length}',
      );
      _bookBytes = bytes;
      return bytes;
    } catch (error) {
      if (!_errors.isClosed) {
        _errors.add(ReaderEngineException('EPUB file read failed: $error'));
      }
      return null;
    }
  }

  String? _assetKey(String path) {
    if (path == '/' || path == '/reader.html') {
      return 'assets/reader/reader.html';
    }
    if (path == '/reader_bridge.js') {
      return 'assets/reader/reader_bridge.js';
    }
    if (path.startsWith('/foliate/')) {
      return 'assets/reader$path';
    }
    if (path.startsWith('/fonts/')) {
      return 'assets$path';
    }
    return null;
  }

  String _contentType(String path) {
    if (path.endsWith('.html')) {
      return 'text/html';
    }
    if (path.endsWith('.js')) {
      return 'application/javascript';
    }
    if (path.endsWith('.ttf')) {
      return 'font/ttf';
    }
    if (path.endsWith('.css')) {
      return 'text/css';
    }
    return 'application/octet-stream';
  }

  @override
  Widget buildView(BuildContext context) {
    return InAppWebView(
      initialUrlRequest: URLRequest(url: WebUri('$origin/reader.html')),
      initialSettings: _webViewSettings(ReaderReadingMode.pages),
      onWebViewCreated: _onWebViewCreated,
      onLoadResourceWithCustomScheme: (controller, request) =>
          _onCustomScheme(request),
      shouldInterceptRequest: (controller, request) =>
          _onInterceptRequest(request),
      onLoadStop: (controller, url) {
        // safety net: module scripts have executed by the load event, so if
        // the bridgeReady handler was missed the open can still be flushed
        _bridgeReady = true;
        unawaited(_flushOpen());
      },
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _controller = null;
    unawaited(_relocations.close());
    unawaited(_readyEvents.close());
    unawaited(_errors.close());
    unawaited(_centerTaps.close());
    unawaited(_selections.close());
    unawaited(_highlightTaps.close());
  }
}
