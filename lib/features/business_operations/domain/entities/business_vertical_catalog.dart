import 'package:flutter/material.dart';

import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../../cosmetics/domain/entities/cosmetics_metadata.dart';
import 'business_vertical_spec.dart';

/// Resolves real, production-ready senior-manager workflows and attributes
/// for every business type selectable in onboarding or settings.
class BusinessVerticalCatalog {
  const BusinessVerticalCatalog._();

  static const BusinessVerticalSpec grocery = BusinessVerticalSpec(
    key: 'grocery',
    displayName: 'Grocery & Supermarket',
    hubTitle: 'Supermarket Operations Hub',
    hubSubtitle: 'Perishable risk, cold-chain zones & supplier reorder control',
    itemSectionTitle: 'Supermarket & Cold-Chain Attributes',
    billContextTitle: 'Order & Dispatch Notes',
    partyProfileTitle: 'Household / Credit Preferences',
    registerTitle: 'Dispatch & Fulfillment Log',
    teamRoleTitle: 'Floor Associate',
    accentColor: Color(0xFF047857),
    accentSoftBg: Color(0xFFECFDF5),
    accentBorder: Color(0xFFA7F3D0),
    hubIcon: Icons.local_grocery_store_outlined,
    defaultBlockExpiredSales: true,
    itemFields: [
      VerticalFieldDef(
        key: 'brand',
        label: 'Brand / Supplier',
        hint: 'e.g. Amul, Tata, Farm Direct',
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'storage_zone',
        label: 'Storage Zone',
        type: VerticalFieldType.choice,
        options: ['Dry Shelf', 'Chilled (2-8°C)', 'Frozen (-18°C)', 'Produce'],
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'pack_size',
        label: 'Pack / Loose Spec',
        hint: 'e.g. 25kg Sack / Loose',
      ),
      VerticalFieldDef(
        key: 'origin',
        label: 'Origin / Grade',
        hint: 'e.g. Organic, Grade A',
      ),
    ],
    billFields: [
      VerticalFieldDef(
        key: 'delivery_slot',
        label: 'Counter / Delivery Slot',
        hint: 'e.g. Walk-in or Evening 5-7 PM',
      ),
      VerticalFieldDef(
        key: 'bag_count',
        label: 'Carry Bags / Crates',
        hint: 'e.g. 2 Paper Bags',
      ),
    ],
    partyFields: [
      VerticalFieldDef(
        key: 'delivery_area',
        label: 'Delivery Locality / Wing',
        hint: 'e.g. Tower B, Flat 402',
      ),
      VerticalFieldDef(
        key: 'standing_order',
        label: 'Monthly / Standing Notes',
        hint: 'e.g. Monthly cycle on 1st',
      ),
    ],
    managerHighlights: [
      'Storage zone tags (Dry / Chilled / Frozen)',
      'Strict expired batch sales protection',
      'Near-expiry 1-tap markdown clearance',
      'Supplier & stock par reorder tracking',
    ],
  );

  static const BusinessVerticalSpec electronics = BusinessVerticalSpec(
    key: 'electronics',
    displayName: 'Mobile, Electronics & Computers',
    hubTitle: 'Electronics & Warranty Hub',
    hubSubtitle: 'IMEI/Serial tracking, warranty coverage & sales rep margins',
    itemSectionTitle: 'Device & Warranty Specifications',
    billContextTitle: 'Serial / IMEI & Warranty Capture',
    partyProfileTitle: 'Customer Registered Devices',
    registerTitle: 'Sold Serial / Warranty Register',
    teamRoleTitle: 'Sales Rep',
    accentColor: Color(0xFF1D4ED8),
    accentSoftBg: Color(0xFFEFF6FF),
    accentBorder: Color(0xFFBFDBFE),
    hubIcon: Icons.devices_other_outlined,
    defaultEnableTeamAttribution: true,
    defaultEnableBillJobContext: true,
    defaultWarrantyDays: 365,
    itemFields: [
      VerticalFieldDef(
        key: 'brand_model',
        label: 'Brand & Model No.',
        hint: 'e.g. Samsung Galaxy A55 / Lenovo IdeaPad',
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'variant_spec',
        label: 'Color / RAM / Storage',
        hint: 'e.g. 8GB / 256GB · Phantom Black',
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'warranty_months',
        label: 'Warranty (Months)',
        hint: 'e.g. 12',
        type: VerticalFieldType.integer,
      ),
      VerticalFieldDef(
        key: 'distributor',
        label: 'Distributor / Supplier',
        hint: 'e.g. Ingram Micro, Redington',
      ),
    ],
    billFields: [
      VerticalFieldDef(
        key: 'serial_imei',
        label: 'Serial / IMEI Number(s)',
        hint: 'Enter device IMEI or serial number sold',
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'warranty_note',
        label: 'Warranty Terms / Accessory Note',
        hint: 'e.g. 12M Brand Warranty · Sealed Box',
      ),
    ],
    partyFields: [
      VerticalFieldDef(
        key: 'owned_serials',
        label: 'Owned Devices / Serial Notes',
        hint: 'Saved automatically or note active claims',
      ),
      VerticalFieldDef(
        key: 'preferred_brand',
        label: 'Account / Warranty Notes',
        hint: 'e.g. Corporate GST buyer',
      ),
    ],
    managerHighlights: [
      'IMEI / Serial capture right on bills',
      'Model variant & warranty months per SKU',
      'Searchable Serial / Warranty Register',
      'Sales rep attribution & commission logs',
    ],
  );

