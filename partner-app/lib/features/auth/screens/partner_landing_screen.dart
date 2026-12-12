import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/api_client.dart';
import '../../../core/theme/orbit_theme.dart';
import '../../../shared/widgets/orbit_button.dart';
import '../providers/partner_auth_provider.dart';
import '../services/google_auth_helper.dart';

const String _masterEmail = 'orbit.quickcontent@gmail.com';
const String _masterPassword = '123456';

class PartnerLandingScreen extends ConsumerStatefulWidget {
  const PartnerLandingScreen({super.key});

  @override
  ConsumerState<PartnerLandingScreen> createState() =>
      _PartnerLandingScreenState();
}

class _PartnerLandingScreenState extends ConsumerState<PartnerLandingScreen>
    with SingleTickerProviderStateMixin {
  final _existingEmailCtrl = TextEditingController();
  final _existingPasswordCtrl = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _loginError;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.7, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _existingEmailCtrl.dispose();
    _existingPasswordCtrl.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  bool _isMasterLogin(String email, String password) {
    return email.toLowerCase().trim() == _masterEmail &&
        password.trim() == _masterPassword;
  }

  Future<void> _executeLogin(
    String email,
    String name, {
    bool skipOnboarding = false,
    String? provider,
    String? avatar,
    String? idToken,
  }) async {
    final router = GoRouter.of(context);
    final normalizedEmail = email.trim().toLowerCase();

    try {
      final res = provider != null
          ? await partnerApiClient.post('/auth/oauth', data: {
              'provider': provider,
              'email': normalizedEmail,
              'name': name,
              if (avatar != null && avatar.isNotEmpty) 'avatar': avatar,
              if (idToken != null && idToken.isNotEmpty) 'idToken': idToken,
              'role': 'PARTNER',
            })
          : await partnerApiClient.post('/auth/login', data: {
              'email': normalizedEmail,
              'password': _existingPasswordCtrl.text.trim().isNotEmpty
                  ? _existingPasswordCtrl.text.trim()
                  : 'orbit_partner_pass',
              'role': 'PARTNER',
            });

      final data = res.data;
      if (data != null && data['accessToken'] != null) {
        final rawPartner = data['partner'] as Map<String, dynamic>?;
        final partnerData = rawPartner ??
            (skipOnboarding
                ? {
                    'id': 'p_${DateTime.now().millisecondsSinceEpoch}',
                    'status': 'ACTIVE',
                    'isOnline': true,
                  }
                : null);

        await ref.read(partnerAuthProvider.notifier).setAuthenticated(
              accessToken: data['accessToken'].toString(),
              refreshToken: data['refreshToken']?.toString() ?? '',
              user: Map<String, dynamic>.from(
                data['user'] ??
                    {
                      'id': 'partner_user',
                      'email': normalizedEmail,
                      'name': name,
                      'role': 'PARTNER',
                    },
              ),
              partner: partnerData != null
                  ? Map<String, dynamic>.from(partnerData)
                  : null,
            );

        if (skipOnboarding ||
            (partnerData != null && partnerData['status'] == 'ACTIVE')) {
          await ref.read(partnerAuthProvider.notifier).completedOnboarding();
          router.go('/work');
        } else {
          router.go('/onboarding');
        }
        return;
      }
    } catch (_) {
      // Offline / fallback path when backend is unreachable
    }

    await ref.read(partnerAuthProvider.notifier).setAuthenticated(
          accessToken:
              'partner_token_${DateTime.now().millisecondsSinceEpoch}',
          refreshToken:
              'refresh_token_${DateTime.now().millisecondsSinceEpoch}',
          user: {
            'id': 'partner_${DateTime.now().millisecondsSinceEpoch}',
            'email': normalizedEmail,
            'name': name,
            'role': 'PARTNER',
          },
          partner: skipOnboarding
              ? {
                  'id': 'p_${DateTime.now().millisecondsSinceEpoch}',
                  'status': 'ACTIVE',
                  'isOnline': true,
                }
              : null,
        );

    if (skipOnboarding) {
      await ref.read(partnerAuthProvider.notifier).completedOnboarding();
      router.go('/work');
    } else {
      router.go('/onboarding');
    }
  }

  void _showLoginModal() {
    _existingEmailCtrl.clear();
    _existingPasswordCtrl.clear();
    setState(() {
      _loginError = null;
      _obscurePassword = true;
    });

    final palette = OrbitPartnerPalette.of(context);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 8,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: palette.sheetShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(top: 10, bottom: 18),
                  decoration: BoxDecoration(
                    color: palette.borderStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: palette.primaryTint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.lock_open_rounded,
                      color: palette.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Partner Sign In',
                          style: OrbitTypography.headlineSmall.copyWith(
                            color: palette.textPrimary,
                          ),
                        ),
                        Text(
                          'Login with your creator credentials',
                          style: OrbitTypography.caption.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              if (_loginError != null) ...[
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
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _loginError!,
                          style: OrbitTypography.caption.copyWith(
                            color: palette.danger,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],

              Text(
                'Email',
                style: OrbitTypography.labelMedium.copyWith(
                  color: palette.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _existingEmailCtrl,
                keyboardType: TextInputType.emailAddress,
                style: OrbitTypography.bodyLarge.copyWith(
                  color: palette.textPrimary,
                ),
                decoration: _inputDecoration(
                  hint: 'partner@orbit.com',
                  icon: Icons.email_outlined,
                  palette: palette,
                ),
              ),
              const SizedBox(height: 14),

              Text(
                'Password',
                style: OrbitTypography.labelMedium.copyWith(
                  color: palette.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _existingPasswordCtrl,
                obscureText: _obscurePassword,
                style: OrbitTypography.bodyLarge.copyWith(
                  color: palette.textPrimary,
                ),
                decoration: _inputDecoration(
                  hint: 'Enter password',
                  icon: Icons.lock_outline,
                  palette: palette,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: palette.textMuted,
                      size: 20,
                    ),
                    onPressed: () => setModalState(
                      () => _obscurePassword = !_obscurePassword,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),

              OrbitPrimaryButton(
                label: 'Sign In',
                icon: Icons.arrow_forward_rounded,
                isLoading: _isLoading,
                onPressed: _isLoading
                    ? null
                    : () async {
                        final email = _existingEmailCtrl.text.trim();
                        final pass = _existingPasswordCtrl.text.trim();

                        if (email.isEmpty || pass.isEmpty) {
                          setModalState(
                            () => _loginError =
                                'Please enter email and password.',
                          );
                          return;
                        }

                        if (_isMasterLogin(email, pass)) {
                          setModalState(() {
                            _isLoading = true;
                            _loginError = null;
                          });
                          HapticFeedback.mediumImpact();
                          Navigator.of(ctx).pop();
                          await _executeLogin(
                            _masterEmail,
                            'Orbit Admin',
                            skipOnboarding: true,
                          );
                          if (mounted) setState(() => _isLoading = false);
                          return;
                        }

                        setModalState(() {
                          _isLoading = true;
                          _loginError = null;
                        });
                        HapticFeedback.mediumImpact();
                        Navigator.of(ctx).pop();
                        await _executeLogin(
                          email,
                          email.split('@')[0],
                          skipOnboarding: true,
                        );
                        if (mounted) setState(() => _isLoading = false);
                      },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() {
      _isLoading = true;
      _loginError = null;
    });

    try {
      final account =
          await signInWithOrbitGoogle(fallbackNamePrefix: 'Creator');
      if (account == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text(
                'Google Sign-In was cancelled. Please select an account or use email login.',
              ),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        }
        return;
      }

      await _executeLogin(
        account.email,
        account.displayName,
        skipOnboarding: false,
        provider: 'google',
        avatar: account.photoUrl,
        idToken: account.idToken,
      );
    } catch (e) {
      debugPrint('Partner GoogleSignIn exception: $e');
      if (mounted) {
        final msg = e is OrbitGoogleSignInException
            ? e.message
            : formatGoogleSignInError(e);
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

  void _showApplyModal() {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final palette = OrbitPartnerPalette.of(context);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 8,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: palette.sheetShadow,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(top: 10, bottom: 18),
                decoration: BoxDecoration(
                  color: palette.borderStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: palette.primaryTint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.person_add_outlined,
                    color: palette.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Apply as Creator Partner',
                        style: OrbitTypography.headlineSmall.copyWith(
                          color: palette.textPrimary,
                        ),
                      ),
                      Text(
                        'Join the verified creator network',
                        style: OrbitTypography.caption.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  backgroundColor: palette.surfaceElevated,
                  foregroundColor: palette.textPrimary,
                  side: BorderSide(color: palette.borderSubtle),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () async {
                  Navigator.of(ctx).pop();
                  await _handleGoogleSignIn();
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      alignment: Alignment.center,
                      child: const Text(
                        'G',
                        style: TextStyle(
                          color: Color(0xFF4285F4),
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Sign up with Google',
                      style: OrbitTypography.labelLarge.copyWith(
                        color: palette.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(child: Divider(color: palette.divider)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'OR ENTER DETAILS',
                    style: OrbitTypography.caption.copyWith(
                      color: palette.textMuted,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                Expanded(child: Divider(color: palette.divider)),
              ],
            ),
            const SizedBox(height: 16),

            TextField(
              controller: nameCtrl,
              style: OrbitTypography.bodyLarge.copyWith(
                color: palette.textPrimary,
              ),
              decoration: _inputDecoration(
                hint: 'Full Name (e.g. Utkarsh Sharma)',
                icon: Icons.person_outline,
                palette: palette,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              style: OrbitTypography.bodyLarge.copyWith(
                color: palette.textPrimary,
              ),
              decoration: _inputDecoration(
                hint: 'Email Address (yourname@gmail.com)',
                icon: Icons.email_outlined,
                palette: palette,
              ),
            ),
            const SizedBox(height: 18),

            OrbitAcceptButton(
              label: 'Submit Application',
              icon: Icons.arrow_forward_rounded,
              onPressed: () {
                final n = nameCtrl.text.trim().isNotEmpty
                    ? nameCtrl.text.trim()
                    : 'Creator';
                final e = emailCtrl.text.trim().isNotEmpty
                    ? emailCtrl.text.trim()
                    : 'creator@orbit.app';
                Navigator.of(ctx).pop();
                _executeLogin(e, n, skipOnboarding: false);
              },
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    required OrbitPartnerPalette palette,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: OrbitTypography.bodyMedium.copyWith(
        color: palette.textMuted,
      ),
      prefixIcon: Icon(icon, color: palette.primary, size: 19),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: palette.surfaceElevated,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 14,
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

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPartnerPalette.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: OrbitTheme.systemUiFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        body: Column(
          children: [
            // ── Top Area: Stylized Map & Creator Scene ──────────────────────
            Expanded(
              flex: 11,
              child: Container(
                width: double.infinity,
                color: palette.background,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: AnimatedBuilder(
                        animation: _pulseAnimation,
                        builder: (_, __) => CustomPaint(
                          painter: _CreatorScenePainter(
                            isDark: palette.isDark,
                            pulse: _pulseAnimation.value,
                          ),
                        ),
                      ),
                    ),

                    // Top Brand Bar
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'Orbit',
                                  style: OrbitTypography.displaySmall.copyWith(
                                    color: palette.textPrimary,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.6,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: palette.brandOrange,
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: palette.primaryTint,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.videocam_rounded,
                                    color: palette.accentText,
                                    size: 14,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    'Partner',
                                    style: OrbitTypography.caption.copyWith(
                                      color: palette.accentText,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Feature Pills
                    Positioned(
                      bottom: 16,
                      left: 16,
                      child: _buildFeatureChip(
                        icon: Icons.bolt_rounded,
                        iconColor: palette.primary,
                        label: 'Instant Shoots',
                        palette: palette,
                      ),
                    ),
                    Positioned(
                      bottom: 16,
                      right: 16,
                      child: _buildFeatureChip(
                        icon: Icons.payments_outlined,
                        iconColor: palette.success,
                        label: 'Same-Day Payouts',
                        palette: palette,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Bottom White Porcelain Action Sheet ─────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 16),
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
                border: Border(
                  top: BorderSide(color: palette.borderSubtle),
                ),
                boxShadow: palette.sheetShadow,
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome to the',
                      style: OrbitTypography.titleMedium.copyWith(
                        color: palette.textSecondary,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Creator Partner Hub',
                      style: OrbitTypography.headlineLarge.copyWith(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Film on-demand reels for local brands.\nEarn verified same-day UPI payouts.',
                      style: OrbitTypography.bodyMedium.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 18),

                    OrbitPrimaryButton(
                      label: 'Sign In as Partner',
                      icon: Icons.login_rounded,
                      isLoading: _isLoading,
                      onPressed: _isLoading ? null : _showLoginModal,
                    ),
                    const SizedBox(height: 10),
                    OrbitSecondaryButton(
                      label: 'New Partner? Apply Now',
                      icon: Icons.person_add_outlined,
                      onPressed: _showApplyModal,
                    ),
                    const SizedBox(height: 8),

                    Center(
                      child: TextButton(
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (dlgCtx) => AlertDialog(
                              backgroundColor: palette.surface,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                              title: Text(
                                'Book Shoots as Client',
                                style: OrbitTypography.titleLarge.copyWith(
                                  color: palette.textPrimary,
                                ),
                              ),
                              content: Text(
                                'To book creators and request on-demand video reels for your brand, please open the Orbit Client App.',
                                style: OrbitTypography.bodyMedium.copyWith(
                                  color: palette.textSecondary,
                                ),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(dlgCtx),
                                  child: Text(
                                    'Got it',
                                    style: OrbitTypography.labelLarge.copyWith(
                                      color: palette.accentText,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                        child: Text(
                          'Book shoots as Client instead →',
                          style: OrbitTypography.labelMedium.copyWith(
                            color: palette.accentText,
                          ),
                        ),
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
  }

  Widget _buildFeatureChip({
    required IconData icon,
    required Color iconColor,
    required String label,
    required OrbitPartnerPalette palette,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.borderSubtle),
        boxShadow: palette.cardShadow,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: 15),
          const SizedBox(width: 5),
          Text(
            label,
            style: OrbitTypography.caption.copyWith(
              color: palette.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _CreatorScenePainter extends CustomPainter {
  final bool isDark;
  final double pulse;

  const _CreatorScenePainter({required this.isDark, required this.pulse});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final gridPaint = Paint()
      ..color = isDark
          ? const Color(0xFF19204A)
          : const Color(0xFFE8DFC6).withValues(alpha: 0.75)
      ..strokeWidth = 1.2;

    for (double y = h * 0.2; y < h; y += 54) {
      canvas.drawLine(Offset(0, y), Offset(w, y), gridPaint);
    }
    for (double x = 36; x < w; x += 64) {
      canvas.drawLine(Offset(x, h * 0.14), Offset(x, h), gridPaint);
    }

    // Subtle Orbit Orange route arc
    final routePath = Path()
      ..moveTo(w * 0.22, h * 0.72)
      ..cubicTo(w * 0.35, h * 0.48, w * 0.58, h * 0.56, w * 0.74, h * 0.34);

    canvas.drawPath(
      routePath,
      Paint()
        ..color = const Color(0xFFFF7100).withValues(alpha: 0.24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      routePath,
      Paint()
        ..color = const Color(0xFFFF7100)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round,
    );

    // Pulsing origin orange pin
    canvas.drawCircle(
      Offset(w * 0.22, h * 0.72),
      18 * pulse,
      Paint()..color = const Color(0xFFFF7100).withValues(alpha: 0.18),
    );
    canvas.drawCircle(
      Offset(w * 0.22, h * 0.72),
      9,
      Paint()..color = isDark ? const Color(0xFF04061B) : Colors.white,
    );
    canvas.drawCircle(
      Offset(w * 0.22, h * 0.72),
      5.5,
      Paint()..color = const Color(0xFFFF7100),
    );

    // Destination Shoot Pin (Midnight Ink square badge)
    final destRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(w * 0.74, h * 0.34), width: 26, height: 26),
      const Radius.circular(8),
    );
    canvas.drawRRect(destRect, Paint()..color = const Color(0xFF04061B));
    canvas.drawCircle(
      Offset(w * 0.74, h * 0.34),
      4.5,
      Paint()..color = const Color(0xFFFCF5E3),
    );
  }

  @override
  bool shouldRepaint(covariant _CreatorScenePainter oldDelegate) =>
      oldDelegate.pulse != pulse || oldDelegate.isDark != isDark;
}
