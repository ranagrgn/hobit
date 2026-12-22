import 'dart:math';

// The position of a value is what gets saved: add new ones at the end and
// never reorder them.

enum AvatarSkin { porcelain, light, warm, tan, brown, deep }

enum AvatarHair { long, bob, curly, quiff, topKnot, braids, headscarf, none }

/// Colour of the hair and beard.
enum AvatarShade { black, brown, chestnut, blonde, orange, pink, blue, green }

enum AvatarEyes { wide, side, lashes, laughing, sleepy, wink, star, heart }

enum AvatarMouth { smile, laugh, teeth, smirk, surprised, tongue, lips, calm }

enum AvatarBeard { none, moustache, goatee, full }

enum AvatarHat { none, bucket, beanie, cap, crown, party, flower, bow }

enum AvatarGlasses { none, round, square, sun }

enum AvatarExtra { none, earrings, freckles, star, headphones, plaster }

/// Colour of the hat, glasses and other things worn.
enum AvatarColor { grass, coral, sky, sunny, violet, berry, teal, ocean, orange, lime }

/// A drawn head put together from a few choices. It is stored as a short text
/// such as "1.3.1.0.0.0.0.0.0.0", so no picture is ever uploaded.
class Avatar {
  const Avatar({
    this.skin = AvatarSkin.light,
    this.hair = AvatarHair.quiff,
    this.shade = AvatarShade.brown,
    this.eyes = AvatarEyes.wide,
    this.mouth = AvatarMouth.smile,
    this.beard = AvatarBeard.none,
    this.hat = AvatarHat.none,
    this.glasses = AvatarGlasses.none,
    this.extra = AvatarExtra.none,
    this.color = AvatarColor.grass,
  });

  final AvatarSkin skin;
  final AvatarHair hair;
  final AvatarShade shade;
  final AvatarEyes eyes;
  final AvatarMouth mouth;
  final AvatarBeard beard;
  final AvatarHat hat;
  final AvatarGlasses glasses;
  final AvatarExtra extra;
  final AvatarColor color;

  factory Avatar.random([Random? random]) {
    final r = random ?? Random();
    T pick<T>(List<T> values) => values[r.nextInt(values.length)];
    // Mostly without, so that the face is not hidden under everything at once.
    T maybe<T>(List<T> values) => r.nextInt(5) < 3 ? values.first : pick(values);
    return Avatar(
      skin: pick(AvatarSkin.values),
      hair: pick(AvatarHair.values),
      shade: pick(AvatarShade.values),
      eyes: pick(AvatarEyes.values),
      mouth: pick(AvatarMouth.values),
      beard: maybe(AvatarBeard.values),
      hat: maybe(AvatarHat.values),
      glasses: maybe(AvatarGlasses.values),
      extra: maybe(AvatarExtra.values),
      color: pick(AvatarColor.values),
    );
  }

  Avatar copyWith({
    AvatarSkin? skin,
    AvatarHair? hair,
    AvatarShade? shade,
    AvatarEyes? eyes,
    AvatarMouth? mouth,
    AvatarBeard? beard,
    AvatarHat? hat,
    AvatarGlasses? glasses,
    AvatarExtra? extra,
    AvatarColor? color,
  }) =>
      Avatar(
        skin: skin ?? this.skin,
        hair: hair ?? this.hair,
        shade: shade ?? this.shade,
        eyes: eyes ?? this.eyes,
        mouth: mouth ?? this.mouth,
        beard: beard ?? this.beard,
        hat: hat ?? this.hat,
        glasses: glasses ?? this.glasses,
        extra: extra ?? this.extra,
        color: color ?? this.color,
      );

  String get code => [skin, hair, shade, eyes, mouth, beard, hat, glasses, extra, color]
      .map((e) => e.index)
      .join('.');

  /// Null when there is no avatar or the text is not a valid one. A part that
  /// only a newer version of the app knows falls back to the first choice.
  static Avatar? tryParse(String? code) {
    final parts = code?.split('.').map(int.tryParse).toList();
    if (parts == null || parts.length != 10 || parts.contains(null)) return null;
    T at<T>(List<T> values, int i) =>
        parts[i]! >= 0 && parts[i]! < values.length ? values[parts[i]!] : values.first;
    return Avatar(
      skin: at(AvatarSkin.values, 0),
      hair: at(AvatarHair.values, 1),
      shade: at(AvatarShade.values, 2),
      eyes: at(AvatarEyes.values, 3),
      mouth: at(AvatarMouth.values, 4),
      beard: at(AvatarBeard.values, 5),
      hat: at(AvatarHat.values, 6),
      glasses: at(AvatarGlasses.values, 7),
      extra: at(AvatarExtra.values, 8),
      color: at(AvatarColor.values, 9),
    );
  }

  @override
  bool operator ==(Object other) => other is Avatar && other.code == code;

  @override
  int get hashCode => code.hashCode;
}