  static const BusinessVerticalSpec apparel = BusinessVerticalSpec(
    key: 'apparel',
    displayName: 'Clothing, Apparel & Footwear',
    hubTitle: 'Apparel & Size Control Hub',
    hubSubtitle: 'Size/Color assortment, exchange policy & stylist commissions',
    itemSectionTitle: 'Apparel Size, Color & Style Specs',
    billContextTitle: 'Exchange Window & Alteration Note',
    partyProfileTitle: 'Customer Size & Fit Profile',
    registerTitle: 'Exchange & Alteration Log',
    teamRoleTitle: 'Fashion Stylist',
    accentColor: Color(0xFF7C3AED),
    accentSoftBg: Color(0xFFF5F3FF),
    accentBorder: Color(0xFFDDD6FE),
    hubIcon: Icons.checkroom_outlined,
    defaultEnableTeamAttribution: true,
    defaultEnableBillJobContext: true,
    defaultReturnWindowDays: 7,
    itemFields: [
      VerticalFieldDef(
        key: 'brand',
        label: 'Brand / Label',
        hint: 'e.g. Raymond, Nike, Fabindia',
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'size',
        label: 'Size / Fit',
        type: VerticalFieldType.choice,
        options: ['XS', 'S', 'M', 'L', 'XL', 'XXL', 'Free Size', 'Custom'],
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'color',
        label: 'Color / Shade',
        hint: 'e.g. Navy Blue, Olive',
      ),
      VerticalFieldDef(
        key: 'fabric_style',
        label: 'Fabric & Style Code',
        hint: 'e.g. 100% Cotton · STY-204',
      ),
    ],
    billFields: [
      VerticalFieldDef(
        key: 'exchange_days',
        label: 'Exchange Policy Window',
        hint: 'e.g. 7 Days with tags intact',
      ),
      VerticalFieldDef(
        key: 'alteration_note',
        label: 'Alteration / Fitting Note',
        hint: 'e.g. Hemming ready tomorrow 4 PM',
      ),
    ],
    partyFields: [
      VerticalFieldDef(
        key: 'preferred_size',
        label: 'Preferred Size / Shoe Size',
        hint: 'e.g. Shirt L, Trouser 32, UK 9',
      ),
      VerticalFieldDef(
        key: 'style_notes',
        label: 'Tailoring / Style Notes',
        hint: 'e.g. Slim fit preferred',
      ),
    ],
    managerHighlights: [
      'Size, color & fabric specs on SKUs',
      '1-tap seasonal clearance markdowns',
      'Alteration & exchange window tracking',
      'Floor stylist commission attribution',
    ],
  );

  static const BusinessVerticalSpec hardware = BusinessVerticalSpec(
    key: 'hardware',
    displayName: 'Hardware, Electrical & Sanitary',
    hubTitle: 'Hardware & Trade Operations Hub',
    hubSubtitle: 'Spec grades, contractor referrals & project site dispatches',
    itemSectionTitle: 'Material Grade & Technical Specs',
    billContextTitle: 'Project Site & Warranty Reference',
    partyProfileTitle: 'Contractor / Trade Profile',
    registerTitle: 'Site & Contractor Dispatch Log',
    teamRoleTitle: 'Contractor / Tech',
    accentColor: Color(0xFFB45309),
    accentSoftBg: Color(0xFFFFFBEB),
    accentBorder: Color(0xFFFDE68A),
    hubIcon: Icons.hardware_outlined,
    defaultEnableTeamAttribution: true,
    defaultEnableBillJobContext: true,
    defaultWarrantyDays: 180,
    itemFields: [
      VerticalFieldDef(
        key: 'brand',
        label: 'Brand',
        hint: 'e.g. Havells, Jaquar, Finolex',
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'material_grade',
        label: 'Material / Grade',
        hint: 'e.g. SS304, UPVC, FR Copper',
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'dimensions',
        label: 'Size / Rating / Gauge',
        hint: 'e.g. 1.5 sqmm, 16A, 1 inch',
      ),
      VerticalFieldDef(
        key: 'warranty_months',
        label: 'Warranty (Months)',
        hint: 'e.g. 24',
        type: VerticalFieldType.integer,
      ),
    ],
    billFields: [
      VerticalFieldDef(
        key: 'site_ref',
        label: 'Site / Project Reference',
        hint: 'e.g. Green Valley Site B',
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'warranty_note',
        label: 'Warranty / Test Note',
        hint: 'e.g. Replacement warranty against manufacturing defect',
      ),
    ],
    partyFields: [
      VerticalFieldDef(
        key: 'contractor_trade',
        label: 'Trade Role / Specialization',
        hint: 'e.g. Electrical Contractor, Plumber',
      ),
      VerticalFieldDef(
        key: 'site_address',
        label: 'Active Delivery Sites',
        hint: 'e.g. Site A, Industrial Plot 4',
      ),
    ],
    managerHighlights: [
      'Grade, gauge, voltage & brand specs',
      'Decimal cut-length billing (m/ft/kg)',
      'Contractor & plumber referral commission',
      'Site-wise dispatch & credit tracking',
    ],
  );

  static const BusinessVerticalSpec pharmacy = BusinessVerticalSpec(
    key: 'pharmacy',
    displayName: 'Pharmacy & Medical Store',
    hubTitle: 'Pharmacy & Rx Operations Hub',
    hubSubtitle: 'Salt lookup, Schedule H Rx log, cold-chain & expiry FEFO control',
    itemSectionTitle: 'Pharma Salt, Schedule & Storage Specs',
    billContextTitle: 'Patient & Prescription (Rx) Details',
    partyProfileTitle: 'Patient Health & Allergy Profile',
    registerTitle: 'Schedule H / Rx Dispensing Log',
    teamRoleTitle: 'Pharmacist',
    accentColor: Color(0xFF0F766E),
    accentSoftBg: Color(0xFFF0FDFA),
    accentBorder: Color(0xFF99F6E4),
    hubIcon: Icons.local_pharmacy_outlined,
    defaultEnableBillJobContext: true,
    defaultBlockExpiredSales: true,
    itemFields: [
      VerticalFieldDef(
        key: 'salt_composition',
        label: 'Salt / Generic Composition',
        hint: 'e.g. Paracetamol 650mg',
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'drug_schedule',
        label: 'Drug Schedule',
        type: VerticalFieldType.choice,
        options: ['OTC', 'Schedule H', 'Schedule H1', 'Schedule X', 'Surgical'],
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'manufacturer',
        label: 'Manufacturer / Pharma Co.',
        hint: 'e.g. Cipla, Sun Pharma',
      ),
      VerticalFieldDef(
        key: 'storage',
        label: 'Storage Condition',
        type: VerticalFieldType.choice,
        options: ['Ambient (<25°C)', 'Cool / Dry', 'Cold Chain (2-8°C)'],
      ),
    ],
    billFields: [
      VerticalFieldDef(
        key: 'patient_name',
        label: 'Patient Name & Age',
        hint: 'e.g. Aarav Kumar, 34Y',
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'doctor_name',
        label: 'Prescribing Doctor / Clinic',
        hint: 'e.g. Dr. Meera Nair (MBBS)',
      ),
      VerticalFieldDef(
        key: 'rx_ref',
        label: 'Prescription / Rx Date or Ref',
        hint: 'e.g. Rx #442 · 31 Dec',
      ),
    ],
    partyFields: [
      VerticalFieldDef(
        key: 'allergies',
        label: 'Known Drug Allergies',
        hint: 'e.g. Penicillin / Sulfa sensitive',
      ),
      VerticalFieldDef(
        key: 'chronic_notes',
        label: 'Regular Prescriber / Chronic Notes',
        hint: 'e.g. Monthly BP / Diabetic refill',
      ),
    ],
    managerHighlights: [
      'Salt/composition search for substitutes',
      'Drug Schedule (OTC / H / H1 / X) & cold-chain tags',
      'Strict expired batch block + 30d FEFO expiry alerts',
      'Patient & Doctor Rx dispensing register',
    ],
  );

