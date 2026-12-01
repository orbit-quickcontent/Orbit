import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/api_client.dart';

class PersonalInfoScreen extends StatefulWidget {
  const PersonalInfoScreen({super.key});

  @override
  State<PersonalInfoScreen> createState() => _PersonalInfoScreenState();
}

class _PersonalInfoScreenState extends State<PersonalInfoScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();

  bool _isLoading = false;
  String? _error;
  int _selectedPersonaIndex = 0;
  bool _isAvatarMode = true;

  final List<Map<String, dynamic>> _personas = const [
    {'name': 'Creator', 'icon': Icons.movie_creation_outlined, 'color': Color(0xFFFF7100)},
    {'name': 'Professional', 'icon': Icons.business_center_outlined, 'color': Color(0xFFC9C2B2)},
    {'name': 'Artist', 'icon': Icons.palette_outlined, 'color': Color(0xFFC9C2B2)},
    {'name': 'Explorer', 'icon': Icons.explore_outlined, 'color': Color(0xFFC9C2B2)},
    {'name': 'Visionary', 'icon': Icons.auto_awesome_outlined, 'color': Color(0xFFC9C2B2)},
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _submitInfo() async {
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final address = _addressController.text.trim();

    if (name.isEmpty) {
      setState(() => _error = 'Please enter your full name');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      await apiClient.put('/users/me', data: {
        'name': name,
        'phone': phone,
        'address': address,
        'persona': _personas[_selectedPersonaIndex]['name'],
      });
      if (mounted) {
        context.go('/home');
      }
    } catch (_) {
      if (mounted) {
        context.go('/home');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedPersona = _personas[_selectedPersonaIndex];

    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Complete Your Profile', style: TextStyle(color: Color(0xFFFCF5E3), fontSize: 16)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),

              // Title Section
              const Text(
                'Tell us about yourself',
                style: TextStyle(
                  color: Color(0xFFFCF5E3),
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Customize your Orbit experience for faster matchmaking',
                style: TextStyle(
                  color: Color(0xFFC9C2B2),
                  fontSize: 13,
                ),
              ),

              const SizedBox(height: 24),

              // Avatar / Photo Selection
              Center(
                child: Column(
                  children: [
                    Stack(
                      children: [
                        Container(
                          width: 88,
                          height: 88,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFF7100), Color(0xFFFF9238)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFFF7100).withValues(alpha: 0.35),
                                blurRadius: 16,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: Center(
                            child: Icon(
                              _isAvatarMode ? selectedPersona['icon'] as IconData : Icons.camera_alt,
                              size: 40,
                              color: const Color(0xFFFCF5E3),
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Color(0xFFFF7100),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.edit, size: 14, color: Color(0xFF04061B)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF04061B),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFF023341)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GestureDetector(
                            onTap: () => setState(() => _isAvatarMode = true),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                              decoration: BoxDecoration(
                                color: _isAvatarMode ? const Color(0xFF023341) : Colors.transparent,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Row(
                                children: [
                                  Icon(Icons.face, size: 14, color: Color(0xFFFCF5E3)),
                                  SizedBox(width: 4),
                                  Text('Avatar', style: TextStyle(color: Color(0xFFFCF5E3), fontSize: 11, fontWeight: FontWeight.w600)),
                                ],
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => setState(() => _isAvatarMode = false),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                              decoration: BoxDecoration(
                                color: !_isAvatarMode ? const Color(0xFF023341) : Colors.transparent,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Row(
                                children: [
                                  Icon(Icons.photo_camera_outlined, size: 14, color: Color(0xFFC9C2B2)),
                                  SizedBox(width: 4),
                                  Text('Photo', style: TextStyle(color: Color(0xFFC9C2B2), fontSize: 11, fontWeight: FontWeight.w600)),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(_personas.length, (index) {
                          final p = _personas[index];
                          final isSelected = index == _selectedPersonaIndex;
                          return GestureDetector(
                            onTap: () => setState(() => _selectedPersonaIndex = index),
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(
                                color: isSelected ? const Color(0xFF023341) : const Color(0xFF04061B),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isSelected ? const Color(0xFFFF7100) : const Color(0xFF0B2A38),
                                  width: isSelected ? 1.5 : 1,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: isSelected ? const Color(0xFFFF7100).withValues(alpha: 0.18) : const Color(0xFF023341),
                                    ),
                                    child: Icon(
                                      p['icon'] as IconData,
                                      size: 18,
                                      color: isSelected ? const Color(0xFFFF7100) : const Color(0xFFC9C2B2),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    p['name'] as String,
                                    style: TextStyle(
                                      color: isSelected ? const Color(0xFFFCF5E3) : const Color(0xFF8C877B),
                                      fontSize: 10,
                                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // ── Form Fields Card ───────────────────────────────────────────
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFF04061B),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: const Color(0xFF023341)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Full Name
                    const Text(
                      'FULL NAME *',
                      style: TextStyle(color: Color(0xFFFF7100), fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1.5),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _nameController,
                      style: const TextStyle(color: Color(0xFFFCF5E3), fontSize: 14),
                      decoration: InputDecoration(
                        hintText: 'Enter your name',
                        hintStyle: const TextStyle(color: Color(0xFF8C877B), fontSize: 14),
                        filled: true,
                        fillColor: const Color(0xFF023341),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF0B2A38))),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF0B2A38))),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFFF7100))),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Phone
                    const Text(
                      'PHONE',
                      style: TextStyle(color: Color(0xFFFF7100), fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1.5),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF023341),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF0B2A38)),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        children: [
                          const Text('+91', style: TextStyle(color: Color(0xFFC9C2B2), fontWeight: FontWeight.w600, fontSize: 14)),
                          Container(margin: const EdgeInsets.symmetric(horizontal: 10), height: 20, width: 1, color: const Color(0xFF0E4B5E)),
                          Expanded(
                            child: TextField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              style: const TextStyle(color: Color(0xFFFCF5E3), fontSize: 14),
                              decoration: const InputDecoration(
                                hintText: '10-digit mobile number',
                                hintStyle: TextStyle(color: Color(0xFF8C877B), fontSize: 14),
                                border: InputBorder.none,
                                isDense: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('India mobile numbers only', style: TextStyle(color: Color(0xFF8C877B), fontSize: 10)),
                        Text('0/10', style: TextStyle(color: Color(0xFF8C877B), fontSize: 10)),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Address
                    const Text(
                      'ADDRESS',
                      style: TextStyle(color: Color(0xFFFF7100), fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1.5),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _addressController,
                      style: const TextStyle(color: Color(0xFFFCF5E3), fontSize: 14),
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: 'Enter your address',
                        hintStyle: const TextStyle(color: Color(0xFF8C877B), fontSize: 14),
                        filled: true,
                        fillColor: const Color(0xFF023341),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF0B2A38))),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF0B2A38))),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFFF7100))),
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
                    color: const Color(0xFF93000A).withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFFB4AB)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Color(0xFFFFB4AB), size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _error!,
                          style: const TextStyle(color: Color(0xFFFFB4AB), fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 20),

              // ── Save Action Button ─────────────────────────────────────
              GestureDetector(
                onTap: _isLoading ? null : _submitInfo,
                child: Container(
                  width: double.infinity,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFF7100), Color(0xFFFF9238)],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFF7100).withValues(alpha: 0.3),
                        blurRadius: 20,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: Center(
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(color: Color(0xFFFCF5E3), strokeWidth: 2),
                          )
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Save & Continue',
                                style: TextStyle(color: Color(0xFFFCF5E3), fontWeight: FontWeight.w700, fontSize: 14),
                              ),
                              SizedBox(width: 6),
                              Icon(Icons.arrow_forward, color: Colors.white, size: 16),
                            ],
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
