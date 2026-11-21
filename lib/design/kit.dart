import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'art.dart';
import 'tokens.dart';

export 'art.dart';
export 'tokens.dart';

/* ------------------------------------------------------------------ */
/* Navigation                                                          */
/* ------------------------------------------------------------------ */

/// Page transition: a short fade and rise. Instant when motion is reduced.
Route<R> bRoute<R>(Widget page) {
  return PageRouteBuilder<R>(
    transitionDuration: const Duration(milliseconds: 320),
    reverseTransitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (context, _, _) => Paper(child: page),
    transitionsBuilder: (context, animation, _, child) {
      if (MediaQuery.disableAnimationsOf(context)) return child;
      final curved = CurvedAnimation(parent: animation, curve: B.ease, reverseCurve: Curves.easeIn);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(position: Tween(begin: const Offset(0, 0.04), end: Offset.zero).animate(curved), child: child),
      );
    },
  );
}

/// Ruled notebook page with a red margin. Every screen sits on it; scaffolds are transparent.
class Paper extends StatelessWidget {
  const Paper({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: B.paper,
      child: CustomPaint(painter: const _PaperPainter(), child: child),
    );
  }
}

class _PaperPainter extends CustomPainter {
  const _PaperPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final rule = Paint()..color = B.lineSoft..strokeWidth = 1;
    for (var y = 26.0; y < size.height; y += 26) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), rule);
    }
    // The margin line sits on the start side (right in Arabic) like a real notebook.
    final x = size.width - 30;
    canvas.drawLine(Offset(x, 0), Offset(x, size.height), Paint()..color = B.margin.withValues(alpha: 0.45)..strokeWidth = 1.5);
  }

  @override
  bool shouldRepaint(covariant _PaperPainter oldDelegate) => false;
}

/* ------------------------------------------------------------------ */
/* Press feedback                                                      */
/* ------------------------------------------------------------------ */

/// Shrinks slightly while pressed. Every tappable surface in the app uses it.
class Press extends StatefulWidget {
  const Press({super.key, required this.child, this.onTap, this.scale = 0.97, this.label, this.onLongPress});
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scale;
  final String? label;
  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  var _down = false;
  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return Semantics(
      button: enabled,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapUp: enabled ? (_) => setState(() => _down = false) : null,
        onTapCancel: enabled ? () => setState(() => _down = false) : null,
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        child: AnimatedScale(
          scale: _down ? widget.scale : 1,
          duration: B.motion(context, const Duration(milliseconds: 120)),
          curve: Curves.easeOut,
          child: widget.child,
        ),
      ),
    );
  }
}

/* ------------------------------------------------------------------ */
/* Buttons                                                             */
/* ------------------------------------------------------------------ */

enum BVariant { primary, sky, purple, coral, yellow, white, ghost, navy }

/// The signature 3D button: a solid face on a darker lip that sinks when pressed.
class BButton extends StatefulWidget {
  const BButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = BVariant.primary,
    this.icon,
    this.busy = false,
    this.expand = true,
    this.small = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final BVariant variant;
  final IconData? icon;
  final bool busy;
  final bool expand;
  final bool small;
  @override
  State<BButton> createState() => _BButtonState();
}

class _BButtonState extends State<BButton> {
  var _down = false;

  (Color, Color, Color, Color?) get _colors => switch (widget.variant) {
        BVariant.primary => (B.green, B.ink, Colors.white, B.ink),
        BVariant.sky => (B.sky, B.ink, Colors.white, B.ink),
        BVariant.purple => (B.purple, B.ink, B.ink, B.ink),
        BVariant.coral => (B.coral, B.ink, Colors.white, B.ink),
        BVariant.yellow => (B.yellow, B.ink, B.ink, B.ink),
        BVariant.navy => (B.navy, B.navyDeep, Colors.white, B.ink),
        BVariant.white => (Colors.white, B.ink, B.ink, B.ink),
        BVariant.ghost => (Colors.transparent, Colors.transparent, B.ink2, null),
      };

