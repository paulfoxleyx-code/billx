import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../account/presentation/bloc/account_bloc.dart';
import '../../../account/presentation/bloc/account_event.dart';
import '../../../account/presentation/bloc/account_state.dart';
import '../../../quick_bill/domain/entities/quick_bill_draft.dart';
import '../../data/services/invoice_pdf_service.dart';
import '../../domain/entities/business_entity.dart';
import '../../domain/entities/client_address.dart';
import '../../domain/entities/invoice_detail.dart';
import '../../domain/entities/invoice_line_item.dart';
import 'download_document_page.dart';

/// Screen displayed when user taps "Share Invoice".
/// Supports generating and sharing PDF and high-resolution Image in the exact customer-selected layout format
/// (Classic, Compact, or Modern Branded) and sending directly to WhatsApp.
class ShareDocumentPage extends StatefulWidget {
  final String invoiceNumber;
  final QuickBillDraft? draft;
  final InvoiceDetail? invoiceDetail;
  final String? layout;
  final String recipientPhoneNumber;
  final String recipientEmail;

  const ShareDocumentPage({
    super.key,
    required this.invoiceNumber,
    this.draft,
    this.invoiceDetail,
    this.layout,
    this.recipientPhoneNumber = '',
    this.recipientEmail = '',
  });

  @override
  State<ShareDocumentPage> createState() => _ShareDocumentPageState();
}

class _ShareDocumentPageState extends State<ShareDocumentPage> {
  late String _currentLayout;
  late String _phoneNumber;
  late String _emailAddress;
  bool _isProcessing = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _currentLayout = widget.layout ?? 'Classic';
    _phoneNumber = widget.recipientPhoneNumber;
    _emailAddress = widget.recipientEmail;

