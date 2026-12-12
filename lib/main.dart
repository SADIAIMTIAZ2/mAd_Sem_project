import 'dart:async';

import 'package:flutter/material.dart';

import 'app.dart';
import 'data/database/database_provider.dart';
import 'data/repositories/finance_repository.dart';
import 'presentation/state/finance_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final repository = FinanceRepository(createLocalStore());
  final controller = FinanceController(repository);
  unawaited(controller.init());

  runApp(SpendlyApp(controller: controller));
}
