import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/data/datasources/preferences_local_datasource.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/bloc/account_event.dart';
import 'package:billx/features/account/presentation/bloc/account_state.dart';
import 'package:billx/features/account/presentation/pages/account_page.dart';
import 'package:billx/features/account/presentation/pages/app_settings_page.dart';
import 'package:billx/features/account/presentation/pages/barcode_settings_page.dart';

void main() {
  group('B1 BarcodeSettings & BarcodeSettingsPage Tests', () {
    test('PreferencesLocalDataSourceImpl uses safe defaults on fresh install and persists all BarcodeSettings fields', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final ds = PreferencesLocalDataSourceImpl(prefs);

      // Fresh install has barcode disabled by default
      final initial = await ds.getPreferences();
      expect(initial.barcodeSettings.enabled, isFalse);
      expect(initial.barcodeSettings.defaultType, BarcodeType.code128);
      expect(initial.barcodeSettings.autoGenerateOnNewProduct, isTrue);
      expect(initial.barcodeSettings.code128Prefix, 'BX');
      expect(initial.barcodeSettings.labelSize, BarcodeLabelSize.size50x30);
      expect(initial.barcodeSettings.showName, isTrue);
      expect(initial.barcodeSettings.showPrice, isTrue);
      expect(initial.barcodeSettings.showCodeText, isTrue);
      expect(initial.barcodeSettings.showBusinessName, isFalse);
      expect(initial.barcodeSettings.defaultCopies, 1);

      const updatedBarcode = BarcodeSettings(
        enabled: true,
        defaultType: BarcodeType.ean13,
        autoGenerateOnNewProduct: false,
        code128Prefix: 'SM12',
        labelSize: BarcodeLabelSize.custom,
        customWidthMm: 60.0,
        customHeightMm: 40.0,
        showName: false,
        showPrice: true,
        showCodeText: false,
        showBusinessName: true,
        defaultCopies: 15,
      );

      await ds.savePreferences(initial.copyWith(barcodeSettings: updatedBarcode));

      // Re-create datasource to verify restart survival
      final restartedPrefs = await SharedPreferences.getInstance();
      final reloaded =
          await PreferencesLocalDataSourceImpl(restartedPrefs).getPreferences();
      expect(reloaded.barcodeSettings, updatedBarcode);
    });

    testWidgets('BarcodeSettingsPage defaults OFF, disables options while OFF, updates preview, resets and persists via AccountBloc', (tester) async {
      tester.view.physicalSize = const Size(420, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final prefDs = PreferencesLocalDataSourceImpl(prefs);
      InjectionContainer.init(preferencesDataSource: prefDs, isAuthenticated: true);

      final bloc = InjectionContainer.createAccountBloc();
      addTearDown(bloc.close);

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<AccountBloc>.value(
            value: bloc,
            child: const BarcodeSettingsPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Master switch is OFF initially and prefix field is disabled
      final masterSwitch = tester.widget<SwitchListTile>(
        find.byKey(const Key('barcode_master_switch')),
      );
      expect(masterSwitch.value, isFalse);

      final prefixFieldBefore = tester.widget<TextField>(
        find.byKey(const Key('barcode_prefix_field')),
      );
      expect(prefixFieldBefore.enabled, isFalse);

      // Toggle master switch ON
      await tester.tap(find.byKey(const Key('barcode_master_switch')));
      await tester.pumpAndSettle();

      final prefixFieldAfter = tester.widget<TextField>(
        find.byKey(const Key('barcode_prefix_field')),
      );
      expect(prefixFieldAfter.enabled, isTrue);

      // Change prefix and copies
      await tester.enterText(find.byKey(const Key('barcode_prefix_field')), 'AB99');
      await tester.pumpAndSettle();
      expect(find.textContaining('AB99000001'), findsWidgets);

      await tester.ensureVisible(find.byKey(const Key('barcode_copies_inc')));
      await tester.tap(find.byKey(const Key('barcode_copies_inc')));
      await tester.pumpAndSettle();
      expect(find.text('2'), findsOneWidget);

      // Save through AccountBloc -> persists in SharedPreferences
      await tester.tap(find.byKey(const Key('barcode_settings_save_btn')));
      await tester.pumpAndSettle();

      final savedPrefs = await prefDs.getPreferences();
      expect(savedPrefs.barcodeSettings.enabled, isTrue);
      expect(savedPrefs.barcodeSettings.code128Prefix, 'AB99');
      expect(savedPrefs.barcodeSettings.defaultCopies, 2);
      expect((bloc.state as AccountLoadedState).preferences.barcodeSettings.enabled, isTrue);

      // Re-open in a fresh MaterialApp and test "Reset to defaults"
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: BlocProvider<AccountBloc>.value(
            value: bloc,
            child: const BarcodeSettingsPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(0, -400),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('barcode_reset_defaults_btn')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('barcode_reset_defaults_btn')));
      await tester.pumpAndSettle();

      final resetSwitch = tester.widget<SwitchListTile>(
        find.byKey(const Key('barcode_master_switch')),
      );
      expect(resetSwitch.value, isFalse);
    });

    testWidgets('AccountPage and AppSettingsPage show Barcode & Labels only for product businesses', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      InjectionContainer.init();
      final bloc = InjectionContainer.createAccountBloc();
      addTearDown(bloc.close);

      // Product business -> visible
      bloc.add(
        const SavePreferencesEvent(
          OnboardingPreferences(businessType: BusinessType.vendor),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<AccountBloc>.value(
            value: bloc,
            child: const AccountPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Barcode & Labels'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<AccountBloc>.value(
            value: bloc,
            child: const AppSettingsPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Barcode & Labels'), findsOneWidget);

      // Services business -> hidden
      bloc.add(
        const SavePreferencesEvent(
          OnboardingPreferences(businessType: BusinessType.services),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<AccountBloc>.value(
            value: bloc,
            child: const AccountPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Barcode & Labels'), findsNothing);

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<AccountBloc>.value(
            value: bloc,
            child: const AppSettingsPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Barcode & Labels'), findsNothing);
    });
  });
}
