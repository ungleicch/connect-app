import 'package:material_ui/material_ui.dart';

import '../domain/registration.dart';

/// Icon and colors for each preset avatar, matching the user manual.
class _AvatarStyle {
  const _AvatarStyle(this.icon, this.color, this.background);

  final IconData icon;
  final Color color;
  final Color background;
}

const Map<String, _AvatarStyle> _styles = {
  'avatar_explorer': _AvatarStyle(
    Icons.landscape,
    Color(0xFF3F6B52),
    Color(0xFFE3EEE6),
  ),
  'avatar_dreamer': _AvatarStyle(
    Icons.nightlight_round,
    Color(0xFF4B4A8C),
    Color(0xFFE6E6F2),
  ),
  'avatar_thinker': _AvatarStyle(
    Icons.menu_book,
    Color(0xFF8A6A3C),
    Color(0xFFF0EADF),
  ),
  'avatar_listener': _AvatarStyle(
    Icons.music_note,
    Color(0xFF9C3D5A),
    Color(0xFFF3E4E9),
  ),
  'avatar_optimist': _AvatarStyle(
    Icons.wb_sunny,
    Color(0xFFC8642E),
    Color(0xFFF7E7DD),
  ),
  'avatar_calm': _AvatarStyle(
    Icons.waves,
    Color(0xFF3D6680),
    Color(0xFFE2ECF1),
  ),
  'avatar_grower': _AvatarStyle(
    Icons.spa,
    Color(0xFF5A7A2E),
    Color(0xFFE8EFDD),
  ),
  'avatar_maker': _AvatarStyle(
    Icons.auto_awesome,
    Color(0xFF6A4A8C),
    Color(0xFFECE5F3),
  ),
};

/// A preset avatar: an icon on a soft colored circle.
///
/// To use pictures instead later, swap the [Icon] for `Image.asset` here.
/// Nothing else in the app needs to change.
class AvatarImage extends StatelessWidget {
  const AvatarImage({
    super.key,
    required this.preset,
    this.size = 56,
    this.selected = false,
  });

  final AvatarPreset preset;
  final double size;

  /// Draws a dark ring, as on the avatar picker.
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final style =
        _styles[preset.id] ??
        const _AvatarStyle(Icons.person, Color(0xFF6B645C), Color(0xFFE4DDD2));
    return Semantics(
      label: preset.title,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: style.background,
          shape: BoxShape.circle,
          border: selected
              ? Border.all(color: const Color(0xFF1F1A17), width: size * 0.05)
              : null,
        ),
        alignment: Alignment.center,
        child: Icon(style.icon, color: style.color, size: size * 0.48),
      ),
    );
  }
}
