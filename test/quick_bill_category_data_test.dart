import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/quick_bill/domain/entities/quick_bill_category.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('QuickBillCategoriesData - Dynamic Categories & Banners', () {
    test('IT, Creative, Freelance & Web returns IT sections, not salon spa', () {
      final sections = QuickBillCategoriesData.getSectionsForCategory(
        'IT, Creative, Freelance & Web',
        BusinessType.services,
      );
      final banners = QuickBillCategoriesData.getBannersForCategory(
        'IT, Creative, Freelance & Web',
        BusinessType.services,
      );

      expect(sections.isNotEmpty, isTrue);
      expect(sections.first.sectionTitle, 'Web & Software Development');

      final itemTitles = sections.expand((s) => s.items).map((i) => i.title).toList();
      expect(itemTitles, contains('Web Development'));
      expect(itemTitles, contains('Mobile App Dev'));
      expect(itemTitles, contains('UI/UX Design'));
      expect(itemTitles, isNot(contains("Men's Styling")));
      expect(itemTitles, isNot(contains('Glow Facials')));

      expect(banners.isNotEmpty, isTrue);
      final bannerTitles = banners.map((b) => b.title).toList();
      expect(bannerTitles, contains('Web & App\nDevelopment'));
      expect(bannerTitles, isNot(contains('Hair & Scalp\nSpecialist')));
    });

    test('Salon, Spa & Personal Care returns Salon & Spa sections', () {
      final sections = QuickBillCategoriesData.getSectionsForCategory(
        'Salon, Spa & Personal Care',
        BusinessType.services,
      );
      final banners = QuickBillCategoriesData.getBannersForCategory(
        'Salon, Spa & Personal Care',
        BusinessType.services,
      );

      final itemTitles = sections.expand((s) => s.items).map((i) => i.title).toList();
      expect(itemTitles, contains("Men's Styling"));
      expect(itemTitles, contains('Glow Facials'));

      final bannerTitles = banners.map((b) => b.title).toList();
      expect(bannerTitles, contains('Hair & Scalp\nSpecialist'));
    });

    test('Repair & Maintenance returns Automotive and Repair sections', () {
      final sections = QuickBillCategoriesData.getSectionsForCategory(
        'Repair & Maintenance (Auto/Home)',
        BusinessType.services,
      );
      final banners = QuickBillCategoriesData.getBannersForCategory(
        'Repair & Maintenance (Auto/Home)',
        BusinessType.services,
      );

      final itemTitles = sections.expand((s) => s.items).map((i) => i.title).toList();
      expect(itemTitles, contains('Car Full Service'));
      expect(itemTitles, contains('AC Repair & Gas'));

      final bannerTitles = banners.map((b) => b.title).toList();
      expect(bannerTitles, contains('Auto & Bike\nCare Center'));
    });

    test('All service categories have valid sections and banners with matching item targets', () {
      final serviceCategories = [
        'IT, Creative, Freelance & Web',
        'Salon, Spa & Personal Care',
        'Repair & Maintenance (Auto/Home)',
        'Accounting, Legal & Consulting',
        'Education, Tuition & Coaching',
        'Healthcare, Clinic & Diagnostics',
        'Logistics, Transport & Delivery',
        'Cleaning & Facility Services',
        'Other',
      ];

      for (final cat in serviceCategories) {
        final sections = QuickBillCategoriesData.getSectionsForCategory(
          cat,
          BusinessType.services,
        );
        final banners = QuickBillCategoriesData.getBannersForCategory(
          cat,
          BusinessType.services,
        );

        expect(sections.isNotEmpty, isTrue, reason: 'Sections should not be empty for $cat');
        expect(banners.isNotEmpty, isTrue, reason: 'Banners should not be empty for $cat');

        final allItemIds = sections.expand((s) => s.items).map((i) => i.id).toSet();
        for (final banner in banners) {
          expect(
            allItemIds.contains(banner.targetItemId),
            isTrue,
            reason: 'Banner target ${banner.targetItemId} must exist in sections of $cat',
          );
        }
      }
    });

    test('All vendor categories have valid sections and banners with matching item targets', () {
      final vendorCategories = [
        'Grocery & Supermarket',
        'Mobile, Electronics & Computers',
        'Clothing, Apparel & Footwear',
        'Hardware, Electrical & Sanitary',
        'Pharmacy & Medical Store',
        'Restaurant, Bakery & Cafe',
        'Wholesale Distributor & FMCG',
        'Books & Stationery Store',
        'Other',
      ];

      for (final cat in vendorCategories) {
        final sections = QuickBillCategoriesData.getSectionsForCategory(
          cat,
          BusinessType.vendor,
        );
        final banners = QuickBillCategoriesData.getBannersForCategory(
          cat,
          BusinessType.vendor,
        );

        expect(sections.isNotEmpty, isTrue, reason: 'Sections should not be empty for $cat');
        expect(banners.isNotEmpty, isTrue, reason: 'Banners should not be empty for $cat');

        final allItemIds = sections.expand((s) => s.items).map((i) => i.id).toSet();
        for (final banner in banners) {
          expect(
            allItemIds.contains(banner.targetItemId),
            isTrue,
            reason: 'Banner target ${banner.targetItemId} must exist in sections of $cat',
          );
        }
      }
    });
  });
}

