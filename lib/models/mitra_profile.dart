import '../data/benerin_api.dart';

class MitraProfile {
  const MitraProfile({
    required this.id,
    required this.name,
    required this.address,
    required this.layanan,
    required this.phone,
    this.lat,
    this.lng,
  });

  final int id;
  final String name;
  final String address;
  final List<String> layanan;
  final String phone;
  final double? lat;
  final double? lng;

  factory MitraProfile.fromJson(ApiJson json) {
    final rawLayanan = json['layanan'];
    final services = <String>[];
    if (rawLayanan is List) {
      for (final item in rawLayanan) {
        if (item is String && item.trim().isNotEmpty) {
          services.add(item.trim());
        }
      }
    } else if (rawLayanan is String && rawLayanan.trim().isNotEmpty) {
      services.addAll(
        rawLayanan
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty),
      );
    }

    return MitraProfile(
      id: json['id'] is int ? json['id'] as int : 0,
      name: '${json['name'] ?? ''}',
      address: '${json['address'] ?? ''}',
      layanan: services,
      phone: '${json['phone'] ?? ''}',
      lat: json['lat'] is num ? (json['lat'] as num).toDouble() : null,
      lng: json['lng'] is num ? (json['lng'] as num).toDouble() : null,
    );
  }
}