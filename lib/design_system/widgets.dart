import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'theme.dart';

/// The nuqta (rhombic dot) from the logo: the app's only ornament, used to mean "a unit of reading".
class Diamond extends StatelessWidget {
  const Diamond({super.key, this.size = 14, this.filled = false, this.color});
  final double size;
  final bool filled;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.secondary;
    return SizedBox.square(
      dimension: size * 1.42,
      child: Center(
        child: Transform.rotate(
          angle: math.pi / 4,
          child: Container(width: size, height: size, decoration: BoxDecoration(color: filled ? c : null, border: Border.all(color: c, width: 1.5))),
        ),
      ),
    );
  }
}

/// Thirty juz as thirty diamonds.
class JuzGrid extends StatelessWidget {
  const JuzGrid({super.key, required this.done, this.current, this.onTap, this.color});
  final Set<int> done;
  final int? current;
  final void Function(int juz)? onTap;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.secondary;
    return LayoutBuilder(builder: (context, box) {
      final cell = box.maxWidth / (onTap == null ? 15 : 6);
      return Wrap(children: [
        for (var j = 1; j <= 30; j++)
          Semantics(
            button: onTap != null,
            label: 'Juz $j',
            selected: done.contains(j),
            child: InkWell(
              onTap: onTap == null ? null : () => onTap!(j),
              customBorder: const CircleBorder(),
              child: SizedBox(
                width: cell.floorToDouble(),
                height: onTap == null ? cell : 52,
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Diamond(size: onTap == null ? math.min(10, cell * .5) : 16, filled: done.contains(j), color: j == current ? Theme.of(context).colorScheme.primary : c),
                  if (onTap != null) Text('$j', style: const TextStyle(fontSize: 12)),
                ]),
              ),
            ),
          ),
      ]);
    });
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
        child: Row(children: [
          Expanded(child: Text(text, style: Theme.of(context).textTheme.titleMedium)),
          if (trailing != null) trailing!,
        ]),
      );
}

/// The heading of a main tab.
class PageTitle extends StatelessWidget {
  const PageTitle(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Semantics(header: true, child: Text(text, style: Theme.of(context).textTheme.headlineMedium)),
      );
}

class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.color, this.onTap});
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Card(
        color: color,
        child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      );
}

/// Related rows share one card, separated by hairlines.
class Group extends StatelessWidget {
  const Group({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Card(
        child: Column(children: [
          for (var i = 0; i < children.length; i++) ...[if (i > 0) const Divider(indent: 16, endIndent: 16), children[i]],
        ]),
      );
}

class IconBadge extends StatelessWidget {
  const IconBadge(this.icon, {super.key, this.size = 40});
  final IconData icon;
  final double size;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: c.secondaryContainer, borderRadius: BorderRadius.circular(size * .3)),
      child: Icon(icon, size: size * .55, color: c.onSecondaryContainer),
    );
  }
}

/// A settings or menu row that opens something.
class NavRow extends StatelessWidget {
  const NavRow({super.key, required this.icon, required this.title, this.subtitle, required this.onTap});
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ListTile(
        leading: IconBadge(icon),
        title: Text(title, style: Theme.of(context).textTheme.bodyLarge),
        subtitle: subtitle == null ? null : Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      );
}

/// Equal-width shortcut buttons with an icon above a short label.
class ActionTile extends StatelessWidget {
  const ActionTile({super.key, required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Panel(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 14),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          IconBadge(icon, size: 44),
          const SizedBox(height: 8),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurface)),
        ]),
      );
}

