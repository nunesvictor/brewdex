import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O relógio do app (a data de criação dos registros, "torrado há N dias").
/// Nos testes, fixo. Como no iShinyDex.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