    if (widget.layout == null) {
      try {
        final accountState = context.read<AccountBloc>().state;
        if (accountState is AccountLoadedState) {
          _currentLayout = accountState.preferences.invoiceLayout;
        }
      } catch (_) {}
    }
  }

  InvoiceDetail _resolveInvoiceDetail() {
    if (widget.invoiceDetail != null) {
      return widget.invoiceDetail!;
    }
    if (widget.draft != null) {
      return InvoicePdfService.draftToInvoiceDetail(widget.draft!);
    }
    final now = DateTime.now();
    return InvoiceDetail(
      invoiceNumber: widget.invoiceNumber.isNotEmpty ? widget.invoiceNumber : 'INV-001',
      issuer: const BusinessEntity(
        name: 'Your Store',
        initials: 'YS',
        gstin: '',
      ),
      client: ClientAddress(
        clientName: 'Walk-in Customer',
        address: 'Counter POS Sale',
        invoiceDate: now,
      ),
      items: const [
        InvoiceLineItem(
          name: 'Item 1',
          quantity: 1,
          rate: 0.0,
          amount: 0.0,
        ),
      ],
      subtotal: 0.00,
      discount: 0.00,
      gstPercentage: 0.0,
      gstAmount: 0.00,
      total: 0.00,
      isPaid: true,
      paymentMethod: 'UPI',
      paymentDate: DateTime.now(),
      note: 'Thank you for your business.',
    );
  }

  Future<void> _shareToWhatsApp() async {
    setState(() {
      _isProcessing = true;
      _statusMessage = 'Sending $_currentLayout PDF directly to WhatsApp ($_phoneNumber)...';
    });

    try {
      if (_phoneNumber.isNotEmpty) {
        await Clipboard.setData(ClipboardData(text: _phoneNumber));
      }

      final invoice = _resolveInvoiceDetail();

      final success = await InvoicePdfService.shareToWhatsApp(
        invoice: invoice,
        layout: _currentLayout,
        phoneNumber: _phoneNumber,
      );

      if (mounted) {
        setState(() {
          _isProcessing = false;
          _statusMessage = null;
        });

        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              success
                  ? 'PDF document ($_currentLayout) sent directly to WhatsApp ($_phoneNumber)!'
                  : 'Opening WhatsApp chat with $_phoneNumber...',
            ),
            backgroundColor: const Color(0xFF16A34A),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _statusMessage = null;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to share PDF to WhatsApp: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _shareToWhatsAppImage() async {
    setState(() {
      _isProcessing = true;
      _statusMessage = 'Sending $_currentLayout invoice photo directly to WhatsApp ($_phoneNumber)...';
    });

    try {
      if (_phoneNumber.isNotEmpty) {
        await Clipboard.setData(ClipboardData(text: _phoneNumber));
      }

      final invoice = _resolveInvoiceDetail();

      final success = await InvoicePdfService.shareImageToWhatsApp(
        invoice: invoice,
        layout: _currentLayout,
        phoneNumber: _phoneNumber,
      );

      if (mounted) {
        setState(() {
          _isProcessing = false;
          _statusMessage = null;
        });

        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              success
                  ? 'Invoice image ($_currentLayout) sent directly to WhatsApp ($_phoneNumber)!'
                  : 'Opening WhatsApp chat with $_phoneNumber...',
            ),
            backgroundColor: const Color(0xFF16A34A),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _statusMessage = null;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to share invoice image: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _shareToEmail() async {
    setState(() {
      _isProcessing = true;
      _statusMessage = 'Preparing PDF & composing email to $_emailAddress...';
    });

    try {
      final invoice = _resolveInvoiceDetail();

      await InvoicePdfService.sendInvoiceEmail(
        invoice: invoice,
        layout: _currentLayout,
        emailAddress: _emailAddress,
      );

      if (mounted) {
        setState(() {
          _isProcessing = false;
          _statusMessage = null;
        });

        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'PDF document ($_currentLayout) composed and sent to $_emailAddress!',
            ),
            backgroundColor: const Color(0xFF16A34A),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _statusMessage = null;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to send email: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _shareImageGeneral(String title) async {
    setState(() {
      _isProcessing = true;
      _statusMessage = 'Generating $_currentLayout invoice image...';
    });

    try {
      final invoice = _resolveInvoiceDetail();

      await InvoicePdfService.shareImageDocument(
        invoice: invoice,
        layout: _currentLayout,
        subject: '$title: Invoice ${invoice.invoiceNumber}',
      );

      if (mounted) {
        setState(() {
          _isProcessing = false;
          _statusMessage = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Invoice shared as image in "$_currentLayout" layout'),
            backgroundColor: const Color(0xFF16A34A),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _statusMessage = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Share error: $e'), behavior: SnackBarBehavior.floating),
        );
      }
    }
  }

  Future<void> _shareGeneral(String title) async {
    setState(() {
      _isProcessing = true;
      _statusMessage = 'Generating $_currentLayout PDF...';
    });

    try {
      final invoice = _resolveInvoiceDetail();
      await InvoicePdfService.sharePdfDocument(
        invoice: invoice,
        layout: _currentLayout,
        subject: '$title: Invoice ${invoice.invoiceNumber}',
      );

      if (mounted) {
        setState(() {
          _isProcessing = false;
          _statusMessage = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Invoice shared as PDF in "$_currentLayout" layout'),
            backgroundColor: const Color(0xFF16A34A),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _statusMessage = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Share error: $e'), behavior: SnackBarBehavior.floating),
        );
      }
    }
  }

  void _showEditPhoneDialog() {
    final controller = TextEditingController(text: _phoneNumber);
    showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            'Recipient WhatsApp Number',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter customer\'s WhatsApp phone number with country code:',
                style: TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.4),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: controller,
                keyboardType: TextInputType.phone,
                autofocus: true,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) {
                  final val = controller.text.trim();
                  Navigator.of(dialogCtx).pop();
                  if (val.isNotEmpty && mounted) {
                    setState(() {
                      _phoneNumber = val;
                    });
                  }
                },
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.phone_android_rounded, color: Color(0xFF16A34A)),
                  hintText: 'Enter WhatsApp number (e.g. +91 9XXXXXXXXX)',
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF16A34A), width: 1.8),
                  ),
                ),
              ),
            ],
          ),
          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF64748B),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
              child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF16A34A),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                final val = controller.text.trim();
                Navigator.of(dialogCtx).pop();
                if (val.isNotEmpty && mounted) {
                  setState(() {
                    _phoneNumber = val;
                  });
                }
              },
              child: const Text('Update', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        );
      },
    );
  }

  void _showEditEmailDialog() {
    final controller = TextEditingController(text: _emailAddress);
    showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            'Recipient Email Address',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter recipient email to send the PDF invoice with title and details:',
                style: TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.4),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: controller,
                keyboardType: TextInputType.emailAddress,
                autofocus: true,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) {
                  final val = controller.text.trim();
                  Navigator.of(dialogCtx).pop();
                  if (val.isNotEmpty && mounted) {
                    setState(() {
                      _emailAddress = val;
                    });
                  }
                },
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.email_outlined, color: Color(0xFF0F3E99)),
                  hintText: 'Enter email address (e.g. client@example.com)',
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF0F3E99), width: 1.8),
                  ),
                ),
              ),
            ],
          ),
          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF64748B),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
              child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F3E99),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                final val = controller.text.trim();
                Navigator.of(dialogCtx).pop();
                if (val.isNotEmpty && mounted) {
                  setState(() {
                    _emailAddress = val;
                  });
                }
              },
              child: const Text('Update Email', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        );
      },
    );
  }

  void _showChangeLayoutBottomSheet() {
    const templates = ['Classic', 'Compact', 'Modern Branded'];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Choose PDF Format',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                      onPressed: () => Navigator.of(sheetCtx).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'The shared document will be formatted in this exact layout template:',
                  style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 16),
                ...templates.map((tpl) {
                  final isSelected = _currentLayout.toLowerCase() == tpl.toLowerCase();
                  return InkWell(
                    onTap: () {
                      Navigator.of(sheetCtx).pop();
                      if (mounted) {
                        setState(() {
                          _currentLayout = tpl;
                        });
                        try {
                          final accountBloc = context.read<AccountBloc>();
                          final currentState = accountBloc.state;
                          if (currentState is AccountLoadedState) {
                            accountBloc.add(
                              SavePreferencesEvent(
                                currentState.preferences.copyWith(invoiceLayout: tpl),
                              ),
                            );
                          }
                        } catch (_) {}
                      }
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFFEFF6FF) : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected ? const Color(0xFF0F3E99) : const Color(0xFFE2E8F0),
                          width: isSelected ? 1.8 : 1.0,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                            color: isSelected ? const Color(0xFF0F3E99) : const Color(0xFF94A3B8),
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              tpl,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                color: isSelected ? const Color(0xFF0F3E99) : const Color(0xFF1E293B),
                              ),
                            ),
                          ),
                          if (tpl == 'Classic')
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFFDCFCE7),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'Recommended',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF166534),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDesktopTablet = !context.isMobile;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: isDesktopTablet
          ? CommonAppBar(
              title: 'Share Invoice',
              subtitle: widget.invoiceNumber.isNotEmpty ? '${widget.invoiceNumber} · Ready to send' : 'Ready to send',
              showBackButton: true,
              backgroundColor: AppColors.background,
            )
          : null,
      body: SafeArea(
        top: !isDesktopTablet,
        child: ResponsiveLayout(
          mobile: (context) => _buildContent(context, isDesktop: false, isMobile: true),
          tablet: (context) => _buildContent(context, isDesktop: false, isMobile: false),
          desktop: (context) => _buildContent(context, isDesktop: true, isMobile: false),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, {required bool isDesktop, required bool isMobile}) {
    final invoice = _resolveInvoiceDetail();

    final content = SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(isDesktop ? 32 : 18, isMobile ? 12 : 24, isDesktop ? 32 : 18, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isMobile) ...[
            _buildHeader(context),
            const SizedBox(height: 18),
          ],

          // Ready Status & Summary Card
          _buildDocumentReadyHero(invoice),
          const SizedBox(height: 14),

          // Selected Layout & WhatsApp Recipient Card
          _buildInvoiceRecipientCard(context),
          const SizedBox(height: 18),

          // Processing State Banner if active
          if (_isProcessing) ...[
            _buildProcessingBanner(),
            const SizedBox(height: 14),
          ],

          // Section Header: Direct Channels
          _buildSectionHeader('DIRECT TO CUSTOMER'),
          const SizedBox(height: 10),

          // Share Options
          _shareOption(
            context,
            title: 'WhatsApp',
            subtitle: _phoneNumber.isNotEmpty
                ? 'Attach & send $_currentLayout PDF to $_phoneNumber'
                : 'Attach & send $_currentLayout PDF via WhatsApp',
            action: 'WhatsApp',
            icon: Icons.chat_bubble_rounded,
            iconColor: const Color(0xFF16A34A),
            badgeText: 'PDF FORMAT',
            badgeBgColor: const Color(0xFFDCFCE7),
            badgeTextColor: const Color(0xFF166534),
          ),
          _shareOption(
            context,
            title: 'WhatsApp (Invoice Image)',
            subtitle: _phoneNumber.isNotEmpty
                ? 'Send $_currentLayout photo to $_phoneNumber'
                : 'Send $_currentLayout photo via WhatsApp',
            action: 'WhatsApp_Image',
            icon: Icons.image_rounded,
            iconColor: const Color(0xFF059669),
            badgeText: 'IMAGE FORMAT',
            badgeBgColor: const Color(0xFFEFF6FF),
            badgeTextColor: const Color(0xFF1E40AF),
          ),
          _shareOption(
            context,
            title: 'Email',
            subtitle: _emailAddress.isNotEmpty
                ? 'Send $_currentLayout PDF directly to $_emailAddress'
                : 'Send $_currentLayout PDF via Email',
            action: 'Email',
            icon: Icons.mail_rounded,
            iconColor: const Color(0xFF2563EB),
            badgeText: 'PDF',
            badgeBgColor: const Color(0xFFEFF6FF),
            badgeTextColor: const Color(0xFF1E40AF),
          ),
          const SizedBox(height: 8),

          // Section Header: General Options
          _buildSectionHeader('OTHER OPTIONS'),
          const SizedBox(height: 10),

          _shareOption(
            context,
            title: 'More apps',
            subtitle: 'Share via any app installed on your phone',
            action: 'More apps',
            icon: Icons.share_rounded,
            iconColor: const Color(0xFF475569),
          ),
          _shareOption(
            context,
            title: 'Save to device',
            subtitle: 'Download a PDF copy ($_currentLayout)',
            action: 'Save to device',
            icon: Icons.file_download_rounded,
            iconColor: const Color(0xFF0F3E99),
          ),
          const SizedBox(height: 18),

          // Back Button Matching Image 2
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).maybePop(),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryBlue,
                side: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(
                'Back to document',
                style: AppTextStyles.actionButtonText.copyWith(
                  color: AppColors.primaryBlue,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );

    if (!isMobile) {
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: isDesktop ? 860 : 720),
          child: content,
        ),
      );
    }
    return content;
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: Color(0xFF64748B),
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildProcessingBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF93C5FD)),
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: Color(0xFF0F3E99),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _statusMessage ?? 'Preparing document...',
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF1E3A8A),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left, size: 28),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          onPressed: () => Navigator.of(context).maybePop(),
          tooltip: 'Back',
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Share Document', style: AppTextStyles.storeTitle.copyWith(fontSize: 24, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text('Choose how to share', style: AppTextStyles.greetingSubtitle.copyWith(fontSize: 13)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDocumentReadyHero(InvoiceDetail invoice) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(
                  color: Color(0xFFDCFCE7),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: Color(0xFF16A34A),
                  size: 16,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Your document is ready',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '₹${invoice.total.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F3E99),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildNotice(),
        ],
      ),
    );
  }

  Widget _buildNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.info_outline_rounded,
              color: Color(0xFF64748B),
              size: 16,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'The selected invoice will be shared in your chosen "$_currentLayout" layout as either an official PDF document or high-resolution Image.',
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: Color(0xFF475569),
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInvoiceRecipientCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          // Format Row
          _buildRecipientRow(
            icon: Icons.description_outlined,
            iconColor: const Color(0xFF0F3E99),
            iconBg: const Color(0xFFEFF6FF),
            label: 'PDF Layout Format',
            value: _currentLayout,
            valueColor: const Color(0xFF0F3E99),
            buttonLabel: 'Change',
            buttonIcon: Icons.swap_horiz_rounded,
            buttonColor: const Color(0xFF0F3E99),
            buttonBg: const Color(0xFFEFF6FF),
            onTap: _showChangeLayoutBottomSheet,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(color: Color(0xFFF1F5F9), height: 1),
          ),
          // Recipient Phone Row
          _buildRecipientRow(
            icon: Icons.phone_android_rounded,
            iconColor: const Color(0xFF16A34A),
            iconBg: const Color(0xFFDCFCE7),
            label: 'Target WhatsApp Number',
            value: _phoneNumber.isNotEmpty ? _phoneNumber : 'Not set',
            valueColor: const Color(0xFF0F172A),
            buttonLabel: 'Edit',
            buttonIcon: Icons.edit_outlined,
            buttonColor: const Color(0xFF16A34A),
            buttonBg: const Color(0xFFDCFCE7),
            onTap: _showEditPhoneDialog,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(color: Color(0xFFF1F5F9), height: 1),
          ),
          // Recipient Email Row
          _buildRecipientRow(
            icon: Icons.mail_outline_rounded,
            iconColor: const Color(0xFF2563EB),
            iconBg: const Color(0xFFEFF6FF),
            label: 'Target Email Address',
            value: _emailAddress.isNotEmpty ? _emailAddress : 'Not set',
            valueColor: const Color(0xFF0F172A),
            buttonLabel: 'Edit Email',
            buttonIcon: Icons.edit_outlined,
            buttonColor: const Color(0xFF2563EB),
            buttonBg: const Color(0xFFEFF6FF),
            onTap: _showEditEmailDialog,
          ),
        ],
      ),
    );
  }

  Widget _buildRecipientRow({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String label,
    required String value,
    required Color valueColor,
    required String buttonLabel,
    required IconData buttonIcon,
    required Color buttonColor,
    required Color buttonBg,
    required VoidCallback onTap,
  }) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: iconBg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: iconColor, size: 19),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: Color(0xFF64748B),
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: valueColor,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: buttonBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(buttonIcon, size: 14, color: buttonColor),
                const SizedBox(width: 4),
                Text(
                  buttonLabel,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: buttonColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _shareOption(
    BuildContext context, {
    required String title,
    required String subtitle,
    required String action,
    IconData? icon,
    Color? iconColor,
    String? badgeText,
    Color? badgeBgColor,
    Color? badgeTextColor,
  }) {
    Color effectiveIconColor = iconColor ?? const Color(0xFF475569);
    Color effectiveIconBg = const Color(0xFFF1F5F9);
    if (action == 'WhatsApp') {
      effectiveIconBg = const Color(0xFFDCFCE7);
      effectiveIconColor = const Color(0xFF16A34A);
    } else if (action == 'WhatsApp_Image') {
      effectiveIconBg = const Color(0xFFECFDF5);
      effectiveIconColor = const Color(0xFF059669);
    } else if (action == 'Email') {
      effectiveIconBg = const Color(0xFFEFF6FF);
      effectiveIconColor = const Color(0xFF2563EB);
    } else if (action == 'Save to device') {
      effectiveIconBg = const Color(0xFFEEF2FF);
      effectiveIconColor = const Color(0xFF0F3E99);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: _isProcessing
              ? null
              : () {
                  if (action == 'WhatsApp') {
                    _shareToWhatsApp();
                  } else if (action == 'WhatsApp_Image') {
                    _shareToWhatsAppImage();
                  } else if (action == 'Email') {
                    _shareToEmail();
                  } else if (action == 'Share_Image_More') {
                    _shareImageGeneral('Share Image');
                  } else if (action == 'Save to device') {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => DownloadDocumentPage(
                          invoiceNumber: widget.invoiceNumber,
                          layout: _currentLayout,
                          invoiceDetail: _resolveInvoiceDetail(),
                        ),
                      ),
                    );
                  } else {
                    _shareGeneral(action);
                  }
                },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.02),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                if (icon != null) ...[
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: effectiveIconBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, size: 22, color: effectiveIconColor),
                  ),
                  const SizedBox(width: 14),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F172A),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (badgeText != null) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                              decoration: BoxDecoration(
                                color: badgeBgColor ?? const Color(0xFFDCFCE7),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                badgeText,
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  color: badgeTextColor ?? const Color(0xFF166534),
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFF64748B),
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 28,
                  height: 28,
                  decoration: const BoxDecoration(
                    color: Color(0xFFF8FAFC),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: Color(0xFF94A3B8),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
