import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Hora actual de la app. Los tests la sustituyen por una fija.
final nowProvider = Provider<DateTime>((ref) => DateTime.now());
