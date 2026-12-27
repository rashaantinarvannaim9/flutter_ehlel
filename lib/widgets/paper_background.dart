import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

/// Логоны (dreamink_logo_light.svg) цаас, өд, үүлтэй дэвсгэр.
class PaperBackground extends StatelessWidget {
  const PaperBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0C1530) : const Color(0xFFF6F9FE),
        image: DecorationImage(
          image: AssetImage(isDark ? 'assets/background_dark.jpg' : 'assets/background_light.jpg'),
          fit: BoxFit.cover,
        ),
      ),
      child: child,
    );
  }
}

/// Хуудас бүрийг өөрийн дэвсгэртэй болгоно. Тиймээс шилжих үед хуудсууд давхцаж харагдахгүй.
class _PaperTransitionsBuilder extends PageTransitionsBuilder {
  const _PaperTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => const CupertinoPageTransitionsBuilder().buildTransitions(
    route,
    context,
    animation,
    secondaryAnimation,
    PaperBackground(child: child),
  );
}

const paperPageTransitions = PageTransitionsTheme(
  builders: {
    TargetPlatform.android: _PaperTransitionsBuilder(),
    TargetPlatform.iOS: _PaperTransitionsBuilder(),
    TargetPlatform.macOS: _PaperTransitionsBuilder(),
    TargetPlatform.windows: _PaperTransitionsBuilder(),
    TargetPlatform.linux: _PaperTransitionsBuilder(),
    TargetPlatform.fuchsia: _PaperTransitionsBuilder(),
  },
);
