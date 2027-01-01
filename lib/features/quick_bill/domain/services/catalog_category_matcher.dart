import '../../../products/domain/entities/product_item.dart';
import '../entities/quick_bill_category.dart';

/// Matches and normalizes Excel/manual product categories and subcategories to
/// visual store category cards (`QuickBillCategoryItem`) across all business types.
class CatalogCategoryMatcher {
  const CatalogCategoryMatcher._();

  static const Set<String> _stopWords = {
    'a',
    'an',
    'and',
    'or',
    'the',
    'for',
    'of',
    'in',
    'on',
    'to',
    'with',
    'by',
    'items',
    'item',
    'products',
    'product',
    'services',
    'service',
    'store',
    'shop',
    'all',
    'general',
    'other',
    'misc',
    'miscellaneous',
  };

  /// Lightweight synonym groups so common Excel values (e.g. "Perfume",
  /// "Lipstick", "Deo", "Kajal", "Moisturizer") map reliably to visual store cards.
  static const Map<String, List<String>> _synonymGroups = {
    'perfume': ['fragrance', 'perfume', 'mist', 'edp', 'edt'],
    'parfum': ['fragrance', 'perfume', 'mist'],
    'cologne': ['fragrance', 'perfume', 'mist'],
    'attar': ['fragrance', 'perfume'],
    'deo': ['fragrance', 'mist', 'perfume'],
    'deodorant': ['fragrance', 'mist', 'perfume'],
    'edp': ['fragrance', 'perfume', 'edp'],
    'edt': ['fragrance', 'perfume', 'edt'],
    'fragrance': ['fragrance', 'perfume', 'mist'],
    'mist': ['fragrance', 'mist', 'perfume'],
    'scent': ['fragrance', 'perfume', 'mist'],
    'lipstick': ['lip', 'cheek', 'makeup', 'lipstick', 'tint'],
    'lipgloss': ['lip', 'cheek', 'makeup', 'tint'],
    'lipbalm': ['lip', 'cheek', 'makeup', 'balm'],
    'lip': ['lip', 'cheek', 'makeup', 'lipstick'],
    'cheek': ['lip', 'cheek', 'blush', 'makeup'],
    'blush': ['lip', 'cheek', 'blush', 'highlighter', 'makeup'],
    'highlighter': ['lip', 'cheek', 'blush', 'highlighter'],
    'tint': ['lip', 'cheek', 'tint', 'balm'],
    'foundation': ['face', 'eye', 'makeup', 'foundation', 'concealer'],
    'concealer': ['face', 'eye', 'makeup', 'concealer'],
    'kajal': ['face', 'eye', 'makeup', 'kajal', 'liner', 'mascara'],
    'eyeliner': ['face', 'eye', 'makeup', 'liner'],
    'liner': ['face', 'eye', 'makeup', 'liner'],
    'mascara': ['face', 'eye', 'makeup', 'mascara'],
    'eyeshadow': ['face', 'eye', 'makeup'],
    'eye': ['face', 'eye', 'makeup'],
    'compact': ['face', 'eye', 'makeup', 'compact', 'primer'],
    'primer': ['face', 'eye', 'makeup', 'primer'],
    'makeup': ['makeup', 'color', 'cosmetic'],
    'cosmetic': ['makeup', 'cosmetic'],
    'serum': ['skincare', 'serum', 'active'],
    'active': ['skincare', 'serum', 'active'],
    'moisturizer': ['skincare', 'moisturizer', 'gel'],
    'cream': ['skincare', 'moisturizer'],
    'sunscreen': ['skincare', 'sunscreen', 'spf'],
    'spf': ['skincare', 'sunscreen', 'spf'],
    'cleanser': ['skincare', 'serum'],
    'facewash': ['skincare', 'serum'],
    'toner': ['skincare', 'serum'],
    'skincare': ['skincare', 'serum', 'moisturizer'],
    'skin': ['skincare', 'serum', 'moisturizer'],
    'brush': ['beauty', 'tool', 'nail', 'brush', 'sponge'],
    'sponge': ['beauty', 'tool', 'sponge'],
    'blender': ['beauty', 'tool', 'sponge'],
    'nailpolish': ['beauty', 'tool', 'nail', 'polish'],
    'nail': ['beauty', 'tool', 'nail', 'polish'],
    'polish': ['beauty', 'tool', 'nail', 'polish'],
    'remover': ['beauty', 'tool', 'nail', 'remover'],
    'tool': ['beauty', 'tool', 'nail', 'brush'],
    'shampoo': ['haircare', 'oil', 'shampoo', 'mask'],
    'conditioner': ['haircare', 'shampoo', 'mask'],
    'haircare': ['haircare', 'oil', 'shampoo'],
    'hairoil': ['haircare', 'oil'],
    'hair': ['haircare', 'oil', 'shampoo'],
    'bath': ['bath', 'body', 'wash', 'scrub', 'lotion'],
    'bodywash': ['bath', 'body', 'wash'],
    'soap': ['bath', 'body', 'wash'],
    'scrub': ['bath', 'body', 'scrub'],
    'lotion': ['bath', 'body', 'lotion', 'butter'],
    'bodybutter': ['bath', 'body', 'lotion', 'butter'],
    'beard': ['men', 'grooming', 'kit', 'beard', 'shave'],
    'shave': ['men', 'grooming', 'kit', 'shave'],
    'razor': ['men', 'grooming', 'kit', 'shave'],
    'aftershave': ['men', 'grooming', 'kit', 'shave'],
    'grooming': ['men', 'grooming', 'kit', 'beard'],
    'bridal': ['men', 'grooming', 'kit', 'bridal', 'gift', 'set'],
    'gift': ['grooming', 'kit', 'gift', 'set', 'bridal'],
    'combo': ['grooming', 'kit', 'gift', 'set', 'combo'],
    'veg': ['fresh', 'vegetable'],
    'veggie': ['fresh', 'vegetable'],
    'vegetable': ['fresh', 'vegetable'],
    'fruit': ['fresh', 'fruit'],
    'dairy': ['dairy', 'bread', 'egg', 'milk'],
    'milk': ['dairy', 'milk', 'curd'],
    'spice': ['masala', 'spice'],
    'masala': ['masala', 'spice'],
    'grain': ['grain', 'staple', 'atta', 'rice', 'dal'],
    'medicine': ['medicine', 'prescription', 'tablet', 'otc'],
    'tablet': ['medicine', 'prescription', 'tablet'],
    'capsule': ['medicine', 'prescription'],
    'syrup': ['medicine', 'prescription'],
    'rx': ['medicine', 'prescription'],
    'smartphone': ['mobile', 'smartphone'],
    'mobile': ['mobile', 'smartphone'],
    'laptop': ['laptop', 'computer'],
    'coffee': ['coffee', 'espresso', 'hot', 'cold', 'latte', 'cappuccino'],
    'espresso': ['espresso', 'coffee', 'cappuccino', 'latte', 'americano'],
    'cappuccino': ['coffee', 'espresso', 'hot'],
    'latte': ['coffee', 'espresso', 'cold', 'iced'],
    'chai': ['chai', 'tea', 'matcha'],
    'tea': ['tea', 'chai', 'matcha'],
    'shake': ['shake', 'cold', 'beverage', 'smoothie'],
    'smoothie': ['shake', 'juice', 'smoothie', 'cold'],
    'juice': ['juice', 'mocktail', 'cold', 'beverage'],
    'mocktail': ['juice', 'mocktail', 'mojito'],
    'sandwich': ['sandwich', 'wrap', 'panini', 'snack'],
    'wrap': ['sandwich', 'wrap', 'snack'],
    'burger': ['burger', 'sandwich', 'snack', 'bite'],
    'fries': ['fries', 'nacho', 'snack', 'bite'],
    'snack': ['snack', 'fries', 'nacho', 'sandwich', 'puff', 'samosa'],
    'pastry': ['pastry', 'cake', 'muffin', 'croissant', 'brownie', 'dessert'],
    'croissant': ['pastry', 'cake', 'muffin', 'croissant'],
    'muffin': ['pastry', 'cake', 'muffin'],
    'brownie': ['pastry', 'cake', 'brownie', 'dessert'],
    'waffle': ['breakfast', 'combo', 'waffle', 'pancake'],
    'breakfast': ['breakfast', 'combo', 'waffle', 'pancake'],
  };

