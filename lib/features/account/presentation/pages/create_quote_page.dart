import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../domain/entities/quote_data.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_state.dart';
import 'quote_preview_page.dart';

class CreateQuotePage extends StatefulWidget {
  final String nextQuoteNumber;

  const CreateQuotePage({
    super.key,
    this.nextQuoteNumber = 'QT-2026-014',
  });

  @override
  State<CreateQuotePage> createState() => _CreateQuotePageState();
}

class _CreateQuotePageState extends State<CreateQuotePage> {
  final TextEditingController _clientController = TextEditingController();
  final FocusNode _clientFocusNode = FocusNode();
  final FocusNode _dateFocusNode = FocusNode();

  DateTime? _validUntilDate = DateTime(2026, 9, 24);

  // Dynamic list of quoted items
  final List<QuotedItem> _items = [
    const QuotedItem(name: 'A4 Copier Paper', quantity: 5, unit: 'packs', unitPrice: 400),
    const QuotedItem(name: 'Ballpoint Pens', quantity: 10, unit: 'boxes', unitPrice: 100),
  ];

  @override
  void dispose() {
    _clientController.dispose();
    _clientFocusNode.dispose();
    _dateFocusNode.dispose();
    super.dispose();
  }

  double get _subtotal => _items.fold<double>(0.0, (sum, i) => sum + i.total);
  double get _gst => _subtotal * 0.18;
  double get _grandTotal => _subtotal + _gst;

