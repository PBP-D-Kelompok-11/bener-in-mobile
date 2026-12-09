class SavedPlace {
  const SavedPlace({
    required this.id,
    required this.name,
    required this.address,
    required this.note,
    required this.status,
  });

  factory SavedPlace.fromJson(Map<String, Object?> json) {
    final place = json['place'] as Map<String, Object?>;
    return SavedPlace(
      id: json['id'] as int,
      name: place['name'] as String,
      address: place['address'] as String,
      note: json['note'] as String,
      status: json['status'] as String,
    );
  }

  static const statusLabels = {
    'want': 'Ingin dikunjungi',
    'visited': 'Sudah dikunjungi',
  };

  final int id;
  final String name, address, note, status;

  String get statusLabel => statusLabels[status] ?? status;
}
