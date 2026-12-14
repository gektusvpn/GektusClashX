import 'dart:math' as math;
import 'dart:ui' as ui show FontVariation;

import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:gektusclashx/models/profile.dart';

import 'text.dart';

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.profile,
    this.size = 40,
    this.isSelected = false,
    this.onPressed,
    this.focusNode,
  });

  static const _seeds = [
    Color(0xffad5b68),
    Color(0xffbc723a),
    Color(0xff9b852e),
    Color(0xff5b8b49),
    Color(0xff358777),
    Color(0xff477db9),
    Color(0xff7868b6),
  ];
  static final _technicalName =
      RegExp(r'^(?:[0-9a-fA-F-]{16,}$|\p{Nd})', unicode: true);
  static final _startsWithLetter = RegExp(r'^\p{L}', unicode: true);
  static final _spaces = RegExp(r'\s+');

  final Profile? profile;
  final double size;
  final bool isSelected;
  final VoidCallback? onPressed;
  final FocusNode? focusNode;

  static ({int shapeIndex, int colorIndex}) variantFor(String id) {
    final hash =
        id.codeUnits.fold(0, (hash, unit) => (hash * 31 + unit) & 0x7fffffff);
    return (shapeIndex: hash % 5, colorIndex: (hash ~/ 5) % _seeds.length);
  }

  static String? initialsFor(Profile? profile) {
    final label = profile?.label?.trim() ?? '';
    final name = label.isEmpty || _technicalName.hasMatch(label)
        ? profile?.serviceName ?? ''
        : label;
    if (name.isEmpty || _technicalName.hasMatch(name)) return null;
    final words = name.split(_spaces);
    if (words.length >= 2 &&
        _startsWithLetter.hasMatch(words[0]) &&
        _startsWithLetter.hasMatch(words[1])) {
      return '${Characters(words[0]).first}${Characters(words[1]).first}'
          .toUpperCase();
    }
    return Characters(name).first.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final variant = variantFor(profile?.id ?? '');
    final shape = switch (variant.shapeIndex) {
      0 => const CircleBorder(),
      1 => RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(size * 0.34),
        ),
      2 => const _AvatarOutline(_AvatarContour.cookie),
      3 => const _AvatarOutline(_AvatarContour.clover),
      _ => const _AvatarOutline(_AvatarContour.shield),
    };
    final palette = ColorScheme.fromSeed(
      seedColor: _seeds[variant.colorIndex].harmonizeWith(colors.primary),
      brightness: colors.brightness,
    );
    final background = isSelected ? palette.primary : palette.primaryContainer;
    final foreground =
        isSelected ? palette.onPrimary : palette.onPrimaryContainer;
    final initials = initialsFor(profile);
    final symbol = ExcludeSemantics(
      child: Center(
        child: initials == null
            ? Icon(Icons.person_rounded, size: size * 0.55, color: foreground)
            : Padding(
                padding: EdgeInsets.all(size * 0.1),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: MediaQuery.withNoTextScaling(
                    child: EmojiText(
                      initials,
                      maxLines: 1,
                      style: TextStyle(
                        fontFamily: 'GoogleSansFlex',
                        fontSize: size *
                            (initials.characters.length == 1 ? 0.44 : 0.35),
                        fontVariations: const [
                          ui.FontVariation('wght', 700),
                          ui.FontVariation('wdth', 88),
                        ],
                        color: foreground,
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
    if (onPressed == null) {
      return SizedBox.square(
        dimension: size,
        child: Material(
          color: background,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: symbol,
        ),
      );
    }
    return FilledButton(
      focusNode: focusNode,
      onPressed: onPressed,
      clipBehavior: Clip.antiAlias,
      style: FilledButton.styleFrom(
        minimumSize: Size.square(size),
        fixedSize: Size.square(size),
        padding: EdgeInsets.zero,
        shape: shape,
        backgroundColor: background,
        foregroundColor: foreground,
        visualDensity: VisualDensity.standard,
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
      child: symbol,
    );
  }
}

enum _AvatarContour { cookie, clover, shield }

class _AvatarOutline extends OutlinedBorder {
  const _AvatarOutline(this.contour, {super.side});

  final _AvatarContour contour;

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    if (rect.isEmpty) return Path();
    if (contour == _AvatarContour.shield) return _shield(rect);
    final lobes = contour == _AvatarContour.cookie ? 8 : 4;
    final valley = contour == _AvatarContour.cookie ? 0.425 : 0.36;
    final step = math.pi / lobes;
    final center = rect.center;
    (Offset, Offset) pointAndTangent(int index) {
      final angle = index * step - math.pi / 2;
      final radius = index.isEven ? 0.5 : valley;
      final radialX = math.cos(angle);
      final radialY = math.sin(angle);
      return (
        center +
            Offset(
                radialX * radius * rect.width, radialY * radius * rect.height),
        Offset(-radialY * radius * rect.width, radialX * radius * rect.height),
      );
    }

    var (point, tangent) = pointAndTangent(0);
    final path = Path()..moveTo(point.dx, point.dy);
    for (var i = 1; i <= 2 * lobes; i++) {
      final (next, nextTangent) = pointAndTangent(i);
      final a = point + tangent * (step / 3);
      final b = next - nextTangent * (step / 3);
      path.cubicTo(a.dx, a.dy, b.dx, b.dy, next.dx, next.dy);
      point = next;
      tangent = nextTangent;
    }
    return path..close();
  }

  Path _shield(Rect rect) {
    double x(double fraction) => rect.left + rect.width * fraction;
    double y(double fraction) => rect.top + rect.height * fraction;
    return Path()
      ..moveTo(x(0.16), y(0.08))
      ..cubicTo(x(0.34), y(0), x(0.66), y(0), x(0.84), y(0.08))
      ..quadraticBezierTo(x(0.99), y(0.13), x(0.99), y(0.31))
      ..cubicTo(x(0.99), y(0.64), x(0.86), y(0.84), x(0.59), y(0.96))
      ..quadraticBezierTo(x(0.5), y(1.02), x(0.41), y(0.96))
      ..cubicTo(x(0.14), y(0.84), x(0.01), y(0.64), x(0.01), y(0.31))
      ..quadraticBezierTo(x(0.01), y(0.13), x(0.16), y(0.08))
      ..close();
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(side.strokeInset),
          textDirection: textDirection);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (rect.isEmpty || side.style == BorderStyle.none) return;
    final outer = getOuterPath(rect.inflate(side.strokeOutset),
        textDirection: textDirection);
    if (side.width == 0) {
      canvas.drawPath(outer, side.toPaint());
    } else {
      final inner = getInnerPath(rect, textDirection: textDirection);
      canvas.drawPath(Path.combine(PathOperation.difference, outer, inner),
          Paint()..color = side.color);
    }
  }

  @override
  _AvatarOutline scale(double t) => copyWith(side: side.scale(t));

  @override
  _AvatarOutline copyWith({BorderSide? side}) =>
      _AvatarOutline(contour, side: side ?? this.side);

  @override
  bool operator ==(Object other) =>
      other is _AvatarOutline && other.contour == contour && other.side == side;

  @override
  int get hashCode => Object.hash(contour, side);
}