  /// Stems simple English plurals and splits text into normalized tokens.
  static Set<String> tokenize(String raw) {
    final normalized = raw
        .toLowerCase()
        .replaceAll('&', ' ')
        .replaceAll('/', ' ')
        .replaceAll('-', ' ')
        .replaceAll(',', ' ')
        .replaceAll('(', ' ')
        .replaceAll(')', ' ')
        .replaceAll("'", '');
    final parts = normalized.split(RegExp(r'\s+'));
    final result = <String>{};
    for (final p in parts) {
      final token = p.trim();
      if (token.length < 2 || _stopWords.contains(token)) continue;
      result.add(_stem(token));
    }
    return result;
  }

  static String _stem(String token) {
    if (token.length <= 3) return token;
    if (token.endsWith('ies') && token.length > 4) {
      return '${token.substring(0, token.length - 3)}y';
    }
    if (token.endsWith('es') &&
        (token.endsWith('shes') ||
            token.endsWith('ches') ||
            token.endsWith('xes') ||
            token.endsWith('ses') ||
            token.endsWith('zes'))) {
      return token.substring(0, token.length - 2);
    }
    if (token.endsWith('s') &&
        !token.endsWith('ss') &&
        !token.endsWith('us') &&
        !token.endsWith('is')) {
      return token.substring(0, token.length - 1);
    }
    return token;
  }

