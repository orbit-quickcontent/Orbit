import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class PartnerAuthState {
  final bool isLoggedIn;
  final bool needsOnboarding;
  final String? partnerId;
  final String? userId;
  final String? name;
  final String? email;
  final String? accessToken;
  final bool isOnline;
  final bool isAvailable;

  const PartnerAuthState({
    this.isLoggedIn = false,
    this.needsOnboarding = false,
    this.partnerId,
    this.userId,
    this.name,
    this.email,
    this.accessToken,
    this.isOnline = false,
    this.isAvailable = false,
  });

  PartnerAuthState copyWith({
    bool? isLoggedIn,
    bool? needsOnboarding,
    String? partnerId,
    String? userId,
    String? name,
    String? email,
    String? accessToken,
    bool? isOnline,
    bool? isAvailable,
  }) => PartnerAuthState(
    isLoggedIn: isLoggedIn ?? this.isLoggedIn,
    needsOnboarding: needsOnboarding ?? this.needsOnboarding,
    partnerId: partnerId ?? this.partnerId,
    userId: userId ?? this.userId,
    name: name ?? this.name,
    email: email ?? this.email,
    accessToken: accessToken ?? this.accessToken,
    isOnline: isOnline ?? this.isOnline,
    isAvailable: isAvailable ?? this.isAvailable,
  );
}

class PartnerAuthNotifier extends StateNotifier<PartnerAuthState> {
  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
      resetOnError: true,
    ),
  );

  PartnerAuthNotifier() : super(const PartnerAuthState()) {
    _load();
  }

  Future<void> _load() async {
    try {
      final token = await _storage.read(key: 'orbit_partner_token');
      if (token == null) return;
      state = PartnerAuthState(
        isLoggedIn: true,
        accessToken: token,
        userId: await _storage.read(key: 'orbit_partner_user_id'),
        partnerId: await _storage.read(key: 'orbit_partner_id'),
        name: await _storage.read(key: 'orbit_partner_name'),
        email: await _storage.read(key: 'orbit_partner_email'),
        needsOnboarding: (await _storage.read(key: 'orbit_partner_onboarded')) != 'true',
      );
    } catch (_) {
      try {
        await _storage.deleteAll();
      } catch (_) {}
    }
  }

  Future<void> setAuthenticated({
    required String accessToken,
    required String refreshToken,
    required Map<String, dynamic> user,
    required Map<String, dynamic>? partner,
  }) async {
    final userId = user['id']?.toString() ?? '';
    final userName = user['name']?.toString() ?? '';
    final userEmail = user['email']?.toString() ?? '';
    final partnerId = partner?['id']?.toString();
    final needsOnboard = partner == null || partner['status'] != 'ACTIVE';

    await Future.wait([
      _storage.write(key: 'orbit_partner_token', value: accessToken),
      _storage.write(key: 'orbit_partner_refresh', value: refreshToken),
      _storage.write(key: 'orbit_partner_user_id', value: userId),
      _storage.write(key: 'orbit_partner_name', value: userName),
      _storage.write(key: 'orbit_partner_email', value: userEmail),
      if (partnerId != null && partnerId.isNotEmpty)
        _storage.write(key: 'orbit_partner_id', value: partnerId),
      _storage.write(
        key: 'orbit_partner_onboarded',
        value: needsOnboard ? 'false' : 'true',
      ),
    ]);

    state = PartnerAuthState(
      isLoggedIn: true,
      accessToken: accessToken,
      userId: userId,
      name: userName,
      email: userEmail,
      partnerId: partnerId,
      needsOnboarding: needsOnboard,
      isOnline: partner?['isOnline'] == true,
    );
  }

  Future<void> completedOnboarding() async {
    await _storage.write(key: 'orbit_partner_onboarded', value: 'true');
    state = state.copyWith(needsOnboarding: false);
  }

  Future<void> setOnlineStatus(bool isOnline) async {
    state = state.copyWith(isOnline: isOnline, isAvailable: isOnline);
  }

  Future<void> logout() async {
    await _storage.deleteAll();
    state = const PartnerAuthState();
  }

  Future<String?> getToken() => _storage.read(key: 'orbit_partner_token');
}

final partnerAuthProvider = StateNotifierProvider<PartnerAuthNotifier, PartnerAuthState>(
  (ref) => PartnerAuthNotifier(),
);
