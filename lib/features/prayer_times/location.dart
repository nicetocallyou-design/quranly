import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../core/common.dart';
import '../../core/settings.dart';
import 'cities.dart';

/// Asks for location only when the user taps the GPS button.
Future<bool> useGps(AppSettings s) async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) return false;
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
    if (p == LocationPermission.denied || p == LocationPermission.deniedForever) return false;
    final pos = await Geolocator.getLastKnownPosition() ??
        await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 20)));
    await s.setAll({'lat': pos.latitude, 'lng': pos.longitude, 'place': 'GPS ${pos.latitude.toStringAsFixed(2)}, ${pos.longitude.toStringAsFixed(2)}'});
    return true;
  } catch (_) {
    return false;
  }
}

class LocationPicker extends StatelessWidget {
  const LocationPicker(this.s, {super.key});
  final AppSettings s;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(t.gpsWhy),
      const SizedBox(height: 8),
      if (s.hasLocation) ListTile(leading: const Icon(Icons.place), title: Text(s.get<String?>('place') ?? '')),
      FilledButton.icon(
        onPressed: () async {
          final ok = await useGps(s);
          if (!ok && context.mounted) context.toast(context.t.gpsFail);
        },
        icon: const Icon(Icons.my_location),
        label: Text(t.useGps),
      ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        icon: const Icon(Icons.location_city),
        label: Text(t.chooseCity),
        onPressed: () async {
          final c = await showModalBottomSheet<(String, double, double)>(
            context: context,
            showDragHandle: true,
            builder: (sheet) => ListView(children: [
              for (final c in [...cities]..sort((a, b) => a.$1.compareTo(b.$1))) ListTile(title: Text(c.$1), onTap: () => Navigator.pop(sheet, c)),
            ]),
          );
          if (c != null) await s.setAll({'lat': c.$2, 'lng': c.$3, 'place': c.$1});
        },
      ),
      TextButton(
        onPressed: () async {
          final lat = TextEditingController(), lng = TextEditingController();
          final ok = await showDialog<bool>(
            context: context,
            builder: (d) => AlertDialog(
              title: Text(d.t.manualCoords),
              content: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(controller: lat, keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true), decoration: InputDecoration(labelText: d.t.latitude)),
                TextField(controller: lng, keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true), decoration: InputDecoration(labelText: d.t.longitude)),
              ]),
              actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: Text(d.t.cancel)), FilledButton(onPressed: () => Navigator.pop(d, true), child: Text(d.t.save))],
            ),
          );
          final a = double.tryParse(lat.text.replaceAll(',', '.')), b = double.tryParse(lng.text.replaceAll(',', '.'));
          if (ok == true && a != null && b != null && a.abs() <= 65 && b.abs() <= 180) {
            await s.setAll({'lat': a, 'lng': b, 'place': '${a.toStringAsFixed(2)}, ${b.toStringAsFixed(2)}'});
          } else if (ok == true && context.mounted) {
            context.toast(context.t.failed);
          }
        },
        child: Text(t.manualCoords),
      ),
    ]);
  }
}
