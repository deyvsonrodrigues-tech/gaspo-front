import 'dart:async';

import 'package:gaspo_front/widgets/fundo_login.dart';

/// Configuração aplicada a todos os testes antes de rodarem.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  // O fundo do Login anima sem parar; nos testes ele fica parado para o
  // pumpAndSettle conseguir terminar.
  FundoLogin.animacoesContinuas = false;
  await testMain();
}
