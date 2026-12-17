import '../utils/session_helper.dart';

class Shift {
  final int id;
  final int? companyId;
  final String? shiftCode;
  final String? description;
  final String? morningIn;
  final String? morningOut;
  final String? afternoonIn;
  final String? afternoonOut;
  final String? eveningIn;
  final String? eveningOut;
  final String? nightIn;
  final String? nightOut;

  /// Saturday / Sunday times (morning and afternoon only). On the weekend
  /// these replace the weekday times; null = no work in that session.
  final String? satMorningIn;
  final String? satMorningOut;
  final String? satAfternoonIn;
  final String? satAfternoonOut;
  final String? sunMorningIn;
  final String? sunMorningOut;
  final String? sunAfternoonIn;
  final String? sunAfternoonOut;
  final String? status;

  const Shift({
    required this.id,
    this.companyId,
    this.shiftCode,
    this.description,
    this.morningIn,
    this.morningOut,
    this.afternoonIn,
    this.afternoonOut,
    this.eveningIn,
    this.eveningOut,
    this.nightIn,
    this.nightOut,
    this.satMorningIn,
    this.satMorningOut,
    this.satAfternoonIn,
    this.satAfternoonOut,
    this.sunMorningIn,
    this.sunMorningOut,
    this.sunAfternoonIn,
    this.sunAfternoonOut,
    this.status,
  });

  String get displayName => shiftCode ?? description ?? 'Shift #$id';

  List<AttendanceSession> get activeSessions {
    final sessions = <AttendanceSession>[];
    if (morningIn != null) sessions.add(AttendanceSession.morning);
    if (afternoonIn != null) sessions.add(AttendanceSession.afternoon);
    if (eveningIn != null) sessions.add(AttendanceSession.evening);
    if (nightIn != null) sessions.add(AttendanceSession.night);
    return sessions;
  }

  /// Scheduled (in, out) of [session] on [date], following the server's rule
  /// (LatenessCalculator::scheduledTime): on Saturday / Sunday the sat_ / sun_
  /// times, morning and afternoon only.
  (String?, String?) timesOn(DateTime date, AttendanceSession session) {
    final weekday = date.weekday;
    if (weekday == DateTime.saturday || weekday == DateTime.sunday) {
      final sat = weekday == DateTime.saturday;
      switch (session) {
        case AttendanceSession.morning:
          return sat ? (satMorningIn, satMorningOut) : (sunMorningIn, sunMorningOut);
        case AttendanceSession.afternoon:
          return sat ? (satAfternoonIn, satAfternoonOut) : (sunAfternoonIn, sunAfternoonOut);
        case AttendanceSession.evening:
        case AttendanceSession.night:
          return (null, null);
      }
    }
    switch (session) {
      case AttendanceSession.morning:
        return (morningIn, morningOut);
      case AttendanceSession.afternoon:
        return (afternoonIn, afternoonOut);
      case AttendanceSession.evening:
        return (eveningIn, eveningOut);
      case AttendanceSession.night:
        return (nightIn, nightOut);
    }
  }

  factory Shift.fromJson(Map<String, dynamic> json) {
    String? t(dynamic v) {
      final s = v as String?;
      return (s == null || s.isEmpty) ? null : s;
    }

    return Shift(
      id: json['id'] as int,
      companyId: json['company_id'] as int?,
      shiftCode: json['shift_code'] as String?,
      description: json['description'] as String?,
      morningIn: t(json['morning_in']),
      morningOut: t(json['morning_out']),
      afternoonIn: t(json['afternoon_in']),
      afternoonOut: t(json['afternoon_out']),
      eveningIn: t(json['evening_in']),
      eveningOut: t(json['evening_out']),
      nightIn: t(json['night_in']),
      nightOut: t(json['night_out']),
      satMorningIn: t(json['sat_morning_in']),
      satMorningOut: t(json['sat_morning_out']),
      satAfternoonIn: t(json['sat_afternoon_in']),
      satAfternoonOut: t(json['sat_afternoon_out']),
      sunMorningIn: t(json['sun_morning_in']),
      sunMorningOut: t(json['sun_morning_out']),
      sunAfternoonIn: t(json['sun_afternoon_in']),
      sunAfternoonOut: t(json['sun_afternoon_out']),
      status: json['status'] as String?,
    );
  }
}