  @override
  Widget build(BuildContext context) {
    final (face, lip, ink, border) = _colors;
    final disabled = widget.onPressed == null || widget.busy;
    final lipHeight = widget.variant == BVariant.ghost ? 0.0 : (widget.small ? 3.0 : 4.0);
    final height = widget.small ? 42.0 : 54.0;
    final sink = _down && !disabled ? lipHeight : 0.0;
    final content = widget.busy
        ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.6, color: ink))
        : Row(mainAxisSize: MainAxisSize.min, children: [
            if (widget.icon != null) ...[Icon(widget.icon, size: widget.small ? 18 : 21, color: ink), const SizedBox(width: 8)],
            Flexible(child: Text(widget.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: B.font, fontWeight: FontWeight.w700, fontSize: widget.small ? 14 : 16, color: ink))),
          ]);
    return Semantics(
      button: true,
      enabled: !disabled,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: disabled ? null : (_) => setState(() => _down = true),
        onTapUp: disabled ? null : (_) => setState(() => _down = false),
        onTapCancel: disabled ? null : () => setState(() => _down = false),
        onTap: disabled ? null : widget.onPressed,
        child: Opacity(
          opacity: widget.onPressed == null ? 0.45 : 1,
          child: SizedBox(
            width: widget.expand ? double.infinity : null,
            height: height + lipHeight,
            child: Stack(children: [
              Positioned(left: 0, right: 0, bottom: 0, top: lipHeight, child: DecoratedBox(decoration: BoxDecoration(color: lip, borderRadius: BorderRadius.circular(B.r2)))),
              AnimatedPositioned(
                duration: B.motion(context, const Duration(milliseconds: 80)),
                left: 0,
                right: 0,
                top: sink,
                height: height,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: widget.small ? 14 : 20),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: face, borderRadius: BorderRadius.circular(B.r2), border: border == null ? null : Border.all(color: border, width: 2)),
                  child: content,
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Round icon button with a tooltip and an optional count badge.
class RoundIcon extends StatelessWidget {
  const RoundIcon({super.key, required this.icon, required this.tooltip, required this.onTap, this.badge = 0, this.background = Colors.white, this.color = B.ink, this.size = 46});
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final int badge;
  final Color background;
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Press(
        onTap: onTap,
        label: tooltip,
        scale: 0.9,
        child: Stack(clipBehavior: Clip.none, children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(color: background, shape: BoxShape.circle, border: Border.all(color: B.ink, width: 1.6), boxShadow: const [BoxShadow(color: B.navy, offset: Offset(2, 2))]),
            child: Icon(icon, color: color, size: size * 0.48),
          ),
          if (badge > 0)
            PositionedDirectional(
              top: -3,
              end: -3,
              child: Container(
                constraints: const BoxConstraints(minWidth: 20),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: B.coral, borderRadius: BorderRadius.circular(99), border: Border.all(color: Colors.white, width: 2)),
                child: Text(badge > 99 ? '99+' : '$badge', textAlign: TextAlign.center, style: const TextStyle(fontFamily: B.font, color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700)),
              ),
            ),
        ]),
      ),
    );
  }
}

/* ------------------------------------------------------------------ */
/* Surfaces                                                            */
/* ------------------------------------------------------------------ */

class BCard extends StatelessWidget {
  const BCard({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(16), this.color = Colors.white, this.radius = B.r3, this.border, this.shadow = true, this.label});
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color color;
  final double radius;
  final Color? border;
  final bool shadow;
  final String? label;
  @override
  Widget build(BuildContext context) {
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: border ?? B.ink, width: 1.5),
        boxShadow: shadow ? B.shadow : null,
      ),
      child: child,
    );
    if (onTap == null) return box;
    return Press(onTap: onTap, label: label, child: box);
  }
}

class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.tone = Tone.sky, this.icon, this.solid = false});
  final String text;
  final Tone tone;
  final IconData? icon;
  final bool solid;
  @override
  Widget build(BuildContext context) {
    final fg = solid ? tone.onSolid : tone.text;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: solid ? tone.solid : tone.soft, borderRadius: BorderRadius.circular(99), border: Border.all(color: B.ink, width: 1.3)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 14, color: fg), const SizedBox(width: 4)],
        Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: B.font, fontSize: 12, fontWeight: FontWeight.w700, color: fg))),
      ]),
    );
  }
}

/// Real XP from the server, with a bolt.
class XpChip extends StatelessWidget {
  const XpChip(this.xp, {super.key, this.dark = false});
  final int xp;
  final bool dark;
  @override
  Widget build(BuildContext context) => _MetricChip(icon: Icons.bolt_rounded, color: B.yellow, value: xp, suffix: 'XP', dark: dark);
}

