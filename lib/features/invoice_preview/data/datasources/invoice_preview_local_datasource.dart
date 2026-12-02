import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/database/app_database.dart';
import '../../../account/data/datasources/account_mock_datasource.dart';
import '../../../quick_bill/data/datasources/quick_bill_local_datasource.dart';
import '../models/business_entity_model.dart';
import '../models/client_address_model.dart';
import '../models/invoice_detail_model.dart';
import '../services/invoice_pdf_service.dart';
import 'invoice_preview_mock_datasource.dart';

/// Durable local [InvoicePreviewDataSource] reading persisted invoice snapshots
/// from [SharedPreferences] and Drift [AppDatabase], backed by [InvoicePdfService].
class InvoicePreviewLocalDataSource implements InvoicePreviewDataSource {
  final AppDatabase database;
  final AccountDataSource accountDataSource;
  final SharedPreferences? sharedPreferences;

  const InvoicePreviewLocalDataSource({
    required this.database,
    required this.accountDataSource,
    this.sharedPreferences,
  });

  Future<SharedPreferences?> _getPrefs() async {
    if (sharedPreferences != null) return sharedPreferences;
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }

  String _normalizeNumber(String invoiceNumber) =>
      invoiceNumber.trim().replaceFirst(RegExp(r'^#'), '');

  @override
  Future<InvoiceDetailModel> getInvoiceDetail(String invoiceNumber) async {
    final normalized = _normalizeNumber(invoiceNumber);
    final prefs = await _getPrefs();

    if (prefs != null) {
      final raw = prefs.getString(QuickBillLocalDataSource.keyInvoiceDetailsMap);
      if (raw != null && raw.isNotEmpty) {
        try {
          final map = jsonDecode(raw) as Map<String, dynamic>;
          final entry = normalized.isNotEmpty
              ? map[normalized]
              : (map.isNotEmpty ? map.values.last : null);
          if (entry is Map<String, dynamic>) {
            return InvoiceDetailModel.fromJson(entry);
          }
        } catch (_) {}
      }
    }

    // Fallback to matching Drift invoice header combined with current store profile
    final rows = await database.getAllInvoices();
    final matched = rows.where((r) {
      if (normalized.isEmpty) return true;
      return _normalizeNumber(r.invoiceNumber) == normalized ||
          _normalizeNumber(r.id) == normalized;
    }).toList();

    final profile = await accountDataSource.getUserProfile();
    final issuer = BusinessEntityModel(
      name: profile.storeName.isNotEmpty ? profile.storeName : 'Your Store',
      initials: profile.initials.isNotEmpty ? profile.initials : 'YS',
      gstin: profile.gstin,
      address: profile.address,
    );

    if (matched.isNotEmpty) {
      final row = matched.last;
      return InvoiceDetailModel(
        invoiceNumber: row.invoiceNumber,
        issuer: issuer,
        client: ClientAddressModel(
          clientName: row.clientName,
          address: '',
          invoiceDate: row.invoiceDate,
        ),
        items: const [],
        subtotal: row.amount,
        discount: 0.0,
        gstPercentage: 0.0,
        gstAmount: 0.0,
        total: row.amount,
        isPaid: row.status.toLowerCase() == 'paid',
        paymentMethod: 'CASH',
        paymentDate: row.invoiceDate,
        note: 'Thank you for your business.',
      );
    }

    return InvoiceDetailModel(
      invoiceNumber: invoiceNumber.isEmpty ? 'INV-0001' : invoiceNumber,
      issuer: issuer,
      client: ClientAddressModel(
        clientName: 'Walk-in Customer',
        address: '',
        invoiceDate: DateTime.now(),
      ),
      items: const [],
      subtotal: 0.0,
      discount: 0.0,
      gstPercentage: 0.0,
      gstAmount: 0.0,
      total: 0.0,
      isPaid: true,
      paymentMethod: 'CASH',
      paymentDate: DateTime.now(),
      note: 'Thank you for your business.',
    );
  }

  Future<String> _resolveLayout() async {
    final prefs = await _getPrefs();
    final layout = prefs?.getString('billx_pref_invoice_layout');
    if (layout != null && layout.trim().isNotEmpty) {
      return layout;
    }
    return 'Classic';
  }

  @override
  Future<void> downloadPdf(String invoiceNumber) async {
    final detail = await getInvoiceDetail(invoiceNumber);
    final layout = await _resolveLayout();
    await InvoicePdfService.downloadInvoicePdf(
      invoice: detail,
      layout: layout,
    );
  }

  @override
  Future<void> shareInvoice(String invoiceNumber) async {
    final detail = await getInvoiceDetail(invoiceNumber);
    final layout = await _resolveLayout();
    await InvoicePdfService.sharePdfDocument(
      invoice: detail,
      layout: layout,
    );
  }
}
