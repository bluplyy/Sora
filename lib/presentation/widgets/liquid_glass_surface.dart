import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

class _LiquidGlassShaderCache {
  static ui.FragmentProgram? _program;
  static bool _loading = false;
  static final List<VoidCallback> _listeners = [];

  static ui.FragmentProgram? get program {
    if (_program == null && !_loading && ui.ImageFilter.isShaderFilterSupported) {
      _loading = true;
      ui.FragmentProgram.fromAsset('shaders/liquid_glass.frag').then(
        (program) {
          _program = program;
          for (final listener in List<VoidCallback>.from(_listeners)) {
            listener();
          }
        },
        onError: (_) {
          _loading = false;
        },
      );
    }
    return _program;
  }

  static void addListener(VoidCallback listener) {
    _listeners.add(listener);
  }

  static void removeListener(VoidCallback listener) {
    _listeners.remove(listener);
  }
}

/// True Liquid Glass surface:
/// - Real-time Impeller optical edge refraction without chromatic dispersion (`shaders/liquid_glass.frag`)
/// - Subtle backdrop blur (`blurSigma`, default 6.5) composed cleanly behind refraction
/// - Thin delicate rim edge light without heavy white wash
class LiquidGlassSurface extends StatefulWidget {
  final double borderRadius;
  final double refraction;
  final double blurSigma;
  final Color tint;
  final List<BoxShadow> boxShadow;
  final Widget child;

  const LiquidGlassSurface({
    super.key,
    required this.borderRadius,
    required this.child,
    this.refraction = 15.0,
    this.blurSigma = 6.5,
    this.tint = const Color(0x47121216),
    this.boxShadow = const [
      BoxShadow(
        color: Color(0x70000000),
        offset: Offset(0, 10),
        blurRadius: 24,
      ),
    ],
  });

  @override
  State<LiquidGlassSurface> createState() => _LiquidGlassSurfaceState();
}

class _LiquidGlassSurfaceState extends State<LiquidGlassSurface> {
  ui.FragmentProgram? _program;

  @override
  void initState() {
    super.initState();
    _program = _LiquidGlassShaderCache.program;
    if (_program == null) {
      _LiquidGlassShaderCache.addListener(_onShaderLoaded);
    }
  }

  void _onShaderLoaded() {
    if (!mounted) return;
    setState(() {
      _program = _LiquidGlassShaderCache.program;
    });
  }