/// Real streak days from the server, with a flame.
class StreakChip extends StatelessWidget {
  const StreakChip(this.days, {super.key, this.dark = false, this.active = true});
  final int days;
  final bool dark;
  final bool active;
  @override
  Widget build(BuildContext context) => _MetricChip(icon: Icons.local_fire_department_rounded, color: active ? const Color(0xFFFF9600) : B.faint, value: days, dark: dark);
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({required this.icon, required this.color, required this.value, this.suffix, required this.dark});
  final IconData icon;
  final Color color;
  final int value;
  final String? suffix;
  final bool dark;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(8, 6, 12, 6),
      decoration: BoxDecoration(color: dark ? Colors.white.withValues(alpha: 0.14) : Colors.white, borderRadius: BorderRadius.circular(99), border: Border.all(color: dark ? Colors.white54 : B.ink, width: 1.5)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 4),
        CountUp(value: value, style: TextStyle(fontFamily: B.font, fontWeight: FontWeight.w700, fontSize: 14, color: dark ? Colors.white : B.ink)),
        if (suffix != null) Text(' $suffix', style: TextStyle(fontFamily: B.font, fontWeight: FontWeight.w700, fontSize: 11, color: dark ? Colors.white70 : B.muted)),
      ]),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.action, this.onAction, this.top = 26});
  final String title;
  final String? action;
  final VoidCallback? onAction;
  final double top;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: top, bottom: 12),
      child: Row(children: [
        Expanded(child: Text(title, style: T.h2)),
        if (action != null && onAction != null)
          Press(
            onTap: onAction,
            label: action,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(action!, style: const TextStyle(fontFamily: B.font, color: B.skyText, fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(width: 2),
                const Icon(Icons.chevron_right_rounded, color: B.skyText, size: 20),
              ]),
            ),
          ),
      ]),
    );
  }
}

/* ------------------------------------------------------------------ */
/* Images                                                              */
/* ------------------------------------------------------------------ */

/// A network image that falls back to generated artwork while loading or when missing.
class NetPic extends StatelessWidget {
  const NetPic({super.key, required this.url, required this.seed, this.radius = 0, this.fit = BoxFit.cover});
  final String url;
  final String seed;
  final double radius;
  final BoxFit fit;
  @override
  Widget build(BuildContext context) {
    final fallback = CoverArt(seed: seed);
    final image = url.isEmpty
        ? fallback
        : Image.network(
            url,
            fit: fit,
            width: double.infinity,
            height: double.infinity,
            gaplessPlayback: true,
            frameBuilder: (context, child, frame, sync) => sync || frame != null
                ? AnimatedOpacity(opacity: frame == null ? 0 : 1, duration: B.motion(context, B.normal), child: child)
                : fallback,
            errorBuilder: (_, _, _) => fallback,
          );
    if (radius == 0) return image;
    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: image);
  }
}

class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.name, this.url = '', this.size = 44, this.ring});
  final String name;
  final String url;
  final double size;
  final Color? ring;
  @override
  Widget build(BuildContext context) {
    final tone = Tone.of(name);
    final letter = name.trim().isEmpty ? '؟' : name.trim().characters.first.toUpperCase();
    final initials = Container(
      color: tone.soft,
      alignment: Alignment.center,
      child: Text(letter, style: TextStyle(fontFamily: B.font, fontWeight: FontWeight.w700, color: tone.text, fontSize: size * 0.42, height: 1)),
    );
    final face = ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: url.isEmpty ? initials : Image.network(url, fit: BoxFit.cover, errorBuilder: (_, _, _) => initials),
      ),
    );
    if (ring == null) return ExcludeSemantics(child: face);
    return ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: ring!, width: 2.5)),
        child: face,
      ),
    );
  }
}

/* ------------------------------------------------------------------ */
/* Progress                                                            */
/* ------------------------------------------------------------------ */

class CountUp extends StatelessWidget {
  const CountUp({super.key, required this.value, this.style});
  final int value;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: B.motion(context, const Duration(milliseconds: 900)),
      curve: B.ease,
      builder: (context, v, _) => Text('${v.round()}', style: (style ?? T.number).copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
    );
  }
}

