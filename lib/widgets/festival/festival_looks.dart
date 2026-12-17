import 'package:flutter/material.dart';

/// Particles drawn over every screen while a festival runs.
enum ParticleKind {
  snow, // dots and six-arm crystals drifting down
  confetti, // paper pieces flipping as they fall
  petals, // flower petals tumbling
  leaves, // leaves and rice grains
  sparkles, // gold glitter twinkling as it falls
  orbs, // warm lights floating up (floating lanterns, candles)
  fireworks, // bursts in the upper part of the screen
}

/// Decoration hanging from the bottom edge of the top bar.
enum HeaderDecor { lights, bunting, lanterns, waves }

/// How each festival styles the app. Same keys, colours and artwork as the web
/// app (hrms-fronted src/modules/festival-themes/themes.ts) — keep them in step.
class FestivalLook {
  final String icon;

  /// Gradient of the icon and greeting.
  final List<Color> colors;

  /// Top bar colour (white text stays readable).
  final Color bar;

  /// Selected item colour of the bottom navigation.
  final Color accent;

  final List<ParticleKind> particles;
  final List<Color> palette;
  final HeaderDecor header;
  final List<Color> decor;

  /// Snow resting on the top bar's bottom edge.
  final bool snowCap;

  const FestivalLook({
    required this.icon,
    required this.colors,
    required this.bar,
    required this.accent,
    required this.particles,
    required this.palette,
    required this.header,
    required this.decor,
    this.snowCap = false,
  });

  LinearGradient get gradient => LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight);
}

const festivalLooks = <String, FestivalLook>{
  'christmas': FestivalLook(
    icon: '🎄',
    colors: [Color(0xFF166534), Color(0xFFB91C1C)],
    bar: Color(0xFF14532D),
    accent: Color(0xFFDC2626),
    particles: [ParticleKind.snow],
    palette: [Colors.white],
    header: HeaderDecor.lights,
    decor: [Color(0xFFEF4444), Color(0xFFFBBF24), Color(0xFF22C55E), Color(0xFF3B82F6)],
    snowCap: true,
  ),
  'new_year': FestivalLook(
    icon: '🎆',
    colors: [Color(0xFF6D28D9), Color(0xFF1E1B4B)],
    bar: Color(0xFF312E81),
    accent: Color(0xFFF59E0B),
    particles: [ParticleKind.confetti, ParticleKind.fireworks],
    palette: [Color(0xFFF59E0B), Color(0xFFEC4899), Color(0xFF06B6D4), Color(0xFF84CC16), Color(0xFF8B5CF6)],
    header: HeaderDecor.lights,
    decor: [Color(0xFFFDE68A), Color(0xFFFFFFFF), Color(0xFFF59E0B)],
  ),
  'chinese_new_year': FestivalLook(
    icon: '🧧',
    colors: [Color(0xFFB91C1C), Color(0xFFD97706)],
    bar: Color(0xFF991B1B),
    accent: Color(0xFFF59E0B),
    particles: [ParticleKind.sparkles],
    palette: [Color(0xFFFBBF24), Color(0xFFFDE68A), Color(0xFFF59E0B)],
    header: HeaderDecor.lanterns,
    decor: [Color(0xFFDC2626), Color(0xFFF59E0B)],
  ),
  'khmer_new_year': FestivalLook(
    icon: '🎊',
    colors: [Color(0xFFEA580C), Color(0xFFBE123C)],
    bar: Color(0xFFC2410C),
    accent: Color(0xFFFACC15),
    particles: [ParticleKind.petals],
    palette: [Color(0xFFFDE047), Color(0xFFF9A8D4), Color(0xFFFB923C), Color(0xFFFFFBEB)],
    header: HeaderDecor.bunting,
    decor: [Color(0xFF032EA1), Color(0xFFE00025), Color(0xFFFACC15), Color(0xFFFFFFFF), Color(0xFF16A34A)],
  ),
  'water_festival': FestivalLook(
    icon: '🚣',
    colors: [Color(0xFF0284C7), Color(0xFF1E3A8A)],
    bar: Color(0xFF1E3A8A),
    accent: Color(0xFF38BDF8),
    particles: [ParticleKind.orbs],
    palette: [Color(0xFFFDE68A), Color(0xFFFBBF24), Color(0xFFFFF7ED)],
    header: HeaderDecor.waves,
    decor: [Color(0xFFFFFFFF), Color(0xFFBAE6FD)],
  ),
  'pchum_ben': FestivalLook(
    icon: '🪷',
    colors: [Color(0xFFD97706), Color(0xFF78350F)],
    bar: Color(0xFF78350F),
    accent: Color(0xFFF59E0B),
    particles: [ParticleKind.orbs],
    palette: [Color(0xFFFCD34D), Color(0xFFF59E0B), Color(0xFFFDBA74)],
    header: HeaderDecor.lights,
    decor: [Color(0xFFFCD34D), Color(0xFFFBBF24)],
  ),
  'visak_bochea': FestivalLook(
    icon: '🪷',
    colors: [Color(0xFFF59E0B), Color(0xFF92400E)],
    bar: Color(0xFF92400E),
    accent: Color(0xFFFBBF24),
    particles: [ParticleKind.orbs],
    palette: [Color(0xFFFEF3C7), Color(0xFFFDE68A), Color(0xFFFFFFFF)],
    header: HeaderDecor.lights,
    decor: [Color(0xFFFEF3C7), Color(0xFFFDE68A)],
  ),
  'royal_ploughing': FestivalLook(
    icon: '🌾',
    colors: [Color(0xFF4D7C0F), Color(0xFF365314)],
    bar: Color(0xFF3F6212),
    accent: Color(0xFFA3E635),
    particles: [ParticleKind.leaves],
    palette: [Color(0xFF65A30D), Color(0xFF84CC16), Color(0xFFEAB308), Color(0xFF4D7C0F)],
    header: HeaderDecor.bunting,
    decor: [Color(0xFF65A30D), Color(0xFFFACC15), Color(0xFFFFFFFF)],
  ),
  'independence_day': FestivalLook(
    icon: '🎆',
    colors: [Color(0xFF032EA1), Color(0xFFE00025)],
    bar: Color(0xFF032EA1),
    accent: Color(0xFFE00025),
    particles: [ParticleKind.fireworks],
    palette: [Color(0xFFE00025), Color(0xFF3B82F6), Color(0xFFFBBF24)],
    header: HeaderDecor.bunting,
    decor: [Color(0xFF032EA1), Color(0xFFE00025), Color(0xFFFFFFFF)],
  ),
};

FestivalLook lookFor(String key) => festivalLooks[key] ?? festivalLooks['new_year']!;

/// The app's theme with the festival's top bar and navigation colours. Layout,
/// buttons and text stay as they are.
ThemeData festiveTheme(ThemeData base, FestivalLook look) => base.copyWith(
      appBarTheme: base.appBarTheme.copyWith(backgroundColor: look.bar, foregroundColor: Colors.white),
      navigationBarTheme: base.navigationBarTheme.copyWith(indicatorColor: look.accent.withValues(alpha: 0.85)),
    );