  static Set<String> _expandTokens(Set<String> tokens) {
    final expanded = Set<String>.from(tokens);
    for (final t in tokens) {
      final syns = _synonymGroups[t];
      if (syns != null) {
        expanded.addAll(syns);
      }
    }
    return expanded;
  }

  /// Resolves the best matching visual store category card for a raw product's
  /// `(rawCategory, rawSubCategory, productName)`, or returns `null` when the
  /// input represents an unrelated custom category.
  static QuickBillCategoryItem? resolveBestMatchingCard({
    required String rawCategory,
    String rawSubCategory = '',
    String productName = '',
    required List<QuickBillCategoryItem> cards,
  }) {
    final catClean = rawCategory.trim();
    final subClean = rawSubCategory.trim();
    final nameClean = productName.trim();
    if (cards.isEmpty) return null;
    if (catClean.isEmpty && subClean.isEmpty && nameClean.isEmpty) return null;

    final catLower = catClean.toLowerCase();

    // 1. Exact card title match.
    for (final card in cards) {
      if (catLower.isNotEmpty &&
          card.title.toLowerCase().trim() == catLower) {
        return card;
      }
    }

    // 2. Exact subcategory match across cards.
    if (catLower.isNotEmpty) {
      for (final card in cards) {
        for (final sub in card.subCategories) {
          if (sub.toLowerCase() == 'all') continue;
          if (sub.toLowerCase().trim() == catLower) {
            return card;
          }
        }
      }
    }

    // 3. Exact filterKey match (disambiguated when shared by multiple cards).
    if (catLower.isNotEmpty) {
      final filterMatches = cards
          .where((c) => c.filterKey.toLowerCase().trim() == catLower)
          .toList();
      if (filterMatches.length == 1) {
        return filterMatches.first;
      }
      if (filterMatches.length > 1) {
        return _pickHighestScored(
          cards: filterMatches,
          rawCategory: catClean,
          rawSubCategory: subClean,
          productName: nameClean,
        ) ??
            filterMatches.first;
      }
    }

    // 4. Token + synonym scoring across card title, filterKey, and subcategories.
    return _pickHighestScored(
      cards: cards,
      rawCategory: catClean,
      rawSubCategory: subClean,
      productName: nameClean,
      minScore: 8,
    );
  }

  static QuickBillCategoryItem? _pickHighestScored({
    required List<QuickBillCategoryItem> cards,
    required String rawCategory,
    required String rawSubCategory,
    required String productName,
    int minScore = 0,
  }) {
    final catTokens = _expandTokens(tokenize(rawCategory));
    final subTokens = _expandTokens(tokenize(rawSubCategory));
    final nameTokens = _expandTokens(tokenize(productName));

    QuickBillCategoryItem? best;
    var bestScore = minScore - 1;

    for (final card in cards) {
      final titleTokens = _expandTokens(tokenize(card.title));
      final filterTokens = _expandTokens(tokenize(card.filterKey));
      final cardSubTokens = <String>{};
      for (final sub in card.subCategories) {
        if (sub.toLowerCase() == 'all') continue;
        cardSubTokens.addAll(_expandTokens(tokenize(sub)));
      }
      final allCardTokens = <String>{
        ...titleTokens,
        ...filterTokens,
        ...cardSubTokens,
      };

      final catHits = catTokens.intersection(allCardTokens).length;
      final subHits = subTokens.intersection(allCardTokens).length;
      final titleDirectHits = catTokens.intersection(titleTokens).length;
      final nameHits = nameTokens.intersection(allCardTokens).length;

      final rawWordCount = tokenize(rawCategory).length;
      if (rawCategory.trim().isNotEmpty && catHits == 0 && subHits == 0) {
        continue;
      }
      if (rawWordCount >= 2 && catHits < 2 && subHits == 0) {
        continue;
      }

      var score = (catHits * 10) + (titleDirectHits * 4) + (subHits * 6);
      if (catHits > 0 || subHits > 0 || rawCategory.trim().isEmpty) {
        score += nameHits * 2;
      }

      if (score > bestScore) {
        bestScore = score;
        best = card;
      }
    }

    return best;
  }

