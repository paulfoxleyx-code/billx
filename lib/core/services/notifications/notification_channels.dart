class NotificationChannels {
  // Admin & Cloud Push (Firebase)
  static const String adminChannelId = 'billx_admin_channel';
  static const String adminChannelName = 'Admin & Cloud Announcements';
  static const String adminChannelDesc =
      'Broadcast announcements, remote catalog updates, and administrative alerts';

  // In-App Local Events: Inventory & Products
  static const String inventoryChannelId = 'billx_inventory_channel';
  static const String inventoryChannelName = 'Inventory & Catalog Alerts';
  static const String inventoryChannelDesc =
      'Alerts for product creation, catalog modifications, and low-stock warnings';

  // In-App Local Events: Sales & Invoices
  static const String salesChannelId = 'billx_sales_channel';
  static const String salesChannelName = 'Sales & Billing Alerts';
  static const String salesChannelDesc =
      'Notifications when invoices are generated, payments collected, and settlements recorded';

  // Automatic Background Excel Backups (failure alerts only)
  static const String backupChannelId = 'billx_backup_channel';
  static const String backupChannelName = 'Backup Alerts';
  static const String backupChannelDesc =
      'Alerts when an automatic or scheduled BillX Excel backup fails';
}
