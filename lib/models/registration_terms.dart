class RegistrationTerms {
  const RegistrationTerms({
    required this.version,
    required this.sections,
    required this.services,
  });

  final String version;
  final List<({String title, String body})> sections;
  final Map<String, String> services;

  factory RegistrationTerms.fromJson(Map<String, Object?> json) {
    final sections = json['sections'];
    final services = json['services'];
    if (sections is! List ||
        sections.isEmpty ||
        services is! List ||
        services.isEmpty) {
      throw const FormatException('Invalid registration terms');
    }
    return RegistrationTerms(
      version: _text(json, 'version'),
      sections: [
        for (final section in sections)
          (title: _text(section, 'title'), body: _text(section, 'body')),
      ],
      services: {
        for (final service in services)
          _text(service, 'id'): _text(service, 'label'),
      },
    );
  }

  static String _text(Object? object, String key) {
    final value = object is Map<String, Object?> ? object[key] : null;
    if (value is String && value.trim().isNotEmpty) return value;
    throw const FormatException('Missing registration text');
  }
}