  static const BusinessVerticalSpec cosmetics = BusinessVerticalSpec(
    key: 'cosmetics',
    displayName: 'Cosmetics & Beauty Store',
    hubTitle: 'Cosmetics Manager Hub',
    hubSubtitle: 'Brand margins, expiry batches, testers & Beauty Advisors',
    itemSectionTitle: 'Cosmetics & Beauty SKU Attributes',
    billContextTitle: 'Beauty Advisor Attribution',
    partyProfileTitle: 'Beauty & Shade Profile',
    registerTitle: 'Beauty Advisor Sales Log',
    teamRoleTitle: 'Beauty Advisor',
    accentColor: Color(0xFFBE185D),
    accentSoftBg: Color(0xFFFDF2F8),
    accentBorder: Color(0xFFFBCFE8),
    hubIcon: Icons.face_retouching_natural_outlined,
    usesSpecializedCosmeticsModule: true,
    defaultEnableTeamAttribution: true,
    defaultBlockExpiredSales: true,
    managerHighlights: [
      'Brand, Shade/Hex, Pack Size, Skin Type & PAO',
      '60-day batch expiry & 1-tap clearance',
      'Counter tester tracking & Beauty Advisors',
      'Customer shade match purchase history',
    ],
  );

  static const BusinessVerticalSpec cafe = BusinessVerticalSpec(
    key: 'cafe',
    displayName: 'Cafe, Coffee & Snacks',
    hubTitle: 'Cafe Bar & Counter Operations',
    hubSubtitle:
        'Coffee & snack stations, beverage margins, dine-in/takeaway orders & token queue',
    itemSectionTitle: 'Cafe Prep Station & Dietary Specs',
    billContextTitle: 'Cafe Order Mode & Counter Token',
    partyProfileTitle: 'Guest Preferences & Regular Orders',
    registerTitle: 'Cafe Order & Token Log',
    teamRoleTitle: 'Barista / Counter Staff',
    accentColor: Color(0xFFB45309),
    accentSoftBg: Color(0xFFFFFBEB),
    accentBorder: Color(0xFFFDE68A),
    hubIcon: Icons.local_cafe_outlined,
    defaultEnableBillJobContext: true,
    supportsOrderTokenCounter: true,
    tokenFieldKey: 'token_no',
    itemFields: [
      VerticalFieldDef(
        key: 'diet_type',
        label: 'Dietary Category',
        type: VerticalFieldType.choice,
        options: ['Veg', 'Egg', 'Vegan', 'Beverage', 'Sugar-Free'],
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'prep_station',
        label: 'Cafe Prep Station',
        type: VerticalFieldType.choice,
        options: [
          'Espresso Bar',
          'Cold Bar & Shakes',
          'Sandwich & Snack Grill',
          'Pastry Counter',
          'Grab & Go',
        ],
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'cup_or_portion',
        label: 'Cup / Portion Size',
        type: VerticalFieldType.choice,
        options: ['Regular', 'Medium', 'Large', 'Single', 'Sharing'],
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'prep_mins',
        label: 'Prep Time (Mins)',
        hint: 'e.g. 5',
        type: VerticalFieldType.integer,
      ),
    ],
    billFields: [
      VerticalFieldDef(
        key: 'order_type',
        label: 'Cafe Order Mode',
        type: VerticalFieldType.choice,
        options: ['Cafe Dine-In', 'Takeaway', 'Delivery'],
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'token_no',
        label: 'Token / Table / Buzzer No.',
        hint: 'e.g. CFE-14 or Table 2',
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'barista_note',
        label: 'Barista / Snack Note',
        hint: 'e.g. Oat milk, less ice, extra cheese',
      ),
    ],
    partyFields: [
      VerticalFieldDef(
        key: 'drink_preference',
        label: 'Coffee / Dietary Preference',
        hint: 'e.g. Almond milk, No sugar, Pure Veg',
      ),
      VerticalFieldDef(
        key: 'delivery_landmark',
        label: 'Pickup / Delivery Note',
        hint: 'e.g. Window Table or Office Wing B',
      ),
    ],
    managerHighlights: [
      'Espresso Bar, Cold Bar & Grill station tags',
      'Veg / Egg / Vegan & Sugar-Free labels on menu items',
      'Auto-incremented Counter Token / Table Queue Log',
      'Beverage & snack food-cost margin tracking',
    ],
  );

