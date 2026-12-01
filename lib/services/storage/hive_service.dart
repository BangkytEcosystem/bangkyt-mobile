import 'package:hive_flutter/hive_flutter.dart';

/// Local-only storage. Boxes hold aggregated session metrics, references
/// and settings, never frames or raw landmark streams.
abstract final class HiveService {
  static const String settingsBoxName = 'settings_box';
  static const String sessionsBoxName = 'sessions_box';

  static Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox<dynamic>(settingsBoxName);
    await Hive.openBox<dynamic>(sessionsBoxName);
  }

  static Box<dynamic> get settingsBox => Hive.box<dynamic>(settingsBoxName);
  static Box<dynamic> get sessionsBox => Hive.box<dynamic>(sessionsBoxName);
}
