import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/api_client.dart';
import '../../../core/theme/orbit_theme.dart';
import '../../../shared/widgets/orbit_button.dart';
import '../../../shared/widgets/orbit_card.dart';

class PaymentScreen extends StatefulWidget {
  final Map<String, dynamic> params;
  const PaymentScreen({super.key, required this.params});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  bool _isConfirming = false;

  Future<void> _confirmAndProceed() async {
    if (_isConfirming) return;
    setState(() => _isConfirming = true);

    final bookingId = widget.params['bookingId'] as String;
    final paymentId = 'pay_direct_${DateTime.now().millisecondsSinceEpoch}';

    try {
      await apiClient.post('/bookings/$bookingId/confirm-payment', data: {
        'paymentId': paymentId,
      });

      if (!mounted) return;
      context.pushReplacement('/finding-partner', extra: bookingId);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('Could not confirm booking payment. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isConfirming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);
    final package = widget.params['package'] as Map<String, dynamic>? ?? {};
    final priceDisplay = package['priceDisplay'] ?? 999;
    final packageName = package['name'] ?? 'Professional Shoot';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: OrbitTheme.systemUiFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        appBar: AppBar(
          backgroundColor: palette.background,
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            icon: Icon(LucideIcons.arrowLeft,
                size: 20, color: palette.textPrimary),
            onPressed: () => context.pop(),
          ),
          title: Text(
            'Confirm booking',
            style: OrbitTypography.sectionTitle
                .copyWith(color: palette.textPrimary),
          ),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(OrbitSpacing.sidePadding),
            child: Column(
              children: [
                const SizedBox(height: OrbitSpacing.space16),
                OrbitCard(
                  padding: const EdgeInsets.all(OrbitSpacing.space24),
                  child: Column(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: palette.accent,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(LucideIcons.check,
                            size: 26, color: palette.onAccent),
                      ),
                      const SizedBox(height: OrbitSpacing.space16),
                      Text(
                        'Booking confirmation',
                        style: OrbitTypography.sectionTitle
                            .copyWith(color: palette.textPrimary),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: OrbitSpacing.space4),
                      Text(
                        '$packageName package',
                        style: OrbitTypography.bodySecondary
                            .copyWith(color: palette.textSecondary),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: OrbitSpacing.space20),
                      Text(
                        '₹$priceDisplay',
                        style: OrbitTypography.headline
                            .copyWith(color: palette.textPrimary),
                      ),
                      const SizedBox(height: OrbitSpacing.space20),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: OrbitSpacing.space12,
                          vertical: OrbitSpacing.space8,
                        ),
                        decoration: BoxDecoration(
                          color: palette.successSurface,
                          borderRadius: OrbitRadius.pill,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(LucideIcons.shieldCheck,
                                size: 14, color: palette.success),
                            const SizedBox(width: OrbitSpacing.space8),
                            Flexible(
                              child: Text(
                                'Direct instant booking enabled',
                                textAlign: TextAlign.center,
                                style: OrbitTypography.captionSemiBold
                                    .copyWith(color: palette.success),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: OrbitSpacing.space24),
                OrbitPrimaryButton(
                  label: 'Confirm & dispatch creator',
                  onPressed: _isConfirming ? null : _confirmAndProceed,
                  isLoading: _isConfirming,
                ),
                const SizedBox(height: OrbitSpacing.space16),
                Text(
                  'By confirming you agree to ORBIT\'s Terms & Privacy Policy.',
                  style: OrbitTypography.caption
                      .copyWith(color: palette.textSecondary),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
