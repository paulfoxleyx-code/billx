import '../../../dashboard/domain/entities/recent_bill.dart';
import '../../../dashboard/domain/repositories/dashboard_repository.dart';
import '../../../parties/domain/entities/party_item.dart';
import '../../../parties/domain/repositories/parties_repository.dart';
import '../../../products/domain/entities/product_item.dart';
import '../../../products/domain/repositories/products_repository.dart';
import '../../../products/domain/services/barcode_validator.dart';
import '../../data/datasources/cosmetics_metadata_store.dart';
import '../entities/cosmetics_metadata.dart';

/// Seeds realistic cosmetics inventory, batches, counter testers, customers
/// with shade profiles, and Beauty Advisor sales tags for live presentations.
class CosmeticsDemoSeedService {
  const CosmeticsDemoSeedService._();

  static String _ean13(String prefix12) =>
      '$prefix12${BarcodeValidator.computeGs1CheckDigit(prefix12)}';

  static Future<({int productsAdded, int partiesAdded, int tagsAdded})>
      seedDemoData({
    required ProductsRepository productsRepository,
    required PartiesRepository partiesRepository,
    required CosmeticsMetadataStore metadataStore,
    DashboardRepository? dashboardRepository,
  }) async {
    final existingProducts = await productsRepository.getProducts();
    final existingIds = existingProducts.map((p) => p.id).toSet();
    final existingBarcodes = existingProducts
        .map((p) => p.barcode?.trim() ?? '')
        .where((b) => b.isNotEmpty)
        .toSet();

    final now = DateTime.now();
    final demoItems = <({
      ProductItem product,
      CosmeticsProductMeta meta,
      String? batchNo,
      DateTime? expiryDate,
    })>[
      (
        product: ProductItem(
          id: 'cos_demo_1',
          name: 'Lakmé 9to5 Primer + Matte Lipstick',
          price: 499,
          costPrice: 310,
          mrp: 575,
          unit: 'piece',
          stockQuantity: 18,
          lowStockThreshold: 6,
          maxStockLevel: 30,
          shelfLocation: 'Lip Bar · A1',
          category: 'Cosmetics & Beauty Store',
          subCategory: 'Makeup & Color Cosmetics',
          gstRate: 18,
          hsnSac: '3304',
          itemCode: 'LAK-RM04',
          barcode: _ean13('890103070101'),
          barcodeType: 'ean13',
          iconEmoji: '💄',
          description: 'Matte finish, 12-hr wear, enriched with vitamin E',
        ),
        meta: const CosmeticsProductMeta(
          productId: 'cos_demo_1',
          brand: 'Lakmé',
          shadeName: 'Crimson Silk RM4',
          shadeHex: '#B91C1C',
          packSize: '3.6 g',
          skinOrHairType: 'All Skin Types',
          paoMonths: '24M',
          testerUnits: 2,
          supplierName: 'HUL Beauty Distributors',
        ),
        batchNo: 'LK-2601',
        expiryDate: now.add(const Duration(days: 22)),
      ),
      (
        product: ProductItem(
          id: 'cos_demo_2',
          name: 'Maybelline Fit Me Matte Foundation',
          price: 549,
          costPrice: 350,
          mrp: 629,
          unit: 'bottle',
          stockQuantity: 4,
          lowStockThreshold: 8,
          maxStockLevel: 24,
          shelfLocation: 'Face Counter · B2',
          category: 'Cosmetics & Beauty Store',
          subCategory: 'Makeup & Color Cosmetics',
          gstRate: 18,
          hsnSac: '3304',
          itemCode: 'MAY-220',
          barcode: _ean13('890152640220'),
          barcodeType: 'ean13',
          iconEmoji: '✨',
          description: 'Oil-control liquid foundation with SPF 22',
        ),
        meta: const CosmeticsProductMeta(
          productId: 'cos_demo_2',
          brand: 'Maybelline',
          shadeName: 'Natural Beige 220',
          shadeHex: '#C68642',
          packSize: '30 ml',
          skinOrHairType: 'Oily / Combination',
          paoMonths: '12M',
          testerUnits: 3,
          supplierName: 'L\'Oréal India Dist.',
        ),
        batchNo: 'MB-220A',
        expiryDate: now.add(const Duration(days: 45)),
      ),
      (
        product: ProductItem(
          id: 'cos_demo_3',
          name: 'Minimalist 10% Niacinamide Face Serum',
          price: 599,
          costPrice: 360,
          mrp: 599,
          unit: 'bottle',
          stockQuantity: 26,
          lowStockThreshold: 8,
          maxStockLevel: 40,
          shelfLocation: 'Skincare Wall · S1',
          category: 'Cosmetics & Beauty Store',
          subCategory: 'Skincare & Serums',
          gstRate: 18,
          hsnSac: '3304',
          itemCode: 'MIN-NIA10',
          barcode: _ean13('890612810011'),
          barcodeType: 'ean13',
          iconEmoji: '🧴',
          description: 'Zinc + Niacinamide clarifying daily serum',
        ),
        meta: const CosmeticsProductMeta(
          productId: 'cos_demo_3',
          brand: 'Minimalist',
          shadeName: 'Clear Serum 10%',
          shadeHex: '#E2E8F0',
          packSize: '30 ml',
          skinOrHairType: 'Oily / Acne-Prone',
          paoMonths: '6M',
          testerUnits: 1,
          supplierName: 'Uprising Science Direct',
        ),
        batchNo: 'MN-0926',
        expiryDate: now.add(const Duration(days: 240)),
      ),
      (
        product: ProductItem(
          id: 'cos_demo_4',
          name: 'Plum Green Tea Renewed Clarity Gel',
          price: 525,
          costPrice: 315,
          mrp: 575,
          unit: 'jar',
          stockQuantity: 14,
          lowStockThreshold: 5,
          maxStockLevel: 25,
          shelfLocation: 'Skincare Wall · S3',
          category: 'Cosmetics & Beauty Store',
          subCategory: 'Skincare & Serums',
          gstRate: 18,
          hsnSac: '3304',
          itemCode: 'PLM-GT50',
          barcode: _ean13('890611841201'),
          barcodeType: 'ean13',
          iconEmoji: '🌿',
          description: 'Lightweight night gel for oily & sensitive skin',
        ),
        meta: const CosmeticsProductMeta(
          productId: 'cos_demo_4',
          brand: 'Plum',
          shadeName: 'Green Tea Gel',
          shadeHex: '#A7F3D0',
          packSize: '50 ml',
          skinOrHairType: 'Sensitive / Acne-Prone',
          paoMonths: '12M',
          testerUnits: 1,
          supplierName: 'Pureplay Skin Sciences',
        ),
        batchNo: 'PL-410',
        expiryDate: now.add(const Duration(days: 15)),
      ),
      (
        product: ProductItem(
          id: 'cos_demo_5',
          name: 'L\'Oréal Paris Extraordinary Oil Serum',
          price: 649,
          costPrice: 410,
          mrp: 725,
          unit: 'bottle',
          stockQuantity: 12,
          lowStockThreshold: 5,
          maxStockLevel: 20,
          shelfLocation: 'Hair Bay · H1',
          category: 'Cosmetics & Beauty Store',
          subCategory: 'Haircare',
          gstRate: 18,
          hsnSac: '3305',
          itemCode: 'LOR-H100',
          barcode: _ean13('890152610101'),
          barcodeType: 'ean13',
          iconEmoji: '💆',
          description: '6 flower oils anti-frizz thermal protection serum',
        ),
        meta: const CosmeticsProductMeta(
          productId: 'cos_demo_5',
          brand: 'L\'Oréal Paris',
          shadeName: 'Golden Serum',
          shadeHex: '#F59E0B',
          packSize: '100 ml',
          skinOrHairType: 'Dry & Frizzy Hair',
          paoMonths: '18M',
          testerUnits: 1,
          supplierName: 'L\'Oréal India Dist.',
        ),
        batchNo: 'LR-881',
        expiryDate: now.add(const Duration(days: 380)),
      ),
      (
        product: ProductItem(
          id: 'cos_demo_6',
          name: 'Forest Essentials Kashmiri Saffron Mist',
          price: 1650,
          costPrice: 980,
          mrp: 1650,
          unit: 'bottle',
          stockQuantity: 7,
          lowStockThreshold: 4,
          maxStockLevel: 15,
          shelfLocation: 'Fragrance Luxury · F1',
          category: 'Cosmetics & Beauty Store',
          subCategory: 'Fragrances & Perfumes',
          gstRate: 18,
          hsnSac: '3303',
          itemCode: 'FE-SAF130',
          barcode: _ean13('890415330101'),
          barcodeType: 'ean13',
          iconEmoji: '🌸',
          description: 'Ayurvedic body & room mist with pure saffron',
        ),
        meta: const CosmeticsProductMeta(
          productId: 'cos_demo_6',
          brand: 'Forest Essentials',
          shadeName: 'Saffron & Rose',
          shadeHex: '#F472B6',
          packSize: '130 ml',
          skinOrHairType: 'Fragrance',
          paoMonths: '24M',
          testerUnits: 2,
          supplierName: 'Mountain Valley Ayurveda',
        ),
        batchNo: 'FE-261',
        expiryDate: now.add(const Duration(days: 420)),
      ),
      (
        product: ProductItem(
          id: 'cos_demo_7',
          name: 'Colorbar Velvet Matte Blush',
          price: 695,
          costPrice: 430,
          mrp: 750,
          unit: 'piece',
          stockQuantity: 9,
          lowStockThreshold: 4,
          maxStockLevel: 16,
          shelfLocation: 'Cheek Stand · C2',
          category: 'Cosmetics & Beauty Store',
          subCategory: 'Makeup & Color Cosmetics',
          gstRate: 18,
          hsnSac: '3304',
          itemCode: 'CB-BL09',
          barcode: _ean13('890405240901'),
          barcodeType: 'ean13',
          iconEmoji: '🌺',
          description: 'Buildable silky matte cheek tint',
        ),
        meta: const CosmeticsProductMeta(
          productId: 'cos_demo_7',
          brand: 'Colorbar',
          shadeName: 'Coral Peach 09',
          shadeHex: '#FB7185',
          packSize: '4.5 g',
          skinOrHairType: 'All Skin Types',
          paoMonths: '24M',
          testerUnits: 1,
          supplierName: 'Modi Cosmetics Dist.',
        ),
        batchNo: 'CB-109',
        expiryDate: now.add(const Duration(days: 310)),
      ),
      (
        product: const ProductItem(
          id: 'cos_demo_8',
          name: 'Makeup Brush Set (8-Piece Pro)',
          price: 899,
          costPrice: 490,
          mrp: 1199,
          unit: 'kit',
          stockQuantity: 11,
          lowStockThreshold: 4,
          maxStockLevel: 20,
          shelfLocation: 'Tools Counter · T1',
          category: 'Cosmetics & Beauty Store',
          subCategory: 'Beauty Tools & Brushes',
          gstRate: 18,
          hsnSac: '9603',
          itemCode: 'PRO-BR8',
          barcode: 'BX000881',
          barcodeType: 'code128',
          iconEmoji: '🖌️',
          description: 'Synthetic cruelty-free bristles with travel pouch',
        ),
        meta: const CosmeticsProductMeta(
          productId: 'cos_demo_8',
          brand: 'ProArt Beauty',
          shadeName: 'Rose Gold Handle',
          shadeHex: '#E11D48',
          packSize: '8 pcs',
          skinOrHairType: 'All Skin Types',
          paoMonths: '',
          testerUnits: 0,
          supplierName: 'ProArt Tools Co.',
        ),
        batchNo: null,
        expiryDate: null,
      ),
    ];

    var productsAdded = 0;
    for (final entry in demoItems) {
      if (!existingIds.contains(entry.product.id)) {
        var productToSave = entry.product;
        final code = productToSave.barcode?.trim() ?? '';
        if (code.isNotEmpty) {
          final check = BarcodeValidator.validate(code);
          if (!check.isValid || existingBarcodes.contains(code)) {
            productToSave = productToSave.copyWith(clearBarcode: true);
          } else {
            existingBarcodes.add(code);
          }
        }
        await productsRepository.addProduct(
          productToSave,
          initialBatchNumber: entry.batchNo,
          initialExpiryDate: entry.expiryDate,
        );
        productsAdded++;
      }
      final existingMeta = await metadataStore.getProductMeta(entry.meta.productId);
      if (existingMeta == null) {
        await metadataStore.saveProductMeta(entry.meta);
      }
    }

    // Seed tester audit logs if empty
    final existingLogs = await metadataStore.getTesterLogs();
    if (existingLogs.isEmpty) {
      await metadataStore.addTesterLog(
        CosmeticsTesterLog(
          id: 'tlog_demo_2',
          productId: 'cos_demo_2',
          productName: 'Maybelline Fit Me Matte Foundation',
          brand: 'Maybelline',
          shadeName: 'Natural Beige 220',
          units: 2,
          unitCost: 350,
          issuedBy: 'Riya Verma',
          issuedAt: now.subtract(const Duration(days: 3)),
        ),
      );
      await metadataStore.addTesterLog(
        CosmeticsTesterLog(
          id: 'tlog_demo_1',
          productId: 'cos_demo_1',
          productName: 'Lakmé 9to5 Primer + Matte Lipstick',
          brand: 'Lakmé',
          shadeName: 'Crimson Silk RM4',
          units: 1,
          unitCost: 310,
          issuedBy: 'Ananya Sharma',
          issuedAt: now.subtract(const Duration(days: 1)),
        ),
      );
    }

    // Seed customers with skin/shade profiles
    final existingParties = await partiesRepository.getParties();
    final existingPartyIds = existingParties.map((p) => p.id).toSet();
    final demoCustomers = <({
      PartyItem party,
      CosmeticsPartyProfile profile,
    })>[
      (
        party: const PartyItem(
          id: 'cos_cust_1',
          name: 'Priya Menon',
          phoneNumber: '+91 98450 11223',
          initials: 'PM',
          balance: 0,
          status: PartyStatus.settled,
          businessAddress: 'MG Road, Kochi',
        ),
        profile: CosmeticsPartyProfile(
          partyId: 'cos_cust_1',
          skinType: 'Combination',
          preferredBrands: 'Maybelline, Minimalist',
          shadeNotes: 'Matches Natural Beige 220 foundation; prefers matte coral lips',
          shadeHistory: [
            CosmeticsPurchaseShadeRecord(
              productId: 'cos_demo_2',
              productName: 'Maybelline Fit Me Matte Foundation',
              brand: 'Maybelline',
              shadeName: 'Natural Beige 220',
              shadeHex: '#C68642',
              invoiceNumber: 'COS-2026-011',
              purchasedAt: now.subtract(const Duration(days: 18)),
            ),
            CosmeticsPurchaseShadeRecord(
              productId: 'cos_demo_3',
              productName: 'Minimalist 10% Niacinamide Face Serum',
              brand: 'Minimalist',
              shadeName: 'Clear Serum 10%',
              shadeHex: '#E2E8F0',
              invoiceNumber: 'COS-2026-011',
              purchasedAt: now.subtract(const Duration(days: 18)),
            ),
          ],
        ),
      ),
      (
        party: const PartyItem(
          id: 'cos_cust_2',
          name: 'Neha Kapoor',
          phoneNumber: '+91 98201 44556',
          initials: 'NK',
          balance: 0,
          status: PartyStatus.settled,
          businessAddress: 'Indiranagar, Bengaluru',
        ),
        profile: CosmeticsPartyProfile(
          partyId: 'cos_cust_2',
          skinType: 'Dry & Sensitive',
          preferredBrands: 'Forest Essentials, Lakmé',
          shadeNotes: 'Fragrance lover; avoids high-alcohol toners',
          shadeHistory: [
            CosmeticsPurchaseShadeRecord(
              productId: 'cos_demo_6',
              productName: 'Forest Essentials Kashmiri Saffron Mist',
              brand: 'Forest Essentials',
              shadeName: 'Saffron & Rose',
              shadeHex: '#F472B6',
              invoiceNumber: 'COS-2026-012',
              purchasedAt: now.subtract(const Duration(days: 6)),
            ),
          ],
        ),
      ),
    ];

    var partiesAdded = 0;
    for (final c in demoCustomers) {
      if (!existingPartyIds.contains(c.party.id)) {
        await partiesRepository.addParty(c.party);
        partiesAdded++;
      }
      final existingProf = await metadataStore.getPartyProfile(c.profile.partyId);
      if (existingProf == null) {
        await metadataStore.savePartyProfile(c.profile);
      }
    }

    // Seed advisor sales tags & recent bills for Manager analytics
    final existingTags = await metadataStore.getInvoiceTags();
    var tagsAdded = 0;
    if (existingTags.isEmpty) {
      final demoTags = [
        CosmeticsInvoiceTag(
          invoiceNumber: 'COS-2026-011',
          advisorName: 'Riya Verma',
          commissionPercent: 4.0,
          totalAmount: 1647,
          itemBrands: const ['Maybelline', 'Minimalist', 'Lakmé'],
          itemCategories: const [
            'Makeup & Color Cosmetics',
            'Skincare & Serums',
          ],
          createdAt: now.subtract(const Duration(days: 18)),
        ),
        CosmeticsInvoiceTag(
          invoiceNumber: 'COS-2026-012',
          advisorName: 'Meera Nair',
          commissionPercent: 3.0,
          totalAmount: 2345,
          itemBrands: const ['Forest Essentials', 'Colorbar'],
          itemCategories: const [
            'Fragrances & Perfumes',
            'Makeup & Color Cosmetics',
          ],
          createdAt: now.subtract(const Duration(days: 6)),
        ),
        CosmeticsInvoiceTag(
          invoiceNumber: 'COS-2026-013',
          advisorName: 'Ananya Sharma',
          commissionPercent: 3.5,
          totalAmount: 1773,
          itemBrands: const ['Minimalist', 'Plum', 'L\'Oréal Paris'],
          itemCategories: const ['Skincare & Serums', 'Haircare'],
          createdAt: now.subtract(const Duration(days: 2)),
        ),
      ];
      for (final t in demoTags) {
        await metadataStore.saveInvoiceTag(t);
        tagsAdded++;
        if (dashboardRepository != null) {
          try {
            dashboardRepository.addRecentBill(
              RecentBill(
                id: t.invoiceNumber,
                clientName: t.invoiceNumber == 'COS-2026-011'
                    ? 'Priya Menon'
                    : (t.invoiceNumber == 'COS-2026-012'
                        ? 'Neha Kapoor'
                        : 'Walk-in Customer'),
                invoiceNumber: '#${t.invoiceNumber}',
                date: t.createdAt,
                amount: t.totalAmount,
                status: BillPaymentStatus.paid,
              ),
            );
          } catch (_) {}
        }
      }
    }

    return (
      productsAdded: productsAdded,
      partiesAdded: partiesAdded,
      tagsAdded: tagsAdded,
    );
  }
}
