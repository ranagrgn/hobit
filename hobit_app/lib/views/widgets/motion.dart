import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Shared animation helpers. All of them show the end state at once when the
/// phone asks for less motion.
extension MotionContext on BuildContext {
  bool get isStill => MediaQuery.disableAnimationsOf(this);

  /// [duration], or no time at all with reduced motion.
  Duration motion(Duration duration) => isStill ? Duration.zero : duration;
}

/// Makes "Reduce Motion" on the iPhone count as [MediaQueryData.disableAnimations].
/// Flutter only sets that flag for the Android setting.
class RespectReduceMotion extends StatefulWidget {
  const RespectReduceMotion({super.key, required this.child});

  final Widget child;

  @override
  State<RespectReduceMotion> createState() => _RespectReduceMotionState();
}

class _RespectReduceMotionState extends State<RespectReduceMotion> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAccessibilityFeatures() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final reduce = View.of(context).platformDispatcher.accessibilityFeatures.reduceMotion;
    return MediaQuery(
      data: media.copyWith(disableAnimations: media.disableAnimations || reduce),
      child: widget.child,
    );
  }
}

/// Tells a tab how often it has been opened, so its entrance animations play
/// on every visit and not once in the background when the app starts.
class PageVisit extends InheritedWidget {
  const PageVisit({super.key, required this.count, required this.since, required super.child});

  /// 0 while the tab has never been opened.
  final int count;

  /// Frame time at which the current visit began.
  final Duration since;

  static PageVisit? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PageVisit>();

  /// Use as a key to replay an animation on every visit.
  static int countOf(BuildContext context) => maybeOf(context)?.count ?? 0;

  @override
  bool updateShouldNotify(PageVisit oldWidget) => count != oldWidget.count;
}

/// The four tabs. Each keeps its state; the opened one slides in from the side
/// it lies on.
class TabPages extends StatefulWidget {
  const TabPages({super.key, required this.index, required this.children});

  final int index;
  final List<Widget> children;

  @override
  State<TabPages> createState() => _TabPagesState();
}

class _TabPagesState extends State<TabPages> with SingleTickerProviderStateMixin {
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    value: 1,
  );
  late final Animation<double> _curve = CurvedAnimation(parent: _enter, curve: Curves.easeOutCubic);

  late final List<int> _visits = List.filled(widget.children.length, 0)..[widget.index] = 1;
  late final List<Duration> _since = List.filled(widget.children.length, _now);
  double _from = 0;

  static Duration get _now => SchedulerBinding.instance.currentSystemFrameTimeStamp;

  @override
  void didUpdateWidget(TabPages oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index == widget.index) return;
    _visits[widget.index]++;
    _since[widget.index] = _now;
    _from = widget.index > oldWidget.index ? 0.12 : -0.12;
    if (context.isStill) {
      _enter.value = 1;
    } else {
      _enter.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _enter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Clipped, so a page never slides over the side navigation.
    return ClipRect(
      child: AnimatedBuilder(
        animation: _curve,
        builder: (context, child) => Opacity(
          // Not from 0: the page fades in on its own, so it would look empty.
          opacity: 0.5 + 0.5 * _curve.value,
          child: FractionalTranslation(
            translation: Offset(_from * (1 - _curve.value), 0),
            child: child,
          ),
        ),
        child: IndexedStack(
          index: widget.index,
          children: [
            for (var i = 0; i < widget.children.length; i++)
              TickerMode(
                enabled: i == widget.index,
                child: PageVisit(count: _visits[i], since: _since[i], child: widget.children[i]),
              ),
          ],
        ),
      ),
    );
  }
}

/// Fades and lifts its child into place, a little later for each [order].
class Appear extends StatefulWidget {
  const Appear({super.key, required this.order, required this.child});

  final int order;
  final Widget child;

  @override
  State<Appear> createState() => _AppearState();
}

class _AppearState extends State<Appear> with SingleTickerProviderStateMixin {
  static const _step = 45;
  static const _length = 480;

  /// Rows that are built later than this (by scrolling) are simply there.
  static const _late = Duration(milliseconds: 600);