  Future<void> _selectDate(BuildContext context) async {
    final DateTime initial = _validUntilDate ?? DateTime(2026, 9, 24);

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primaryBlue,
              onPrimary: Colors.white,
              onSurface: AppColors.textPrimary,
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primaryBlue,
              ),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _validUntilDate) {
      setState(() {
        _validUntilDate = picked;
      });
    }
  }

  void _openAddItemSheet({QuotedItem? editItem, int? editIndex}) {
    final nameController = TextEditingController(text: editItem?.name ?? '');
    final qtyController = TextEditingController(text: editItem != null ? editItem.quantity.toString() : '1');
    final priceController = TextEditingController(
      text: editItem != null ? editItem.unitPrice.toStringAsFixed(0) : '',
    );
    String selectedUnit = editItem?.unit ?? 'packs';
    String? errorText;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final qty = int.tryParse(qtyController.text) ?? 1;
            final price = double.tryParse(priceController.text) ?? 0.0;
            final lineTotal = qty * price;

            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.cardBorder,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      editItem == null ? 'Add Quoted Item' : 'Edit Quoted Item',
                      style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 19),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Enter item details for this quotation',
                      style: AppTextStyles.cardSubtitle,
                    ),
                    const SizedBox(height: 18),

                    // Quick item presets
                    if (editItem == null) ...[
                      Text(
                        'Quick presets',
                        style: AppTextStyles.cardSubtitle.copyWith(fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          'A4 Paper (₹400)',
                          'Notebooks (₹120)',
                          'Gel Pens (₹80)',
                          'Sticky Notes (₹60)',
                          'Markers (₹150)',
                        ].map((preset) {
                          return ActionChip(
                            label: Text(preset, style: const TextStyle(fontSize: 12)),
                            backgroundColor: AppColors.searchBarBg,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: const BorderSide(color: AppColors.cardBorder),
                            ),
                            onPressed: () {
                              setSheetState(() {
                                if (preset.startsWith('A4 Paper')) {
                                  nameController.text = 'A4 Paper';
                                  priceController.text = '400';
                                  selectedUnit = 'packs';
                                } else if (preset.startsWith('Notebooks')) {
                                  nameController.text = 'Notebooks';
                                  priceController.text = '120';
                                  selectedUnit = 'pcs';
                                } else if (preset.startsWith('Gel Pens')) {
                                  nameController.text = 'Gel Pens';
                                  priceController.text = '80';
                                  selectedUnit = 'boxes';
                                } else if (preset.startsWith('Sticky Notes')) {
                                  nameController.text = 'Sticky Notes';
                                  priceController.text = '60';
                                  selectedUnit = 'packs';
                                } else if (preset.startsWith('Markers')) {
                                  nameController.text = 'Markers';
                                  priceController.text = '150';
                                  selectedUnit = 'boxes';
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Item Name
                    Text('Item name *', style: AppTextStyles.cardTitle),
                    const SizedBox(height: 7),
                    TextField(
                      controller: nameController,
                      autofocus: editItem == null,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        hintText: 'e.g. Spiral Notebooks',
                        hintStyle: AppTextStyles.cardSubtitle,
                        filled: true,
                        fillColor: AppColors.searchBarBg,
                        border: OutlineInputBorder(
                          borderRadius: AppDimensions.borderRadiusLarge,
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Quantity and Unit Row
                    Row(
                      children: [
                        // Quantity with - / + buttons
                        Expanded(
                          flex: 3,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Quantity', style: AppTextStyles.cardTitle),
                              const SizedBox(height: 7),
                              Row(
                                children: [
                                  IconButton(
                                    onPressed: () {
                                      final current = int.tryParse(qtyController.text) ?? 1;
                                      if (current > 1) {
                                        setSheetState(() {
                                          qtyController.text = (current - 1).toString();
                                        });
                                      }
                                    },
                                    icon: const Icon(Icons.remove_circle_outline, color: AppColors.primaryBlue),
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                  ),
                                  Expanded(
                                    child: TextField(
                                      controller: qtyController,
                                      keyboardType: TextInputType.number,
                                      textAlign: TextAlign.center,
                                      onChanged: (_) => setSheetState(() {}),
                                      decoration: InputDecoration(
                                        hintText: '1',
                                        hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
                                        filled: true,
                                        fillColor: AppColors.searchBarBg,
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(8),
                                          borderSide: BorderSide.none,
                                        ),
                                        contentPadding: const EdgeInsets.symmetric(vertical: 10),
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () {
                                      final current = int.tryParse(qtyController.text) ?? 0;
                                      setSheetState(() {
                                        qtyController.text = (current + 1).toString();
                                      });
                                    },
                                    icon: const Icon(Icons.add_circle_outline, color: AppColors.primaryBlue),
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),

                        // Unit dropdown
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Unit', style: AppTextStyles.cardTitle),
                              const SizedBox(height: 7),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.searchBarBg,
                                  borderRadius: AppDimensions.borderRadiusLarge,
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: selectedUnit,
                                    isExpanded: true,
                                    icon: const Icon(Icons.keyboard_arrow_down, size: 18),
                                    items: ['packs', 'boxes', 'pcs', 'kg', 'units', 'sets', 'rolls']
                                        .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                                        .toList(),
                                    onChanged: (val) {
                                      if (val != null) {
                                        setSheetState(() => selectedUnit = val);
                                      }
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Unit Price
                    Text('Unit price (₹) *', style: AppTextStyles.cardTitle),
                    const SizedBox(height: 7),
                    TextField(
                      controller: priceController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      textInputAction: TextInputAction.done,
                      onChanged: (_) => setSheetState(() {}),
                      decoration: InputDecoration(
                        hintText: 'e.g. 250',
                        hintStyle: AppTextStyles.cardSubtitle,
                        prefixText: '₹ ',
                        prefixStyle: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                        filled: true,
                        fillColor: AppColors.searchBarBg,
                        border: OutlineInputBorder(
                          borderRadius: AppDimensions.borderRadiusLarge,
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      ),
                    ),

                    if (errorText != null) ...[
                      const SizedBox(height: 10),
                      Text(errorText!, style: const TextStyle(color: Colors.red, fontSize: 13)),
                    ],

                    // Total Calculation Preview banner
                    const SizedBox(height: 18),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlueLight,
                        borderRadius: AppDimensions.borderRadiusLarge,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Item Total', style: AppTextStyles.cardTitle.copyWith(color: AppColors.primaryBlueDark)),
                          Text(
                            '₹${NumberFormat('#,##,###').format(lineTotal.toInt())}',
                            style: AppTextStyles.cardTitle.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryBlueDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Actions
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.textPrimary,
                              side: const BorderSide(color: AppColors.cardBorder, width: 1.5),
                              shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              final name = nameController.text.trim();
                              final unitPrice = double.tryParse(priceController.text.trim()) ?? 0.0;
                              final quantity = int.tryParse(qtyController.text.trim()) ?? 1;

                              if (name.isEmpty) {
                                setSheetState(() => errorText = 'Please enter item name');
                                return;
                              }
                              if (unitPrice <= 0) {
                                setSheetState(() => errorText = 'Please enter a valid price');
                                return;
                              }

                              final newItem = QuotedItem(
                                name: name,
                                quantity: quantity,
                                unit: selectedUnit,
                                unitPrice: unitPrice,
                              );

                              setState(() {
                                if (editIndex != null && editIndex < _items.length) {
                                  _items[editIndex] = newItem;
                                } else {
                                  _items.add(newItem);
                                }
                              });

                              Navigator.of(ctx).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(editItem == null ? '$name added to quote' : '$name updated'),
                                  behavior: SnackBarBehavior.floating,
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryBlue,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: Text(editItem == null ? 'Add to Quote' : 'Save Changes'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _saveQuote() {
    final client = _clientController.text.trim().isNotEmpty
        ? _clientController.text.trim()
        : 'Kavya Traders';

    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add at least one item to quote'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final validityStr = _validUntilDate != null
        ? DateFormat('d MMM').format(_validUntilDate!)
        : '24 Sep';

    final createdQuote = QuoteData(
      client: client,
      number: widget.nextQuoteNumber,
      validity: validityStr,
      amount: '₹${NumberFormat('#,##,###').format(_grandTotal.toInt())}',
      status: 'Draft',
      totalValue: _grandTotal,
      items: List.from(_items),
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Quote ${widget.nextQuoteNumber} saved successfully'),
        behavior: SnackBarBehavior.floating,
      ),
    );

    Navigator.of(context).pop(createdQuote);
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).maybePop(),
        const SingleActivator(LogicalKeyboardKey.enter, control: true): _saveQuote,
        const SingleActivator(LogicalKeyboardKey.enter, meta: true): _saveQuote,
        const SingleActivator(LogicalKeyboardKey.numpadEnter, control: true): _saveQuote,
        const SingleActivator(LogicalKeyboardKey.numpadEnter, meta: true): _saveQuote,
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: ResponsiveLayout(
            mobile: (context) => _buildMobile(),
            tablet: (context) => _buildConstrained(isDesktop: false),
            desktop: (context) => _buildConstrained(isDesktop: true),
          ),
        ),
        bottomNavigationBar: _buildBottomBar(context),
      ),
    );
  }

  Widget _buildMobile() {
    return SingleChildScrollView(
      padding: AppDimensions.screenPaddingMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [_buildHeader(), const SizedBox(height: 24), _buildForm()],
      ),
    );
  }

  Widget _buildConstrained({required bool isDesktop}) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: isDesktop ? 680 : 560),
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: isDesktop ? 32 : 24, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [_buildHeader(), const SizedBox(height: 24), _buildForm()],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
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
              Text('Create Quote', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text('${widget.nextQuoteNumber} · Draft', style: AppTextStyles.greetingSubtitle),
            ],
          ),
        ),
        BlocBuilder<AccountBloc, AccountState>(
          builder: (context, state) {
            String initials = 'AV';
            if (state is AccountLoadedState && state.profile.initials.isNotEmpty) {
              initials = state.profile.initials;
            }
            return Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(color: AppColors.avatarBg, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: Text(initials, style: AppTextStyles.avatarText),
            );
          },
        ),
      ],
    );
  }

  Widget _buildForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _field(
          'Quote to',
          _clientController,
          focusNode: _clientFocusNode,
          hint: 'Select or enter client name',
          suffixIcon: Icons.keyboard_arrow_down,
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _selectDate(context),
        ),
        const SizedBox(height: 18),
        _datePickerField(
          label: 'Valid until',
          selectedDate: _validUntilDate,
          focusNode: _dateFocusNode,
          onTap: () => _selectDate(context),
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Quoted items', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
            Text(
              '${_items.length} item${_items.length == 1 ? '' : 's'}',
              style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_items.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 24),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.searchBarBg,
              borderRadius: AppDimensions.borderRadiusLarge,
            ),
            child: Text('No items added yet', style: AppTextStyles.cardSubtitle),
          )
        else
          ..._items.asMap().entries.map((entry) => _quoteItem(entry.value, entry.key)),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          height: 56,
          child: OutlinedButton.icon(
            onPressed: () => _openAddItemSheet(),
            icon: const Icon(Icons.add, size: 20),
            label: Text('Add item', style: AppTextStyles.actionButtonText.copyWith(color: AppColors.primaryBlue)),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryBlue,
              side: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
              shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
            ),
          ),
        ),
        const SizedBox(height: 20),
        _totalRow('Subtotal', '₹${NumberFormat('#,##,###.00').format(_subtotal)}'),
        _totalRow('Discount', '₹0.00'),
        _totalRow('GST · 18%', '₹${NumberFormat('#,##,###.00').format(_gst)}', bottomBorder: true),
        const SizedBox(height: 6),
        _totalRow(
          'Total',
          '₹${NumberFormat('#,##,###.00').format(_grandTotal)}',
          isGrandTotal: true,
        ),
        const SizedBox(height: 28),
      ],
    );
  }

  Widget _datePickerField({
    required String label,
    required DateTime? selectedDate,
    required VoidCallback onTap,
    FocusNode? focusNode,
  }) {
    final dateText = selectedDate != null
        ? DateFormat('d MMM yyyy').format(selectedDate)
        : '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.cardTitle),
        const SizedBox(height: 7),
        InkWell(
          onTap: onTap,
          focusNode: focusNode,
          borderRadius: AppDimensions.borderRadiusLarge,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
            decoration: BoxDecoration(
              color: AppColors.searchBarBg,
              borderRadius: AppDimensions.borderRadiusLarge,
              border: Border.all(color: AppColors.cardBorder.withValues(alpha: 0.4), width: 1),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    dateText.isNotEmpty ? dateText : 'Select validity date',
                    style: dateText.isNotEmpty
                        ? AppTextStyles.cardSubtitle.copyWith(
                            fontSize: 15,
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w500,
                          )
                        : AppTextStyles.cardSubtitle.copyWith(
                            fontSize: 15,
                            color: const Color(0xFF94A3B8),
                          ),
                  ),
                ),
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 20,
                  color: AppColors.primaryBlue,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    FocusNode? focusNode,
    String? hint,
    IconData? suffixIcon,
    TextInputAction? textInputAction,
    ValueChanged<String>? onSubmitted,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.cardTitle),
        const SizedBox(height: 7),
        TextField(
          controller: controller,
          focusNode: focusNode,
          textInputAction: textInputAction ?? TextInputAction.next,
          onSubmitted: onSubmitted ?? (_) => FocusScope.of(context).nextFocus(),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTextStyles.cardSubtitle,
            suffixIcon: suffixIcon == null ? null : Icon(suffixIcon, color: AppColors.textPrimary),
            filled: true,
            fillColor: AppColors.searchBarBg,
            border: OutlineInputBorder(
              borderRadius: AppDimensions.borderRadiusLarge,
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
          ),
        ),
      ],
    );
  }

  Widget _quoteItem(QuotedItem item, int index) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () => _openAddItemSheet(editItem: item, editIndex: index),
              borderRadius: BorderRadius.circular(6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.name, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(item.detail, style: AppTextStyles.cardSubtitle),
                ],
              ),
            ),
          ),
          Text(item.formattedTotal, style: AppTextStyles.billAmount.copyWith(fontSize: 19)),
          const SizedBox(width: 4),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 20, color: Color(0xFF94A3B8)),
            tooltip: 'Remove item',
            onPressed: () {
              setState(() {
                _items.removeAt(index);
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${item.name} removed from quote'),
                  behavior: SnackBarBehavior.floating,
                  duration: const Duration(seconds: 2),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _totalRow(String label, String value, {bool bottomBorder = false, bool isGrandTotal = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: bottomBorder
          ? const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.cardBorder)))
          : null,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: isGrandTotal
                ? AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w700, fontSize: 16)
                : AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500),
          ),
          Text(
            value,
            style: isGrandTotal
                ? AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.primaryBlue)
                : AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    final client = _clientController.text.trim().isNotEmpty ? _clientController.text.trim() : 'Kavya Traders';
    final quoteData = QuoteData(
      client: client,
      number: widget.nextQuoteNumber,
      validity: _validUntilDate != null ? DateFormat('d MMM yyyy').format(_validUntilDate!) : '24 Sep 2026',
      amount: '₹${NumberFormat('#,##,###').format(_grandTotal.toInt())}',
      status: 'Draft',
      totalValue: _grandTotal,
      items: List.from(_items),
    );

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.cardBorder)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 52,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => QuotePreviewPage(
                        quote: quoteData.copyWith(status: 'Sent'),
                        validUntil: _validUntilDate,
                      ),
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryBlue,
                    side: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
                    shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
                  ),
                  child: Text('Preview', style: AppTextStyles.actionButtonText.copyWith(color: AppColors.primaryBlue)),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _saveQuote,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.actionAmber,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
                  ),
                  child: Text('Save Quote', style: AppTextStyles.actionButtonText),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