  static const BusinessVerticalSpec restaurant = BusinessVerticalSpec(
    key: 'restaurant',
    displayName: 'Restaurant, Bakery & Cafe',
    hubTitle: 'Kitchen & KOT Operations Hub',
    hubSubtitle: 'Menu stations, food cost %, dine-in/takeaway orders & tokens',
    itemSectionTitle: 'Menu Dietary & Kitchen Station Specs',
    billContextTitle: 'Order Type, Table & KOT Token',
    partyProfileTitle: 'Diner Dietary & Delivery Notes',
    registerTitle: 'KOT / Order Queue Log',
    teamRoleTitle: 'Steward / Captain',
    accentColor: Color(0xFFC2410C),
    accentSoftBg: Color(0xFFFFF7ED),
    accentBorder: Color(0xFFFED7AA),
    hubIcon: Icons.restaurant_menu_outlined,
    defaultEnableBillJobContext: true,
    supportsOrderTokenCounter: true,
    tokenFieldKey: 'table_or_token',
    itemFields: [
      VerticalFieldDef(
        key: 'diet_type',
        label: 'Dietary Category',
        type: VerticalFieldType.choice,
        options: ['Veg', 'Egg', 'Non-Veg', 'Vegan', 'Beverage'],
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'kitchen_station',
        label: 'Kitchen / Prep Station',
        type: VerticalFieldType.choice,
        options: ['Main Kitchen', 'Bakery Counter', 'Beverage Bar', 'Tandoor', 'Dessert'],
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'prep_mins',
        label: 'Prep Time (Mins)',
        hint: 'e.g. 15',
        type: VerticalFieldType.integer,
      ),
      VerticalFieldDef(
        key: 'allergens',
        label: 'Allergens / Portion Note',
        hint: 'e.g. Contains nuts · Serves 2',
      ),
    ],
    billFields: [
      VerticalFieldDef(
        key: 'order_type',
        label: 'Order Mode',
        type: VerticalFieldType.choice,
        options: ['Dine-In', 'Takeaway', 'Delivery'],
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'table_or_token',
        label: 'Table / KOT Token No.',
        hint: 'e.g. Table 4 or KOT-102',
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'kitchen_note',
        label: 'Kitchen Prep Note',
        hint: 'e.g. Less spicy, pack chutney separately',
      ),
    ],
    partyFields: [
      VerticalFieldDef(
        key: 'dietary_pref',
        label: 'Dietary / Allergy Notes',
        hint: 'e.g. Pure Veg, Peanut Allergy',
      ),
      VerticalFieldDef(
        key: 'delivery_landmark',
        label: 'Delivery Landmark',
        hint: 'e.g. Near Metro Gate 2',
      ),
    ],
    managerHighlights: [
      'Veg / Egg / Non-Veg & Kitchen Station tags',
      'Dine-In / Takeaway / Delivery mode on bills',
      'Auto-incremented KOT / Counter Token Log',
      'Food cost & menu margin tracking',
    ],
  );

  static const BusinessVerticalSpec wholesale = BusinessVerticalSpec(
    key: 'wholesale',
    displayName: 'Wholesale Distributor & FMCG',
    hubTitle: 'Wholesale & Dispatch Hub',
    hubSubtitle: 'Case cartons, MOQ/PTR tiers, beat dispatch & LR logs',
    itemSectionTitle: 'Case Carton, MOQ & Wholesale Rate Specs',
    billContextTitle: 'Dispatch Route, Vehicle & E-Way Bill',
    partyProfileTitle: 'Retailer Beat, Credit & License',
    registerTitle: 'Fleet Dispatch & LR Register',
    teamRoleTitle: 'Field Salesman',
    accentColor: Color(0xFF0369A1),
    accentSoftBg: Color(0xFFF0F9FF),
    accentBorder: Color(0xFFBAE6FD),
    hubIcon: Icons.local_shipping_outlined,
    defaultEnableTeamAttribution: true,
    defaultEnableBillJobContext: true,
    defaultBlockExpiredSales: true,
    itemFields: [
      VerticalFieldDef(
        key: 'brand',
        label: 'Manufacturer / Brand',
        hint: 'e.g. HUL, ITC, Britannia',
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'case_size',
        label: 'Units per Case / Carton',
        hint: 'e.g. 24',
        type: VerticalFieldType.integer,
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'moq',
        label: 'Min Order Qty (MOQ)',
        hint: 'e.g. 5',
        type: VerticalFieldType.integer,
      ),
      VerticalFieldDef(
        key: 'ptr_note',
        label: 'PTR / Trade Scheme',
        hint: 'e.g. 10+1 Scheme / PTR ₹420',
      ),
    ],
    billFields: [
      VerticalFieldDef(
        key: 'beat_route',
        label: 'Sales Beat / Route',
        hint: 'e.g. North Market Beat',
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'vehicle_lr',
        label: 'Vehicle / LR No.',
        hint: 'e.g. KL-07-AB-1234',
      ),
      VerticalFieldDef(
        key: 'eway_ref',
        label: 'E-Way Bill / PO Ref',
        hint: 'e.g. EWB 14100892',
      ),
    ],
    partyFields: [
      VerticalFieldDef(
        key: 'credit_days',
        label: 'Agreed Credit Terms',
        hint: 'e.g. Net 15 Days · Limit ₹50,000',
      ),
      VerticalFieldDef(
        key: 'license_no',
        label: 'FSSAI / Trade License No.',
        hint: 'e.g. FSSAI 21324198000',
      ),
    ],
    managerHighlights: [
      'Case size, MOQ & trade scheme specs',
      'Beat, Vehicle/LR & E-Way reference on bills',
      'Field salesman commission ledger',
      'Lot/expiry FEFO & party receivable view',
    ],
  );

  static const BusinessVerticalSpec books = BusinessVerticalSpec(
    key: 'books',
    displayName: 'Books & Stationery Store',
    hubTitle: 'Books & Stationery Control Hub',
    hubSubtitle: 'ISBN/Publisher tracking, school tiers & academic supply logs',
    itemSectionTitle: 'Book / Stationery Catalogue Specs',
    billContextTitle: 'Institution / Student / PO Reference',
    partyProfileTitle: 'School / Institution Profile',
    registerTitle: 'Institution Supply Log',
    teamRoleTitle: 'Store Associate',
    accentColor: Color(0xFF4338CA),
    accentSoftBg: Color(0xFFEEF2FF),
    accentBorder: Color(0xFFC7D2FE),
    hubIcon: Icons.menu_book_outlined,
    defaultEnableBillJobContext: true,
    itemFields: [
      VerticalFieldDef(
        key: 'publisher_brand',
        label: 'Publisher / Brand',
        hint: 'e.g. NCERT, Classmate, Parker',
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'isbn_edition',
        label: 'ISBN / Edition / GSM',
        hint: 'e.g. 978-93 · 75 GSM A4',
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'author',
        label: 'Author / Ink Spec',
        hint: 'e.g. R.D. Sharma / Blue 0.7mm',
      ),
      VerticalFieldDef(
        key: 'subject_class',
        label: 'Subject / Grade / Pack',
        hint: 'e.g. Class 10 Maths / Pack of 12',
      ),
    ],
    billFields: [
      VerticalFieldDef(
        key: 'school_class',
        label: 'School / Class / Student Ref',
        hint: 'e.g. St. Xavier High · Class 9 Set',
      ),
      VerticalFieldDef(
        key: 'po_ref',
        label: 'Library / Office PO Ref',
        hint: 'e.g. PO-2026-88',
      ),
    ],
    partyFields: [
      VerticalFieldDef(
        key: 'institution',
        label: 'Institution / School Name',
        hint: 'e.g. Oakridge Public School',
      ),
      VerticalFieldDef(
        key: 'grade_notes',
        label: 'Bulk / Term Billing Notes',
        hint: 'e.g. Annual booklist supplier',
      ),
    ],
    managerHighlights: [
      'ISBN, Publisher, Author & GSM specs',
      'Institution & PO reference on bills',
      'Stock par reorder alerts by publisher',
    ],
  );

