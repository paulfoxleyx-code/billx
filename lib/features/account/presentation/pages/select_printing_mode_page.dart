import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/responsive_scaler.dart';
import '../../data/datasources/account_remote_datasource.dart';
import '../../data/models/update_printing_billing_request_model.dart';
import '../../domain/entities/onboarding_preferences.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_event.dart';
import '../bloc/account_state.dart';
import 'business_setup_page.dart';
import '../widgets/invoice_layout_preview_modal.dart';

/// Dedicated Onboarding Screen (Step 2 of 3): Printing & Billing Setup
/// Asks merchant how they bill customers (Standard Invoice, Thermal POS, or Both),
/// and collects thermal printing details (paper size 58mm/80mm, connection type,
/// tax breakdown, QR code, copies, and custom receipt footer).
class SelectPrintingModePage extends StatefulWidget {
  final BusinessType businessType;
  final String businessCategory;
  final bool isCustomCategory;
  final BillingType? initialBillingType;
  final String? initialPaperSize;
  final String? initialInvoiceLayout;
  final VoidCallback? onContinue;

  const SelectPrintingModePage({
    super.key,
    this.businessType = BusinessType.vendor,
    this.businessCategory = 'Grocery & Supermarket',
    this.isCustomCategory = false,
    this.initialBillingType,
    this.initialPaperSize,
    this.initialInvoiceLayout,
    this.onContinue,
  });

  @override
  State<SelectPrintingModePage> createState() => _SelectPrintingModePageState();
}

enum _PrintingFocusSection {
  billingMode,
  invoiceLayout,
  paperSize,
  continueButton,
}

class _SelectPrintingModePageState extends State<SelectPrintingModePage> {
  static const List<BillingType> _billingTypes = [
    BillingType.invoice,
    BillingType.thermal,
    BillingType.both,
  ];

  static const List<String> _invoiceLayouts = [
    'Classic',
    'Compact',
    'Modern Branded',
  ];

  static const List<String> _paperSizes = [
    '58mm',
    '80mm',
  ];

  late BillingType _selectedBillingType;
  late String _selectedPaperSize;
  late String _printerInterface;
  late bool _printGstBreakdown;
  late bool _printQrCode;
  late int _printCopies;
  late String _selectedInvoiceLayout;
  late final TextEditingController _footerMessageController;
  final FocusNode _keyboardFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  DateTime? _lastContinueTime;

  _PrintingFocusSection _focusSection = _PrintingFocusSection.billingMode;
  int _focusedBillingIndex = 2; // Default is Both (Hybrid)
  int _focusedLayoutIndex = 0;   // Default is Classic
  int _focusedPaperSizeIndex = 1; // Default is 80mm

