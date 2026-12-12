import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'presentation/screens/home_shell.dart';
import 'presentation/state/finance_controller.dart';

class SpendlyApp extends StatelessWidget {
  const SpendlyApp({super.key, required this.controller});

  final FinanceController controller;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<FinanceController>.value(
      value: controller,
      child: Consumer<FinanceController>(
        builder: (context, c, _) {
          return MaterialApp(
            title: 'Spendly',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: c.darkMode ? ThemeMode.dark : ThemeMode.light,
            home: _buildHome(c),
          );
        },
      ),
    );
  }

  Widget _buildHome(FinanceController c) {
    if (c.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (c.loadError != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Could not open the database.\n\n${c.loadError}',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    return const HomeShell();
  }
}