class ProgressLine extends StatelessWidget {
  const ProgressLine({super.key, required this.value, this.tone = Tone.green, this.height = 10, this.track});
  final double value;
  final Tone tone;
  final double height;
  final Color? track;
  @override
  Widget build(BuildContext context) {
    final v = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    return Semantics(
      value: '${(v * 100).round()}%',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: Container(
          height: height,
          color: track ?? B.lineSoft,
          alignment: AlignmentDirectional.centerStart,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: v),
            duration: B.motion(context, const Duration(milliseconds: 800)),
            curve: B.ease,
            builder: (context, x, _) => FractionallySizedBox(
              widthFactor: x,
              child: Container(
                decoration: BoxDecoration(color: tone.solid, borderRadius: BorderRadius.circular(99)),
                alignment: Alignment.topCenter,
                child: Container(margin: EdgeInsets.fromLTRB(6, height * 0.2, 6, 0), height: height * 0.22, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(99))),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ProgressRing extends StatelessWidget {
  const ProgressRing({super.key, required this.value, this.size = 64, this.stroke = 8, this.tone = Tone.green, this.child, this.track});
  final double value;
  final double size;
  final double stroke;
  final Tone tone;
  final Widget? child;
  final Color? track;
  @override
  Widget build(BuildContext context) {
    final v = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: v),
      duration: B.motion(context, const Duration(milliseconds: 900)),
      curve: B.ease,
      builder: (context, x, _) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _RingPainter(x, stroke, tone.solid, track ?? B.lineSoft), child: Center(child: child)),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.v, this.stroke, this.color, this.track);
  final double v;
  final double stroke;
  final Color color;
  final Color track;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset(stroke / 2, stroke / 2) & Size(size.width - stroke, size.height - stroke);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, math.pi * 2, false, base..color = track);
    if (v > 0) canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * v, false, base..color = color);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.v != v || old.color != color;
}

/* ------------------------------------------------------------------ */
/* States                                                              */
/* ------------------------------------------------------------------ */

class EmptyView extends StatelessWidget {
  const EmptyView({super.key, required this.title, this.hint, this.scene = Scene.inbox, this.action, this.compact = false});
  final String title;
  final String? hint;
  final Scene scene;
  final Widget? action;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: compact ? 16 : 32, horizontal: 12),
      child: Column(children: [
        SceneArt(scene, size: compact ? 110 : 150),
        const SizedBox(height: 14),
        Text(title, textAlign: TextAlign.center, style: T.h3),
        if (hint != null) ...[const SizedBox(height: 6), Text(hint!, textAlign: TextAlign.center, style: T.small)],
        if (action != null) ...[const SizedBox(height: 18), action!],
      ]),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, required this.onRetry, required this.retryLabel});
  final String message;
  final VoidCallback onRetry;
  final String retryLabel;
  @override
  Widget build(BuildContext context) {
    return EmptyView(
      scene: Scene.error,
      title: message,
      action: BButton(label: retryLabel, icon: Icons.refresh_rounded, variant: BVariant.white, expand: false, small: true, onPressed: onRetry),
    );
  }
}

/// A soft pulse for loading placeholders. Still when motion is reduced.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});
  final Widget child;
  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.value = 1;
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(label: '…', child: FadeTransition(opacity: Tween(begin: 0.45, end: 1.0).animate(_c), child: widget.child));
}

class Bone extends StatelessWidget {
  const Bone({super.key, this.height = 16, this.width, this.radius = 10});
  final double height;
  final double? width;
  final double radius;
  @override
  Widget build(BuildContext context) => Container(height: height, width: width, decoration: BoxDecoration(color: B.line, borderRadius: BorderRadius.circular(radius)));
}

/* ------------------------------------------------------------------ */
/* Page header                                                         */
/* ------------------------------------------------------------------ */

class BHeader extends StatelessWidget {
  const BHeader({super.key, this.title = '', this.onBack, this.actions = const [], this.backLabel = '', this.light = false});
  final String title;
  final VoidCallback? onBack;
  final List<Widget> actions;
  final String backLabel;
  final bool light;
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: SizedBox(
        height: 64,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(children: [
            if (onBack != null)
              RoundIcon(
                icon: Icons.arrow_back_rounded,
                tooltip: backLabel.isEmpty ? MaterialLocalizations.of(context).backButtonTooltip : backLabel,
                onTap: onBack,
                size: 44,
                background: light ? Colors.white.withValues(alpha: 0.92) : Colors.white,
              ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: onBack == null ? TextAlign.start : TextAlign.center, style: T.h3.copyWith(color: light ? Colors.white : B.ink, fontSize: onBack == null ? 24 : 17)),
              ),
            ),
            ...actions,
            if (onBack != null && actions.isEmpty) const SizedBox(width: 44),
          ]),
        ),
      ),
    );
  }
}

