import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/app_background.dart';
import 'core/gamepad.dart';
import 'core/theme.dart';
import 'features/accessibility/accessibility_settings.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/session.dart';
import 'features/context/context_settings.dart';
import 'features/home/home_screen.dart';

class LSyncApp extends ConsumerWidget {
  const LSyncApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final a11y = ref.watch(accessibilityProvider);
    final night = ref.watch(nightModeProvider);
    return MaterialApp(
      title: 'LSync',
      navigatorKey: appNavigatorKey,
      debugShowCheckedModeBanner: false,
      locale: const Locale('es'),
      supportedLocales: const [Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: buildTheme(a11y, night),
      // Los ajustes de la app se suman a los del sistema: escala de texto (multiplicada),
      // negrita y animaciones reducidas.
      builder: (context, child) {
        final media = MediaQuery.of(context);
        final systemScale = media.textScaler.scale(1);
        return MediaQuery(
          data: media.copyWith(
            textScaler: TextScaler.linear((systemScale * a11y.textSize.scale).clamp(0.8, 3.0)),
            boldText: media.boldText || a11y.boldText,
            disableAnimations: media.disableAnimations || a11y.reduceMotion,
          ),
          // Mando de juego (reto 14): navegación por foco en toda la app.
          child: GamepadControl(child: child!),
        );
      },
      home: AppBackdrop(child: session.user == null ? const LoginScreen() : const HomeScreen()),
    );
  }
}
