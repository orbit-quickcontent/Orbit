import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'package:dio/dio.dart';
import '../../../core/api_client.dart';
import '../../../core/theme/orbit_theme.dart';
import '../../../shared/widgets/orbit_button.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../providers/auth_provider.dart';

class OtpScreen extends ConsumerStatefulWidget {
  final String email;
  const OtpScreen({super.key, required this.email});

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final _otpController = TextEditingController();
  bool _isVerifying = false;
  bool _isResending = false;
  String? _error;
  final ValueNotifier<int> _resendCountdown = ValueNotifier<int>(60);
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startResendTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _resendCountdown.dispose();
    _otpController.dispose();
    super.dispose();
  }

  void _startResendTimer() {
    _timer?.cancel();
    _resendCountdown.value = 60;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_resendCountdown.value > 0) {
        _resendCountdown.value--;
      } else {
        t.cancel();
      }
    });
  }

  Future<void> _verifyOtp(String otp) async {
    if (otp.length != 6) return;
    setState(() {
      _isVerifying = true;
      _error = null;
    });

    try {
      final res = await apiClient.post('/auth/verify-otp', data: {
        'email': widget.email,
        'otp': otp,
      });

      if (!mounted) return;
      final data = res.data;
      if (data['accessToken'] != null) {
        await ref.read(authStateProvider.notifier).setAuthenticated(
          accessToken: data['accessToken'],
          refreshToken: data['refreshToken'],
          user: data['user'],
        );
        if (mounted) context.go('/personal-info');
      } else {
        setState(() => _error = data['message'] ?? 'Invalid verification code');
      }
    } on DioException catch (e) {
      setState(() => _error = e.response?.data['message'] ?? e.response?.data['error'] ?? 'Verification failed');
    } finally {
      if (mounted) setState(() => _isVerifying = false);
    }
  }

  Future<void> _resendOtp() async {
    if (_resendCountdown.value > 0) return;
    setState(() {
      _isResending = true;
      _error = null;
    });

    try {
      await apiClient.post('/auth/send-otp', data: {'email': widget.email});
      _startResendTimer();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Verification code resent')),
        );
      }
    } on DioException catch (e) {
      setState(() => _error = e.response?.data['message'] ?? 'Failed to resend code');
    } finally {
      if (mounted) setState(() => _isResending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: OrbitTheme.systemUiFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        appBar: AppBar(
          backgroundColor: palette.background,
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            icon: Icon(LucideIcons.arrowLeft, size: 20, color: palette.textPrimary),
            onPressed: () => context.pop(),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: OrbitSpacing.sidePadding,
              vertical: OrbitSpacing.space12,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: palette.accent,
                    borderRadius: OrbitRadius.input,
                  ),
                  child: Icon(LucideIcons.mailCheck, color: palette.onAccent, size: 24),
                ),
                const SizedBox(height: OrbitSpacing.space20),
                Text(
                  'Verify your email',
                  style: OrbitTypography.headline.copyWith(color: palette.textPrimary),
                ),
                const SizedBox(height: OrbitSpacing.space8),
                Text(
                  'Enter the 6-digit code sent to ${widget.email}',
                  style: OrbitTypography.bodySecondary.copyWith(color: palette.textSecondary),
                ),
                const SizedBox(height: OrbitSpacing.space24),
                OrbitCard(
                  padding: const EdgeInsets.all(OrbitSpacing.space20),
                  child: Column(
                    children: [
                      PinCodeTextField(
                        appContext: context,
                        length: 6,
                        controller: _otpController,
                        keyboardType: TextInputType.number,
                        animationType: AnimationType.fade,
                        pinTheme: PinTheme(
                          shape: PinCodeFieldShape.box,
                          borderRadius: BorderRadius.circular(OrbitRadius.r14),
                          fieldHeight: 52,
                          fieldWidth: 42,
                          activeColor: palette.textPrimary,
                          selectedColor: palette.accent,
                          inactiveColor: palette.borderMedium,
                          activeFillColor: palette.surfaceContainerLowest,
                          selectedFillColor: palette.surfaceContainerLowest,
                          inactiveFillColor: palette.surfaceContainerLowest,
                        ),
                        enableActiveFill: true,
                        cursorColor: palette.textPrimary,
                        textStyle: OrbitTypography.sectionTitle.copyWith(color: palette.textPrimary),
                        onChanged: (_) => setState(() => _error = null),
                        onCompleted: _verifyOtp,
                      ),
                      const SizedBox(height: OrbitSpacing.space12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: OrbitSpacing.space12,
                          vertical: OrbitSpacing.space8,
                        ),
                        decoration: BoxDecoration(
                          color: palette.surfaceMuted,
                          borderRadius: OrbitRadius.input,
                        ),
                        child: Text(
                          'Test code: 123456',
                          textAlign: TextAlign.center,
                          style: OrbitTypography.captionSemiBold.copyWith(color: palette.textSecondary),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: OrbitSpacing.space12),
                  Container(
                    padding: const EdgeInsets.all(OrbitSpacing.space12),
                    decoration: BoxDecoration(
                      color: palette.dangerSurface,
                      borderRadius: OrbitRadius.input,
                    ),
                    child: Text(
                      _error!,
                      style: OrbitTypography.captionSemiBold.copyWith(color: palette.danger),
                    ),
                  ),
                ],
                const SizedBox(height: OrbitSpacing.space24),
                OrbitPrimaryButton(
                  label: 'Verify code',
                  onPressed: _isVerifying ? null : () => _verifyOtp(_otpController.text),
                  isLoading: _isVerifying,
                ),
                const SizedBox(height: OrbitSpacing.space12),
                OrbitSecondaryButton(
                  label: 'Auto-fill test code (123456)',
                  icon: LucideIcons.zap,
                  height: OrbitSpacing.minTouchTarget,
                  onPressed: () {
                    _otpController.text = '123456';
                    _verifyOtp('123456');
                  },
                ),
                const SizedBox(height: OrbitSpacing.space16),
                Center(
                  child: ValueListenableBuilder<int>(
                    valueListenable: _resendCountdown,
                    builder: (context, countdown, _) {
                      return TextButton(
                        onPressed: countdown == 0 && !_isResending ? _resendOtp : null,
                        child: Text(
                          countdown > 0
                              ? 'Resend code in ${countdown}s'
                              : (_isResending ? 'Resending...' : 'Resend code'),
                          style: OrbitTypography.bodySemiBold.copyWith(
                            color: countdown == 0 ? palette.textPrimary : palette.textSecondary,
                          ),
                        ),
                      );
                    },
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
