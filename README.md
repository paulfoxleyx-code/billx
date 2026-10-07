# BillX — Point of Sale & Billing Management

> **Application Identifier:** `com.salesmarker.in`  
> **Framework:** Flutter 3 (Dart 3, SDK ^3.13.1)  
> **Architecture:** Clean Architecture with BLoC Pattern  
> **Database:** Local SQLite via Drift ORM (Offline-First)  

BillX is an offline-first Point-of-Sale (POS) and invoicing mobile/desktop solution built with Flutter, designed for retail shops, wholesale distributors, and service businesses.

---

## 📖 Comprehensive Project Documentation

For full architectural blueprints, entity models, database schemas, feature guides, hardware integrations (thermal printing, ESC/POS, PDF generation), and development workflows, please refer to:

👉 **[PROJECT_CONTEXT.md](file:///d:/Flutter/billx/PROJECT_CONTEXT.md)**

---

## 🚀 Quick Start

```bash
# 1. Fetch dependencies
flutter pub get

# 2. Build local database and code generation (if needed)
dart run build_runner build --delete-conflicting-outputs

# 3. Launch application
flutter run

# 4. Run test suite
flutter test
```

## ✨ Highlights
- **Zero-Latency Offline First:** SQLite database with Drift ORM and reactive live streams.
- **ESC/POS Thermal Printing:** Native Bluetooth thermal receipt printing (58mm & 80mm) with auto-reconnect.
- **Multi-Format Invoicing:** Classic, Compact, and Modern Branded PDF & Canvas image generation.
- **Instant Dispatch:** Direct WhatsApp, Email, and System sharing.
- **Adaptive UI:** Responsive layout supporting mobile bottom dock and tablet/desktop `NavigationRail`.