  /// Normalizes an Excel product's `(rawCategory, rawSubCategory, productName)`
  /// to a matching curated/visual card title when one clearly matches.
  static ({String category, String? subCategory}) normalizeForCatalog({
    required String rawCategory,
    String? rawSubCategory,
    required String productName,
    required List<QuickBillCategoryItem> cards,
  }) {
    final cleanCat = rawCategory.trim();
    final cleanSub = rawSubCategory?.trim();
    if (cleanCat.isEmpty || cards.isEmpty) {
      return (category: cleanCat, subCategory: cleanSub);
    }

    final matched = resolveBestMatchingCard(
      rawCategory: cleanCat,
      rawSubCategory: cleanSub ?? '',
      productName: productName,
      cards: cards,
    );
    if (matched == null) {
      return (category: cleanCat, subCategory: cleanSub);
    }

    String? resolvedSub =
        (cleanSub != null && cleanSub.isNotEmpty) ? cleanSub : null;
    if (resolvedSub == null &&
        cleanCat.toLowerCase() != matched.title.toLowerCase() &&
        cleanCat.toLowerCase() != matched.filterKey.toLowerCase()) {
      // Preserve specific Excel label (e.g. "Lipstick" / "Perfume" / "EDP")
      // as subcategory, preferring exact card subcategory name when it matches.
      final matchedSub = _findMatchingSubcategory(cleanCat, matched);
      resolvedSub = matchedSub ?? cleanCat;
    }

    return (category: matched.title, subCategory: resolvedSub);
  }

  static String? _findMatchingSubcategory(
    String rawText,
    QuickBillCategoryItem card,
  ) {
    final lower = rawText.toLowerCase().trim();
    if (lower.isEmpty) return null;
    final expanded = _expandTokens(tokenize(rawText));

    String? best;
    var bestHits = 0;
    for (final sub in card.subCategories) {
      if (sub.toLowerCase() == 'all') continue;
      final subLower = sub.toLowerCase().trim();
      if (subLower == lower || subLower.contains(lower)) {
        return sub;
      }
      final hits =
          expanded.intersection(_expandTokens(tokenize(sub))).length;
      if (hits > bestHits) {
        bestHits = hits;
        best = sub;
      }
    }
    return bestHits > 0 ? best : null;
  }

  /// Determines whether [product] belongs inside the opened [category] card on
  /// [CategoryProductsPage], handling exact titles, shared `filterKey`s, and
  /// free-form Excel categories like `"Perfume"` or `"Makeup"`.
  static bool matchesCategoryCard({
    required ProductItem product,
    required QuickBillCategoryItem category,
    List<QuickBillCategoryItem>? allCategoryCards,
  }) {
    final prodCat = product.category.trim();
    final prodSub = (product.subCategory ?? '').trim();
    final catLower = prodCat.toLowerCase();
    final subLower = prodSub.toLowerCase();
    final titleLower = category.title.trim().toLowerCase();
    final filterLower = category.filterKey.trim().toLowerCase();

    if (catLower == titleLower || subLower == titleLower) {
      return true;
    }

    // If the product explicitly carries the exact title of a DIFFERENT card
    // (for instance "Face & Eye Makeup" when viewing "Lip & Cheek Makeup"),
    // keep it strictly in its own card even if both share the same filterKey.
    if (allCategoryCards != null && catLower.isNotEmpty) {
      final matchesOtherExactTitle = allCategoryCards.any(
        (c) =>
            c.id != category.id &&
            c.title.trim().toLowerCase() == catLower,
      );
      if (matchesOtherExactTitle) {
        return false;
      }
    }

    if (filterLower.isNotEmpty &&
        (catLower.contains(filterLower) ||
            filterLower.contains(catLower) && catLower.length >= 4 ||
            subLower.contains(filterLower))) {
      return true;
    }

    for (final sub in category.subCategories) {
      final cardSubLower = sub.trim().toLowerCase();
      if (cardSubLower == 'all' || cardSubLower.isEmpty) continue;
      if (catLower == cardSubLower ||
          subLower == cardSubLower ||
          (catLower.isNotEmpty && cardSubLower.contains(catLower)) ||
          (subLower.isNotEmpty && cardSubLower.contains(subLower))) {
        return true;
      }
    }

    if (allCategoryCards != null && allCategoryCards.isNotEmpty) {
      final best = resolveBestMatchingCard(
        rawCategory: prodCat,
        rawSubCategory: prodSub,
        productName: product.name,
        cards: allCategoryCards,
      );
      if (best != null &&
          (best.id == category.id ||
              best.title.toLowerCase() == titleLower)) {
        return true;
      }
      return false;
    }

    // Single-card fallback check via token + synonym overlap.
    final matched = resolveBestMatchingCard(
      rawCategory: prodCat,
      rawSubCategory: prodSub,
      productName: product.name,
      cards: [category],
    );
    return matched != null;
  }
}
