import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'app/app.dart';
import 'app/injection.dart';
import 'core/config/env.dart';
import 'features/alarms/domain/usecases/reschedule_alarms.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();
  await Supabase.initialize(
    url: Env.supabaseUrl,
    anonKey: Env.supabasePublishableKey,
  );
  await configureDependencies();
  unawaited(sl<RescheduleAlarms>()().catchError((_) {}));
  runApp(const RondApp());
}
