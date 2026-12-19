import 'package:flutter/foundation.dart';

/// How a reminder sounds. Android fixes sound and vibration per notification
/// channel, so each choice has its own channel (see ReminderService).
enum ReminderSound { soundAndVibrate, vibrateOnly, silent }

/// Settings → Reminders. Off by default: turning one on asks for permission
/// to show notifications.
@immutable
class ReminderSettings {
  final bool checkIn;
  final int checkInMinutes;
  final bool checkOut;
  final int checkOutMinutes;
  final ReminderSound sound;

  /// Minutes relative to the shift time: positive = before, 0 = at the time,
  /// negative = after (a "did you forget?" reminder). Listed earliest first.
  static const checkInChoices = [30, 15, 10, 5, 0, -5, -10, -15, -30];
  static const checkOutChoices = [10, 5, 0, -5, -10, -15, -30];

  const ReminderSettings({
    this.checkIn = false,
    this.checkInMinutes = 10,
    this.checkOut = false,
    this.checkOutMinutes = 5,
    this.sound = ReminderSound.soundAndVibrate,
  });

  bool get anyOn => checkIn || checkOut;

  ReminderSettings copyWith({
    bool? checkIn,
    int? checkInMinutes,
    bool? checkOut,
    int? checkOutMinutes,
    ReminderSound? sound,
  }) {
    return ReminderSettings(
      checkIn: checkIn ?? this.checkIn,
      checkInMinutes: checkInMinutes ?? this.checkInMinutes,
      checkOut: checkOut ?? this.checkOut,
      checkOutMinutes: checkOutMinutes ?? this.checkOutMinutes,
      sound: sound ?? this.sound,
    );
  }

  Map<String, dynamic> toJson() => {
        'check_in': checkIn,
        'check_in_minutes': checkInMinutes,
        'check_out': checkOut,
        'check_out_minutes': checkOutMinutes,
        'sound': sound.name,
      };

  /// Unknown or broken values fall back to the defaults, never throw.
  factory ReminderSettings.fromJson(Map<String, dynamic> json) {
    const d = ReminderSettings();
    int pick(dynamic v, List<int> choices, int fallback) =>
        v is int && choices.contains(v) ? v : fallback;
    return ReminderSettings(
      checkIn: json['check_in'] == true,
      checkInMinutes: pick(json['check_in_minutes'], checkInChoices, d.checkInMinutes),
      checkOut: json['check_out'] == true,
      checkOutMinutes: pick(json['check_out_minutes'], checkOutChoices, d.checkOutMinutes),
      sound: ReminderSound.values.firstWhere(
        (s) => s.name == json['sound'],
        orElse: () => d.sound,
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ReminderSettings &&
      other.checkIn == checkIn &&
      other.checkInMinutes == checkInMinutes &&
      other.checkOut == checkOut &&
      other.checkOutMinutes == checkOutMinutes &&
      other.sound == sound;

  @override
  int get hashCode => Object.hash(checkIn, checkInMinutes, checkOut, checkOutMinutes, sound);
}
