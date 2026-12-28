import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../models/classic_stories.dart';

/// Гурван өнгөтэй хавтасны палитр: дэвсгэр, дунд өнгө, тод өнгө.
class CoverPalette {
  const CoverPalette(this.base, this.mid, this.accent);

  final Color base;
  final Color mid;
  final Color accent;

  static const _byGenre = <String, List<CoverPalette>>{
    'Fantasy': [
      CoverPalette(Color(0xFF1E3A7B), Color(0xFF4A6DB8), Color(0xFFF3F6FF)),
      CoverPalette(Color(0xFF24508F), Color(0xFF5F92CF), Color(0xFFF3F8FF)),
      CoverPalette(Color(0xFF3E3A78), Color(0xFF726DB3), Color(0xFFF1EEFF)),
    ],
    'Romance': [CoverPalette(Color(0xFF8A4F6B), Color(0xFFC98BA3), Color(0xFFFFF1F5))],
    'Sci-Fi': [CoverPalette(Color(0xFF0F2F5C), Color(0xFF2F6AA8), Color(0xFFBFE0FA))],
    'Mystery': [CoverPalette(Color(0xFF2B3F66), Color(0xFF6F87B5), Color(0xFFE8EEFB))],
    'Thriller': [CoverPalette(Color(0xFF111A33), Color(0xFF38497A), Color(0xFFF0A3AE))],
    'Historical Fiction': [CoverPalette(Color(0xFF4B5570), Color(0xFF8792AE), Color(0xFFF4EBDD))],
    'Literary Fiction': [CoverPalette(Color(0xFF34589C), Color(0xFF7C9AD6), Color(0xFFF6F9FF))],
    'Self-Help': [CoverPalette(Color(0xFF2A6F97), Color(0xFF73AFCF), Color(0xFFF5FAFF))],
    'Poetry': [
      CoverPalette(Color(0xFF6A4A7D), Color(0xFFAE8CC2), Color(0xFFFBF3FF)),
      CoverPalette(Color(0xFF2F6F7E), Color(0xFF78B3BF), Color(0xFFF2FCFF)),
    ],
    'Folk Tale': [
      CoverPalette(Color(0xFF8A5A2E), Color(0xFFD2A066), Color(0xFFFFF6E6)),
      CoverPalette(Color(0xFF7D3F3A), Color(0xFFC58377), Color(0xFFFFF1EA)),
    ],
    'Horror': [CoverPalette(Color(0xFF1F1B33), Color(0xFF4F4275), Color(0xFFE4A9BE))],
  };

  static const _fallback = [CoverPalette(Color(0xFF35507F), Color(0xFF7A95C6), Color(0xFFF5F8FF))];

  static int seedOf(String text) =>
      text.codeUnits.fold(7, (value, unit) => (value * 31 + unit) & 0xFFFFFF);

  static CoverPalette of(String genre, String title) {
    final options = _byGenre[genre] ?? _fallback;
    return options[(seedOf(title) ~/ 7) % options.length];
  }
}

/// Бэлэн зургийн хавтас: 'art:<зохиолын id>'
const artPrefix = 'art:';

/// Номын хавтас. Сонгодог зохиол бүр өөрийн зурагтай (assets/covers), бусад нь төрлийнхөө зурагтай.
class BookCover extends StatelessWidget {
  const BookCover({
    super.key,
    this.storyId,
    this.cover = '',
    required this.title,
    required this.genre,
    this.author,
    this.width,
    this.reserveCorner = false,
  });

  final String? storyId;

  /// Зохиолч өөрөө сонгосон хавтас: [artPrefix]-тэй бэлэн зураг, эсвэл зургийн хаяг
  final String cover;
  final String title;
  final String genre;
  final String? author;

  /// null бол эцэг widget-ийн өргөнийг дүүргэнэ.
  final double? width;

  /// Баруун доод буланд товч байрлах бол зохиогчийн нэрийг богиносгоно.
  final bool reserveCorner;