  @override
  void initState() {
    super.initState();
    _selectedBillingType = widget.initialBillingType ?? BillingType.both;
    _selectedPaperSize = widget.initialPaperSize ?? '80mm';
    _selectedInvoiceLayout = widget.initialInvoiceLayout ?? 'Classic';
    _printerInterface = 'bluetooth';
    _printGstBreakdown = true;
    _printQrCode = true;
    _printCopies = 1;
    _footerMessageController = TextEditingController();

    _focusedBillingIndex = _billingTypes.indexOf(_selectedBillingType);
    if (_focusedBillingIndex < 0) _focusedBillingIndex = 2;

    _focusedLayoutIndex = _invoiceLayouts.indexOf(_selectedInvoiceLayout);
    if (_focusedLayoutIndex < 0) _focusedLayoutIndex = 0;

    _focusedPaperSizeIndex = _paperSizes.indexOf(_selectedPaperSize);
    if (_focusedPaperSizeIndex < 0) _focusedPaperSizeIndex = 1;

    try {
      final accountState = context.read<AccountBloc>().state;
      if (accountState is AccountLoadedState) {
        if (widget.initialInvoiceLayout == null) {
          _selectedInvoiceLayout = accountState.preferences.invoiceLayout;
          _focusedLayoutIndex = _invoiceLayouts.indexOf(_selectedInvoiceLayout);
          if (_focusedLayoutIndex < 0) _focusedLayoutIndex = 0;
        }
      }
    } catch (_) {}
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _keyboardFocusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _keyboardFocusNode.dispose();
    _footerMessageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  KeyEventResult _handleKeyEvent(KeyDownEvent event) {
    final key = event.logicalKey;
    final isControlOrMeta = HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isMetaPressed;
    final isShift = HardwareKeyboard.instance.isShiftPressed;

    // Quick submit with Ctrl+Enter or Cmd+Enter anytime
    if (isControlOrMeta &&
        (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter)) {
      _onContinuePressed();
      return KeyEventResult.handled;
    }

    // Tab navigation across sections
    if (key == LogicalKeyboardKey.tab) {
      setState(() {
        if (isShift) {
          switch (_focusSection) {
            case _PrintingFocusSection.continueButton:
              if (_selectedBillingType.isThermalEnabled) {
                _focusSection = _PrintingFocusSection.paperSize;
              } else if (_selectedBillingType.isInvoiceEnabled) {
                _focusSection = _PrintingFocusSection.invoiceLayout;
              } else {
                _focusSection = _PrintingFocusSection.billingMode;
              }
              break;
            case _PrintingFocusSection.paperSize:
              if (_selectedBillingType.isInvoiceEnabled) {
                _focusSection = _PrintingFocusSection.invoiceLayout;
              } else {
                _focusSection = _PrintingFocusSection.billingMode;
              }
              break;
            case _PrintingFocusSection.invoiceLayout:
              _focusSection = _PrintingFocusSection.billingMode;
              break;
            case _PrintingFocusSection.billingMode:
              _focusSection = _PrintingFocusSection.continueButton;
              break;
          }
        } else {
          switch (_focusSection) {
            case _PrintingFocusSection.billingMode:
              if (_selectedBillingType.isInvoiceEnabled) {
                _focusSection = _PrintingFocusSection.invoiceLayout;
              } else if (_selectedBillingType.isThermalEnabled) {
                _focusSection = _PrintingFocusSection.paperSize;
              } else {
                _focusSection = _PrintingFocusSection.continueButton;
              }
              break;
            case _PrintingFocusSection.invoiceLayout:
              if (_selectedBillingType.isThermalEnabled) {
                _focusSection = _PrintingFocusSection.paperSize;
              } else {
                _focusSection = _PrintingFocusSection.continueButton;
              }
              break;
            case _PrintingFocusSection.paperSize:
              _focusSection = _PrintingFocusSection.continueButton;
              break;
            case _PrintingFocusSection.continueButton:
              _focusSection = _PrintingFocusSection.billingMode;
              break;
          }
        }
      });
      return KeyEventResult.handled;
    }

    switch (_focusSection) {
      case _PrintingFocusSection.billingMode:
        if (key == LogicalKeyboardKey.arrowDown) {
          setState(() {
            if (_focusedBillingIndex < _billingTypes.length - 1) {
              _focusedBillingIndex++;
              _selectedBillingType = _billingTypes[_focusedBillingIndex];
            } else {
              // Pressing down from last card advances to next section
              if (_selectedBillingType.isInvoiceEnabled) {
                _focusSection = _PrintingFocusSection.invoiceLayout;
              } else if (_selectedBillingType.isThermalEnabled) {
                _focusSection = _PrintingFocusSection.paperSize;
              } else {
                _focusSection = _PrintingFocusSection.continueButton;
              }
            }
          });
          return KeyEventResult.handled;
        } else if (key == LogicalKeyboardKey.arrowUp) {
          setState(() {
            if (_focusedBillingIndex > 0) {
              _focusedBillingIndex--;
              _selectedBillingType = _billingTypes[_focusedBillingIndex];
            }
          });
          return KeyEventResult.handled;
        } else if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
          // Enter confirms billing mode and advances focus to next section
          setState(() {
            _selectedBillingType = _billingTypes[_focusedBillingIndex];
            if (_selectedBillingType.isInvoiceEnabled) {
              _focusSection = _PrintingFocusSection.invoiceLayout;
            } else if (_selectedBillingType.isThermalEnabled) {
              _focusSection = _PrintingFocusSection.paperSize;
            } else {
              _focusSection = _PrintingFocusSection.continueButton;
            }
          });
          return KeyEventResult.handled;
        } else if (key == LogicalKeyboardKey.space) {
          setState(() {
            _selectedBillingType = _billingTypes[_focusedBillingIndex];
          });
          return KeyEventResult.handled;
        }
        break;

      case _PrintingFocusSection.invoiceLayout:
        if (key == LogicalKeyboardKey.arrowDown) {
          setState(() {
            if (_focusedLayoutIndex < _invoiceLayouts.length - 1) {
              _focusedLayoutIndex++;
            } else {
              if (_selectedBillingType.isThermalEnabled) {
                _focusSection = _PrintingFocusSection.paperSize;
              } else {
                _focusSection = _PrintingFocusSection.continueButton;
              }
            }
          });
          return KeyEventResult.handled;
        } else if (key == LogicalKeyboardKey.arrowUp) {
          setState(() {
            if (_focusedLayoutIndex > 0) {
              _focusedLayoutIndex--;
            } else {
              _focusSection = _PrintingFocusSection.billingMode;
            }
          });
          return KeyEventResult.handled;
        } else if (key == LogicalKeyboardKey.space) {
          setState(() {
            _selectedInvoiceLayout = _invoiceLayouts[_focusedLayoutIndex];
          });
          return KeyEventResult.handled;
        } else if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
          final targetLayout = _invoiceLayouts[_focusedLayoutIndex];
          if (_selectedInvoiceLayout != targetLayout) {
            // First enter selects the layout
            setState(() {
              _selectedInvoiceLayout = targetLayout;
            });
            return KeyEventResult.handled;
          } else {
            // Already selected: advance to thermal or continue button / submit
            if (_selectedBillingType.isThermalEnabled) {
              setState(() {
                _focusSection = _PrintingFocusSection.paperSize;
              });
              return KeyEventResult.handled;
            } else {
              _onContinuePressed();
              return KeyEventResult.handled;
            }
          }
        }
        break;

      case _PrintingFocusSection.paperSize:
        if (key == LogicalKeyboardKey.arrowLeft) {
          setState(() {
            _focusedPaperSizeIndex = 0;
            _selectedPaperSize = '58mm';
          });
          return KeyEventResult.handled;
        } else if (key == LogicalKeyboardKey.arrowRight) {
          setState(() {
            _focusedPaperSizeIndex = 1;
            _selectedPaperSize = '80mm';
          });
          return KeyEventResult.handled;
        } else if (key == LogicalKeyboardKey.arrowUp) {
          setState(() {
            if (_selectedBillingType.isInvoiceEnabled) {
              _focusSection = _PrintingFocusSection.invoiceLayout;
            } else {
              _focusSection = _PrintingFocusSection.billingMode;
            }
          });
          return KeyEventResult.handled;
        } else if (key == LogicalKeyboardKey.arrowDown) {
          setState(() {
            _focusSection = _PrintingFocusSection.continueButton;
          });
          return KeyEventResult.handled;
        } else if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
          final targetSize = _paperSizes[_focusedPaperSizeIndex];
          if (_selectedPaperSize != targetSize) {
            setState(() {
              _selectedPaperSize = targetSize;
            });
            return KeyEventResult.handled;
          } else {
            _onContinuePressed();
            return KeyEventResult.handled;
          }
        } else if (key == LogicalKeyboardKey.space) {
          setState(() {
            _selectedPaperSize = _paperSizes[_focusedPaperSizeIndex];
          });
          return KeyEventResult.handled;
        }
        break;

