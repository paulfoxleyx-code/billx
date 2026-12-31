import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_options.dart';
import 'core/di/injection_container.dart';
import 'core/services/app_info_service.dart';
import 'core/theme/app_theme.dart';
import 'features/account/data/datasources/preferences_local_datasource.dart';
import 'features/account/presentation/bloc/account_bloc.dart';
import 'features/account/presentation/bloc/account_state.dart';
import 'features/account/presentation/widgets/app_startup_gate.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  await AppInfoService.instance.init();
  final prefs = await SharedPreferences.getInstance();
  final isAuth =
      await PreferencesLocalDataSourceImpl(prefs).isAuthenticated();

  InjectionContainer.initProduction(
    isAuthenticated: isAuth,
    sharedPreferences: prefs,
    ensureFirebaseInitializedParam: _ensureFirebaseInitialized,
  );
  await InjectionContainer.catalogCategoriesDataSource.ensureLoaded();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ),
  );

  runApp(const BillXApp());

  // Local device notifications initialize strictly offline after UI mounts;
  // Firebase/FCM initializes lazily only when an online push action invokes it.
  unawaited(_initializeLocalNotificationsInBackground());
}

Future<void> _initializeLocalNotificationsInBackground() async {
  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)) {
    try {
      await InjectionContainer.notificationManager.initializeLocal();
    } catch (e) {
      debugPrint('Local notification init: $e');
    }
  }
}

Future<bool> _ensureFirebaseInitialized() async {
  if (kIsWeb ||
      (defaultTargetPlatform != TargetPlatform.android &&
          defaultTargetPlatform != TargetPlatform.iOS)) {
    return false;
  }
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
    return Firebase.apps.isNotEmpty;
  } catch (e) {
    debugPrint('Firebase lazy init skipped: $e');
    return false;
  }
}

class BillXApp extends StatelessWidget {
  final Widget? home;
  final bool? isAuthenticated;

  const BillXApp({super.key, this.home, this.isAuthenticated});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => InjectionContainer.createDashboardBloc()),
        BlocProvider(create: (_) => InjectionContainer.createBillingBloc()),
        BlocProvider(create: (_) => InjectionContainer.createQuickBillBloc()),
        BlocProvider(
          create: (_) => InjectionContainer.createInvoicePreviewBloc(),
        ),
        BlocProvider(create: (_) => InjectionContainer.createProductsBloc()),
        BlocProvider(create: (_) => InjectionContainer.createPartiesBloc()),
        BlocProvider(create: (_) => InjectionContainer.createAccountBloc()),
        BlocProvider(create: (_) => InjectionContainer.createAiVisionBloc()),
      ],
      child: _AutoBackupLifecycleWatcher(
        isAuthenticatedOverride: isAuthenticated,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          home: home ?? AppStartupGate(isAuthenticated: isAuthenticated),
        ),
      ),
    );
  }
}

/// Observes app foreground resume events to run silent auto-backup catch-up
/// and keep the Android daily schedule aligned without blocking the UI.
class _AutoBackupLifecycleWatcher extends StatefulWidget {
  final bool? isAuthenticatedOverride;
  final Widget child;

  const _AutoBackupLifecycleWatcher({
    required this.isAuthenticatedOverride,
    required this.child,
  });

  @override
  State<_AutoBackupLifecycleWatcher> createState() =>
      _AutoBackupLifecycleWatcherState();
}

class _AutoBackupLifecycleWatcherState
    extends State<_AutoBackupLifecycleWatcher> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    if (!InjectionContainer.shouldRunAutoBackupTriggers) return;

    var isEligible = widget.isAuthenticatedOverride == true;
    if (!isEligible) {
      try {
        final accountState = context.read<AccountBloc>().state;
        isEligible = accountState is AccountLoadedState &&
            accountState.preferences.isOnboardingCompleted;
      } catch (_) {}
    }

    if (isEligible) {
      InjectionContainer.backupScheduler
          .triggerNonBlockingStartOrResumeCheck();
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
