import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/components/mood_toast.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Shows a full-screen cropper for a user-picked cover image and returns the
/// path of a PNG cropped to the book-cover aspect ratio (2:3).
Future<String?> showCoverCropperPage(
  BuildContext context, {
  required String sourcePath,
}) {
  return Navigator.of(context, rootNavigator: true).push<String>(
    PageRouteBuilder<String>(
      fullscreenDialog: true,
      transitionDuration: const Duration(milliseconds: 120),
      reverseTransitionDuration: const Duration(milliseconds: 100),
      pageBuilder: (context, animation, secondaryAnimation) =>
          CoverCropperPage(sourcePath: sourcePath),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: animation.drive(CurveTween(curve: Curves.easeOut)),
          child: child,
        );
      },
    ),
  );
}

class CoverCropperPage extends StatefulWidget {
  const CoverCropperPage({
    required this.sourcePath,
    this.initialImage,
    super.key,
  });

  final String sourcePath;

  /// Test hook for widget tests. Image decoding uses real engine work that
  /// cannot be reliably completed inside Flutter's fake-async test zone when
  /// it is started by `initState`; tests can decode the fixture in `runAsync`
  /// first and pass the resulting image here.
  final ui.Image? initialImage;

  @override
  State<CoverCropperPage> createState() => _CoverCropperPageState();
}

class _CoverCropperPageState extends State<CoverCropperPage> {
  static const _outputWidth = 720;
  static const _outputHeight = 1080;
  static const _maximumZoomFactor = 6.0;

  ui.Image? _sourceImage;
  var _ownsSourceImage = false;
  var _loadFailed = false;

  Size? _cropSize;
  Size? _pendingCropSize;
  var _transformReady = false;
  var _scale = 1.0;
  var _minimumScale = 1.0;
  var _maximumScale = 1.0;
  var _offset = Offset.zero;

  final _activePointers = <int, Offset>{};
  var _startScale = 1.0;
  var _startDistance = 1.0;
  var _startOffset = Offset.zero;
  var _startFocalPoint = Offset.zero;
  var _savingCrop = false;

  @override
  void initState() {
    super.initState();
    _sourceImage = widget.initialImage;
    if (_sourceImage == null) {
      _loadImage();
    }
  }

  @override
  void dispose() {
    if (_ownsSourceImage) {
      _sourceImage?.dispose();
    }
    super.dispose();
  }

