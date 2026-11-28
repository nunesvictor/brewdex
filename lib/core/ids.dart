import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

/// Gera o id de um registro novo: um UUID v4, que não colide entre
/// aparelhos (um "próximo número" colidiria quando o sync juntar dois
/// aparelhos). Nos testes, previsível.
final newIdProvider = Provider<String Function()>((ref) => const Uuid().v4);