/* ------------------------------------------------------------------ */
/* Inputs                                                              */
/* ------------------------------------------------------------------ */

class BField extends StatefulWidget {
  const BField({
    super.key,
    required this.label,
    required this.controller,
    this.icon,
    this.hint,
    this.secret = false,
    this.keyboard,
    this.action,
    this.onSubmitted,
    this.error,
    this.maxLength,
    this.autofocus = false,
    this.ltr = false,
    this.lines = 1,
    this.onChanged,
    this.autofill,
  });
  final String label;
  final TextEditingController controller;
  final IconData? icon;
  final String? hint;
  final bool secret;
  final TextInputType? keyboard;
  final TextInputAction? action;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final String? error;
  final int? maxLength;
  final bool autofocus;
  final bool ltr;
  final int lines;
  final Iterable<String>? autofill;
  @override
  State<BField> createState() => _BFieldState();
}

class _BFieldState extends State<BField> {
  var _hide = true;
  final _focus = FocusNode();
  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final focused = _focus.hasFocus;
    final hasError = widget.error != null && widget.error!.isNotEmpty;
    final borderColor = hasError ? B.coral : (focused ? B.sky : B.ink);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(padding: const EdgeInsets.only(bottom: 8, right: 4, left: 4), child: Text(widget.label, style: T.label)),
      AnimatedContainer(
        duration: B.motion(context, B.fast),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(B.r2),
          border: Border.all(color: borderColor, width: 2),
          boxShadow: [BoxShadow(color: hasError ? B.coral : (focused ? B.sky : B.ink), offset: const Offset(2, 2))],
        ),
        child: Row(crossAxisAlignment: widget.lines > 1 ? CrossAxisAlignment.start : CrossAxisAlignment.center, children: [
          if (widget.icon != null) Padding(padding: EdgeInsetsDirectional.only(start: 14, top: widget.lines > 1 ? 16 : 0), child: Icon(widget.icon, color: focused ? B.skyText : B.faint, size: 22)),
          Expanded(
            child: TextField(
              controller: widget.controller,
              focusNode: _focus,
              obscureText: widget.secret && _hide,
              keyboardType: widget.keyboard,
              textInputAction: widget.action,
              onSubmitted: widget.onSubmitted,
              onChanged: widget.onChanged,
              maxLength: widget.maxLength,
              autofocus: widget.autofocus,
              minLines: widget.lines,
              maxLines: widget.secret ? 1 : (widget.lines == 1 ? 1 : widget.lines + 4),
              autofillHints: widget.autofill,
              textDirection: widget.ltr ? TextDirection.ltr : null,
              style: const TextStyle(fontFamily: B.font, fontSize: 16, color: B.ink, fontWeight: FontWeight.w500),
              decoration: InputDecoration(
                hintText: widget.hint,
                hintStyle: const TextStyle(fontFamily: B.font, color: B.faint),
                counterText: '',
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
              ),
            ),
          ),
          if (widget.secret)
            IconButton(
              tooltip: _hide ? 'إظهار' : 'إخفاء',
              onPressed: () => setState(() => _hide = !_hide),
              icon: Icon(_hide ? Icons.visibility_rounded : Icons.visibility_off_rounded, color: B.faint),
            ),
        ]),
      ),
      if (hasError)
        Padding(
          padding: const EdgeInsets.only(top: 8, right: 4, left: 4),
          child: Row(children: [
            const Icon(Icons.error_rounded, color: B.coral, size: 16),
            const SizedBox(width: 6),
            Expanded(child: Text(widget.error!, style: const TextStyle(fontFamily: B.font, color: B.coralText, fontSize: 13, fontWeight: FontWeight.w600))),
          ]),
        ),
    ]);
  }
}

class PickOption {
  const PickOption(this.value, this.label);
  final String? value;
  final String label;
}

