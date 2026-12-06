import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_localizations.dart';

/// Opens a circular crop editor and returns the cropped PNG bytes.
Future<Uint8List?> showPhotoCropDialog(
  BuildContext context,
  Uint8List bytes,
) async {
  final image = await decodeImageFromList(bytes);
  if (!context.mounted) return null;

  return showDialog<Uint8List>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _PhotoCropDialog(image: image),
  );
}

class _PhotoCropDialog extends StatefulWidget {
  final ui.Image image;

  const _PhotoCropDialog({required this.image});

  @override
  State<_PhotoCropDialog> createState() => _PhotoCropDialogState();
}

class _PhotoCropDialogState extends State<_PhotoCropDialog> {
  static const _minScale = 1.0;
  static const _maxScale = 4.0;

  double _cropSize = 280;
  double _scale = 1;
  Offset _offset = Offset.zero;
  bool _saving = false;

  double _startScale = 1;
  Offset _startOffset = Offset.zero;
  Offset _startFocal = Offset.zero;

  double get _baseScale =>
      math.max(_cropSize / widget.image.width, _cropSize / widget.image.height);

  Size _scaledSize(double scale) {
    final total = _baseScale * scale;
    return Size(widget.image.width * total, widget.image.height * total);
  }

  Offset _imageTopLeft(double scale, Offset offset) {
    final scaled = _scaledSize(scale);
    return Offset(
      (_cropSize - scaled.width) / 2 + offset.dx,
      (_cropSize - scaled.height) / 2 + offset.dy,
    );
  }

  /// Keeps the image covering the crop square, so panning never reveals a gap.
  Offset _clampOffset(Offset offset, double scale) {
    final scaled = _scaledSize(scale);
    final maxX = math.max(0.0, (scaled.width - _cropSize) / 2);
    final maxY = math.max(0.0, (scaled.height - _cropSize) / 2);
    return Offset(offset.dx.clamp(-maxX, maxX), offset.dy.clamp(-maxY, maxY));
  }

  void _zoomTo(double scale, {Offset? focal}) {
    final nextScale = scale.clamp(_minScale, _maxScale);
    final startTopLeft = _imageTopLeft(_scale, _offset);
    final total = _baseScale * _scale;
    final center = focal ?? Offset(_cropSize / 2, _cropSize / 2);
    final imagePoint = (center - startTopLeft) / total;
    final nextTotal = _baseScale * nextScale;
    final nextTopLeft = center - imagePoint * nextTotal;
    final nextOffset = Offset(
      nextTopLeft.dx - (_cropSize - widget.image.width * nextTotal) / 2,
      nextTopLeft.dy - (_cropSize - widget.image.height * nextTotal) / 2,
    );
    setState(() {
      _scale = nextScale;
      _offset = _clampOffset(nextOffset, nextScale);
    });
  }

  void _onScaleStart(ScaleStartDetails details) {
    _startScale = _scale;
    _startOffset = _offset;
    _startFocal = details.localFocalPoint;
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    final nextScale = (_startScale * details.scale).clamp(_minScale, _maxScale);
    final startTopLeft = _imageTopLeft(_startScale, _startOffset);
    final total = _baseScale * _startScale;
    final imagePoint = (_startFocal - startTopLeft) / total;
    final nextTotal = _baseScale * nextScale;
    final nextTopLeft = details.localFocalPoint - imagePoint * nextTotal;
    final nextOffset = Offset(
      nextTopLeft.dx - (_cropSize - widget.image.width * nextTotal) / 2,
      nextTopLeft.dy - (_cropSize - widget.image.height * nextTotal) / 2,
    );
    setState(() {
      _scale = nextScale;
      _offset = _clampOffset(nextOffset, nextScale);
    });
  }

