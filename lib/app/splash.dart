import 'package:flutter/material.dart';
import '../design_system/widgets.dart';

class Splash extends StatefulWidget {
  const Splash({super.key, required this.onDone});
  final VoidCallback onDone;
  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.of(context).disableAnimations) {
      _c.value = .85;
      Future.delayed(const Duration(milliseconds: 700), () {
        if (mounted) widget.onDone();
      });
    } else {
      _c.forward().whenComplete(widget.onDone);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  double _at(double from, double to) => Interval(from, to, curve: Curves.easeOutCubic).transform(_c.value);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Opacity(
        opacity: 1 - _at(.9, 1),
        child: ColoredBox(
          color: theme.colorScheme.surface,
          child: SafeArea(
            child: DefaultTextStyle(
              style: TextStyle(fontFamily: 'Jakarta', color: theme.colorScheme.onSurface, decoration: TextDecoration.none),
              child: Column(children: [
                const Spacer(),
                QuranlySymbol(size: 144, open: .15 + .85 * _at(0, .45), accentOpacity: _at(.3, .55)),
                const SizedBox(height: 24),
                Opacity(opacity: _at(.4, .65), child: const Text('QURANLY', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w700, letterSpacing: 6))),
                const SizedBox(height: 10),
                Opacity(opacity: _at(.55, .75), child: Text('ONE JUZ. ONE DAY. ONE COMPLETE QURAN.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: theme.colorScheme.secondary))),
                const Spacer(),
                Opacity(opacity: _at(.65, .85), child: const Text('Designed & Developed by NUCK DESIGN', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500))),
                const SizedBox(height: 24),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
