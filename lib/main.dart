import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/di/injection_container.dart';
import 'core/theme/app_theme.dart';
import 'features/account/presentation/widgets/app_startup_gate.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  InjectionContainer.init(isAuthenticated: false);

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
