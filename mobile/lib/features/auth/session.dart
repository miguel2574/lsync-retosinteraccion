import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/user.dart';
import '../../demo/demo_data.dart';

class Session {
  const Session({this.user});

  final AppUser? user;
}

final sessionProvider = NotifierProvider<SessionController, Session>(SessionController.new);

/// Sesión de demo: sin servidor, los usuarios salen de `demo_data.dart`.
class SessionController extends Notifier<Session> {
  @override
  Session build() => const Session();

  /// Devuelve un mensaje de error, o null si el usuario y la contraseña son correctos.
  String? login(String username, String password) {
    final user = demoUsers.where((u) => u.id == username.trim().toLowerCase()).firstOrNull;
    if (user == null || password != demoPassword) return 'Usuario o contraseña incorrectos.';
    state = Session(user: user);
    return null;
  }

  void logout() => state = const Session();
}