/// A select field that opens a bottom sheet list. Replaces every dropdown.
class PickField extends StatelessWidget {
  const PickField({super.key, required this.label, required this.value, required this.options, required this.onChanged, this.icon, this.placeholder = '—'});
  final String label;
  final String? value;
  final List<PickOption> options;
  final ValueChanged<String?> onChanged;
  final IconData? icon;
  final String placeholder;
  @override
  Widget build(BuildContext context) {
    final current = options.where((o) => o.value == value).firstOrNull;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(padding: const EdgeInsets.only(bottom: 8, right: 4, left: 4), child: Text(label, style: T.label)),
      Press(
        label: label,
        onTap: () async {
          final picked = await showBSheet<PickOption>(context, (context) => _PickSheet(title: label, options: options, value: value));
          if (picked != null) onChanged(picked.value);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(B.r2), border: Border.all(color: B.ink, width: 1.6)),
          child: Row(children: [
            if (icon != null) ...[Icon(icon, color: B.faint, size: 22), const SizedBox(width: 10)],
            Expanded(child: Text(current?.label ?? placeholder, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: B.font, fontSize: 16, fontWeight: FontWeight.w500, color: current == null ? B.faint : B.ink))),
            const Icon(Icons.keyboard_arrow_down_rounded, color: B.faint),
          ]),
        ),
      ),
    ]);
  }
}

class _PickSheet extends StatelessWidget {
  const _PickSheet({required this.title, required this.options, required this.value});
  final String title;
  final List<PickOption> options;
  final String? value;
  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.7),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SheetTitle(title),
        Flexible(
          child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
            for (final option in options)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Press(
                  onTap: () => Navigator.pop(context, option),
                  label: option.label,
                  child: AnimatedContainer(
                    duration: B.motion(context, B.fast),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: option.value == value ? B.skySoft : Colors.white,
                      borderRadius: BorderRadius.circular(B.r2),
                      border: Border.all(color: option.value == value ? B.sky : B.line, width: 2),
                    ),
                    child: Row(children: [
                      Expanded(child: Text(option.label, style: T.label.copyWith(color: option.value == value ? B.skyText : B.ink))),
                      if (option.value == value) const Icon(Icons.check_circle_rounded, color: B.sky),
                    ]),
                  ),
                ),
              ),
          ]),
        ),
      ]),
    );
  }
}

/// Pill tabs with a sliding selection.
class Segments extends StatelessWidget {
  const Segments({super.key, required this.labels, required this.index, required this.onSelect, this.counts});
  final List<String> labels;
  final int index;
  final ValueChanged<int> onSelect;
  final List<int?>? counts;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: B.lineSoft, borderRadius: BorderRadius.circular(B.r2)),
      child: Row(children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: Press(
              onTap: () => onSelect(i),
              label: labels[i],
              scale: 0.95,
              child: AnimatedContainer(
                duration: B.motion(context, B.normal),
                curve: B.ease,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(color: i == index ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(12), boxShadow: i == index ? B.shadow : null),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Flexible(child: Text(labels[i], maxLines: 1, overflow: TextOverflow.ellipsis, style: T.label.copyWith(fontSize: 13.5, color: i == index ? B.ink : B.muted))),
                  if (counts != null && i < counts!.length && (counts![i] ?? 0) > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(color: i == index ? B.sky : B.line, borderRadius: BorderRadius.circular(99)),
                      child: Text('${counts![i]}', style: TextStyle(fontFamily: B.font, fontSize: 11, fontWeight: FontWeight.w700, color: i == index ? Colors.white : B.muted)),
                    ),
                  ],
                ]),
              ),
            ),
          ),
      ]),
    );
  }
}

/* ------------------------------------------------------------------ */
/* Sheets, toasts, celebration                                         */
/* ------------------------------------------------------------------ */

Future<R?> showBSheet<R>(BuildContext context, WidgetBuilder builder) {
  return showModalBottomSheet<R>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    barrierColor: B.navyDeep.withValues(alpha: 0.5),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(B.r4))),
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(top: false, child: builder(context)),
    ),
  );
}

class SheetTitle extends StatelessWidget {
  const SheetTitle(this.title, {super.key, this.hint});
  final String title;
  final String? hint;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Center(child: Container(width: 44, height: 5, decoration: BoxDecoration(color: B.line, borderRadius: BorderRadius.circular(99)))),
        const SizedBox(height: 18),
        Text(title, style: T.h1.copyWith(fontSize: 21)),
        if (hint != null) ...[const SizedBox(height: 6), Text(hint!, style: T.small.copyWith(fontSize: 14))],
      ]),
    );
  }
}

