/// Lays out and rasterises a widget tree without attaching it to the app's
/// view: its own `BuildOwner` + `PipelineOwner`, a fixed logical size, no
/// theme, no animations. Works in tests, on mobile and on the web.
library;

import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

class _OffscreenRoot extends RenderBox with RenderObjectWithChildMixin<RenderBox> {
  _OffscreenRoot(this.rootConstraints);
  BoxConstraints rootConstraints;

  @override
  BoxConstraints get constraints => rootConstraints;

  @override
  bool get isRepaintBoundary => true;

  @override
  void performLayout() {
    child!.layout(rootConstraints, parentUsesSize: true);
    size = child!.size;
  }

  @override
  void paint(PaintingContext context, Offset offset) => context.paintChild(child!, offset);

  void prepareInitialFrame() {
    scheduleInitialLayout();
    final layer = OffsetLayer();
    layer.attach(this);
    scheduleInitialPaint(layer);
  }
}

/// A private widget tree. Call [dispose] when done.
class OffscreenTree {
  OffscreenTree(Widget root, {required BoxConstraints constraints}) {
    _root = _OffscreenRoot(constraints);
    _pipeline = PipelineOwner();
    _pipeline.rootNode = _root;
    _boundary = RenderRepaintBoundary();
    _root.child = _boundary;
    _root.prepareInitialFrame();
    _build = BuildOwner(focusManager: FocusManager());
    _element = RenderObjectToWidgetAdapter<RenderBox>(container: _boundary, child: root).attachToRenderTree(_build);
    _build.buildScope(_element);
    _build.finalizeTree();
  }

  late final _OffscreenRoot _root;
  late final PipelineOwner _pipeline;
  late final RenderRepaintBoundary _boundary;
  late final BuildOwner _build;
  late final RenderObjectToWidgetElement<RenderBox> _element;

  /// Runs layout (and building of lazily built children).
  void layout() {
    _build.buildScope(_element);
    _pipeline.flushLayout();
    _pipeline.flushCompositingBits();
    _build.finalizeTree();
  }

  Size get size => _boundary.size;

  /// Layout + paint.
  void paint() {
    layout();
    _pipeline.flushPaint();
  }

  /// RGBA pixels of the painted tree.
  Future<({int width, int height, Uint8List rgba})> toRgba({required double pixelRatio}) async {
    final ui.Image image = await _boundary.toImage(pixelRatio: pixelRatio);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      return (width: image.width, height: image.height, rgba: data!.buffer.asUint8List());
    } finally {
      image.dispose();
    }
  }

  void dispose() {
    _build.lockState(() {
      _element.visitChildren((_) {});
    });
    _pipeline.rootNode = null;
    _root.dispose();
  }
}

/// Reports the laid-out height of its child (used to measure document atoms).
class MeasureHeight extends SingleChildRenderObjectWidget {
  const MeasureHeight({super.key, required this.onHeight, required super.child});
  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderMeasure(onHeight);

  @override
  void updateRenderObject(BuildContext context, covariant RenderObject renderObject) => (renderObject as _RenderMeasure).onHeight = onHeight;
}

class _RenderMeasure extends RenderProxyBox {
  _RenderMeasure(this.onHeight);
  ValueChanged<double> onHeight;

  @override
  void performLayout() {
    super.performLayout();
    onHeight(size.height);
  }
}
