import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/common.dart';
import '../../core/settings.dart';
import '../../design_system/theme.dart';
import '../../design_system/widgets.dart';

/// Great-circle bearing to the Kaaba, degrees clockwise from true north.
double qiblaBearing(double lat, double lng) {
  const kaabaLat = 21.4225, kaabaLng = 39.8262, rad = math.pi / 180;
  final dl = (kaabaLng - lng) * rad;
  final y = math.sin(dl);
  final x = math.cos(lat * rad) * math.tan(kaabaLat * rad) - math.sin(lat * rad) * math.cos(dl);
  return (math.atan2(y, x) / rad + 360) % 360;
}

/// Shortest signed turn from [heading] to [target], in -180..180 (positive: turn right).
double turnTo(double heading, double target) => (target - heading + 540) % 360 - 180;

class QiblaScreen extends ConsumerStatefulWidget {
  const QiblaScreen({super.key});
  @override
  ConsumerState<QiblaScreen> createState() => _QiblaState();
}

class _QiblaState extends ConsumerState<QiblaScreen> {
  static const _compass = EventChannel('com.nuckdesign.quranly/compass');
  Stream<Object?>? _events;
  bool _aligned = false;

  @override
  void initState() {
    super.initState();
    final s = ref.read(settingsProvider);
    if (s.hasLocation) _events = _compass.receiveBroadcastStream({'lat': s.num_('lat'), 'lng': s.num_('lng')});
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = Theme.of(context);
    final s = ref.watch(settingsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(t.qibla)),
      body: SafeArea(
        child: !s.hasLocation
            ? Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(t.noLocation, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(onPressed: () => context.pushReplacement('/prayer'), child: Text(t.setLocation)),
                ]),
              )
            : StreamBuilder<Object?>(
                stream: _events,
                builder: (context, snap) {
                  final bearing = qiblaBearing(s.num_('lat'), s.num_('lng'));
                  final data = snap.data as Map<Object?, Object?>?;
                  final heading = (data?['heading'] as num?)?.toDouble();
                  final turn = heading == null ? null : turnTo(heading, bearing);
                  final aligned = turn != null && turn.abs() <= 4;
                  if (aligned && !_aligned) HapticFeedback.mediumImpact();
                  _aligned = aligned;
                  final status = snap.hasError
                      ? t.qiblaNoSensor
                      : turn == null
                          ? ''
                          : aligned
                              ? t.qiblaAligned
                              : turn > 0
                                  ? t.turnRight(turn.round())
                                  : t.turnLeft(-turn.round());
                  return ListView(padding: pagePadding, children: [
                    Text(status, textAlign: TextAlign.center, style: theme.textTheme.titleLarge?.copyWith(color: aligned ? theme.colorScheme.primary : null)),
                    const SizedBox(height: 16),
                    Center(
                      child: SizedBox.square(
                        dimension: 300,
                        child: CustomPaint(painter: _Dial(heading ?? 0, bearing, aligned, theme.colorScheme, t.north)),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(t.qiblaBearing(bearing.round()), textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Text((data?['accuracy'] as int? ?? 3) < 2 ? t.qiblaCalibrate : t.qiblaHint, textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
                  ]);
                },
              ),
      ),
    );
  }
}

/// The dial turns with the phone; the fixed pointer on top is where the phone points.
class _Dial extends CustomPainter {
  _Dial(this.heading, this.bearing, this.aligned, this.c, this.north);
  final double heading, bearing;
  final bool aligned;
  final ColorScheme c;
  final String north;

  @override
  void paint(Canvas canvas, Size size) {
    const rad = math.pi / 180;
    final o = size.center(Offset.zero);
    final r = size.width / 2 - 12;
    canvas.drawCircle(o, r, Paint()..color = c.surfaceContainerLow);
    canvas.drawCircle(
        o,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = aligned ? 5 : 1.5
          ..color = aligned ? c.primary : c.outlineVariant);
    Offset at(double deg, double radius) => o + Offset(math.sin(deg * rad), -math.cos(deg * rad)) * radius;
    for (var d = 0; d < 360; d += 15) {
      canvas.drawLine(at(d - heading, r - (d % 90 == 0 ? 16 : 9)), at(d - heading, r - 4), Paint()..color = c.outline..strokeWidth = d % 90 == 0 ? 2.5 : 1);
    }
    final label = TextPainter(text: TextSpan(text: north, style: TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w800, fontSize: 16, color: c.onSurface)), textDirection: TextDirection.ltr)..layout();
    label.paint(canvas, at(-heading, r - 32) - Offset(label.width / 2, label.height / 2));
    // Needle and Kaaba marker.
    final angle = bearing - heading;
    canvas.drawLine(o, at(angle, r - 62), Paint()..color = Brand.gold..strokeWidth = 6..strokeCap = StrokeCap.round);
    final k = at(angle, r - 42);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: k, width: 34, height: 34), const Radius.circular(5)), Paint()..color = const Color(0xFF151815));
    canvas.drawRect(Rect.fromCenter(center: k - const Offset(0, 7), width: 34, height: 5), Paint()..color = Brand.gold);
    canvas.drawCircle(o, 9, Paint()..color = c.primary);
    canvas.drawPath(
        Path()
          ..moveTo(o.dx - 10, 0)
          ..lineTo(o.dx + 10, 0)
          ..lineTo(o.dx, 16)
          ..close(),
        Paint()..color = c.primary);
  }

  @override
  bool shouldRepaint(_Dial d) => d.heading != heading || d.bearing != bearing || d.aligned != aligned || d.c != c;
}
