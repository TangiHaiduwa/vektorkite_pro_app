import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vektorkit_pro/app/app.dart';
import 'package:vektorkit_pro/core/utils/app_logger.dart';
import 'package:vektorkit_pro/shared/services/amplify_bootstrap_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (details) {
    AppLogger.error(
      'Unhandled Flutter framework error',
      error: details.exception,
      stackTrace: details.stack,
    );
  };

  await AmplifyBootstrapService.configure();
  runApp(const ProviderScope(child: ProviderApp()));
}