      case _PrintingFocusSection.continueButton:
        if (key == LogicalKeyboardKey.arrowUp) {
          setState(() {
            if (_selectedBillingType.isThermalEnabled) {
              _focusSection = _PrintingFocusSection.paperSize;
            } else if (_selectedBillingType.isInvoiceEnabled) {
              _focusSection = _PrintingFocusSection.invoiceLayout;
            } else {
              _focusSection = _PrintingFocusSection.billingMode;
            }
          });
          return KeyEventResult.handled;
        } else if (key == LogicalKeyboardKey.enter ||
            key == LogicalKeyboardKey.numpadEnter ||
            key == LogicalKeyboardKey.space) {
          _onContinuePressed();
          return KeyEventResult.handled;
        }
        break;
    }

    return KeyEventResult.ignored;
  }

  void _onContinuePressed() {
    final now = DateTime.now();
    if (_lastContinueTime != null &&
        now.difference(_lastContinueTime!) < const Duration(milliseconds: 500)) {
      return;
    }
    _lastContinueTime = now;

    // Persist to BLoC
    String categoryToPass = widget.businessCategory;
    try {
      final accountBloc = context.read<AccountBloc>();
      final currentState = accountBloc.state;
      OnboardingPreferences currentPrefs = const OnboardingPreferences();
      if (currentState is AccountLoadedState) {
        currentPrefs = currentState.preferences;
        if (currentPrefs.businessCategory.isNotEmpty &&
            (widget.businessCategory.isEmpty ||
                widget.businessCategory == 'Grocery & Supermarket')) {
          categoryToPass = currentPrefs.businessCategory;
        }
      }

      final updatedPrefs = currentPrefs.copyWith(
        billingType: _selectedBillingType,
        businessType: widget.businessType,
        businessCategory: categoryToPass,
        isCustomCategory: widget.isCustomCategory,
        paperSize: _selectedPaperSize,
        printerInterface: _printerInterface,
        printGstBreakdown: _printGstBreakdown,
        printQrCode: _printQrCode,
        receiptFooter: _footerMessageController.text.trim(),
        printCopies: _printCopies,
        invoiceLayout: _selectedInvoiceLayout,
      );

      accountBloc.add(SavePreferencesEvent(updatedPrefs));
    } catch (_) {
      // In standalone tests where AccountBloc may not be in tree
    }

    // Persist to Backend API: PUT /api/v1/account/printing-billing
    try {
      final dataSource = InjectionContainer.accountDataSource;
      if (dataSource is AccountRemoteDataSource) {
        final billingTypeStr = _selectedBillingType == BillingType.invoice
            ? 'invoice'
            : _selectedBillingType == BillingType.thermal
                ? 'thermal'
                : 'both';

        dataSource.updatePrintingBilling(
          UpdatePrintingBillingRequestModel(
            billingType: billingTypeStr,
            paperSize: _selectedPaperSize,
            printerInterface: _printerInterface,
            printGstBreakdown: _printGstBreakdown,
            printQrCode: _printQrCode,
            printCopies: _printCopies,
            receiptFooter: _footerMessageController.text.trim(),
            invoiceLayout: _selectedInvoiceLayout,
          ),
        );
      }
    } catch (_) {}

    try {
      InjectionContainer.preferencesLocalDataSource.setOnboardingStep('business_setup');
    } catch (_) {}

    if (widget.onContinue != null) {
      widget.onContinue!();
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => BusinessSetupPage(
            initialBillingType: _selectedBillingType,
            initialBusinessType: widget.businessType,
            initialBusinessCategory: categoryToPass,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent) {
          return _handleKeyEvent(event);
        }
        return KeyEventResult.ignored;
      },
      child: GestureDetector(
        onTap: () {
          if (!_keyboardFocusNode.hasFocus) {
            _keyboardFocusNode.requestFocus();
          }
        },
        behavior: HitTestBehavior.translucent,
        child: Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            child: ResponsiveLayout(
              mobile: (context) => _buildMobileView(context),
              tablet: (context) => _buildTabletView(context),
              desktop: (context) => _buildDesktopView(context),
            ),
          ),
          bottomNavigationBar: _buildBottomBar(context),
        ),
      ),
    );
  }

  Widget _buildMobileView(BuildContext context) {
    return SingleChildScrollView(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      child: _buildMainColumn(context),
    );
  }

  Widget _buildTabletView(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 720) {
          return SingleChildScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: AppDimensions.screenPaddingTablet,
            child: ResponsiveScaler.centeredContainer(
              context: context,
              maxWidth: 580,
              child: Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: AppDimensions.borderRadiusLarge,
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: _buildMainColumn(context),
              ),
            ),
          );
        }
        return SingleChildScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppDimensions.screenPaddingTablet,
          child: ResponsiveScaler.centeredContainer(
            context: context,
            maxWidth: 1040,
            child: Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: AppDimensions.borderRadiusLarge,
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: _buildLandscapeColumn(context),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDesktopView(BuildContext context) {
    return SingleChildScrollView(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppDimensions.screenPaddingDesktop,
      child: ResponsiveScaler.centeredContainer(
        context: context,
        maxWidth: 1100,
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: AppDimensions.borderRadiusLarge,
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: _buildLandscapeColumn(context),
        ),
      ),
    );
  }

  Widget _buildLandscapeColumn(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(context),
        const SizedBox(height: 20),
        const Divider(height: 1, thickness: 1, color: Color(0xFFE2E8F0)),
        const SizedBox(height: 24),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left Column: How will you bill customers? & Thermal Printer Config
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildBillingModeSelector(),
                  if (_selectedBillingType.isThermalEnabled) ...[
                    const SizedBox(height: 24),
                    _buildThermalPrintingSection(),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 24),

            // Right Column: Invoice Options & Live Receipt / Invoice Preview
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_selectedBillingType.isInvoiceEnabled) ...[
                    _buildInvoiceOptionsSection(),
                    const SizedBox(height: 24),
                  ],
                  _buildReceiptPreviewCard(),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildMainColumn(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(context),
        const SizedBox(height: 24),
        _buildBillingModeSelector(),
        const SizedBox(height: 24),

        // Thermal Printing Questions & Configuration
        if (_selectedBillingType.isThermalEnabled) ...[
          _buildThermalPrintingSection(),
          const SizedBox(height: 24),
        ],

        // Standard Invoice summary if Invoice is enabled
        if (_selectedBillingType.isInvoiceEnabled) ...[
          _buildInvoiceOptionsSection(),
          const SizedBox(height: 24),
        ],

        // Live preview of the configured output
        _buildReceiptPreviewCard(),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left, size: 28),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          onPressed: () => Navigator.of(context).maybePop(),
          tooltip: 'Back',
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE2EBF8),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'STEP 2 OF 3 • BILLING & PRINTING',
                  style: TextStyle(
                    color: Color(0xFF0F3E99),
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Printing & Billing Setup',
                style: AppTextStyles.storeTitle.copyWith(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Choose how you issue bills to customers and configure your receipt printer.',
                style: AppTextStyles.greetingSubtitle.copyWith(
                  fontSize: 13.5,
                  color: const Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBillingModeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'How will you bill your customers?',
          style: AppTextStyles.sectionHeaderTitle.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        _buildBillingCard(
          type: BillingType.invoice,
          title: 'Standard Invoice (A4 / PDF / Eco)',
          subtitle: 'Formal A4 / PDF / Eco invoices for GST & tax billing',
          badgeText: 'B2B / TAX',
          icon: Icons.description_outlined,
        ),
        const SizedBox(height: 12),
        _buildBillingCard(
          type: BillingType.thermal,
          title: 'Thermal Printing (POS Receipts)',
          subtitle: 'Fast 58mm / 80mm POS thermal receipts via Bluetooth / USB',
          badgeText: 'FAST POS',
          icon: Icons.receipt_long_outlined,
        ),
        const SizedBox(height: 12),
        _buildBillingCard(
          type: BillingType.both,
          title: 'Both (Hybrid - Invoice & Thermal)',
          subtitle: 'Switch seamlessly between thermal receipts and formal A4 invoices',
          badgeText: 'RECOMMENDED',
          icon: Icons.auto_awesome,
          isRecommended: true,
        ),
      ],
    );
  }

  Widget _buildBillingCard({
    required BillingType type,
    required String title,
    required String subtitle,
    required String badgeText,
    required IconData icon,
    bool isRecommended = false,
  }) {
    final isSelected = _selectedBillingType == type;
    final isFocused = _focusSection == _PrintingFocusSection.billingMode &&
        _billingTypes[_focusedBillingIndex] == type;

    return InkWell(
      onTap: () {
        setState(() {
          _selectedBillingType = type;
          _focusedBillingIndex = _billingTypes.indexOf(type);
          _focusSection = _PrintingFocusSection.billingMode;
        });
      },
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF0F5FF) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF0F3E99)
                : (isFocused ? const Color(0xFF93C5FD) : const Color(0xFFE2E8F0)),
            width: isSelected ? (isFocused ? 2.5 : 2.0) : (isFocused ? 1.5 : 1.0),
          ),
          boxShadow: isFocused
              ? [
                  BoxShadow(
                    color: (isSelected ? const Color(0xFF0F3E99) : const Color(0xFF94A3B8)).withValues(alpha: 0.16),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : (isSelected
                  ? [
                      BoxShadow(
                        color: const Color(0xFF0F3E99).withValues(alpha: 0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : []),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF0F3E99) : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: isSelected ? Colors.white : const Color(0xFF475569),
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: isSelected ? const Color(0xFF0F3E99) : const Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                    decoration: BoxDecoration(
                      color: isRecommended
                          ? const Color(0xFF0F3E99)
                          : isSelected
                              ? const Color(0xFF0F3E99).withValues(alpha: 0.12)
                              : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      badgeText,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: isRecommended
                            ? Colors.white
                            : isSelected
                                ? const Color(0xFF0F3E99)
                                : const Color(0xFF64748B),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF64748B),
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 22,
              height: 22,
              margin: const EdgeInsets.only(top: 2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? const Color(0xFF0F3E99) : const Color(0xFF94A3B8),
                  width: isSelected ? 6.5 : 2.0,
                ),
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThermalPrintingSection() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFE2EBF8),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.print_outlined, color: Color(0xFF0F3E99), size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Thermal Printer Configuration',
                      style: AppTextStyles.sectionHeaderTitle.copyWith(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Paper size, printer interface, and receipt layout',
                      style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 1. Roll Paper Size Selection
          const Text(
            'Thermal Roll Paper Width',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildPaperSizeOption(
                  size: '58mm',
                  title: '58mm (2-inch roll)',
                  subtitle: 'Compact handheld POS / Mobile printers',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildPaperSizeOption(
                  size: '80mm',
                  title: '80mm (3-inch roll)',
                  subtitle: 'Standard desktop POS counter printers',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 2. Printer Connectivity
          const Text(
            'Printer Connection Type',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildInterfaceOption(
                  id: 'bluetooth',
                  title: 'Bluetooth Wireless',
                  icon: Icons.bluetooth,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildInterfaceOption(
                  id: 'usb',
                  title: 'USB / Network POS',
                  icon: Icons.usb,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 3. Receipt Details Toggles
          const Divider(height: 1, color: Color(0xFFE2E8F0)),
          const SizedBox(height: 12),
          _buildToggleRow(
            title: 'Include GST / Tax breakdown on receipt',
            subtitle: 'Prints CGST, SGST, IGST summary at the bottom',
            value: _printGstBreakdown,
            onChanged: (val) => setState(() => _printGstBreakdown = val),
          ),
          const SizedBox(height: 10),
          _buildToggleRow(
            title: 'Print UPI Payment QR Code',
            subtitle: 'Enables instant UPI QR scan from printed receipt',
            value: _printQrCode,
            onChanged: (val) => setState(() => _printQrCode = val),
          ),
          const SizedBox(height: 10),

          // 4. Receipt Copies
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Receipt Copies',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Number of prints per transaction',
                      style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 1, label: Text('1 Copy')),
                  ButtonSegment(value: 2, label: Text('2 Copies')),
                ],
                selected: {_printCopies},
                onSelectionChanged: (val) {
                  setState(() {
                    _printCopies = val.first;
                  });
                },
                style: SegmentedButton.styleFrom(
                  selectedBackgroundColor: const Color(0xFFE2EBF8),
                  selectedForegroundColor: const Color(0xFF0F3E99),
                  visualDensity: VisualDensity.compact,
                  textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 5. Custom Receipt Footer Note
          const Text(
            'Custom Receipt Footer Message',
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
          ),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFCBD5E1)),
            ),
            child: TextField(
              controller: _footerMessageController,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _onContinuePressed(),
              decoration: const InputDecoration(
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                hintText: 'e.g. Thank you for your business! Visit again.',
                hintStyle: TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                border: InputBorder.none,
                isDense: true,
              ),
              style: const TextStyle(fontSize: 13, color: Color(0xFF1E293B)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaperSizeOption({
    required String size,
    required String title,
    required String subtitle,
  }) {
    final isSelected = _selectedPaperSize == size;
    final isFocused = _focusSection == _PrintingFocusSection.paperSize &&
        _paperSizes[_focusedPaperSizeIndex] == size;

    return InkWell(
      onTap: () {
        setState(() {
          _selectedPaperSize = size;
          _focusedPaperSizeIndex = _paperSizes.indexOf(size);
          _focusSection = _PrintingFocusSection.paperSize;
        });
      },
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFE2EBF8) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF0F3E99)
                : (isFocused ? const Color(0xFF93C5FD) : const Color(0xFFE2E8F0)),
            width: isSelected ? (isFocused ? 2.5 : 2.0) : (isFocused ? 1.5 : 1.0),
          ),
          boxShadow: isFocused
              ? [
                  BoxShadow(
                    color: (isSelected ? const Color(0xFF0F3E99) : const Color(0xFF94A3B8)).withValues(alpha: 0.14),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : (isSelected
                  ? [
                      BoxShadow(
                        color: const Color(0xFF0F3E99).withValues(alpha: 0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : []),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.receipt,
                  size: 16,
                  color: isSelected ? const Color(0xFF0F3E99) : const Color(0xFF64748B),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: isSelected ? const Color(0xFF0F3E99) : const Color(0xFF1E293B),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 11, color: Color(0xFF64748B), height: 1.2),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInterfaceOption({
    required String id,
    required String title,
    required IconData icon,
  }) {
    final isSelected = _printerInterface == id;

    return InkWell(
      onTap: () {
        setState(() {
          _printerInterface = id;
        });
      },
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFE2EBF8) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? const Color(0xFF0F3E99) : const Color(0xFFE2E8F0),
            width: isSelected ? 2.0 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected ? const Color(0xFF0F3E99) : const Color(0xFF64748B),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? const Color(0xFF0F3E99) : const Color(0xFF1E293B),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToggleRow({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
            ],
          ),
        ),
        Switch.adaptive(
          value: value,
          activeTrackColor: const Color(0xFF0F3E99),
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildInvoiceOptionsSection() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFE2EBF8),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.picture_as_pdf_outlined, color: Color(0xFF0F3E99), size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Standard Invoice Options (A4 / PDF)',
                      style: AppTextStyles.sectionHeaderTitle.copyWith(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'High-resolution PDF generation with instant WhatsApp sharing',
                      style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                const Icon(Icons.check_circle, color: Color(0xFF10B981), size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Full GST / Tax compliance, customizable store logo, bank details, and digital signatures.',
                    style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700, height: 1.3),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Divider(height: 1, color: Color(0xFFE2E8F0)),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Default Invoice Layout',
                  style: AppTextStyles.sectionHeaderTitle.copyWith(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFF86EFAC)),
                ),
                child: const Text(
                  '3 FREE DESIGNS',
                  style: TextStyle(
                    color: Color(0xFF15803D),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Select which layout to use as your default invoice design. You can change this anytime:',
            style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 14),
          _buildLayoutChoiceCard(
            keyName: 'Classic',
            title: 'Classic (Recommended)',
            description:
                'Standard single-column business invoice. Clean, highly professional, and easy to read.',
            selected: _selectedInvoiceLayout == 'Classic',
            previewWidget: _buildClassicMiniPreview(),
          ),
          const SizedBox(height: 12),
          _buildLayoutChoiceCard(
            keyName: 'Compact',
            title: 'Compact',
            description:
                'Reduced heights and compact line spacing. Ideal for receipts with 10+ retail items.',
            selected: _selectedInvoiceLayout == 'Compact',
            previewWidget: _buildCompactMiniPreview(),
          ),
          const SizedBox(height: 12),
          _buildLayoutChoiceCard(
            keyName: 'Modern Branded',
            title: 'Modern Branded',
            description:
                'Stately header layout displaying a high-contrast corporate theme with prominent GST and UPI placement.',
            selected: _selectedInvoiceLayout == 'Modern Branded',
            previewWidget: _buildModernMiniPreview(),
          ),
        ],
      ),
    );
  }

  Widget _buildLayoutChoiceCard({
    required String keyName,
    required String title,
    required String description,
    required bool selected,
    required Widget previewWidget,
  }) {
    final isFocused = _focusSection == _PrintingFocusSection.invoiceLayout &&
        _invoiceLayouts[_focusedLayoutIndex] == keyName;

    return InkWell(
      onTap: () {
        setState(() {
          _selectedInvoiceLayout = keyName;
          _focusedLayoutIndex = _invoiceLayouts.indexOf(keyName);
          _focusSection = _PrintingFocusSection.invoiceLayout;
        });
      },
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFF0F5FF) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? const Color(0xFF0F3E99)
                : (isFocused ? const Color(0xFF93C5FD) : const Color(0xFFCBD5E1)),
            width: selected ? (isFocused ? 2.5 : 1.8) : (isFocused ? 1.5 : 1.0),
          ),
          boxShadow: isFocused
              ? [
                  BoxShadow(
                    color: (selected ? const Color(0xFF0F3E99) : const Color(0xFF94A3B8)).withValues(alpha: 0.14),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : (selected
                  ? [
                      BoxShadow(
                        color: const Color(0xFF0F3E99).withValues(alpha: 0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : []),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: selected ? const Color(0xFF0F3E99) : const Color(0xFF1E293B),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'FREE',
                    style: TextStyle(
                      color: Color(0xFF15803D),
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (selected) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F3E99),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'ACTIVE',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 6),
            Text(
              description,
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), height: 1.3),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: previewWidget,
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        selected ? Icons.radio_button_checked : Icons.radio_button_off,
                        size: 18,
                        color: selected ? const Color(0xFF0F3E99) : const Color(0xFF64748B),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          selected ? 'Selected as Default' : 'Tap to Select',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                            color: selected ? const Color(0xFF0F3E99) : const Color(0xFF64748B),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () {
                    setState(() {
                      _focusedLayoutIndex = _invoiceLayouts.indexOf(keyName);
                      _focusSection = _PrintingFocusSection.invoiceLayout;
                    });
                    InvoiceLayoutPreviewModal.show(
                      context,
                      layoutKey: keyName,
                      layoutTitle: title,
                      isCurrentlySelected: selected,
                      onSelect: () {
                        setState(() {
                          _selectedInvoiceLayout = keyName;
                          _focusedLayoutIndex = _invoiceLayouts.indexOf(keyName);
                          _focusSection = _PrintingFocusSection.invoiceLayout;
                        });
                      },
                    );
                  },
                  borderRadius: BorderRadius.circular(6),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.visibility_outlined, size: 14, color: Color(0xFF0F3E99)),
                        SizedBox(width: 4),
                        Text(
                          'Full Preview',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F3E99),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClassicMiniPreview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 80,
                  height: 7,
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  width: 50,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.textTertiary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  width: 60,
                  height: 6,
                  decoration: BoxDecoration(
                    color: AppColors.textPrimary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.textTertiary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          height: 14,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: AppColors.cardBorder.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(2),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('ITEM', style: TextStyle(fontSize: 7, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
              Text('QTY', style: TextStyle(fontSize: 7, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
              Text('PRICE', style: TextStyle(fontSize: 7, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
              Text('TOTAL', style: TextStyle(fontSize: 7, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
            ],
          ),
        ),
        const SizedBox(height: 5),
        _miniRow('Item 1', '5', '₹400', '₹2,000'),
        const SizedBox(height: 3),
        _miniRow('Item 2', '10', '₹100', '₹1,000'),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(width: 50, height: 4, color: AppColors.cardBorder),
            const Row(
              children: [
                Text('Total: ', style: TextStyle(fontSize: 8, color: AppColors.textSecondary)),
                Text('₹3,000', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppColors.primaryBlue)),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCompactMiniPreview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(width: 70, height: 6, color: AppColors.textPrimary),
            Container(width: 45, height: 5, color: AppColors.textTertiary),
          ],
        ),
        const SizedBox(height: 6),
        Container(height: 1, color: AppColors.cardBorder),
        const SizedBox(height: 4),
        _miniRow('1. Sample Item 1', '2', '₹25', '₹50'),
        const SizedBox(height: 2),
        _miniRow('2. Sample Item 2', '1', '₹28', '₹28'),
        const SizedBox(height: 2),
        _miniRow('3. Sample Item 3', '1', '₹145', '₹145'),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(2),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('3 Items Billed', style: TextStyle(fontSize: 7, color: AppColors.textSecondary)),
              Text('Total: ₹223', style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildModernMiniPreview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.primaryBlue,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Container(width: 60, height: 6, color: Colors.white),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(3),
                ),
                child: const Text(
                  'GST INVOICE',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 6,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(3),
                  border: Border.all(color: AppColors.cardBorder, width: 0.7),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('BILL TO', style: TextStyle(fontSize: 6, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                    const SizedBox(height: 2),
                    Container(width: 45, height: 4, color: AppColors.textPrimary),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(3),
                  border: Border.all(color: AppColors.cardBorder, width: 0.7),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('INVOICE NO', style: TextStyle(fontSize: 6, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                    const SizedBox(height: 2),
                    Container(width: 40, height: 4, color: AppColors.primaryBlue),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: AppColors.cardBorder),
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: const Icon(Icons.qr_code_2, size: 12, color: AppColors.textPrimary),
                ),
                const SizedBox(width: 4),
                const Text('UPI QR', style: TextStyle(fontSize: 6, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.primaryBlue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text(
                '₹4,484',
                style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppColors.primaryBlue),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _miniRow(String name, String qty, String price, String total) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          flex: 3,
          child: Text(name, style: const TextStyle(fontSize: 7, fontWeight: FontWeight.w500)),
        ),
        Expanded(
          flex: 1,
          child: Text(qty, textAlign: TextAlign.center, style: const TextStyle(fontSize: 7, color: AppColors.textSecondary)),
        ),
        Expanded(
          flex: 1,
          child: Text(price, textAlign: TextAlign.right, style: const TextStyle(fontSize: 7, color: AppColors.textSecondary)),
        ),
        Expanded(
          flex: 1,
          child: Text(total, textAlign: TextAlign.right, style: const TextStyle(fontSize: 7, fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }

  Widget _buildReceiptPreviewCard() {
    final isThermal = _selectedBillingType.isThermalEnabled;
    final widthFactor = _selectedPaperSize == '58mm' ? 270.0 : 310.0;

    return Center(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.preview_outlined, size: 16, color: Color(0xFF64748B)),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  isThermal
                      ? 'Receipt Preview ($_selectedPaperSize Thermal Roll)'
                      : 'Invoice Preview (Standard A4 / PDF)',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF64748B),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: isThermal ? widthFactor : double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Builder(
                  builder: (ctx) {
                    String store = 'ANANYA STORES';
                    try {
                      final acc = ctx.watch<AccountBloc>().state;
                      if (acc is AccountLoadedState && acc.profile.storeName.isNotEmpty) {
                        store = acc.profile.storeName.toUpperCase();
                      }
                    } catch (_) {}
                    return Text(
                      '*** $store ***',
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: Color(0xFF1E293B),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 2),
                const Text(
                  'Business Address • GSTIN: Active',
                  style: TextStyle(fontFamily: 'monospace', fontSize: 10, color: Color(0xFF64748B)),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                const Text(
                  '----------------------------------------',
                  style: TextStyle(fontFamily: 'monospace', fontSize: 10, color: Color(0xFFCBD5E1)),
                ),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Item Description',
                        style: TextStyle(fontFamily: 'monospace', fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ),
                    SizedBox(width: 8),
                    Text('Qty  Price', style: TextStyle(fontFamily: 'monospace', fontSize: 10, fontWeight: FontWeight.bold)),
                  ],
                ),
                const Text(
                  '----------------------------------------',
                  style: TextStyle(fontFamily: 'monospace', fontSize: 10, color: Color(0xFFCBD5E1)),
                ),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Product / Item 1',
                        style: TextStyle(fontFamily: 'monospace', fontSize: 10),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    SizedBox(width: 8),
                    Text('1x   ₹240', style: TextStyle(fontFamily: 'monospace', fontSize: 10)),
                  ],
                ),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Product / Item 2',
                        style: TextStyle(fontFamily: 'monospace', fontSize: 10),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    SizedBox(width: 8),
                    Text('2x   ₹100', style: TextStyle(fontFamily: 'monospace', fontSize: 10)),
                  ],
                ),
                const Text(
                  '----------------------------------------',
                  style: TextStyle(fontFamily: 'monospace', fontSize: 10, color: Color(0xFFCBD5E1)),
                ),
                if (_printGstBreakdown) ...[
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Subtotal:',
                          style: TextStyle(fontFamily: 'monospace', fontSize: 10),
                        ),
                      ),
                      Text('₹340.00', style: TextStyle(fontFamily: 'monospace', fontSize: 10)),
                    ],
                  ),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Tax (GST 18%):',
                          style: TextStyle(fontFamily: 'monospace', fontSize: 10),
                        ),
                      ),
                      Text('₹61.20', style: TextStyle(fontFamily: 'monospace', fontSize: 10)),
                    ],
                  ),
                ],
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'TOTAL AMOUNT:',
                        style: TextStyle(fontFamily: 'monospace', fontSize: 11.5, fontWeight: FontWeight.bold),
                      ),
                    ),
                    Text('₹401.20', style: TextStyle(fontFamily: 'monospace', fontSize: 11.5, fontWeight: FontWeight.bold)),
                  ],
                ),
                const Text(
                  '========================================',
                  style: TextStyle(fontFamily: 'monospace', fontSize: 10, color: Color(0xFF94A3B8)),
                ),
                if (_printQrCode) ...[
                  const SizedBox(height: 6),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.black54),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Icon(Icons.qr_code_2, size: 36),
                  ),
                  const SizedBox(height: 2),
                  const Text('Scan & Pay via UPI', style: TextStyle(fontFamily: 'monospace', fontSize: 9)),
                ],
                const SizedBox(height: 6),
                Text(
                  _footerMessageController.text.isNotEmpty
                      ? _footerMessageController.text
                      : 'Thank you for your visit!',
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 10, fontStyle: FontStyle.italic),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    final isButtonFocused = _focusSection == _PrintingFocusSection.continueButton;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0), width: 1)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: SafeArea(
        top: false,
        child: ResponsiveScaler.centeredContainer(
          context: context,
          maxWidth: context.isDesktop ? 680 : 580,
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _onContinuePressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: isButtonFocused ? const Color(0xFF0A2B6D) : const Color(0xFF0F3E99),
                foregroundColor: Colors.white,
                elevation: isButtonFocused ? 4 : 0,
                side: isButtonFocused
                    ? const BorderSide(color: Color(0xFF93C5FD), width: 2.0)
                    : BorderSide.none,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      'Continue to Business Details',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  SizedBox(width: 8),
                  Icon(Icons.arrow_forward, size: 18, color: Colors.white),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