  Future<void> _loadImage() async {
    try {
      final bytes = await File(widget.sourcePath).readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      if (!mounted) {
        frame.image.dispose();
        return;
      }
      setState(() {
        _sourceImage = frame.image;
        _ownsSourceImage = true;
        _loadFailed = false;
      });
      final cropSize = _cropSize;
      if (cropSize != null) {
        _scheduleTransformReset(cropSize);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loadFailed = true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.moodTokens;

    return Scaffold(
      backgroundColor: tokens.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.cropCoverTitle,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontFamily: 'Lora',
                        fontSize: 21,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: MoodLayoutTokens.minTapTarget,
                    height: MoodLayoutTokens.minTapTarget,
                    child: IconButton(
                      key: const Key('cover-crop-cancel'),
                      onPressed: _savingCrop
                          ? null
                          : () => Navigator.of(context).pop(),
                      tooltip: l10n.cancelButton,
                      padding: EdgeInsets.zero,
                      icon: Icon(
                        LucideIcons.x,
                        size: 20,
                        color: tokens.textPrimary,
                      ),
                      style: IconButton.styleFrom(
                        backgroundColor: tokens.textPrimary.withValues(
                          alpha: 0.06,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                l10n.cropCoverHint,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: tokens.textSecondary),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final cropSize = _cropSizeFor(constraints);
                    if (_sourceImage != null) {
                      _scheduleTransformReset(cropSize);
                    }
                    return Center(
                      child: SizedBox(
                        width: cropSize.width,
                        height: cropSize.height,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: tokens.surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: tokens.active, width: 2),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: _buildCropSurface(context, tokens, cropSize),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('cover-crop-back'),
                      onPressed: _savingCrop
                          ? null
                          : () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: tokens.textPrimary,
                        side: BorderSide(color: tokens.border),
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(l10n.cancelButton),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      key: const Key('cover-crop-apply'),
                      onPressed: _transformReady && !_savingCrop
                          ? _applyCrop
                          : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: tokens.bookAction,
                        foregroundColor: tokens.onAction,
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: _savingCrop
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: tokens.onAction,
                              ),
                            )
                          : Text(l10n.cropCoverApplyButton),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Size _cropSizeFor(BoxConstraints constraints) {
    final width = math.min(
      math.min(constraints.maxWidth, 360.0),
      math.max(120.0, (constraints.maxHeight - 8) * 2 / 3),
    );
    return Size(width, width * 1.5);
  }

  Widget _buildCropSurface(
    BuildContext context,
    MoodThemeTokens tokens,
    Size cropSize,
  ) {
    final image = _sourceImage;
    if (_loadFailed) {
      return Center(
        child: Icon(
          LucideIcons.imageOff,
          color: tokens.textSecondary,
          size: 32,
        ),
      );
    }
    if (image == null) {
      return Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: tokens.active,
          ),
        ),
      );
    }

    return Listener(
      key: const Key('cover-crop-viewport'),
      behavior: HitTestBehavior.opaque,
      onPointerDown: _handlePointerDown,
      onPointerMove: _handlePointerMove,
      onPointerUp: _handlePointerEnd,
      onPointerCancel: _handlePointerEnd,
      child: CustomPaint(
        size: cropSize,
        painter: _CoverCropImagePainter(
          image: image,
          scale: _scale,
          offset: _offset,
        ),
        foregroundPainter: _CoverCropGridPainter(
          color: tokens.onAction.withValues(alpha: 0.46),
        ),
      ),
    );
  }

  void _scheduleTransformReset(Size cropSize) {
    if (_transformReady && _cropSize == cropSize) {
      return;
    }
    if (_pendingCropSize == cropSize) {
      return;
    }
    _pendingCropSize = cropSize;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _pendingCropSize != cropSize) {
        return;
      }
      if (_sourceImage == null) {
        _pendingCropSize = null;
        return;
      }
      _resetTransform(cropSize);
    });
  }

  void _resetTransform(Size cropSize) {
    final image = _sourceImage;
    if (image == null) {
      return;
    }
    final coverScale = math.max(
      cropSize.width / image.width,
      cropSize.height / image.height,
    );
    setState(() {
      _cropSize = cropSize;
      _pendingCropSize = null;
      _minimumScale = coverScale;
      _maximumScale = coverScale * _maximumZoomFactor;
      _scale = coverScale;
      _offset = Offset(
        (cropSize.width - image.width * coverScale) / 2,
        (cropSize.height - image.height * coverScale) / 2,
      );
      _transformReady = true;
    });
  }

  void _handlePointerDown(PointerEvent event) {
    if (!_transformReady) {
      return;
    }
    _activePointers[event.pointer] = event.localPosition;
    _rebaselineGesture();
  }

  void _handlePointerMove(PointerEvent event) {
    final cropSize = _cropSize;
    if (!_activePointers.containsKey(event.pointer) || cropSize == null) {
      return;
    }
    _activePointers[event.pointer] = event.localPosition;
    final positions = _activePointers.values.toList(growable: false);
    if (positions.length == 1) {
      _updateTransform(
        scaleFactor: 1,
        focalPoint: positions.single,
        cropSize: cropSize,
      );
      return;
    }

    final first = positions.first;
    final second = positions[1];
    final distance = (second - first).distance;
    if (distance <= 0 || _startDistance <= 0) {
      return;
    }
    _updateTransform(
      scaleFactor: distance / _startDistance,
      focalPoint: (first + second) / 2,
      cropSize: cropSize,
    );
  }

  void _handlePointerEnd(PointerEvent event) {
    if (_activePointers.remove(event.pointer) == null) {
      return;
    }
    if (_activePointers.isNotEmpty) {
      // Re-anchor the remaining finger(s) at the current transform. Without
      // this the image jumps when one finger is lifted after a pinch.
      _rebaselineGesture();
    }
  }

  void _rebaselineGesture() {
    final positions = _activePointers.values.toList(growable: false);
    if (positions.isEmpty) {
      return;
    }
    _startScale = _scale;
    _startOffset = _offset;
    if (positions.length == 1) {
      _startFocalPoint = positions.single;
      _startDistance = 1;
    } else {
      final first = positions.first;
      final second = positions[1];
      _startFocalPoint = (first + second) / 2;
      _startDistance = math.max((second - first).distance, 1);
    }
  }

  void _updateTransform({
    required double scaleFactor,
    required Offset focalPoint,
    required Size cropSize,
  }) {
    final image = _sourceImage;
    if (!_transformReady || image == null || _startScale <= 0) {
      return;
    }

    final nextScale = (_startScale * scaleFactor)
        .clamp(_minimumScale, _maximumScale)
        .toDouble();
    final zoomRatio = nextScale / _startScale;
    final scaledAroundFocal =
        _startFocalPoint - (_startFocalPoint - _startOffset) * zoomRatio;
    final panDelta = focalPoint - _startFocalPoint;
    final nextOffset = _constrainOffset(
      scaledAroundFocal + panDelta,
      nextScale,
      cropSize,
      image,
    );

    if (nextScale == _scale && nextOffset == _offset) {
      return;
    }
    setState(() {
      _scale = nextScale;
      _offset = nextOffset;
    });
  }

  Offset _constrainOffset(
    Offset offset,
    double scale,
    Size cropSize,
    ui.Image image,
  ) {
    final scaledWidth = image.width * scale;
    final scaledHeight = image.height * scale;
    final minimumX = math.min(0.0, cropSize.width - scaledWidth);
    final minimumY = math.min(0.0, cropSize.height - scaledHeight);
    return Offset(
      offset.dx.clamp(minimumX, 0.0).toDouble(),
      offset.dy.clamp(minimumY, 0.0).toDouble(),
    );
  }

  Rect _visibleSourceRect(Size cropSize) {
    final image = _sourceImage!;
    final left = (-_offset.dx / _scale)
        .clamp(0.0, image.width.toDouble())
        .toDouble();
    final top = (-_offset.dy / _scale)
        .clamp(0.0, image.height.toDouble())
        .toDouble();
    final width = math.min(cropSize.width / _scale, image.width - left);
    final height = math.min(cropSize.height / _scale, image.height - top);
    return Rect.fromLTWH(left, top, width, height);
  }

  Future<void> _applyCrop() async {
    final cropSize = _cropSize;
    if (_sourceImage == null || cropSize == null) {
      return;
    }
    setState(() => _savingCrop = true);
    try {
      final outputPath = await _writeCroppedCover(cropSize);
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(outputPath);
    } catch (_) {
      if (mounted) {
        MoodToast.show(
          context,
          AppLocalizations.of(context).cropCoverErrorToast,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _savingCrop = false);
      }
    }
  }

  Future<String> _writeCroppedCover(Size cropSize) async {
    final image = _sourceImage!;
    final sourceRect = _visibleSourceRect(cropSize);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final outputRect = Rect.fromLTWH(
      0,
      0,
      _outputWidth.toDouble(),
      _outputHeight.toDouble(),
    );
    canvas.drawImageRect(
      image,
      sourceRect,
      outputRect,
      Paint()..filterQuality = FilterQuality.high,
    );
    final picture = recorder.endRecording();
    try {
      final cropped = await picture.toImage(_outputWidth, _outputHeight);
      try {
        final data = await cropped.toByteData(format: ui.ImageByteFormat.png);
        if (data == null) {
          throw StateError('Unable to encode cropped cover');
        }
        final directory = await getTemporaryDirectory();
        final output = File(
          p.join(
            directory.path,
            'cover_crop_${DateTime.now().toUtc().millisecondsSinceEpoch}.png',
          ),
        );
        await output.writeAsBytes(data.buffer.asUint8List(), flush: true);
        return output.path;
      } finally {
        cropped.dispose();
      }
    } finally {
      picture.dispose();
    }
  }
}

class _CoverCropImagePainter extends CustomPainter {
  const _CoverCropImagePainter({
    required this.image,
    required this.scale,
    required this.offset,
  });

  final ui.Image image;
  final double scale;
  final Offset offset;

  @override
  void paint(Canvas canvas, Size size) {
    final sourceRect = Rect.fromLTWH(
      -offset.dx / scale,
      -offset.dy / scale,
      size.width / scale,
      size.height / scale,
    );
    canvas.drawImageRect(
      image,
      sourceRect,
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(_CoverCropImagePainter oldDelegate) {
    return oldDelegate.image != image ||
        oldDelegate.scale != scale ||
        oldDelegate.offset != offset;
  }
}

class _CoverCropGridPainter extends CustomPainter {
  const _CoverCropGridPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var index = 1; index < 3; index++) {
      final x = size.width * index / 3;
      final y = size.height * index / 3;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_CoverCropGridPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
