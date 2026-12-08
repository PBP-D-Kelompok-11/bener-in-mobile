import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../data/benerin_api.dart';
import '../theme/app_spacing.dart';
import '../widgets/module_page.dart';
import '../widgets/module_state.dart';

typedef MitraLocation = ({String address, double lat, double lng});

class MitraLocationPage extends StatefulWidget {
  const MitraLocationPage({
    super.key,
    required this.api,
    required this.useMap,
    required this.initialAddress,
  });
  final BenerinApi api;
  final bool useMap;
  final String initialAddress;

  @override
  State<MitraLocationPage> createState() => _MitraLocationPageState();
}

class _MitraLocationPageState extends State<MitraLocationPage> {
  late final _query = TextEditingController(text: widget.initialAddress);
  WebViewController? _map;
  List<MitraLocation> _results = [];
  MitraLocation? _selected;
  bool _busy = false;
  String? _error;
  int _requestVersion = 0;

  @override
  void initState() {
    super.initState();
    if (widget.useMap) {
      _map = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setUserAgent(
          'bener.in-mobile/1.0 (+https://github.com/PBP-D-Kelompok-11/bener-in-mobile)',
        )
        ..addJavaScriptChannel(
          'PinSelected',
          onMessageReceived: (message) {
            final point = jsonDecode(message.message);
            if (point is Map<String, dynamic> &&
                point['lat'] is num &&
                point['lng'] is num) {
              _pickPin(
                (point['lat'] as num).toDouble(),
                (point['lng'] as num).toDouble(),
              );
            }
          },
        )
        ..loadHtmlString(_mapHtml);
    }
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final address = _query.text.trim();
    if (address.length < 5) {
      setState(() => _error = 'Masukkan alamat minimal 5 karakter.');
      return;
    }
    final request = ++_requestVersion;
    setState(() {
      _busy = true;
      _error = null;
      _selected = null;
      _results = [];
    });
    try {
      final rows = await widget.api.searchRegistrationAddress(address);
      if (!mounted || request != _requestVersion) return;
      setState(() {
        _results = [
          for (final row in rows)
            if (row['address'] is String &&
                row['lat'] is num &&
                row['lng'] is num)
              (
                address: row['address'] as String,
                lat: (row['lat'] as num).toDouble(),
                lng: (row['lng'] as num).toDouble(),
              ),
        ];
        if (_results.isEmpty) {
          _error = 'Alamat tidak ditemukan. Coba kata kunci lain.';
        }
      });
    } on ApiException catch (error) {
      if (mounted && request == _requestVersion) {
        setState(() => _error = error.message);
      }
    } finally {
      if (mounted && request == _requestVersion) setState(() => _busy = false);
    }
  }

  Future<void> _pickPin(double lat, double lng) async {
    final request = ++_requestVersion;
    setState(() {
      _busy = true;
      _selected = null;
      _error = null;
    });
    try {
      final result = await widget.api.registrationPinAddress(lat, lng);
      if (!mounted || request != _requestVersion) return;
      final address = result['address'];
      if (address is! String || address.trim().isEmpty) {
        throw const ApiException('Alamat di titik ini tidak ditemukan.');
      }
      setState(() => _selected = (address: address, lat: lat, lng: lng));
    } on ApiException catch (error) {
      if (mounted && request == _requestVersion) {
        setState(() => _error = error.message);
      }
    } finally {
      if (mounted && request == _requestVersion) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.useMap ? 'Tandai lokasi usaha' : 'Cari alamat usaha',
        ),
      ),
      body: ModulePage(
        children: [
          if (widget.useMap) ...[
            const Text(
              'Geser peta lalu ketuk lokasi usaha untuk memasang pin.',
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(height: 360, child: WebViewWidget(controller: _map!)),
            const SizedBox(height: AppSpacing.xs),
            const Text('© OpenStreetMap contributors'),
          ] else ...[
            TextField(
              controller: _query,
              decoration: const InputDecoration(labelText: 'Alamat usaha'),
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _search(),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton.icon(
              onPressed: _busy ? null : _search,
              icon: const Icon(Icons.search),
              label: const Text('Cari alamat'),
            ),
            for (final location in _results)
              ListTile(
                title: Text(location.address),
                subtitle: Text(
                  '${location.lat.toStringAsFixed(6)}, ${location.lng.toStringAsFixed(6)}',
                ),
                selected: selected == location,
                leading: Icon(
                  selected == location
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                ),
                onTap: () => setState(() => _selected = location),
              ),
          ],
          if (_busy) const LinearProgressIndicator(),
          if (_error case final message?)
            ModuleState(
              icon: Icons.error_outline,
              message: message,
              isError: true,
            ),
          if (selected != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(selected.address),
            Text(
              '${selected.lat.toStringAsFixed(6)}, ${selected.lng.toStringAsFixed(6)}',
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            onPressed: selected == null || _busy
                ? null
                : () => Navigator.pop(context, selected),
            child: const Text('Konfirmasi lokasi'),
          ),
        ],
      ),
    );
  }
}

const _mapHtml = '''<!doctype html>
<html><head><meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1">
<link rel="stylesheet" href="https://unpkg.com/leaflet@1.9.4/dist/leaflet.css">
<style>html,body,#map{height:100%;margin:0} .leaflet-control-attribution{font-size:11px!important}</style>
</head><body><div id="map"></div>
<script src="https://unpkg.com/leaflet@1.9.4/dist/leaflet.js"></script>
<script>
const map=L.map('map').setView([-6.36,106.83],13);
L.tileLayer('https://tile.openstreetmap.org/{z}/{x}/{y}.png', {maxZoom:19, attribution:'&copy; OpenStreetMap contributors'}).addTo(map);
let pin;
map.on('click', function(event) {
 if(pin) pin.setLatLng(event.latlng); else pin=L.marker(event.latlng).addTo(map);
 PinSelected.postMessage(JSON.stringify({lat:event.latlng.lat,lng:event.latlng.lng}));
});
</script></body></html>''';
