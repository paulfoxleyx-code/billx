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
import 'features/account/presentation/widgets/app_startup_gate.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  await AppInfoService.instance.init();
  final prefs = await SharedPreferences.getInstance();
  final prefDataSource = PreferencesLocalDataSourceImpl(prefs);
  final isAuth = await prefDataSource.isAuthenticated();

  InjectionContainer.initProduction(
    isAuthenticated: isAuth,
    sharedPreferences: prefs,
    preferencesDataSource: prefDataSource,
  );

  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      await InjectionContainer.notificationManager.initialize();
    } catch (e) {
      debugPrint('Notification/Firebase init: $e');
    }
  }

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ),
  );

  runApp(const BillXApp());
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
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: home ?? AppStartupGate(isAuthenticated: isAuthenticated),
      ),
    );
  }
}