Future<bool> confirmSheet(BuildContext context, {required String title, String? body, required String confirm, required String cancel, bool danger = false, Scene scene = Scene.error}) async {
  final result = await showBSheet<bool>(
    context,
    (context) => Padding(
      padding: const EdgeInsets.fromLTRB(0, 0, 0, 16),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SheetTitle(title, hint: body),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(children: [
            BButton(label: confirm, variant: danger ? BVariant.coral : BVariant.primary, onPressed: () => Navigator.pop(context, true)),
            const SizedBox(height: 10),
            BButton(label: cancel, variant: BVariant.white, onPressed: () => Navigator.pop(context, false)),
          ]),
        ),
      ]),
    ),
  );
  return result == true;
}

enum ToastTone { ok, bad, info }

void toast(BuildContext context, String text, {ToastTone tone = ToastTone.info}) {
  final (icon, color) = switch (tone) {
    ToastTone.ok => (Icons.check_circle_rounded, B.green),
    ToastTone.bad => (Icons.error_rounded, B.coral),
    ToastTone.info => (Icons.info_rounded, B.sky),
  };
  final messenger = ScaffoldMessenger.maybeOf(context);
  messenger?.hideCurrentSnackBar();
  messenger?.showSnackBar(SnackBar(
    behavior: SnackBarBehavior.floating,
    backgroundColor: B.navy,
    elevation: 0,
    margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(B.r2)),
    content: Row(children: [
      Icon(icon, color: color),
      const SizedBox(width: 10),
      Expanded(child: Text(text, style: const TextStyle(fontFamily: B.font, color: Colors.white, fontWeight: FontWeight.w600))),
    ]),
  ));
}

/// Shows the XP the server just awarded, with a short burst. Nothing shows when xp is 0.
void celebrateXp(BuildContext context, int xp, {String? caption}) {
  if (xp <= 0) return;
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  final reduce = MediaQuery.disableAnimationsOf(context);
  late OverlayEntry entry;
  entry = OverlayEntry(builder: (_) => _XpBurst(xp: xp, caption: caption, reduce: reduce, onDone: () => entry.remove()));
  overlay.insert(entry);
}

class _XpBurst extends StatefulWidget {
  const _XpBurst({required this.xp, required this.caption, required this.reduce, required this.onDone});
  final int xp;
  final String? caption;
  final bool reduce;
  final VoidCallback onDone;
  @override
  State<_XpBurst> createState() => _XpBurstState();
}

class _XpBurstState extends State<_XpBurst> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Duration(milliseconds: widget.reduce ? 1600 : 1900));
  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          final pop = widget.reduce ? 1.0 : Curves.elasticOut.transform((t * 2.2).clamp(0, 1));
          final fade = t < 0.8 ? 1.0 : (1 - (t - 0.8) / 0.2);
          return Center(
            child: Opacity(
              opacity: fade.clamp(0, 1),
              child: Stack(alignment: Alignment.center, children: [
                if (!widget.reduce)
                  CustomPaint(size: const Size(260, 260), painter: _ConfettiPainter(Curves.easeOut.transform(t))),
                Transform.scale(
                  scale: pop,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    decoration: BoxDecoration(color: B.yellow, borderRadius: BorderRadius.circular(B.r3), boxShadow: B.lift, border: Border.all(color: B.yellowLip, width: 3)),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.bolt_rounded, color: Color(0xFF3D2D00), size: 34),
                        Text('+${widget.xp} XP', style: const TextStyle(fontFamily: B.font, fontSize: 30, fontWeight: FontWeight.w700, color: Color(0xFF3D2D00), decoration: TextDecoration.none)),
                      ]),
                      if (widget.caption != null) Text(widget.caption!, style: const TextStyle(fontFamily: B.font, fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF5C4600), decoration: TextDecoration.none)),
                    ]),
                  ),
                ),
              ]),
            ),
          );
        },
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t);
  final double t;
  static const _colors = [B.green, B.sky, B.yellow, B.coral, B.purple];
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    for (var i = 0; i < 22; i++) {
      final angle = i / 22 * math.pi * 2;
      final d = 40 + t * (90 + (i % 5) * 12);
      final p = c + Offset(math.cos(angle) * d, math.sin(angle) * d + t * t * 40);
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(angle + t * 6);
      canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-5, -3, 10, 6), const Radius.circular(2)), Paint()..color = _colors[i % 5].withValues(alpha: 1 - t * 0.6));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) => old.t != t;
}