/// A verse or surah number inside the logo's diamond.
class NumberMark extends StatelessWidget {
  const NumberMark(this.number, {super.key});
  final int number;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return SizedBox.square(
      dimension: 40,
      child: Stack(alignment: Alignment.center, children: [
        Transform.rotate(angle: math.pi / 4, child: Container(width: 27, height: 27, decoration: BoxDecoration(border: Border.all(color: c.secondary, width: 1.2), borderRadius: BorderRadius.circular(5)))),
        Text('$number', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

const _left = 'M248 236C204 196 146 188 92 204C81 207 76 215 76 226L76 368C76 380 84 385 94 382C146 370 204 380 248 414Z';
const _right = 'M264 236C308 196 366 188 420 204C431 207 436 215 436 226L436 368C436 380 428 385 418 382C366 370 308 380 264 414Z';
const _backLeft = 'M248 204C214 160 164 140 112 142C103 142 98 148 98 157L98 180C152 172 206 184 248 212Z';
const _backRight = 'M264 204C298 160 348 140 400 142C409 142 414 148 414 157L414 180C360 172 306 184 264 212Z';
const _star = 'M256.0 66.0L270.1 80.1L289.9 80.1L289.9 99.9L304.0 114.0L289.9 128.1L289.9 147.9L270.1 147.9L256.0 162.0L241.9 147.9L222.1 147.9L222.1 128.1L208.0 114.0L222.1 99.9L222.1 80.1L241.9 80.1Z';

Path _parse(String d) {
  final p = Path();
  for (final m in RegExp(r'([MCLZ])([^MCLZ]*)').allMatches(d)) {
    final n = m[2]!.trim().split(RegExp(r'\s+')).map((e) => double.tryParse(e) ?? 0).toList();
    switch (m[1]) {
      case 'M': p.moveTo(n[0], n[1]);
      case 'L': p.lineTo(n[0], n[1]);
      case 'C': p.cubicTo(n[0], n[1], n[2], n[3], n[4], n[5]);
      default: p.close();
    }
  }
  return p;
}

/// The QURANLY symbol: an open mushaf under an eight-point juz star.
/// [open], [fan] and [star] (0..1) drive the launch animation; 1 is the finished mark.
class QuranlySymbol extends StatelessWidget {
  const QuranlySymbol({super.key, this.size = 96, this.open = 1, this.fan = 1, this.star = 1, this.page, this.accent});
  final double size, open, fan, star;
  final Color? page, accent;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      label: 'QURANLY',
      image: true,
      child: CustomPaint(size: Size.square(size), painter: _SymbolPainter(open, fan, star, page ?? (dark ? Brand.ivory : Brand.emerald), accent ?? (dark ? Brand.gold : const Color(0xFFA8894C)))),
    );
  }
}

class _SymbolPainter extends CustomPainter {
  _SymbolPainter(this.open, this.fan, this.star, this.page, this.accent);
  final double open, fan, star;
  final Color page, accent;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 512);
    canvas.translate(0, 16); // optical centre of the mark

    // Back pages lift out from behind the front pages, turning around the spine.
    final back = Paint()..color = page.withValues(alpha: .55 * fan.clamp(0, 1));
    for (final (d, side) in [(_backLeft, -1), (_backRight, 1)]) {
      canvas.save();
      canvas.translate(256, 236);
      canvas.rotate(side * .16 * (1 - fan));
      canvas.translate(-256, -236 + 30 * (1 - fan));
      canvas.drawPath(_parse(d), back);
      canvas.restore();
    }

    // Front pages open from the spine.
    final front = Paint()..color = page.withValues(alpha: open.clamp(0, 1));
    canvas.save();
    canvas.translate(256, 0);
    canvas.scale(open, 1);
    canvas.translate(-256, 0);
    canvas.drawPath(_parse(_left), front);
    canvas.drawPath(_parse(_right), front);
    canvas.restore();

    // The star rises from the spine and turns into place.
    canvas.translate(256, 114 + 120 * (1 - star));
    canvas.rotate((1 - star) * -1.5708);
    canvas.scale(star.clamp(0, 1.2));
    canvas.translate(-256, -114);
    canvas.drawPath(_parse(_star), Paint()..color = accent.withValues(alpha: star.clamp(0, 1)));
  }

  @override
  bool shouldRepaint(_SymbolPainter o) => o.open != open || o.fan != fan || o.star != star || o.page != page || o.accent != accent;
}