  @override
  void dispose() {
    _LiquidGlassShaderCache.removeListener(_onShaderLoaded);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(widget.borderRadius);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final useShader = _program != null && ui.ImageFilter.isShaderFilterSupported;

    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: widget.boxShadow,
      ),
      child: ClipRRect(
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: _LiquidGlassBackdrop(
          program: useShader ? _program : null,
          cornerRadius: widget.borderRadius,
          refraction: widget.refraction,
          blurSigma: widget.blurSigma,
          tint: widget.tint,
          devicePixelRatio: dpr,
          child: CustomPaint(
            foregroundPainter: _LiquidGlassEdgeLightPainter(
              cornerRadius: widget.borderRadius,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: useShader ? Colors.transparent : widget.tint,
                borderRadius: radius,
              ),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

class _LiquidGlassBackdrop extends SingleChildRenderObjectWidget {
  final ui.FragmentProgram? program;
  final double cornerRadius;
  final double refraction;
  final double blurSigma;
  final Color tint;
  final double devicePixelRatio;

  const _LiquidGlassBackdrop({
    required this.program,
    required this.cornerRadius,
    required this.refraction,
    required this.blurSigma,
    required this.tint,
    required this.devicePixelRatio,
    required super.child,
  });

  @override
  RenderObject createRenderObject(BuildContext context) {
    return _RenderLiquidGlassBackdrop(
      program: program,
      cornerRadius: cornerRadius,
      refraction: refraction,
      blurSigma: blurSigma,
      tint: tint,
      devicePixelRatio: devicePixelRatio,
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderLiquidGlassBackdrop renderObject,
  ) {
    renderObject
      ..program = program
      ..cornerRadius = cornerRadius
      ..refraction = refraction
      ..blurSigma = blurSigma
      ..tint = tint
      ..devicePixelRatio = devicePixelRatio;
  }
}

class _RenderLiquidGlassBackdrop extends RenderProxyBox {
  late ui.FragmentProgram? _program;
  ui.FragmentShader? _shader;
  late double _cornerRadius;
  late double _refraction;
  late double _blurSigma;
  late Color _tint;
  late double _devicePixelRatio;

  _RenderLiquidGlassBackdrop({
    required ui.FragmentProgram? program,
    required double cornerRadius,
    required double refraction,
    required double blurSigma,
    required Color tint,
    required double devicePixelRatio,
  }) {
    _program = program;
    _cornerRadius = cornerRadius;
    _refraction = refraction;
    _blurSigma = blurSigma;
    _tint = tint;
    _devicePixelRatio = devicePixelRatio;
  }

  set program(ui.FragmentProgram? value) {
    if (_program == value) return;
    _program = value;
    _shader?.dispose();
    _shader = null;
    markNeedsPaint();
  }

  set cornerRadius(double value) {
    if (_cornerRadius == value) return;
    _cornerRadius = value;
    markNeedsPaint();
  }

  set refraction(double value) {
    if (_refraction == value) return;
    _refraction = value;
    markNeedsPaint();
  }

  set blurSigma(double value) {
    if (_blurSigma == value) return;
    _blurSigma = value;
    markNeedsPaint();
  }

  set tint(Color value) {
    if (_tint == value) return;
    _tint = value;
    markNeedsPaint();
  }

  set devicePixelRatio(double value) {
    if (_devicePixelRatio == value) return;
    _devicePixelRatio = value;
    markNeedsPaint();
  }

  @override
  bool get alwaysNeedsCompositing =>
      child != null &&
      ((_program != null && ui.ImageFilter.isShaderFilterSupported) ||
          _blurSigma > 0);

  @override
  BackdropFilterLayer? get layer => super.layer as BackdropFilterLayer?;

  @override
  void dispose() {
    _shader?.dispose();
    _shader = null;
    super.dispose();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null) {
      layer = null;
      return;
    }

    final hasBlur = _blurSigma > 0.01;
    final hasShader = _program != null && ui.ImageFilter.isShaderFilterSupported;

    if (!hasBlur && !hasShader) {
      super.paint(context, offset);
      return;
    }

    ui.ImageFilter filter;
    if (hasShader) {
      final globalTopLeft = localToGlobal(Offset.zero);
      final dpr = _devicePixelRatio;

      _shader?.dispose();
      _shader = _program!.fragmentShader()
        ..setFloat(2, globalTopLeft.dx * dpr)
        ..setFloat(3, globalTopLeft.dy * dpr)
        ..setFloat(4, size.width * dpr)
        ..setFloat(5, size.height * dpr)
        ..setFloat(6, _cornerRadius * dpr)
        ..setFloat(7, _refraction * dpr)
        ..setFloat(8, _tint.r)
        ..setFloat(9, _tint.g)
        ..setFloat(10, _tint.b)
        ..setFloat(11, _tint.a);

      final shaderFilter = ui.ImageFilter.shader(
        _shader!,
        filterQuality: ui.FilterQuality.low,
      );

      filter = hasBlur
          ? ui.ImageFilter.compose(
              outer: shaderFilter,
              inner: ui.ImageFilter.blur(
                sigmaX: _blurSigma,
                sigmaY: _blurSigma,
                tileMode: TileMode.clamp,
              ),
            )
          : shaderFilter;
    } else {
      filter = ui.ImageFilter.blur(
        sigmaX: _blurSigma,
        sigmaY: _blurSigma,
        tileMode: TileMode.clamp,
      );
    }

    assert(needsCompositing);
    layer ??= BackdropFilterLayer();
    layer!.filter = filter;
    layer!.blendMode = BlendMode.srcOver;
    context.pushLayer(layer!, super.paint, offset);
  }
}

class _LiquidGlassEdgeLightPainter extends CustomPainter {
  final double cornerRadius;

  const _LiquidGlassEdgeLightPainter({required this.cornerRadius});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(0.4),
      Radius.circular((cornerRadius - 0.4).clamp(0.0, cornerRadius)),
    );

    // Delicate thin catchlight strictly along the glass perimeter (no milky white halo)
    final edgePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0x2EFFFFFF),
          Color(0x0CFFFFFF),
          Color(0x06FFFFFF),
          Color(0x1CFFFFFF),
        ],
        stops: [0.0, 0.35, 0.7, 1.0],
      ).createShader(rect);
    canvas.drawRRect(rrect, edgePaint);
  }

  @override
  bool shouldRepaint(covariant _LiquidGlassEdgeLightPainter oldDelegate) {
    return oldDelegate.cornerRadius != cornerRadius;
  }
}
