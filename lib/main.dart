import 'package:bangkyt/app.dart';
import 'package:bangkyt/services/storage/hive_service.dart';
import 'package:flutter/material.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await HiveService.init();
  runApp(const App());
}
