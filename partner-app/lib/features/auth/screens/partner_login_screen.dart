import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../analytics/analytics_service.dart';
import '../../../core/api_client.dart';
import '../../../core/theme/orbit_theme.dart';
import '../../../shared/widgets/orbit_button.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../providers/partner_auth_provider.dart';
import '../services/google_auth_helper.dart';

class PartnerLoginScreen extends ConsumerStatefulWidget {
  final String? initialName;
  final String? initialEmail;
  final bool startSignUp;

  const PartnerLoginScreen({
    super.key,
    this.initialName,
    this.initialEmail,
    this.startSignUp = false,
  });

  @override
  ConsumerState<PartnerLoginScreen> createState() => _PartnerLoginScreenState();
}

class _PartnerLoginScreenState extends ConsumerState<PartnerLoginScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();

  bool _isSignUp = false;
  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _isSignUp = widget.startSignUp;
    if (widget.initialName != null && widget.initialName!.trim().isNotEmpty) {
      _nameController.text = widget.initialName!.trim();
    }
    if (widget.initialEmail != null && widget.initialEmail!.trim().isNotEmpty) {
      _emailController.text = widget.initialEmail!.trim();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  bool _isValidEmail(String email) =>
      RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
          .hasMatch(email);

  Future<void> _submitPasswordAuth() async {
    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text.trim();
    final name = _nameController.text.trim();

    if (_isSignUp && name.isEmpty) {
      setState(() => _error = 'Please enter your full name');
      return;
    }

    if (!_isValidEmail(email)) {
      setState(() => _error = 'Please enter a valid email address');
      return;
    }

    if (password.length < 6) {
      setState(() => _error = 'Password must be at least 6 characters');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final endpoint = _isSignUp ? '/auth/register' : '/auth/login';
      final payload = _isSignUp
          ? {
              'email': email,
              'password': password,
              'name': name,
              'role': 'PARTNER'
            }
          : {'email': email, 'password': password, 'role': 'PARTNER'};

      final res = await partnerApiClient.post(endpoint, data: payload);

      final data = res.data;
      if (data != null && data['accessToken'] != null) {
        final rawPartner = data['partner'] is Map
            ? Map<String, dynamic>.from(data['partner'] as Map)
            : null;
        await ref.read(partnerAuthProvider.notifier).setAuthenticated(
              accessToken: data['accessToken'],
              refreshToken: data['refreshToken'] ?? '',
              user: data['user'] ??
                  {
                    'id': 'partner_user',
                    'email': email,
                    'name': name,
                    'role': 'PARTNER',
                  },
              partner: rawPartner ??
                  {'id': 'partner_id', 'displayName': name, 'status': 'ACTIVE'},
            );

        final isActivePartner = rawPartner == null || rawPartner['status'] == 'ACTIVE';
        if (isActivePartner) {
          await ref.read(partnerAuthProvider.notifier).completedOnboarding();
        }
        OrbitMotion.successHaptic();
        analytics.trackButtonClick(
          _isSignUp ? 'partner_signup_success' : 'partner_login_success',
          screen: 'partner_login',
        );
        if (mounted) context.go(isActivePartner ? '/work' : '/onboarding');
        return;
      }

      if (mounted) {
        setState(
            () => _error = 'Unexpected response from server. Please retry.');
      }
    } on DioException catch (e) {
      if (mounted) {
        final msg = e.response?.data is Map
            ? (e.response?.data['error'] ?? e.response?.data['message'])
                ?.toString()
            : null;
        setState(
            () => _error = msg ?? 'Unable to connect to server. Please retry.');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Sign-in failed right now. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final account =
          await signInWithOrbitGoogle(fallbackNamePrefix: 'Creator');
      if (account == null) {
        if (mounted) {
          setState(() {
            _error =
                'Google Sign-In was cancelled. Select an account or use email login.';
          });
        }
        return;
      }

      await _executeSocialLogin(
        provider: 'google',
        email: account.email,
        name: account.displayName,
        avatar: account.photoUrl,
        idToken: account.idToken,
      );
    } catch (e) {
      debugPrint('Partner GoogleSignIn exception: $e');
      if (mounted) {
        final msg = e is OrbitGoogleSignInException
            ? e.message
            : formatGoogleSignInError(e);
        setState(() => _error = msg);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSocialLoginModal(String provider) {
    if (provider == 'google') {
      _handleGoogleSignIn();
      return;
    }

    setState(() {
      _error =
          'Apple Sign-In is only available on Apple devices. Use Google Sign-In or email login.';
    });
  }

  Future<void> _executeSocialLogin({
    required String provider,
    required String email,
    required String name,
    String? avatar,
    String? idToken,
  }) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final res = await partnerApiClient.post('/auth/oauth', data: {
        'provider': provider,
        'email': email,
        'name': name,
        if (avatar != null && avatar.isNotEmpty) 'avatar': avatar,
        if (idToken != null && idToken.isNotEmpty) 'idToken': idToken,
        'role': 'PARTNER',
      });

      final data = res.data;
      if (data != null && data['accessToken'] != null) {
        final rawPartner = data['partner'] is Map
            ? Map<String, dynamic>.from(data['partner'] as Map)
            : null;
        await ref.read(partnerAuthProvider.notifier).setAuthenticated(
              accessToken: data['accessToken'],
              refreshToken: data['refreshToken'] ?? '',
              user: data['user'] ??
                  {
                    'id': 'oauth_partner',
                    'email': email,
                    'name': name,
                    'role': 'PARTNER',
                  },
              partner: rawPartner ??
                  {
                    'id': 'oauth_ptr_id',
                    'displayName': name,
                    'status': 'ACTIVE'
                  },
            );

        final isActivePartner = rawPartner == null || rawPartner['status'] == 'ACTIVE';
        OrbitMotion.successHaptic();
        analytics.trackButtonClick(
          'partner_${provider}_oauth_success',
          screen: 'partner_login',
        );
        if (mounted) context.go(isActivePartner ? '/work' : '/onboarding');
        return;
      }
    } on DioException catch (e) {
      if (mounted) {
        final msg = e.response?.data is Map
            ? (e.response?.data['error'] ?? e.response?.data['message'])
                ?.toString()
            : null;
        setState(() => _error = msg ?? 'Social sign-in failed. Please retry.');
      }
    } catch (_) {
      if (mounted) {
        setState(() =>
            _error = 'Social sign-in failed right now. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _sendOtp() async {
    final email = _emailController.text.trim().toLowerCase();
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();

    if (!_isValidEmail(email)) {
      setState(() => _error = 'Please enter a valid email address');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final res = await partnerApiClient.post('/auth/send-otp', data: {
        'email': email,
        'name': name.isNotEmpty ? name : 'Partner',
        'phone': phone.isNotEmpty ? '+91$phone' : null,
        'role': 'PARTNER',
      });

      if (!mounted) return;
      if (res.data['success'] == true) {
        context.push('/otp', extra: email);
      } else {
        setState(
          () => _error =
              res.data['message'] ?? 'Failed to send verification code',
        );
      }
    } on DioException catch (e) {
      if (mounted) {
        setState(
          () => _error = e.response?.data?['message'] ??
              e.response?.data?['error'] ??
              'Network error. Please try again.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Unable to send verification code right now.');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPartnerPalette.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: OrbitTheme.systemUiFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 12),

                // ── Header Brand Mark ───────────────────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: palette.brandOrange,
                      ),
                      child: Icon(
                        Icons.videocam_rounded,
                        color: palette.onPrimary,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'ORBIT',
                      style: OrbitTypography.headlineMedium.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.4,
                        color: palette.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: OrbitRadius.roundedFull,
                    color: palette.primaryTint,
                  ),
                  child: Text(
                    'Partner & Creator Portal',
                    style: OrbitTypography.caption.copyWith(
                      color: palette.accentText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                Text(
                  _isSignUp ? 'Join as Creator' : 'Welcome back, Creator',
                  style: OrbitTypography.headlineLarge.copyWith(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  _isSignUp
                      ? 'Sign up to shoot reels and earn on demand'
                      : 'Sign in to accept nearby shoots and earn',
                  style: OrbitTypography.bodyMedium.copyWith(
                    color: palette.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),

                // ── Social Login Buttons ─────────────────────────────────────
                Row(
                  children: [
                    Expanded(
                      child: Material(
                        color: palette.surface,
                        borderRadius: OrbitRadius.rounded16,
                        child: InkWell(
                          onTap: _isLoading
                              ? null
                              : () => _showSocialLoginModal('google'),
                          borderRadius: OrbitRadius.rounded16,
                          child: Container(
                            height: 48,
                            decoration: BoxDecoration(
                              borderRadius: OrbitRadius.rounded16,
                              border: Border.all(color: palette.borderSubtle),
                              boxShadow: palette.cardShadow,
                            ),
                            alignment: Alignment.center,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.g_mobiledata,
                                  color: palette.textPrimary,
                                  size: 28,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Google',
                                  style: OrbitTypography.labelLarge.copyWith(
                                    color: palette.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Material(
                        color: palette.surface,
                        borderRadius: OrbitRadius.rounded16,
                        child: InkWell(
                          onTap: _isLoading
                              ? null
                              : () => _showSocialLoginModal('apple'),
                          borderRadius: OrbitRadius.rounded16,
                          child: Container(
                            height: 48,
                            decoration: BoxDecoration(
                              borderRadius: OrbitRadius.rounded16,
                              border: Border.all(color: palette.borderSubtle),
                              boxShadow: palette.cardShadow,
                            ),
                            alignment: Alignment.center,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.apple,
                                  color: palette.textPrimary,
                                  size: 21,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Apple',
                                  style: OrbitTypography.labelLarge.copyWith(
                                    color: palette.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // ── Segmented Toggle (Sign In | Join Partner) ───────────────
                OrbitCard(
                  padding: const EdgeInsets.all(4),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            OrbitMotion.selectionChanged();
                            setState(() {
                              _isSignUp = false;
                              _error = null;
                            });
                          },
                          child: Container(
                            height: 40,
                            decoration: BoxDecoration(
                              color: !_isSignUp
                                  ? palette.primary
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'Sign In',
                              style: OrbitTypography.labelMedium.copyWith(
                                color: !_isSignUp
                                    ? palette.onPrimary
                                    : palette.textSecondary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            OrbitMotion.selectionChanged();
                            setState(() {
                              _isSignUp = true;
                              _error = null;
                            });
                          },
                          child: Container(
                            height: 40,
                            decoration: BoxDecoration(
                              color: _isSignUp
                                  ? palette.primary
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'Join Partner',
                              style: OrbitTypography.labelMedium.copyWith(
                                color: _isSignUp
                                    ? palette.onPrimary
                                    : palette.textSecondary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ── Credentials Form Card ────────────────────────────────────
                OrbitCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_isSignUp) ...[
                        Text(
                          'Full Name',
                          style: OrbitTypography.labelMedium.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _nameController,
                          style: OrbitTypography.bodyLarge.copyWith(
                            color: palette.textPrimary,
                          ),
                          decoration: _inputDecoration(
                            hint: 'Enter your full name',
                            palette: palette,
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      Text(
                        'Email Address',
                        style: OrbitTypography.labelMedium.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        style: OrbitTypography.bodyLarge.copyWith(
                          color: palette.textPrimary,
                        ),
                        decoration: _inputDecoration(
                          hint: 'creator@example.com',
                          prefixIcon: Icons.mail_outline_rounded,
                          palette: palette,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _isSignUp ? 'Create Password' : 'Password',
                        style: OrbitTypography.labelMedium.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) {
                          if (!_isLoading) _submitPasswordAuth();
                        },
                        style: OrbitTypography.bodyLarge.copyWith(
                          color: palette.textPrimary,
                        ),
                        decoration: _inputDecoration(
                          hint: '••••••••',
                          prefixIcon: Icons.lock_outline_rounded,
                          palette: palette,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              color: palette.textSecondary,
                              size: 18,
                            ),
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: palette.dangerSurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: palette.danger.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.error_outline,
                          color: palette.danger,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _error!,
                            style: OrbitTypography.caption.copyWith(
                              color: palette.danger,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20),

                OrbitPrimaryButton(
                  label: _isSignUp ? 'Join Partner Portal' : 'Sign In',
                  icon: Icons.arrow_forward_rounded,
                  isLoading: _isLoading,
                  onPressed: _isLoading ? null : _submitPasswordAuth,
                ),
                const SizedBox(height: 14),

                TextButton(
                  onPressed: _isLoading ? null : _sendOtp,
                  child: Text(
                    'Or sign in via Email OTP verification',
                    style: OrbitTypography.bodyMedium.copyWith(
                      color: palette.accentText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required OrbitPartnerPalette palette,
    IconData? prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: OrbitTypography.bodyMedium.copyWith(
        color: palette.textMuted,
      ),
      prefixIcon: prefixIcon != null
          ? Icon(prefixIcon, color: palette.textSecondary, size: 18)
          : null,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: palette.surfaceElevated,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 12,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: palette.borderSubtle),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: palette.borderSubtle),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: palette.primary, width: 1.5),
      ),
    );
  }
}
