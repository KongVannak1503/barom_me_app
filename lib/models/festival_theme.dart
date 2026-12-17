/// A festival the company admin scheduled (GET /festival-themes/active).
class FestivalTheme {
  final int id;
  final String theme;
  final String? label;
  final String? labelKm;
  final String? title;
  final String? message;

  /// The festival's own greeting / message from the server (used when the
  /// admin leaves title / message empty). Older servers don't send them.
  final String? greeting;
  final String? greetingKm;
  final String? defaultMessage;
  final String? defaultMessageKm;
  final DateTime startsOn;
  final DateTime endsOn;
  final String updatedAt;

  const FestivalTheme({
    required this.id,
    required this.theme,
    this.label,
    this.labelKm,
    this.title,
    this.message,
    this.greeting,
    this.greetingKm,
    this.defaultMessage,
    this.defaultMessageKm,
    required this.startsOn,
    required this.endsOn,
    this.updatedAt = '',
  });

  factory FestivalTheme.fromJson(Map<String, dynamic> json) => FestivalTheme(
        id: (json['id'] as num).toInt(),
        theme: json['theme'] as String? ?? '',
        label: json['label'] as String?,
        labelKm: json['label_km'] as String?,
        title: json['title'] as String?,
        message: json['message'] as String?,
        greeting: json['greeting'] as String?,
        greetingKm: json['greeting_km'] as String?,
        defaultMessage: json['default_message'] as String?,
        defaultMessageKm: json['default_message_km'] as String?,
        startsOn: DateTime.parse(json['starts_on'] as String),
        endsOn: DateTime.parse(json['ends_on'] as String),
        updatedAt: json['updated_at'] as String? ?? '',
      );

  /// Name in the app's language, falling back to English.
  String name(String languageCode) =>
      (languageCode == 'km' ? labelKm : label) ?? label ?? '';

  /// Admin's title, else the festival's greeting in the app's language.
  String? greetingFor(String languageCode) =>
      _text(title) ?? _text(languageCode == 'km' ? greetingKm : greeting);

  /// Admin's message, else the festival's message in the app's language.
  String? messageFor(String languageCode) =>
      _text(message) ?? _text(languageCode == 'km' ? defaultMessageKm : defaultMessage);

  static String? _text(String? s) => (s?.trim().isNotEmpty ?? false) ? s!.trim() : null;

  /// Changes when the admin edits the greeting, so it shows again.
  String get version => '$id:$updatedAt';
}