  @override
  Widget build(BuildContext context) {
    final palette = CoverPalette.of(genre, title);
    final id = cover.startsWith(artPrefix) ? cover.substring(artPrefix.length) : storyId;
    final hasPhoto = cover.startsWith('http');
    // Урт үг мөрөнд багтахгүй бол дундуураа тасрахын оронд үсэг нь жижгэрнэ.
    final longest = title.split(RegExp(r'\s+')).fold(0, (n, word) => math.max(n, word.length));
    final titleScale = longest > 10 ? 10 / longest : 1.0;
    final hasArt = id != null && classicStory(id) != null;
    final drawn = CustomPaint(
      painter: _CoverPainter(genre: genre, palette: palette, seed: CoverPalette.seedOf(title)),
    );
    return SizedBox(
      width: width,
      child: AspectRatio(
        aspectRatio: 2 / 3,
        child: LayoutBuilder(
          builder: (context, box) {
            final w = box.maxWidth;
            return DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.22),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (hasPhoto)
                      Image.network(
                        cover,
                        fit: BoxFit.cover,
                        excludeFromSemantics: true,
                        filterQuality: FilterQuality.medium,
                        // Ачаалж байх үед, эсвэл нээгдэхгүй бол төрлийн зураг харагдана.
                        frameBuilder: (_, child, frame, sync) =>
                            sync || frame != null ? child : drawn,
                        errorBuilder: (_, _, _) => drawn,
                      )
                    else if (hasArt)
                      ColoredBox(
                        color: palette.base,
                        child: Image.asset(
                          'assets/covers/$id.webp',
                          fit: BoxFit.cover,
                          excludeFromSemantics: true,
                          filterQuality: FilterQuality.medium,
                          errorBuilder: (_, _, _) => drawn,
                        ),
                      )
                    else
                      drawn,
                    const CustomPaint(painter: _ShadePainter()),
                    // Цайвар зураг дээр ч гарчиг уншигдана.
                    if (hasPhoto)
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.center,
                            colors: [Color(0xA6000000), Color(0x00000000)],
                          ),
                        ),
                      ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(w * .12, w * .1, w * .08, w * .1),
                      // Хавтас бол зураг тул үсэг нь хавтастайгаа хамт томорно.
                      child: MediaQuery.withNoTextScaling(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 4,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Lora',
                                fontSize: w * .112 * titleScale,
                                height: 1.18,
                                fontWeight: FontWeight.w700,
                                color: hasPhoto ? Colors.white : palette.accent,
                              ),
                            ),
                            const Spacer(),
                            if (author != null)
                              Padding(
                                padding: EdgeInsets.only(right: reserveCorner ? 36 : 0),
                                child: Text(
                                  author!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: w * .066,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.white.withValues(alpha: 0.9),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CoverPainter extends CustomPainter {
  _CoverPainter({required this.genre, required this.palette, required this.seed});

  final String genre;
  final CoverPalette palette;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final base = Paint()..color = palette.base;
    final mid = Paint()..color = palette.mid;
    final accent = Paint()..color = palette.accent;
    final line = Paint()
      ..color = palette.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * .012;
    canvas.drawRect(Offset.zero & size, base);
    final random = math.Random(seed);

    switch (genre) {
      case 'Fantasy':
        for (var i = 0; i < 16; i++) {
          canvas.drawCircle(
            Offset(random.nextDouble() * w, h * (.46 + random.nextDouble() * .24)),
            w * (.005 + random.nextDouble() * .008),
            accent,
          );
        }
        final moon = Offset(w * (.35 + random.nextDouble() * .35), h * .54);
        canvas.drawCircle(moon, w * .15, accent);
        canvas.drawCircle(moon.translate(w * .07, -w * .04), w * .13, base);
        _hill(canvas, size, .74, .1, mid);
        _hill(
          canvas,
          size,
          .84,
          -.08,
          Paint()..color = Color.lerp(palette.base, Colors.black, .25)!,
        );
      case 'Romance':
        final center = Offset(w * .5, h * .62);
        final petal = Paint()..color = palette.mid.withValues(alpha: 0.7);
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          canvas.drawCircle(center + Offset(math.cos(a), math.sin(a)) * w * .18, w * .15, petal);
        }
        canvas.drawCircle(center, w * .1, accent);
      case 'Sci-Fi':
        final center = Offset(w * .54, h * .62);
        canvas.drawCircle(center, w * .22, mid);
        canvas.drawCircle(
          center.translate(-w * .06, -w * .06),
          w * .1,
          Paint()..color = palette.accent.withValues(alpha: 0.55),
        );
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate(-.4);
        canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: w * .8, height: w * .2), line);
        canvas.restore();
        canvas.drawCircle(Offset(w * .2, h * .46), w * .025, accent);
      case 'Mystery':
        canvas.drawCircle(Offset(w * .66, h * .56), w * .13, accent);
        for (var i = 0; i < 13; i++) {
          final x = w * i / 12;
          final top = h * (.55 + random.nextDouble() * .2);
          canvas.drawLine(
            Offset(x, h),
            Offset(x + w * .06, top),
            Paint()
              ..color = palette.mid
              ..strokeWidth = w * .022
              ..strokeCap = StrokeCap.round,
          );
        }
      case 'Thriller':
        canvas.drawPath(
          _poly([Offset(0, h * .78), Offset(w, h * .45), Offset(w, h * .8), Offset(0, h)]),
          mid,
        );
        canvas.drawPath(
          _poly([Offset(0, h * .72), Offset(w, h * .5), Offset(w, h * .54), Offset(0, h * .75)]),
          accent,
        );
      case 'Historical Fiction':
        for (var i = 0; i < 3; i++) {
          final r = w * (.36 - i * .1);
          canvas.drawRRect(
            RRect.fromRectAndCorners(
              Rect.fromLTRB(w * .5 - r, h * (.46 + i * .07), w * .5 + r, h * .86),
              topLeft: Radius.circular(r),
              topRight: Radius.circular(r),
            ),
            [mid, base, accent][i],
          );
        }
      case 'Literary Fiction':
        canvas.drawCircle(Offset(w * .5, h * .64), w * .24, accent);
        for (var i = 0; i < 4; i++) {
          canvas.drawRect(Rect.fromLTWH(0, h * (.65 + i * .055), w, h * (.012 + i * .008)), base);
        }
        canvas.drawRect(Rect.fromLTRB(0, h * .84, w, h), mid);
      case 'Self-Help':
        for (var i = 0; i < 5; i++) {
          canvas.drawRect(
            Rect.fromLTRB(w * (.12 + i * .16), h * (.8 - i * .07), w * (.25 + i * .16), h * .86),
            i == 4 ? accent : mid,
          );
        }
      case 'Horror':
        canvas.drawCircle(Offset(w * .5, h * .6), w * .26, mid);
        canvas.drawPath(
          _poly([
            Offset(w * .26, h),
            Offset(w * .26, h * .66),
            Offset(w * .38, h * .55),
            Offset(w * .5, h * .66),
            Offset(w * .74, h * .66),
            Offset(w * .74, h),
          ]),
          Paint()..color = Color.lerp(palette.base, Colors.black, .4)!,
        );
        canvas.drawRect(Rect.fromLTWH(w * .34, h * .67, w * .07, h * .06), accent);
        canvas.drawRect(Rect.fromLTWH(w * .58, h * .73, w * .07, h * .06), accent);
      case 'Folk Tale':
        // Уулын цаанаас мандах нар, хажууд нь гэр.
        final left = (seed ~/ 2).isEven;
        canvas.drawCircle(Offset(w * (left ? .3 : .7), h * .52), w * .14, accent);
        _hill(canvas, size, .64, left ? .1 : -.1, mid);
        final x = w * (left ? .66 : .34);
        canvas.drawPath(
          _poly([
            Offset(x - w * .2, h * .73),
            Offset(x - w * .05, h * .66),
            Offset(x + w * .05, h * .66),
            Offset(x + w * .2, h * .73),
            Offset(x + w * .18, h * .84),
            Offset(x - w * .18, h * .84),
          ]),
          accent,
        );
        canvas.drawRect(Rect.fromLTRB(x - w * .05, h * .75, x + w * .05, h * .84), base);
        canvas.drawRect(Rect.fromLTRB(0, h * .84, w, h), base);
      case 'Poetry':
        // Салхинд найгах өвс, цэцэг.
        for (var i = 0; i < 6; i++) {
          final x = w * (.14 + i * .145);
          final top = Offset(
            x + w * (random.nextDouble() * .12 - .02),
            h * (.46 + random.nextDouble() * .24),
          );
          canvas.drawPath(
            Path()
              ..moveTo(x, h)
              ..quadraticBezierTo(x - w * .05, h * .8, top.dx, top.dy),
            Paint()
              ..color = palette.mid
              ..style = PaintingStyle.stroke
              ..strokeWidth = w * .018,
          );
          canvas.drawCircle(top, w * (.03 + random.nextDouble() * .025), i.isEven ? accent : mid);
        }
      default:
        _hill(canvas, size, .62, .08, mid);
        _hill(canvas, size, .76, -.08, accent);
    }
  }

