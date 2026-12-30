import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../core/common.dart';
import '../../core/settings.dart';
import 'cities.dart';
import 'hero_photo.dart';

/// Asks for location only when the user taps the GPS button.
Future<bool> useGps(AppSettings s) async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) return false;
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
    if (p == LocationPermission.denied || p == LocationPermission.deniedForever) return false;
    final pos = await Geolocator.getLastKnownPosition() ??
        await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 20)));
    await s.setAll({'lat': pos.latitude, 'lng': pos.longitude, 'place': nearestRegion(pos.latitude, pos.longitude)?.$1 ?? 'GPS ${pos.latitude.toStringAsFixed(2)}, ${pos.longitude.toStringAsFixed(2)}'});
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
          final c = await showModalBottomSheet<(String, String, double, double)>(context: context, showDragHandle: true, isScrollControlled: true, builder: (_) => const _CitySheet());
          if (c != null) await s.setAll({'lat': c.$3, 'lng': c.$4, 'place': c.$1});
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

class _CitySheet extends StatefulWidget {
  const _CitySheet();
  @override
  State<_CitySheet> createState() => _CitySheetState();
}

class _CitySheetState extends State<_CitySheet> {
  static final _all = [...cities]..sort((a, b) => a.$1.compareTo(b.$1));
  var _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final found = [for (final c in _all) if ('${c.$1} ${c.$2}'.toLowerCase().contains(q)) c];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.7,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              key: const Key('citySearch'),
              decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: context.t.searchCity),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: found.length,
              itemBuilder: (_, i) => ListTile(title: Text(found[i].$1), subtitle: Text(found[i].$2), onTap: () => Navigator.pop(context, found[i])),
            ),
          ),
        ]),
      ),
    );
  }
}
