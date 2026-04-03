import 'package:get_it/get_it.dart';
import 'package:hive_flutter/hive_flutter.dart';

final sl = GetIt.instance;

Future<void> initCore() async {
  // Initialize Hive
  await Hive.initFlutter();
  
  // Register Hive boxes will be done in feature packages
}