  static const BusinessVerticalSpec repair = BusinessVerticalSpec(
    key: 'repair',
    displayName: 'Repair & Maintenance (Auto/Home)',
    hubTitle: 'Workshop & Job Card Hub',
    hubSubtitle: 'Job cards, vehicle/device serials, technician payouts & warranty',
    itemSectionTitle: 'Service & Repair Specification',
    billContextTitle: 'Job Card, Vehicle/Device & Fault',
    partyProfileTitle: 'Customer Vehicles & Appliances',
    registerTitle: 'Workshop Job Card Register',
    teamRoleTitle: 'Technician',
    accentColor: Color(0xFFD97706),
    accentSoftBg: Color(0xFFFFFBEB),
    accentBorder: Color(0xFFFDE68A),
    hubIcon: Icons.build_circle_outlined,
    isServiceVertical: true,
    defaultEnableTeamAttribution: true,
    defaultEnableBillJobContext: true,
    defaultWarrantyDays: 30,
    supportsOrderTokenCounter: true,
    tokenFieldKey: 'job_card_no',
    itemFields: [
      VerticalFieldDef(
        key: 'equipment_type',
        label: 'Vehicle / Appliance Category',
        hint: 'e.g. Split AC, 2-Wheeler, Laptop',
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'warranty_days',
        label: 'Service Warranty (Days)',
        hint: 'e.g. 30',
        type: VerticalFieldType.integer,
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'parts_included',
        label: 'Standard Parts / Consumables',
        hint: 'e.g. R32 Gas Top-up, Filter Wash',
      ),
    ],
    billFields: [
      VerticalFieldDef(
        key: 'job_card_no',
        label: 'Job Card No.',
        hint: 'e.g. JC-104',
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'vehicle_device',
        label: 'Vehicle Reg / Device Model & Serial',
        hint: 'e.g. Honda Activa · KL01CC9001',
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'reported_fault',
        label: 'Reported Fault / Work Done',
        hint: 'e.g. Clutch overhaul + brake pad change',
      ),
    ],
    partyFields: [
      VerticalFieldDef(
        key: 'registered_assets',
        label: 'Saved Vehicles / Appliances',
        hint: 'e.g. KL01CC9001 Activa, LG 1.5T AC',
      ),
      VerticalFieldDef(
        key: 'amc_notes',
        label: 'AMC / Service Interval Notes',
        hint: 'e.g. Next service due in 6 months',
      ),
    ],
    managerHighlights: [
      'Auto-numbered Job Card & Asset Reg capture',
      'Technician assignment & payout ledger',
      '30-day service warranty log & fault history',
    ],
  );

  static const BusinessVerticalSpec itFreelance = BusinessVerticalSpec(
    key: 'it_freelance',
    displayName: 'IT, Creative, Freelance & Web',
    hubTitle: 'Agency & Project Billing Hub',
    hubSubtitle: 'Milestones, retainers, SOW references & consultant splits',
    itemSectionTitle: 'Deliverable & Retainer Scope',
    billContextTitle: 'Project, Milestone & PO Reference',
    partyProfileTitle: 'Client SOW & Domain Profile',
    registerTitle: 'Project & Milestone Register',
    teamRoleTitle: 'Lead Consultant',
    accentColor: Color(0xFF4F46E5),
    accentSoftBg: Color(0xFFEEF2FF),
    accentBorder: Color(0xFFC7D2FE),
    hubIcon: Icons.laptop_mac_outlined,
    isServiceVertical: true,
    defaultEnableTeamAttribution: true,
    defaultEnableBillJobContext: true,
    itemFields: [
      VerticalFieldDef(
        key: 'billing_model',
        label: 'Billing Mode',
        type: VerticalFieldType.choice,
        options: ['Fixed Milestone', 'Hourly', 'Monthly Retainer', 'AMC'],
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'deliverable_stack',
        label: 'Deliverable / Tech Stack',
        hint: 'e.g. Flutter App / Figma UI / AWS Setup',
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'revisions',
        label: 'Included Revisions / SLA',
        hint: 'e.g. 3 Revisions · 30d Support',
      ),
    ],
    billFields: [
      VerticalFieldDef(
        key: 'project_milestone',
        label: 'Project & Milestone Name',
        hint: 'e.g. E-Commerce Redesign · Phase 2',
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'po_sow_ref',
        label: 'PO / Contract Reference',
        hint: 'e.g. SOW-2026-14',
      ),
    ],
    partyFields: [
      VerticalFieldDef(
        key: 'billing_poc',
        label: 'Project Domain / Billing POC',
        hint: 'e.g. clientstudio.com · Finance Desk',
      ),
      VerticalFieldDef(
        key: 'retainer_notes',
        label: 'Retainer Cycle / SLA Terms',
        hint: 'e.g. Net 30 days on milestone sign-off',
      ),
    ],
    managerHighlights: [
      'Milestone, Hourly & Retainer service tags',
      'Project & SOW/PO tracking on invoices',
      'Consultant attribution & milestone register',
    ],
  );

