import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/services/thermal_printer_service.dart';

/// Card showing current device mode and live POS printer connection status.
class DeviceStatusCard extends StatelessWidget {
  final VoidCallback? onTap;

  const DeviceStatusCard({
    super.key,
    this.onTap,
  });

  String _getDeviceLabel(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isTabletDevice = context.isTablet ||
        (width >= 600 &&
            width <= 1366 &&
            (defaultTargetPlatform == TargetPlatform.android ||
                defaultTargetPlatform == TargetPlatform.iOS));

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return isTabletDevice ? 'Android Tablet' : 'Android Device';
      case TargetPlatform.iOS:
        return isTabletDevice ? 'iPad' : 'iPhone';
      case TargetPlatform.windows:
        return 'Windows PC';
      case TargetPlatform.macOS:
        return 'Mac';
      case TargetPlatform.linux:
        return 'Linux PC';
      default:
        return 'Desktop Viewport';
    }
  }

  @override
  Widget build(BuildContext context) {
    final deviceLabel = _getDeviceLabel(context);

    return AnimatedBuilder(
      animation: Listenable.merge([
        ThermalPrinterService.instance.connectionNotifier,
        ThermalPrinterService.instance.isBluetoothEnabledNotifier,
      ]),
      builder: (context, _) {
        final isConnected = ThermalPrinterService.instance.connectionNotifier.value;
        final isBtOn = ThermalPrinterService.instance.isBluetoothEnabledNotifier.value;
        final printerName = ThermalPrinterService.instance.connectedPrinterName;

        final String subtitle;
        final String pillText;
        final Color dotColor;
        final Color pillTextColor;
        final Color pillBg;
        final Color pillBorder;
        final Color iconBg;
        final Color iconColor;
        final IconData iconData;

        if (!isBtOn) {
          subtitle = '$deviceLabel • Bluetooth is turned off';
          pillText = 'Bluetooth Off';
          dotColor = const Color(0xFFDC2626);
          pillTextColor = const Color(0xFF991B1B);
          pillBg = const Color(0xFFFEF2F2);
          pillBorder = const Color(0xFFFECACA);
          iconBg = const Color(0xFFFEE2E2);
          iconColor = const Color(0xFFDC2626);
          iconData = Icons.bluetooth_disabled_rounded;
        } else if (isConnected) {
          subtitle = '$deviceLabel • ${printerName ?? "Thermal POS Printer"}';
          pillText = 'Connected';
          dotColor = const Color(0xFF16A34A);
          pillTextColor = const Color(0xFF15803D);
          pillBg = const Color(0xFFF0FDF4);
          pillBorder = const Color(0xFF86EFAC);
          iconBg = const Color(0xFFDCFCE7);
          iconColor = const Color(0xFF15803D);
          iconData = Icons.print_rounded;
        } else {
          subtitle = '$deviceLabel • No printer connected';
          pillText = 'Not Connected';
          dotColor = const Color(0xFF94A3B8);
          pillTextColor = const Color(0xFF64748B);
          pillBg = const Color(0xFFF8FAFC);
          pillBorder = const Color(0xFFE2E8F0);
          iconBg = AppColors.iconBgLight;
          iconColor = AppColors.textPrimary;
          iconData = Icons.print_outlined;
        }

        return InkWell(
          onTap: onTap,
          borderRadius: AppDimensions.borderRadiusLarge,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: AppDimensions.borderRadiusLarge,
              border: Border.all(
                color: AppColors.cardBorder,
                width: 1,
              ),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.cardShadow,
                  offset: Offset(0, 2),
                  blurRadius: 6,
                ),
              ],
            ),
            child: Row(
              children: [
                // Printer / Device Icon inside soft circle
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: iconBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    iconData,
                    color: iconColor,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),

                // Middle Text Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Device Status',
                        style: AppTextStyles.cardTitle,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: AppTextStyles.cardSubtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                // Live Connection Status Pill
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12.0,
                      vertical: 6.0,
                    ),
                    decoration: BoxDecoration(
                      color: pillBg,
                      borderRadius: AppDimensions.borderRadiusPill,
                      border: Border.all(
                        color: pillBorder,
                        width: 1.2,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: dotColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            pillText,
                            style: AppTextStyles.pillBadgeText.copyWith(
                              color: pillTextColor,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

