import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'data/repositories/budget_cycle_repository.dart';
import 'data/repositories/budget_repository.dart';
import 'data/repositories/category_repository.dart';
import 'data/repositories/transaction_repository.dart';
import 'data/services/export_service.dart';
import 'data/services/notification_service.dart';
import 'firebase_options.dart';
import 'l10n/app_localizations.dart';
import 'ui/core/shell/app_lock.dart';
import 'ui/core/theme/app_settings_controller.dart';
import 'ui/core/theme/app_theme.dart';
import 'ui/features/budgets/view_models/budget_view_model.dart';
import 'ui/features/home/view_models/home_view_model.dart';
import 'ui/features/splash/views/splash_view.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Report fatal Flutter framework errors (build/layout/render exceptions) to Crashlytics.
  FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;

  // Report uncaught asynchronous errors that happen outside the Flutter framework.
  PlatformDispatcher.instance.onError = (error, stack) {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    return true;
  };

  // Load saved appearance / language before the first frame.
  final appSettings = AppSettingsController.instance;
  await appSettings.load();

  // Lock to portrait orientation for a focused mobile experience
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Set system UI overlay style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  // Remove export files left behind by earlier sessions (best-effort; the
  // service swallows its own errors, so this never blocks startup).
  ExportService.instance.cleanupOldExports().ignore();

  // Initialize daily local reminder notifications
  NotificationService.instance.init().ignore();

  runApp(MyMoneyApp(appSettings: appSettings));
}

/// Root application widget with dependency injection.
class MyMoneyApp extends StatelessWidget {
  const MyMoneyApp({super.key, required this.appSettings});

  final AppSettingsController appSettings;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: appSettings),
        ChangeNotifierProvider<HomeViewModel>(
          create: (_) => HomeViewModel(
            categoryRepository: CategoryRepository(),
            transactionRepository: TransactionRepository(),
            budgetCycleRepository: BudgetCycleRepository(),
          ),
        ),
        ChangeNotifierProvider<BudgetViewModel>(
          create: (_) => BudgetViewModel(
            budgetRepository: BudgetRepository(),
            categoryRepository: CategoryRepository(),
            transactionRepository: TransactionRepository(),
            budgetCycleRepository: BudgetCycleRepository(),
          ),
        ),
      ],
      child: Consumer<AppSettingsController>(
        builder: (context, settings, _) {
          return MaterialApp(
            title: 'My Money',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.theme,
            darkTheme: AppTheme.darkTheme,
            themeMode: settings.themeMode,
            locale: settings.locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.delegates,
            // The lock sits above the navigator so it covers every route,
            // dialog and sheet — not just the home shell.
            builder: (context, child) =>
                AppLock(child: child ?? const SizedBox.shrink()),
            home: const SplashView(),
          );
        },
      ),
    );
  }
}
