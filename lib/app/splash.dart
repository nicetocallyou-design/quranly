import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../design_system/theme.dart';
import '../design_system/widgets.dart';

const _field = Color(0xFF11382C);

class Splash extends StatefulWidget {
  const Splash({super.key, required this.onDone});
  final VoidCallback onDone;
  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2800));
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

  double _at(double from, double to, [Curve curve = Curves.easeOutCubic]) => Interval(from, to, curve: curve).transform(_c.value);

  /// Text fades in while sliding up into place.
  Widget _rise(double from, double to, Widget child) {
    final t = _at(from, to);
    return Opacity(opacity: t, child: Transform.translate(offset: Offset(0, 16 * (1 - t)), child: child));
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: const Color(0xFF11382C)),
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          // The first frame is the same flat green as the native launch window.
          final bloom = _at(0, .5);
          final ring = _at(.46, .8);
          return Opacity(
            opacity: 1 - _at(.9, 1, Curves.easeIn),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -.15),
                  radius: 1.15,
                  colors: [Color.lerp(_field, const Color(0xFF22705A), bloom)!, Color.lerp(_field, const Color(0xFF0B2A21), bloom)!],
                ),
              ),
              child: SafeArea(
                child: DefaultTextStyle(
                  style: const TextStyle(fontFamily: 'Jakarta', color: Brand.ivory, decoration: TextDecoration.none),
                  child: Column(children: [
                    const Spacer(),
                    SizedBox.square(
                      dimension: 200,
                      child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
                        // One soft ring of light as the star settles.
                        Positioned(
                          top: -34,
                          child: Transform.scale(
                            scale: .3 + 1.5 * ring,
                            child: Container(
                              width: 120,
                              height: 120,
                              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(width: 1.5, color: Brand.gold.withValues(alpha: ring == 0 ? 0 : .6 * (1 - ring)))),
                            ),
                          ),
                        ),
                        QuranlySymbol(
                          size: 200,
                          page: Brand.ivory,
                          accent: Brand.gold,
                          open: _at(.04, .34, Curves.easeOutBack),
                          fan: _at(.22, .5),
                          star: _at(.34, .66, Curves.easeOutBack),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 12),
                    _rise(.48, .68, const Text('QURANLY', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w700, letterSpacing: 6))),
                    const SizedBox(height: 10),
                    _rise(.58, .76, const Text('ONE JUZ. ONE DAY. ONE COMPLETE QURAN.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Brand.gold))),
                    const Spacer(),
                    Opacity(opacity: _at(.66, .84), child: Text('Designed & Developed by NUCK DESIGN', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: Brand.ivory.withValues(alpha: .75)))),
                    const SizedBox(height: 24),
                  ]),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
