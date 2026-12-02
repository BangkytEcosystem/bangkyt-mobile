import 'package:bangkyt/core/themes/app_theme.dart';
import 'package:bangkyt/services/router_service.dart';
import 'package:flutter/material.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      // Shown in the task switcher; this build carries no app name.
      title: 'Latihan',
      theme: AppTheme.light,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