  static const BusinessVerticalSpec accountingLegal = BusinessVerticalSpec(
    key: 'accounting_legal',
    displayName: 'Accounting, Legal & Consulting',
    hubTitle: 'Practice & Matter Control Hub',
    hubSubtitle: 'Client matters, filing periods, partner fees & statutory logs',
    itemSectionTitle: 'Practice Area & Filing Scope',
    billContextTitle: 'Engagement / Filing Period Details',
    partyProfileTitle: 'Entity PAN / CIN & Compliance Notes',
    registerTitle: 'Matter & Filing Register',
    teamRoleTitle: 'Partner / Advisor',
    accentColor: Color(0xFF1E3A8A),
    accentSoftBg: Color(0xFFEFF6FF),
    accentBorder: Color(0xFFBFDBFE),
    hubIcon: Icons.account_balance_outlined,
    isServiceVertical: true,
    defaultEnableTeamAttribution: true,
    defaultEnableBillJobContext: true,
    itemFields: [
      VerticalFieldDef(
        key: 'practice_area',
        label: 'Practice Area',
        type: VerticalFieldType.choice,
        options: ['GST Compliance', 'Income Tax', 'Audit & ROC', 'Legal Matter', 'Advisory'],
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'filing_frequency',
        label: 'Filing Frequency / Scope',
        hint: 'e.g. Monthly / Annual FY / Case',
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'docs_checklist',
        label: 'Required Documents',
        hint: 'e.g. 26AS, Bank Statements, GSTR-2B',
      ),
    ],
    billFields: [
      VerticalFieldDef(
        key: 'engagement_id',
        label: 'Matter / Engagement Ref',
        hint: 'e.g. ITR-2026-41 / Case #19',
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'assessment_period',
        label: 'FY / Filing Period',
        hint: 'e.g. FY 2026-27 Q3',
      ),
    ],
    partyFields: [
      VerticalFieldDef(
        key: 'pan_cin',
        label: 'PAN / CIN / Entity Type',
        hint: 'e.g. ABCDE1234F · Pvt Ltd',
      ),
      VerticalFieldDef(
        key: 'compliance_notes',
        label: 'Authorized Signatory & Notes',
        hint: 'e.g. DSC Expiry Dec 2027',
      ),
    ],
    managerHighlights: [
      'Practice area & filing period tracking',
      'Matter / Assessment period on bills',
      'Client PAN/CIN & partner revenue attribution',
    ],
  );

  static const BusinessVerticalSpec salon = BusinessVerticalSpec(
    key: 'salon',
    displayName: 'Salon, Spa & Personal Care',
    hubTitle: 'Salon & Stylist Operations Hub',
    hubSubtitle: 'Stylist commissions, chair tokens & client treatment formulas',
    itemSectionTitle: 'Treatment Tier & Station Specs',
    billContextTitle: 'Stylist Token, Chair & Formula Note',
    partyProfileTitle: 'Client Hair / Skin Formula Profile',
    registerTitle: 'Appointment & Token Register',
    teamRoleTitle: 'Stylist / Therapist',
    accentColor: Color(0xFFDB2777),
    accentSoftBg: Color(0xFFFDF2F8),
    accentBorder: Color(0xFFFBCFE8),
    hubIcon: Icons.content_cut_outlined,
    isServiceVertical: true,
    defaultEnableTeamAttribution: true,
    defaultEnableBillJobContext: true,
    supportsOrderTokenCounter: true,
    tokenFieldKey: 'token_chair',
    itemFields: [
      VerticalFieldDef(
        key: 'length_tier',
        label: 'Service Tier / Length',
        type: VerticalFieldType.choice,
        options: ['Standard', 'Short / Express', 'Medium / Classic', 'Long / Signature'],
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'room_chair',
        label: 'Station / Therapy Room',
        hint: 'e.g. Styling Chair 2 / Spa Room A',
      ),
      VerticalFieldDef(
        key: 'aftercare_note',
        label: 'Product / Aftercare Note',
        hint: 'e.g. Sulfate-free shampoo recommended',
      ),
    ],
    billFields: [
      VerticalFieldDef(
        key: 'token_chair',
        label: 'Appointment / Chair Token',
        hint: 'e.g. Token #12 · Chair 3',
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'treatment_note',
        label: 'Color Formula / Preference',
        hint: 'e.g. L\'Oreal 6.1 + 20Vol Developer',
      ),
    ],
    partyFields: [
      VerticalFieldDef(
        key: 'formula_notes',
        label: 'Saved Hair Color / Skin Notes',
        hint: 'e.g. Ammonia-free #4.0 shade',
      ),
      VerticalFieldDef(
        key: 'allergies',
        label: 'Skin / Scalp Sensitivities',
        hint: 'e.g. Patch test done · Sensitive skin',
      ),
    ],
    managerHighlights: [
      'Service tier & chair/room setup',
      'Stylist & therapist commission tracking',
      'Client color formula & allergy notes',
    ],
  );

  static const BusinessVerticalSpec education = BusinessVerticalSpec(
    key: 'education',
    displayName: 'Education, Tuition & Coaching',
    hubTitle: 'Academy & Fee Register Hub',
    hubSubtitle: 'Batches, student roll tracking, fee cycles & faculty attribution',
    itemSectionTitle: 'Course, Batch & Fee Cycle Specs',
    billContextTitle: 'Student Roll No. & Fee Term',
    partyProfileTitle: 'Student / Guardian Profile',
    registerTitle: 'Student Fee & Batch Register',
    teamRoleTitle: 'Faculty / Mentor',
    accentColor: Color(0xFF0284C7),
    accentSoftBg: Color(0xFFF0F9FF),
    accentBorder: Color(0xFFBAE6FD),
    hubIcon: Icons.school_outlined,
    isServiceVertical: true,
    defaultEnableTeamAttribution: true,
    defaultEnableBillJobContext: true,
    itemFields: [
      VerticalFieldDef(
        key: 'course_batch',
        label: 'Course / Batch Code',
        hint: 'e.g. NEET Evening Batch A',
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'fee_cycle',
        label: 'Fee Cycle',
        type: VerticalFieldType.choice,
        options: ['Monthly', 'Quarterly', 'Semester / Term', 'Full Course', 'Per Class'],
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'study_material',
        label: 'Study Material / Kit',
        hint: 'e.g. Printed Notes + Test Series Included',
      ),
    ],
    billFields: [
      VerticalFieldDef(
        key: 'student_roll',
        label: 'Student Name & Roll No.',
        hint: 'e.g. Diya Nair · Roll #2026-18',
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'fee_period',
        label: 'Fee Month / Term',
        hint: 'e.g. Jan 2027 Installment',
      ),
    ],
    partyFields: [
      VerticalFieldDef(
        key: 'student_info',
        label: 'Student Batch & Roll No.',
        hint: 'e.g. Class 12 JEE · Roll #44',
      ),
      VerticalFieldDef(
        key: 'guardian_note',
        label: 'Parent / Guardian Contact Note',
        hint: 'e.g. Parent WhatsApp updates enabled',
      ),
    ],
    managerHighlights: [
      'Course batch & recurring fee cycle tags',
      'Student Roll No. & Fee Month on receipts',
      'Faculty attribution & fee register',
    ],
  );

