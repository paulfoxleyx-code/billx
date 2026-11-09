import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../data/services/invoice_pdf_service.dart';
import '../../domain/entities/business_entity.dart';
import '../../domain/entities/client_address.dart';
import '../../domain/entities/invoice_detail.dart';
import '../../domain/entities/invoice_line_item.dart';

class DownloadDocumentPage extends StatefulWidget {
  final String invoiceNumber;
  final String layout;
  final InvoiceDetail? invoiceDetail;

  const DownloadDocumentPage({
    super.key,
    required this.invoiceNumber,
    this.layout = 'Classic',
    this.invoiceDetail,
  });

  @override
  State<DownloadDocumentPage> createState() => _DownloadDocumentPageState();
}

class _DownloadDocumentPageState extends State<DownloadDocumentPage> {
  bool _isDownloading = false;
  late final Future<Uint8List> _imageFuture;

  @override
  void initState() {
    super.initState();
    final invoice = _resolveInvoiceDetail();
    _imageFuture = InvoicePdfService.generateInvoiceImageBytes(
      invoice: invoice,
      layout: widget.layout,
    );
  }

  InvoiceDetail _resolveInvoiceDetail() {
    if (widget.invoiceDetail != null) {
      return widget.invoiceDetail!;
    }
    return InvoiceDetail(
      invoiceNumber: widget.invoiceNumber,
      issuer: const BusinessEntity(
        name: 'Your Store',
        initials: 'YS',
        gstin: '',
      ),
      client: ClientAddress(
        clientName: 'Walk-in Customer',
        address: 'Counter POS Sale',
        invoiceDate: DateTime.now(),
      ),
      items: const [
        InvoiceLineItem(
          name: 'Counter Item',
          quantity: 1,
          rate: 24.0,
          amount: 24.0,
        ),
      ],
      subtotal: 24.0,
      discount: 0.0,
      gstPercentage: 0.0,
      gstAmount: 0.0,
      total: 24.0,
      isPaid: true,
      paymentMethod: 'UPI',
      paymentDate: DateTime.now(),
      note: 'Thank you for your business.',
    );
  }

  Future<void> _handleDownload() async {
    setState(() {
      _isDownloading = true;
    });

    final invoice = _resolveInvoiceDetail();
    final pdfFilename = '${widget.invoiceNumber}_${widget.layout.replaceAll(' ', '_')}.pdf';

    try {
      final savedFile = await InvoicePdfService.downloadInvoicePdf(
        invoice: invoice,
        layout: widget.layout,
      );

      if (mounted) {
        setState(() {
          _isDownloading = false;
        });

        if (savedFile != null) {
          _showMessage(
            context,
            'Downloaded "$pdfFilename" successfully to your device.',
            isSuccess: true,
          );
        } else {
          _showMessage(
            context,
            'Download completed. Saved to device storage.',
            isSuccess: true,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isDownloading = false;
        });
        _showMessage(context, 'Failed to download: $e', isSuccess: false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDesktopTablet = !context.isMobile;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: isDesktopTablet
          ? CommonAppBar(
              title: 'Download Document',
              subtitle: '${widget.invoiceNumber} · ${widget.layout} format',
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
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildContent(BuildContext context, {required bool isDesktop, required bool isMobile}) {
    final pdfFilename = '${widget.invoiceNumber}_${widget.layout.replaceAll(' ', '_')}.pdf';
    final content = SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        isDesktop ? 32 : 20,
        isMobile ? 18 : 24,
        isDesktop ? 32 : 20,
        24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isMobile) ...[
            _buildHeader(context),
            const SizedBox(height: 24),
          ],
          Text(
            'PDF is ready',
            style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            'Your document has been generated in "${widget.layout}" format.',
            style: AppTextStyles.cardTitle.copyWith(
              fontWeight: FontWeight.w400,
              fontSize: 14,
              color: const Color(0xFF475569),
            ),
          ),
          const SizedBox(height: 20),

          // Display the layout currently selected by the user as an image
          Text(
            'Layout Preview (${widget.layout})',
            style: AppTextStyles.cardTitle.copyWith(
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$pdfFilename · ${widget.layout} Format',
            style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13),
          ),
          const SizedBox(height: 14),

          // Image preview card of the selected invoice layout
          FutureBuilder<Uint8List>(
            future: _imageFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Container(
                  height: 320,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  alignment: Alignment.center,
                  child: const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.image_outlined, size: 36, color: Color(0xFF94A3B8)),
                      SizedBox(height: 12),
                      Text(
                        'Rendering layout image...',
                        style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                );
              }
              if (snapshot.hasData && snapshot.data != null) {
                return Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.cardBorder),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.memory(
                    snapshot.data!,
                    fit: BoxFit.contain,
                  ),
                );
              }
              return Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${widget.layout} layout preview ready for download.',
                  style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                ),
              );
            },
          ),
          const SizedBox(height: 20),
          _buildNotice(),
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
              Text('Download Document', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text('Save document directly to your device', style: AppTextStyles.greetingSubtitle),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: AppColors.statusPendingBg,
        borderRadius: AppDimensions.borderRadiusLarge,
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, size: 18, color: Color(0xFF64748B)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Click Download below to save this ${widget.layout} file directly to your phone storage.',
              style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.cardBorder)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _isDownloading ? null : _handleDownload,
            icon: Icon(
              _isDownloading ? Icons.hourglass_top_outlined : Icons.download,
              size: 20,
            ),
            label: Text(
              _isDownloading ? 'Downloading...' : 'Download',
              style: AppTextStyles.actionButtonText.copyWith(
                color: AppColors.primaryBlueDark,
                fontWeight: FontWeight.w700,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlueLight,
              foregroundColor: AppColors.primaryBlueDark,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
            ),
          ),
        ),
      ),
    );
  }

  void _showMessage(BuildContext context, String message, {bool isSuccess = true}) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isSuccess ? const Color(0xFF16A34A) : Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
