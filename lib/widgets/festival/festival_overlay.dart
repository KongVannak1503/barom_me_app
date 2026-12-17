import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/app_localizations.dart';
import '../../models/festival_theme.dart';
import '../../providers/festival_provider.dart';
import 'festival_looks.dart';
import 'festival_painter.dart';

/// Drawn above every screen while a festival runs (the top bar and navigation
/// colours come from festiveTheme in app.dart):
///  * the festival effect — snow, confetti, lanterns, rising lights… — all the time;
///  * a small greeting at the top (✕ closes it, remembered);
///  * a small floating icon: tap switches the festival style off (the icon
///    stays, grey) and on again; drag it anywhere, it settles at the nearest
///    side and stays there.
///
/// It sits in MaterialApp.builder, above the Navigator, where there is no
/// Overlay: so no Tooltip here (it needs one) — use Semantics labels instead.
class FestivalOverlay extends ConsumerWidget {
  const FestivalOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final festival = ref.watch(festivalProvider);
    final theme = festival.theme;
    if (theme == null) return const SizedBox.shrink();

    final on = festival.visible;
    final look = lookFor(theme.theme);
    final notifier = ref.read(festivalProvider.notifier);
    final padding = MediaQuery.paddingOf(context);

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          if (on)
            Positioned.fill(
              child: FestivalEffectLayer(key: ValueKey(theme.theme), look: look, top: padding.top, barBottom: padding.top + kToolbarHeight),
            ),
          if (festival.dismissed == FestivalDismissed.none)
            Positioned(
              left: 12,
              right: 12,
              top: padding.top + kToolbarHeight + 10, // just below the top bar
              child: Center(
                child: FestivalGreeting(theme: theme, look: look, onClose: () => notifier.dismiss(FestivalDismissed.card)),
              ),
            ),
          Positioned.fill(
            child: FestivalIconButton(
              look: look,
              on: on,
              festivalName: theme.name(Localizations.localeOf(context).languageCode),
              onTap: notifier.toggleStyle,
            ),
          ),
        ],
      ),
    );
  }
}

/// Small greeting: festival icon, title, message, ✕. Tucks itself into the
/// small icon after [autoClose] (the thin bar shows the time left).
class FestivalGreeting extends StatefulWidget {
  const FestivalGreeting({
    super.key,
    required this.theme,
    required this.look,
    required this.onClose,
    this.autoClose = const Duration(seconds: 10),
  });

  final FestivalTheme theme;
  final FestivalLook look;
  final VoidCallback onClose;
  final Duration autoClose;

  @override
  State<FestivalGreeting> createState() => _FestivalGreetingState();
}