  void _onPointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || _saving) return;
    final delta = -event.scrollDelta.dy / 600;
    _zoomTo(_scale + delta, focal: event.localPosition);
  }

  Future<void> _usePhoto() async {
    if (_saving) return;
    setState(() => _saving = true);

    final navigator = Navigator.of(context);
    final bytes = await _crop();

    if (!mounted) return;
    if (bytes == null) {
      setState(() => _saving = false);
      return;
    }
    navigator.pop(bytes);
  }

  Future<Uint8List?> _crop() async {
    if (_cropSize <= 0) return null;

    final total = _baseScale * _scale;
    final topLeft = _imageTopLeft(_scale, _offset);
    final source =
        Rect.fromLTRB(
          -topLeft.dx / total,
          -topLeft.dy / total,
          (_cropSize - topLeft.dx) / total,
          (_cropSize - topLeft.dy) / total,
        ).intersect(
          Rect.fromLTWH(
            0,
            0,
            widget.image.width.toDouble(),
            widget.image.height.toDouble(),
          ),
        );
    if (source.width <= 0 || source.height <= 0) return null;

    const outputSize = 512;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawImageRect(
      widget.image,
      source,
      Rect.fromLTWH(0, 0, outputSize.toDouble(), outputSize.toDouble()),
      Paint()..filterQuality = FilterQuality.high,
    );
    final picture = recorder.endRecording();
    final output = await picture.toImage(outputSize, outputSize);
    picture.dispose();

    final data = await output.toByteData(format: ui.ImageByteFormat.png);
    output.dispose();
    if (data == null) return null;

    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('Fit your picture'),
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          context.tr('Drag to move, use the slider to zoom.'),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: context.tr('Close'),
                    onPressed: _saving
                        ? null
                        : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final size = math.min(constraints.maxWidth, 320.0);
                  _cropSize = size;
                  _offset = _clampOffset(_offset, _scale);
                  return Center(
                    child: SizedBox(
                      width: size,
                      height: size,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Listener(
                          onPointerSignal: _onPointerSignal,
                          child: GestureDetector(
                            key: const Key('photo-crop-preview'),
                            behavior: HitTestBehavior.opaque,
                            onScaleStart: _saving ? null : _onScaleStart,
                            onScaleUpdate: _saving ? null : _onScaleUpdate,
                            child: CustomPaint(
                              painter: _CropPainter(
                                image: widget.image,
                                scale: _scale,
                                offset: _offset,
                                cropSize: size,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              Semantics(
                label: context.tr('Zoom'),
                value: '${(_scale * 100).round()}%',
                child: Row(
                  children: [
                    Icon(
                      Icons.remove_rounded,
                      size: 20,
                      color: AppColors.muted,
                    ),
                    Expanded(
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 3,
                          activeTrackColor: AppColors.ink,
                          inactiveTrackColor: AppColors.line,
                          thumbColor: AppColors.ink,
                          overlayColor: AppColors.ink.withValues(alpha: 0.08),
                        ),
                        child: Slider(
                          value: _scale,
                          min: _minScale,
                          max: _maxScale,
                          onChanged: _saving ? null : _zoomTo,
                        ),
                      ),
                    ),
                    Icon(Icons.add_rounded, size: 20, color: AppColors.muted),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _saving
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: Text(context.tr('Cancel')),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _saving ? null : _usePhoto,
                    child: _saving
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.onInk,
                            ),
                          )
                        : Text(context.tr('Use photo')),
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

class _CropPainter extends CustomPainter {
  final ui.Image image;
  final double scale;
  final Offset offset;
  final double cropSize;

  const _CropPainter({
    required this.image,
    required this.scale,
    required this.offset,
    required this.cropSize,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final base = math.max(size.width / image.width, size.height / image.height);
    final total = base * scale;
    final scaled = Size(image.width * total, image.height * total);
    final topLeft = Offset(
      (size.width - scaled.width) / 2 + offset.dx,
      (size.height - scaled.height) / 2 + offset.dy,
    );

    canvas.clipRect(Offset.zero & size);
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      topLeft & scaled,
      Paint()..filterQuality = FilterQuality.high,
    );

    final center = size.center(Offset.zero);
    final radius = size.width / 2 - 1;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.92)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _CropPainter oldDelegate) =>
      oldDelegate.scale != scale ||
      oldDelegate.offset != offset ||
      oldDelegate.image != image ||
      oldDelegate.cropSize != cropSize;
}
