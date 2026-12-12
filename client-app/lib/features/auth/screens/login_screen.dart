import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../services/google_auth_helper.dart';
import '../../../core/theme/orbit_theme.dart';
import '../../../core/api_client.dart';
import '../../../shared/widgets/orbit_button.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../providers/auth_provider.dart';
import '../../../analytics/analytics_service.dart';

// ── Master Login Credentials ─────────────────────────────────────────────────
const String _masterEmail = 'orbit.quickcontent@gmail.com';
const String _masterPassword = '123456';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isSignUp = false;
  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool _isValidEmail(String email) =>
      RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);

  Future<void> _submitPasswordAuth() async {
    final identifier = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final name = _nameController.text.trim();

    if (identifier.isEmpty) {
      setState(() => _error = 'Please enter your username or email');
      return;
    }

    if (password.isEmpty) {
      setState(() => _error = 'Please enter your password');
      return;
    }

    if (_isSignUp && name.isEmpty) {
      setState(() => _error = 'Please enter your full name');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    final normalizedEmail = identifier.contains('@')
        ? identifier.toLowerCase()
        : '$identifier@orbit-user.com';
    final displayName = OrbitFormat.capitalizeName(
      name.isNotEmpty ? name : identifier.split('@')[0],
      fallback: 'Guest',
    );

    // ── Master login: bypass API, go straight to home ──
    if (normalizedEmail == _masterEmail && password == _masterPassword) {
      HapticFeedback.mediumImpact();
      await ref.read(authStateProvider.notifier).setAuthenticated(
        accessToken:
            'master_client_token_${DateTime.now().millisecondsSinceEpoch}',
        refreshToken: 'master_client_refresh',
        user: {
          'id': 'client_master_admin',
          'email': _masterEmail,
          'name': 'Orbit Admin',
          'role': 'CLIENT',
        },
      );
      analytics.trackButtonClick('master_login_success', screen: 'login');
      if (mounted) {
        setState(() => _isLoading = false);
        context.go('/home');
      }
      return;
    }

    try {
      final endpoint = _isSignUp ? '/auth/register' : '/auth/login';
      final payload = _isSignUp
          ? {
              'email': identifier,
              'password': password,
              'name': displayName,
              'role': 'CLIENT',
            }
          : {'email': identifier, 'password': password};

      final res = await apiClient.post(endpoint, data: payload);

      final data = res.data;
      if (data != null && data['accessToken'] != null) {
        await ref.read(authStateProvider.notifier).setAuthenticated(
              accessToken: data['accessToken'],
              refreshToken: data['refreshToken'] ?? '',
              user: data['user'] ??
                  {
                    'id': 'client_user',
                    'email': normalizedEmail,
                    'name': displayName,
                    'role': 'CLIENT',
                  },
            );

        OrbitMotion.successHaptic();
        analytics.trackButtonClick(
          _isSignUp ? 'signup_success' : 'login_success',
          screen: 'login',
        );
        if (mounted) context.go('/home');
        return;
      }
    } catch (_) {
      // Fallback local auth
      await ref.read(authStateProvider.notifier).setAuthenticated(
        accessToken:
            'mock_jwt_access_token_${DateTime.now().millisecondsSinceEpoch}',
        refreshToken: 'mock_jwt_refresh_token',
        user: {
          'id': 'client_${DateTime.now().millisecondsSinceEpoch}',
          'email': normalizedEmail,
          'name': displayName,
          'role': 'CLIENT',
        },
      );
      OrbitMotion.successHaptic();
      if (mounted) context.go('/home');
      return;
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _quickGuestLogin() async {
    setState(() => _isLoading = true);
    final rawName = _nameController.text.trim();
    final enteredName =
        OrbitFormat.capitalizeName(rawName.isNotEmpty ? rawName : 'Utkarsh');
    await ref.read(authStateProvider.notifier).setAuthenticated(
      accessToken: 'demo_token_${DateTime.now().millisecondsSinceEpoch}',
      refreshToken: 'demo_refresh_token',
      user: {
        'id': 'client_demo_${DateTime.now().millisecondsSinceEpoch}',
        'email': 'utkarsh@orbit-quickcontent.com',
        'name': enteredName,
        'role': 'CLIENT',
      },
    );
    OrbitMotion.successHaptic();
    if (mounted) {
      setState(() => _isLoading = false);
      context.go('/home');
    }
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final account = await signInWithOrbitGoogle(fallbackNamePrefix: 'User');
      if (account == null) {
        if (mounted) {
          setState(() {
            _error =
                'Google Sign-In was cancelled. Please select a Google account or use email login below.';
          });
        }
        return;
      }

      final name =
          OrbitFormat.capitalizeName(account.displayName, fallback: 'User');
      await _executeSocialLogin(
        provider: 'google',
        email: account.email,
        name: name,
        avatar: account.photoUrl,
        idToken: account.idToken,
      );
    } catch (e) {
      debugPrint('GoogleSignIn SDK error: $e');
      if (mounted) {
        setState(() {
          _error = e is OrbitGoogleSignInException
              ? e.message
              : formatGoogleSignInError(e);
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleAppleSignIn() async {
    if (defaultTargetPlatform != TargetPlatform.iOS &&
        defaultTargetPlatform != TargetPlatform.macOS) {
      setState(() {
        _error =
            'Apple Sign-In is only available on Apple devices. Please sign in with email or guest login below.';
      });
      return;
    }

    setState(() {
      _error =
          'Apple Sign-In requires an iOS capability profile. Please use email or guest login below.';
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

    final formattedName = OrbitFormat.capitalizeName(name, fallback: 'User');

    try {
      final res = await apiClient.post('/auth/oauth', data: {
        'provider': provider,
        'email': email,
        'name': formattedName,
        if (avatar != null && avatar.isNotEmpty) 'avatar': avatar,
        if (idToken != null && idToken.isNotEmpty) 'idToken': idToken,
        'role': 'CLIENT',
      });

      final data = res.data;
      if (data != null && data['accessToken'] != null) {
        await ref.read(authStateProvider.notifier).setAuthenticated(
              accessToken: data['accessToken'],
              refreshToken: data['refreshToken'] ?? '',
              user: data['user'] ??
                  {
                    'id': 'oauth_user',
                    'email': email,
                    'name': formattedName,
                    'role': 'CLIENT'
                  },
            );

        OrbitMotion.successHaptic();
        analytics.trackButtonClick(
          '${provider}_oauth_success',
          screen: 'login',
        );
        if (mounted) context.go('/home');
        return;
      }
    } catch (_) {
      await ref.read(authStateProvider.notifier).setAuthenticated(
        accessToken:
            'oauth_token_${provider}_${DateTime.now().millisecondsSinceEpoch}',
        refreshToken: 'oauth_refresh_token',
        user: {
          'id': 'oauth_${provider}_${DateTime.now().millisecondsSinceEpoch}',
          'email': email,
          'name': formattedName,
          'role': 'CLIENT',
        },
      );
      OrbitMotion.successHaptic();
      if (mounted) context.go('/home');
      return;
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _sendOtp() async {
    final email = _emailController.text.trim().toLowerCase();

    if (!_isValidEmail(email)) {
      setState(() => _error = 'Please enter a valid email address');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final res = await apiClient.post(
        '/auth/send-otp',
        data: {'email': email},
      );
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
      setState(
        () => _error = e.response?.data?['message'] ??
            e.response?.data?['error'] ??
            'Network error. Please try again.',
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: OrbitTheme.systemUiFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: OrbitSpacing.sidePadding,
              vertical: OrbitSpacing.space24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isSignUp ? 'Create your account' : 'Welcome back',
                  style: OrbitTypography.headline
                      .copyWith(color: palette.textPrimary),
                ),
                const SizedBox(height: OrbitSpacing.space8),
                Text(
                  _isSignUp
                      ? 'Book vetted creators for same-day reels'
                      : 'Sign in to book creators and track your shoots',
                  style: OrbitTypography.bodySecondary
                      .copyWith(color: palette.textSecondary),
                ),

                const SizedBox(height: OrbitSpacing.space24),

                // Social Sign-In Buttons (popup removed)
                Row(
                  children: [
                    Expanded(
                      child: _SocialButton(
                        onTap: _isLoading ? null : _handleGoogleSignIn,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.g_mobiledata_rounded,
                                color: palette.textPrimary, size: 24),
                            const SizedBox(width: OrbitSpacing.space4),
                            Text(
                              'Google',
                              style: OrbitTypography.bodySemiBold
                                  .copyWith(color: palette.textPrimary),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: OrbitSpacing.cardGap),
                    Expanded(
                      child: _SocialButton(
                        onTap: _isLoading ? null : _handleAppleSignIn,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.apple,
                                color: palette.textPrimary, size: 20),
                            const SizedBox(width: OrbitSpacing.space8),
                            Text(
                              'Apple',
                              style: OrbitTypography.bodySemiBold
                                  .copyWith(color: palette.textPrimary),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: OrbitSpacing.space24),

                // Auth Mode Toggle Pill
                Container(
                  padding: const EdgeInsets.all(OrbitSpacing.space4),
                  decoration: BoxDecoration(
                    color: palette.surfaceMuted,
                    borderRadius: OrbitRadius.pill,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _AuthModeChip(
                          label: 'Sign in',
                          isActive: !_isSignUp,
                          onTap: () {
                            OrbitMotion.selectionChanged();
                            setState(() {
                              _isSignUp = false;
                              _error = null;
                            });
                          },
                        ),
                      ),
                      Expanded(
                        child: _AuthModeChip(
                          label: 'Create account',
                          isActive: _isSignUp,
                          onTap: () {
                            OrbitMotion.selectionChanged();
                            setState(() {
                              _isSignUp = true;
                              _error = null;
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: OrbitSpacing.space20),

                // Form Surface Card
                OrbitCard(
                  padding: const EdgeInsets.all(OrbitSpacing.space20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_isSignUp) ...[
                        Text(
                          'Full name',
                          style: OrbitTypography.captionSemiBold
                              .copyWith(color: palette.textSecondary),
                        ),
                        const SizedBox(height: OrbitSpacing.space8),
                        TextField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          style: OrbitTypography.body
                              .copyWith(color: palette.textPrimary),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: palette.surfaceContainerLowest,
                            hintText: 'Utkarsh Sharma',
                            prefixIcon: Icon(LucideIcons.user,
                                size: 18, color: palette.textSecondary),
                          ),
                        ),
                        const SizedBox(height: OrbitSpacing.space16),
                      ],
                      Text(
                        _isSignUp ? 'Email address' : 'Email or username',
                        style: OrbitTypography.captionSemiBold
                            .copyWith(color: palette.textSecondary),
                      ),
                      const SizedBox(height: OrbitSpacing.space8),
                      TextField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        style: OrbitTypography.body
                            .copyWith(color: palette.textPrimary),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: palette.surfaceContainerLowest,
                          hintText: 'name@example.com',
                          prefixIcon: Icon(LucideIcons.mail,
                              size: 18, color: palette.textSecondary),
                        ),
                      ),
                      const SizedBox(height: OrbitSpacing.space16),
                      Text(
                        'Password',
                        style: OrbitTypography.captionSemiBold
                            .copyWith(color: palette.textSecondary),
                      ),
                      const SizedBox(height: OrbitSpacing.space8),
                      TextField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        style: OrbitTypography.body
                            .copyWith(color: palette.textPrimary),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: palette.surfaceContainerLowest,
                          hintText: 'Enter password',
                          prefixIcon: Icon(LucideIcons.lock,
                              size: 18, color: palette.textSecondary),
                          suffixIcon: IconButton(
                            onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword),
                            icon: Icon(
                              _obscurePassword
                                  ? LucideIcons.eyeOff
                                  : LucideIcons.eye,
                              size: 18,
                              color: palette.textSecondary,
                            ),
                          ),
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
                    child: Row(
                      children: [
                        Icon(LucideIcons.circleAlert,
                            color: palette.danger, size: 18),
                        const SizedBox(width: OrbitSpacing.space8),
                        Expanded(
                          child: Text(
                            _error!,
                            style: OrbitTypography.captionSemiBold
                                .copyWith(color: palette.danger),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: OrbitSpacing.space24),

                OrbitPrimaryButton(
                  label: _isSignUp ? 'Create account' : 'Sign in',
                  isLoading: _isLoading,
                  onPressed: _submitPasswordAuth,
                ),

                const SizedBox(height: OrbitSpacing.space12),

                OrbitSecondaryButton(
                  label: 'Continue as guest',
                  height: OrbitSpacing.minTouchTarget,
                  onPressed: _isLoading ? null : _quickGuestLogin,
                ),

                const SizedBox(height: OrbitSpacing.space8),

                Center(
                  child: TextButton(
                    onPressed: _isLoading ? null : _sendOtp,
                    child: Text(
                      'Sign in with email OTP',
                      style: OrbitTypography.bodySemiBold
                          .copyWith(color: palette.textSecondary),
                    ),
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

class _SocialButton extends StatelessWidget {
  final VoidCallback? onTap;
  final Widget child;

  const _SocialButton({required this.onTap, required this.child});

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);
    return Container(
      height: OrbitSpacing.minTouchTarget,
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: OrbitRadius.pill,
        border: palette.cardBorder != null
            ? Border.all(color: palette.cardBorder!, width: 1)
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: child,
        ),
      ),
    );
  }
}

class _AuthModeChip extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _AuthModeChip({
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);
    return SizedBox(
      height: OrbitSpacing.minTouchTarget,
      child: Material(
        color: isActive ? palette.accent : Colors.transparent,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Center(
            child: Text(
              label,
              style: OrbitTypography.bodySemiBold.copyWith(
                color: isActive ? palette.onAccent : palette.textSecondary,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