  Path _poly(List<Offset> points) => Path()..addPolygon(points, true);

  void _hill(Canvas canvas, Size size, double top, double bend, Paint paint) {
    final w = size.width;
    final h = size.height;
    canvas.drawPath(
      Path()
        ..moveTo(0, h * top)
        ..cubicTo(w * .3, h * (top - bend), w * .65, h * (top + bend), w, h * (top - bend * .4))
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close(),
      paint,
    );
  }

  @override
  bool shouldRepaint(_CoverPainter old) => old.genre != genre || old.seed != seed;
}

class _ShadePainter extends CustomPainter {
  const _ShadePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // Доод талын зохиогчийн нэрийг тод харагдуулах сүүдэр, номын нуруу.
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [.76, 1],
          colors: [Colors.transparent, Colors.black.withValues(alpha: 0.55)],
        ).createShader(rect),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w * .035, h),
      Paint()..color = Colors.black.withValues(alpha: 0.16),
    );
    canvas.drawRect(
      Rect.fromLTWH(w * .035, 0, w * .008, h),
      Paint()..color = Colors.white.withValues(alpha: 0.16),
    );
  }

  @override
  bool shouldRepaint(_ShadePainter old) => false;
}

/// Хэрэглэгчийн зураг: [photo] эсвэл [url]. Аль нь ч байхгүй бол нэрний эхний үсэг.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.name,
    required this.photo,
    this.url,
    required this.radius,
  });

  final String name;
  final Uint8List? photo;
  final String? url;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final initials = InitialAvatar(name: name, radius: radius);
    final ImageProvider? image = switch ((photo, url)) {
      (final bytes?, _) => MemoryImage(bytes),
      (_, final address?) => NetworkImage(address),
      _ => null,
    };
    if (image == null) return initials;
    return ClipOval(
      child: Image(
        image: image,
        width: radius * 2,
        height: radius * 2,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => initials,
      ),
    );
  }
}

/// Нэрний эхний үсэгтэй дугуй зураг.
class InitialAvatar extends StatelessWidget {
  const InitialAvatar({super.key, required this.name, this.radius = 20});

  final String name;
  final double radius;

  static const _colors = [
    Color(0xFF8A4F6B),
    Color(0xFF1E3A7B),
    Color(0xFF2A6F97),
    Color(0xFF5A5299),
    Color(0xFF3F63AC),
  ];

  @override
  Widget build(BuildContext context) {
    final words = name.trim().split(RegExp(r'\s+')).where((word) => word.isNotEmpty).toList();
    // Нэр, овгийн эхний үсэг: “А. П. Чехов” → АЧ
    final initials = [
      if (words.isNotEmpty) words.first,
      if (words.length > 1) words.last,
    ].map((word) => word.characters.first.toUpperCase()).join();
    return CircleAvatar(
      radius: radius,
      backgroundColor: _colors[CoverPalette.seedOf(name) % _colors.length],
      child: Text(
        initials,
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          fontFamily: 'Lora',
          fontSize: radius * .72,
          fontWeight: FontWeight.w600,
          color: const Color(0xFFF4F7FF),
        ),
      ),
    );
  }
}