  static const BusinessVerticalSpec healthcare = BusinessVerticalSpec(
    key: 'healthcare',
    displayName: 'Healthcare, Clinic & Diagnostics',
    hubTitle: 'Clinic & Diagnostics Hub',
    hubSubtitle: 'OPD tokens, patient case IDs, doctor referrals & lab TAT',
    itemSectionTitle: 'Department, Sample & TAT Specs',
    billContextTitle: 'Patient Case, Doctor & OPD Token',
    partyProfileTitle: 'Patient Vitals & Allergy Record',
    registerTitle: 'OPD & Diagnostics Case Log',
    teamRoleTitle: 'Doctor / Consultant',
    accentColor: Color(0xFFDC2626),
    accentSoftBg: Color(0xFFFEF2F2),
    accentBorder: Color(0xFFFECACA),
    hubIcon: Icons.medical_services_outlined,
    isServiceVertical: true,
    defaultEnableTeamAttribution: true,
    defaultEnableBillJobContext: true,
    supportsOrderTokenCounter: true,
    tokenFieldKey: 'opd_token',
    itemFields: [
      VerticalFieldDef(
        key: 'department',
        label: 'Department',
        type: VerticalFieldType.choice,
        options: ['OPD Consultation', 'Pathology Lab', 'Radiology', 'Dental', 'Physiotherapy'],
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'sample_fasting',
        label: 'Sample / Preparation',
        hint: 'e.g. Fasting 8-12 hrs / EDTA Blood',
      ),
      VerticalFieldDef(
        key: 'report_tat',
        label: 'Report TAT (Hours)',
        hint: 'e.g. Same Day (4 Hrs)',
        showInTileBadge: true,
      ),
    ],
    billFields: [
      VerticalFieldDef(
        key: 'opd_token',
        label: 'OPD / Lab Token No.',
        hint: 'e.g. OPD-108',
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'patient_case',
        label: 'Patient Age / Gender / Case ID',
        hint: 'e.g. 42Y / F · Case #C-902',
      ),
      VerticalFieldDef(
        key: 'ref_doctor',
        label: 'Referring Doctor',
        hint: 'e.g. Dr. Ramesh Menon',
      ),
    ],
    partyFields: [
      VerticalFieldDef(
        key: 'patient_vitals',
        label: 'Blood Group & Age Notes',
        hint: 'e.g. O+ve · 42 Years',
      ),
      VerticalFieldDef(
        key: 'allergies',
        label: 'Allergies / Medical Alerts',
        hint: 'e.g. Hypertension, Aspirin allergic',
      ),
    ],
    managerHighlights: [
      'Department, fasting prep & lab TAT specs',
      'Auto-incremented OPD / Sample Token #',
      'Consulting & referring doctor ledger',
    ],
  );

  static const BusinessVerticalSpec logistics = BusinessVerticalSpec(
    key: 'logistics',
    displayName: 'Logistics, Transport & Delivery',
    hubTitle: 'Fleet & Consignment Hub',
    hubSubtitle: 'LR / AWB numbers, routes, driver payouts & load rate slabs',
    itemSectionTitle: 'Freight Mode & Rate Slab Specs',
    billContextTitle: 'LR / AWB, Route & Vehicle Capture',
    partyProfileTitle: 'Consignor / Lane Preferences',
    registerTitle: 'Consignment / LR Register',
    teamRoleTitle: 'Driver / Fleet Partner',
    accentColor: Color(0xFF0E7490),
    accentSoftBg: Color(0xFFECFEFF),
    accentBorder: Color(0xFFA5F3FC),
    hubIcon: Icons.local_shipping_outlined,
    isServiceVertical: true,
    defaultEnableTeamAttribution: true,
    defaultEnableBillJobContext: true,
    itemFields: [
      VerticalFieldDef(
        key: 'transport_mode',
        label: 'Transport Mode',
        type: VerticalFieldType.choice,
        options: ['Full Truck (FTL)', 'Part Load (PTL)', 'Express Courier', 'Local Fleet'],
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'rate_basis',
        label: 'Rate Basis',
        type: VerticalFieldType.choice,
        options: ['Per Trip', 'Per Kg', 'Per Km', 'Per Parcel'],
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'transit_sla',
        label: 'Standard Transit SLA',
        hint: 'e.g. Next Day Delivery / 48 Hrs',
      ),
    ],
    billFields: [
      VerticalFieldDef(
        key: 'lr_awb_no',
        label: 'LR / AWB / Consignment No.',
        hint: 'e.g. LR-2026-8841',
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'route_lane',
        label: 'Origin -> Destination Route',
        hint: 'e.g. Kochi -> Bengaluru',
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'vehicle_weight',
        label: 'Vehicle No. / Weight & E-Way Ref',
        hint: 'e.g. KL07-TR-4411 · 450 kg',
      ),
    ],
    partyFields: [
      VerticalFieldDef(
        key: 'frequent_routes',
        label: 'Primary Lanes & Hubs',
        hint: 'e.g. Kochi <-> Chennai Daily',
      ),
      VerticalFieldDef(
        key: 'pod_notes',
        label: 'POD & E-Way Instructions',
        hint: 'e.g. Signed POD required on invoice',
      ),
    ],
    managerHighlights: [
      'FTL / PTL / Courier mode & rate basis specs',
      'LR / AWB, route & vehicle capture on bills',
      'Driver & fleet partner trip share ledger',
    ],
  );