class _FestivalGreetingState extends State<FestivalGreeting> with SingleTickerProviderStateMixin {
  late final AnimationController _countdown = AnimationController(vsync: this, duration: widget.autoClose)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.onClose();
    })
    ..forward();

  @override
  void dispose() {
    _countdown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = widget.theme;
    final look = widget.look;
    final lang = Localizations.localeOf(context).languageCode;
    final title = theme.greetingFor(lang) ?? l10n.festivalHappy(theme.name(lang));
    final message = theme.messageFor(lang) ?? l10n.festivalDefaultMessage;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
        builder: (_, v, child) => Transform.translate(
          offset: Offset(0, -14 * (1 - v)),
          child: Opacity(opacity: v, child: child),
        ),
        child: Container(
          decoration: BoxDecoration(
            gradient: look.gradient,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
            boxShadow: [BoxShadow(color: look.colors.last.withValues(alpha: 0.35), blurRadius: 18, offset: const Offset(0, 8))],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 4, 8),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.16),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
                      ),
                      child: Text(look.icon, style: const TextStyle(fontSize: 22)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700, letterSpacing: 0.1),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            message,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 13, height: 1.3),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      key: const Key('festival-card-close'),
                      visualDensity: VisualDensity.compact,
                      icon: Icon(Icons.close, color: Colors.white, size: 20, semanticLabel: l10n.festivalClose),
                      onPressed: widget.onClose,
                    ),
                  ],
                ),
              ),
              AnimatedBuilder(
                animation: _countdown,
                builder: (_, __) => Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: 1 - _countdown.value,
                    child: Container(height: 3, color: Colors.white.withValues(alpha: 0.55)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The small festival icon, laid over the whole screen. Tap switches the
/// festival style off / on. Drag moves it; let go and it glides to the nearest
/// side (like a chat bubble), so it never sits in the middle of a screen. The
/// place is remembered on this phone.
class FestivalIconButton extends StatefulWidget {
  const FestivalIconButton({super.key, required this.look, required this.on, required this.festivalName, required this.onTap});

  final FestivalLook look;
  final bool on;
  final String festivalName;
  final VoidCallback onTap;

  static const prefsKey = 'festival_icon_position';
  static const size = 48.0;

  @override
  State<FestivalIconButton> createState() => _FestivalIconButtonState();
}

class _FestivalIconButtonState extends State<FestivalIconButton> {
  static const _margin = 12.0;
  static const _bottomBar = 80.0; // keep clear of the bottom navigation

  bool _right = true;
  double _y = 0.85; // 0 = just under the top bar, 1 = just above the bottom bar
  Offset? _drag; // top-left while the finger is down

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs) {
      final parts = prefs.getString(FestivalIconButton.prefsKey)?.split(',');
      final y = parts != null && parts.length == 2 ? double.tryParse(parts[1]) : null;
      if (!mounted || y == null) return;
      setState(() {
        _right = parts![0] == 'r';
        _y = y.clamp(0.0, 1.0);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final padding = MediaQuery.paddingOf(context);
    const size = FestivalIconButton.size;

    return LayoutBuilder(
      builder: (context, box) {
        final minY = padding.top + kToolbarHeight + 8;
        final maxY = (box.maxHeight - padding.bottom - _bottomBar - size).clamp(minY, double.infinity);
        final rest = Offset(_right ? box.maxWidth - _margin - size : _margin, minY + _y * (maxY - minY));
        final pos = _drag ?? rest;

        Offset clampToScreen(Offset o) =>
            Offset(o.dx.clamp(0.0, box.maxWidth - size), o.dy.clamp(padding.top, box.maxHeight - padding.bottom - size));

        return Stack(
          children: [
            AnimatedPositioned(
              duration: _drag == null ? const Duration(milliseconds: 280) : Duration.zero,
              curve: Curves.easeOutCubic,
              left: pos.dx,
              top: pos.dy,
              child: Semantics(
                button: true,
                toggled: widget.on,
                label: widget.on ? l10n.festivalHide : l10n.festivalShow,
                hint: widget.festivalName,
                child: GestureDetector(
                  key: const Key('festival-icon'),
                  onTap: widget.onTap,
                  onPanStart: (_) => setState(() => _drag = pos),
                  onPanUpdate: (d) => setState(() => _drag = clampToScreen((_drag ?? pos) + d.delta)),
                  onPanEnd: (_) => _settle(_drag ?? pos, box.maxWidth, minY, maxY),
                  onPanCancel: () => _settle(_drag ?? pos, box.maxWidth, minY, maxY),
                  child: AnimatedScale(scale: _drag != null ? 1.12 : 1, duration: const Duration(milliseconds: 150), child: _bubble()),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Nearest side, same height; remembered.
  void _settle(Offset at, double width, double minY, double maxY) {
    setState(() {
      _right = at.dx + FestivalIconButton.size / 2 > width / 2;
      _y = maxY > minY ? ((at.dy - minY) / (maxY - minY)).clamp(0.0, 1.0) : 0;
      _drag = null;
    });
    SharedPreferences.getInstance().then(
      (prefs) => prefs.setString(FestivalIconButton.prefsKey, '${_right ? 'r' : 'l'},${_y.toStringAsFixed(3)}'),
    );
  }

  Widget _bubble() {
    final on = widget.on;
    final bubble = AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: FestivalIconButton.size,
      height: FestivalIconButton.size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: widget.look.gradient,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: _drag != null ? 0.32 : 0.22),
            blurRadius: _drag != null ? 16 : 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Text(widget.look.icon, style: const TextStyle(fontSize: 23)),
    );
    // Off: solid grey, so it is clear the style is off without text showing through.
    return on ? bubble : ColorFiltered(colorFilter: const ColorFilter.matrix(_grey), child: bubble);
  }

  static const _grey = <double>[
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0, 0, 0, 1, 0,
  ];
}

/// The festival's particles and top bar decoration (see FestivalPainter).
/// Never takes taps; still when the phone asks for reduced motion.
class FestivalEffectLayer extends StatefulWidget {
  const FestivalEffectLayer({super.key, required this.look, required this.top, required this.barBottom});

  final FestivalLook look;
  final double top;
  final double barBottom;

  @override
  State<FestivalEffectLayer> createState() => _FestivalEffectLayerState();
}

class _FestivalEffectLayerState extends State<FestivalEffectLayer> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _time = ValueNotifier<double>(0);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) => _time.value = elapsed.inMicroseconds / 1e6);
    final reduceMotion = WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations;
    if (reduceMotion) {
      _time.value = 20; // calm, still frame
    } else {
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          key: const Key('festival-effect'),
          painter: FestivalPainter(look: widget.look, time: _time, top: widget.top, barBottom: widget.barBottom),
          size: Size.infinite,
        ),
      ),
    );
  }
}