  late final int _delay = _step * widget.order.clamp(0, 9);
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _delay + _length),
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Interval(_delay / (_delay + _length), 1, curve: Curves.easeOutCubic),
  );
  int? _visit;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final page = PageVisit.maybeOf(context);
    final visit = page?.count ?? 1;
    if (context.isStill) {
      _controller.value = 1;
    } else if (visit != _visit && visit > 0) {
      final age = page == null
          ? Duration.zero
          : SchedulerBinding.instance.currentSystemFrameTimeStamp - page.since;
      if (_visit == null && age > _late) {
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
      }
    }
    _visit = visit;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      builder: (_, child) => Opacity(
        opacity: _curve.value,
        child: Transform.translate(offset: Offset(0, 28 * (1 - _curve.value)), child: child),
      ),
      child: widget.child,
    );
  }
}

/// Wraps every child except the gaps in an [Appear], one after the other. The
/// header ([header]) stays where it is, so a page is never blank.
List<Widget> staggered(List<Widget> children, {int from = 0, bool header = true}) {
  var order = from;
  return [
    for (final (i, child) in children.indexed)
      if (child is SizedBox || (header && i == 0))
        child
      else
        Appear(
          key: child.key == null ? null : ValueKey(('appear', child.key)),
          order: order++,
          child: child,
        ),
  ];
}

/// Animates from 0 to [value] on every visit, and between values after that.
class CountUp extends StatelessWidget {
  const CountUp({
    super.key,
    required this.value,
    required this.builder,
    this.duration = const Duration(milliseconds: 900),
    this.curve = Curves.easeOutCubic,
  });

  final double value;
  final Duration duration;
  final Curve curve;
  final Widget Function(BuildContext context, double value) builder;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(PageVisit.countOf(context)),
      tween: Tween(begin: 0, end: value),
      duration: context.motion(duration),
      curve: curve,
      builder: (context, v, _) => builder(context, v),
    );
  }
}

/// Gives its child a quick jump whenever [value] changes.
class Bump extends StatefulWidget {
  const Bump({super.key, required this.value, required this.child});

  final Object value;
  final Widget child;

  @override
  State<Bump> createState() => _BumpState();
}

class _BumpState extends State<Bump> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  );
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween<double>(begin: 1, end: 1.22).chain(CurveTween(curve: Curves.easeOut)),
      weight: 30,
    ),
    TweenSequenceItem(
      tween: Tween<double>(begin: 1.22, end: 1).chain(CurveTween(curve: Curves.easeOutBack)),
      weight: 70,
    ),
  ]).animate(_controller);

  @override
  void didUpdateWidget(Bump oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && !context.isStill) _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(scale: _scale, child: widget.child);
}

/// Opens a page as a circle that grows out of the bottom of the screen, where
/// the "Add habit" button is. With reduced motion the page is simply shown.
class GrowRoute<T> extends PageRouteBuilder<T> {
  GrowRoute({required WidgetBuilder builder})
    : super(
        transitionDuration: const Duration(milliseconds: 520),
        reverseTransitionDuration: const Duration(milliseconds: 340),
        pageBuilder: (context, _, _) => builder(context),
        transitionsBuilder: (context, animation, _, child) {
          if (context.isStill) return child;
          final grow = CurvedAnimation(
            parent: animation,
            curve: Curves.easeInOutCubic,
            reverseCurve: Curves.easeInOutCubic,
          );
          return AnimatedBuilder(
            animation: grow,
            builder: (_, child) => ClipPath(
              clipper: _CircleClipper(grow.value),
              // Without a clip once open, scrolling stays cheap.
              clipBehavior: animation.isCompleted ? Clip.none : Clip.antiAlias,
              child: child,
            ),
            child: child,
          );
        },
      );
}

class _CircleClipper extends CustomClipper<Path> {
  const _CircleClipper(this.progress);

  final double progress;

  @override
  Path getClip(Size size) {
    final center = Offset(size.width / 2, size.height * 0.86);
    final reach = Offset(size.width / 2, center.dy).distance;
    return Path()..addOval(Rect.fromCircle(center: center, radius: reach * progress));
  }

  @override
  bool shouldReclip(_CircleClipper old) => old.progress != progress;
}