  static const BusinessVerticalSpec cleaning = BusinessVerticalSpec(
    key: 'cleaning',
    displayName: 'Cleaning & Facility Services',
    hubTitle: 'Facility & AMC Operations Hub',
    hubSubtitle: 'Property scope, AMC frequencies, crew size & supervisor logs',
    itemSectionTitle: 'Site Scope, Frequency & Crew Specs',
    billContextTitle: 'Site Location, Slot & Crew Details',
    partyProfileTitle: 'Site Sq.ft & AMC Schedule',
    registerTitle: 'Site Visit & AMC Register',
    teamRoleTitle: 'Site Supervisor',
    accentColor: Color(0xFF059669),
    accentSoftBg: Color(0xFFECFDF5),
    accentBorder: Color(0xFFA7F3D0),
    hubIcon: Icons.cleaning_services_outlined,
    isServiceVertical: true,
    defaultEnableTeamAttribution: true,
    defaultEnableBillJobContext: true,
    itemFields: [
      VerticalFieldDef(
        key: 'property_scope',
        label: 'Property Scope',
        type: VerticalFieldType.choice,
        options: ['Home / BHK', 'Office / Sq.ft', 'Commercial / Mall', 'Deep Tank / Pest'],
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'visit_frequency',
        label: 'Visit Frequency',
        type: VerticalFieldType.choice,
        options: ['One-Time', 'Weekly', 'Monthly AMC', 'Quarterly'],
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'crew_size',
        label: 'Crew Members Required',
        hint: 'e.g. 3',
        type: VerticalFieldType.integer,
      ),
    ],
    billFields: [
      VerticalFieldDef(
        key: 'site_area',
        label: 'Site Area (Sq.ft / BHK)',
        hint: 'e.g. 3 BHK / 2400 Sq.ft Office',
        showInTileBadge: true,
      ),
      VerticalFieldDef(
        key: 'slot_crew',
        label: 'Service Slot & Crew Notes',
        hint: 'e.g. 9:00 AM · 3 Staff + Floor Scrubber',
      ),
    ],
    partyFields: [
      VerticalFieldDef(
        key: 'site_specs',
        label: 'Property Area & Access Notes',
        hint: 'e.g. Water point on terrace · Security pass',
      ),
      VerticalFieldDef(
        key: 'amc_cycle',
        label: 'AMC Schedule & Renewal',
        hint: 'e.g. Quarterly Deep Clean on 15th',
      ),
    ],
    managerHighlights: [
      'Property scope, visit frequency & crew specs',
      'Site Sq.ft / BHK & slot tracking on bills',
      'Supervisor attribution & AMC visit register',
    ],
  );

  static BusinessVerticalSpec customFor({
    required BusinessType businessType,
    required String category,
  }) {
    final isService = businessType == BusinessType.services;
    final cleanName =
        category.trim().isNotEmpty ? category.trim() : 'Custom Business';
    return BusinessVerticalSpec(
      key: 'custom',
      displayName: cleanName,
      hubTitle: '$cleanName Operations Hub',
      hubSubtitle:
          'Custom specifications, staff attribution & order reference tracking',
      itemSectionTitle: '$cleanName Custom Specifications',
      billContextTitle: 'Order / Job Reference',
      partyProfileTitle: 'Client Profile & Account Notes',
      registerTitle: 'Custom Order & Reference Log',
      teamRoleTitle: 'Staff Member',
      accentColor: const Color(0xFF0F3E99),
      accentSoftBg: const Color(0xFFEFF6FF),
      accentBorder: const Color(0xFFBFDBFE),
      hubIcon: isService ? Icons.work_outline : Icons.store_mall_directory_outlined,
      isServiceVertical: isService,
      defaultEnableBillJobContext: true,
      itemFields: [
        const VerticalFieldDef(
          key: 'brand_make',
          label: 'Brand / Make',
          hint: 'Optional manufacturer or brand',
          showInTileBadge: true,
        ),
        const VerticalFieldDef(
          key: 'variant_model',
          label: 'Variant / Size / Model',
          hint: 'Optional variant or specification',
          showInTileBadge: true,
        ),
        const VerticalFieldDef(
          key: 'validity_warranty',
          label: 'Warranty / Validity Period',
          hint: 'e.g. 6 Months / 30 Days',
        ),
      ],
      billFields: const [
        VerticalFieldDef(
          key: 'order_ref',
          label: 'Order / Job Reference',
          hint: 'Optional reference number or delivery note',
          showInTileBadge: true,
        ),
      ],
      partyFields: const [
        VerticalFieldDef(
          key: 'account_notes',
          label: 'Client Notes & Preferences',
          hint: 'Saved custom preferences for this client',
        ),
      ],
      managerHighlights: const [
        'Custom brand, variant & warranty fields on items',
        'Custom order/job reference tracking on bills',
        'Optional staff commission & client notes',
      ],
    );
  }

  /// Resolves the active [BusinessVerticalSpec] for [businessType] & [category].
  static BusinessVerticalSpec resolve({
    required BusinessType businessType,
    required String category,
    bool isCustomCategory = false,
  }) {
    if (!isCustomCategory &&
        CosmeticsFeatureGate.isCosmeticsBusiness(
          businessType: businessType,
          category: category,
        )) {
      return cosmetics;
    }

    final lower = category.toLowerCase().trim();
    if (!isCustomCategory && lower.isNotEmpty) {
      if (lower.contains('grocery') || lower.contains('supermarket')) {
        return grocery;
      }
      if (lower.contains('mobile') ||
          lower.contains('electronics') ||
          lower.contains('computer')) {
        return electronics;
      }
      if (lower.contains('clothing') ||
          lower.contains('apparel') ||
          lower.contains('footwear')) {
        return apparel;
      }
      if (lower.contains('hardware') ||
          lower.contains('electrical') ||
          lower.contains('sanitary')) {
        return hardware;
      }
      if (lower.contains('pharmacy') || lower.contains('medical store')) {
        return pharmacy;
      }
      if (!lower.contains('internet') &&
          (lower.contains('coffee') ||
              (lower.contains('cafe') && !lower.contains('restaurant')))) {
        return cafe;
      }
      if (lower.contains('restaurant') ||
          lower.contains('bakery') ||
          (!lower.contains('internet') && lower.contains('cafe'))) {
        return restaurant;
      }
      if (lower.contains('wholesale') ||
          lower.contains('fmcg') ||
          lower.contains('distributor')) {
        return wholesale;
      }
      if (lower.contains('book') || lower.contains('stationery')) {
        return books;
      }
      if (lower.contains('repair') || lower.contains('maintenance')) {
        return repair;
      }
      if (lower.contains('it,') ||
          lower.contains('creative') ||
          lower.contains('freelance') ||
          lower.contains('web')) {
        return itFreelance;
      }
      if (lower.contains('accounting') ||
          lower.contains('legal') ||
          lower.contains('consulting')) {
        return accountingLegal;
      }
      if (lower.contains('salon') ||
          lower.contains('spa') ||
          lower.contains('personal care')) {
        return salon;
      }
      if (lower.contains('education') ||
          lower.contains('tuition') ||
          lower.contains('coaching')) {
        return education;
      }
      if (lower.contains('healthcare') ||
          lower.contains('clinic') ||
          lower.contains('diagnostics')) {
        return healthcare;
      }
      if (lower.contains('logistics') ||
          lower.contains('transport') ||
          lower.contains('delivery')) {
        return logistics;
      }
      if (lower.contains('cleaning') || lower.contains('facility')) {
        return cleaning;
      }
    }

    return customFor(businessType: businessType, category: category);
  }
}
