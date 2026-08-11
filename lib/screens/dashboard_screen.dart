// lib/screens/dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../services/auth_service.dart';
import '../services/firebase_service.dart';
import '../models/user_model.dart';
import 'nurse/nurse_questions_page.dart';
import 'nurse/add_facility_page.dart';
import 'nurse/analytics_screen.dart';
import 'patient/patient_dashboard.dart'
    show MWColors, poppins, ConnectivityBanner;

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;

  final List<Widget> _pages = [
    const NurseQuestionsPage(),
    const NurseFacilitiesPage(),
    const AnalyticsScreen(),
    const ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MWColors.bgDeep,
      body: Stack(
        children: [
          Positioned(
            top: -120,
            left: -80,
            child: Container(
              width: 400,
              height: 400,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  const Color(0xFF00A0BE).withValues(alpha: 0.12),
                  Colors.transparent,
                ]),
              ),
            ),
          ),
          Column(
            children: [
              const ConnectivityBanner(),
              Expanded(child: _pages[_selectedIndex]),
            ],
          ),
        ],
      ),
      bottomNavigationBar: _BottomNav(
        selectedIndex: _selectedIndex,
        onTap: (i) => setState(() => _selectedIndex = i),
      ),
    );
  }
}

// ── Bottom navigation bar ─────────────────────────────────────────────────────
class _BottomNav extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTap;
  const _BottomNav({required this.selectedIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.chat_rounded, Icons.chat_outlined, 'Questions'),
      (
        Icons.local_hospital_rounded,
        Icons.local_hospital_outlined,
        'Facilities'
      ),
      (Icons.bar_chart_rounded, Icons.bar_chart_outlined, 'Analytics'),
      (Icons.person_rounded, Icons.person_outline_rounded, 'Profile'),
    ];

    return Container(
      decoration: BoxDecoration(
        color: MWColors.bgDeep.withValues(alpha: 0.95),
        border: const Border(
          top: BorderSide(color: MWColors.border, width: 0.8),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          child: Container(
            height: 62,
            decoration: BoxDecoration(
              color: MWColors.bgCard,
              borderRadius: BorderRadius.circular(50),
              border: Border.all(color: MWColors.border),
            ),
            padding: const EdgeInsets.all(5),
            child: Row(
              children: List.generate(items.length, (i) {
                final active = i == selectedIndex;
                final (activeIcon, icon, label) = items[i];
                return Expanded(
                  child: GestureDetector(
                    onTap: () => onTap(i),
                    behavior: HitTestBehavior.opaque,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeInOut,
                      decoration: active
                          ? BoxDecoration(
                              color: MWColors.cyanDim,
                              borderRadius: BorderRadius.circular(44),
                              border: Border.all(color: MWColors.borderCyan),
                            )
                          : BoxDecoration(
                              borderRadius: BorderRadius.circular(44),
                            ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            child: Icon(
                              active ? activeIcon : icon,
                              key: ValueKey(active),
                              color: active ? MWColors.cyan : MWColors.muted,
                              size: 22,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            label,
                            style: poppins(
                              size: 10,
                              weight:
                                  active ? FontWeight.w600 : FontWeight.w400,
                              color:
                                  active ? MWColors.cyanText : MWColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Nurse Facilities Page ─────────────────────────────────────────────────────
class NurseFacilitiesPage extends StatelessWidget {
  const NurseFacilitiesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final nurseId = FirebaseAuth.instance.currentUser?.uid ?? '';
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text('Facilities',
            style: poppins(size: 20, weight: FontWeight.w700)),
        foregroundColor: Colors.white,
        actions: [
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => AddFacilityPage(nurseId: nurseId)),
            ),
            child: Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: MWColors.bgCard,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: MWColors.border),
              ),
              child:
                  const Icon(Icons.add_rounded, color: MWColors.cyan, size: 20),
            ),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseService.facilities
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
                child: CircularProgressIndicator(color: MWColors.cyan));
          }
          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.local_hospital_outlined,
                      size: 56, color: MWColors.muted2),
                  const SizedBox(height: 12),
                  Text('No facilities yet.\nTap + to add one.',
                      textAlign: TextAlign.center,
                      style: poppins(size: 14, color: MWColors.muted)),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            itemCount: docs.length,
            itemBuilder: (context, i) {
              final d = docs[i].data() as Map<String, dynamic>;
              return _FacilityTile(
                  data: d, docId: docs[i].id, nurseId: nurseId, index: i);
            },
          );
        },
      ),
    );
  }
}

class _FacilityTile extends StatelessWidget {
  final Map<String, dynamic> data;
  final String docId;
  final String nurseId;
  final int index;
  const _FacilityTile({
    required this.data,
    required this.docId,
    required this.nurseId,
    required this.index,
  });

  Color get _typeColor {
    switch (data['type'] ?? '') {
      case 'pharmacy':
        return MWColors.green;
      case 'chps':
        return MWColors.amber;
      case 'lab':
        return MWColors.purple;
      default:
        return MWColors.cyan;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isOwn = (data['addedByNurseId'] ?? '') == nurseId;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: MWColors.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MWColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _typeColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child:
                Icon(Icons.local_hospital_rounded, color: _typeColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(data['name'] ?? '',
                    style: poppins(size: 14, weight: FontWeight.w600)),
                Text('${data['region'] ?? ''} · ${data['type'] ?? ''}',
                    style: poppins(size: 11, color: _typeColor)),
                const SizedBox(height: 4),
                Text(data['location'] ?? '',
                    style: poppins(size: 12, color: MWColors.muted),
                    maxLines: 2),
                Text(data['hours'] ?? '',
                    style: poppins(size: 11, color: MWColors.muted)),
              ],
            ),
          ),
          if (isOwn)
            GestureDetector(
              onTap: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    backgroundColor: MWColors.bgCard,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18)),
                    title: Text('Delete?',
                        style: poppins(size: 16, weight: FontWeight.w700)),
                    content: Text('Remove this facility?',
                        style: poppins(size: 13, color: MWColors.muted)),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: Text('Cancel',
                              style: poppins(color: MWColors.muted))),
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: Text('Delete',
                              style: poppins(
                                  color: MWColors.red,
                                  weight: FontWeight.w700))),
                    ],
                  ),
                );
                if (confirm == true) {
                  await FirebaseService.facilities.doc(docId).delete();
                }
              },
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: MWColors.redDim,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.delete_outline_rounded,
                    color: MWColors.red, size: 15),
              ),
            ),
        ],
      ),
    ).animate().fadeIn(delay: (50 * index).ms);
  }
}

// ── Nurse Profile Page ────────────────────────────────────────────────────────
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  NurseModel? _nurse;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final authService = Provider.of<AuthService>(context, listen: false);
    final nurse =
        authService.currentNurse ?? await authService.getCurrentUserData();
    if (mounted) {
      setState(() {
        _nurse = nurse;
        _isLoading = false;
      });
    }
  }

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: MWColors.bgCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title:
            Text('Log out?', style: poppins(size: 17, weight: FontWeight.w700)),
        content: Text('You will be returned to the login screen.',
            style: poppins(size: 13, color: MWColors.muted)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child:
                Text('Cancel', style: poppins(size: 13, color: MWColors.muted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Log out',
                style: poppins(
                    size: 13, weight: FontWeight.w600, color: MWColors.red)),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      final authService = Provider.of<AuthService>(context, listen: false);
      await authService.logout();
      if (context.mounted) {
        Navigator.of(context)
            .pushNamedAndRemoveUntil('/login', (route) => false);
      }
    }
  }

  void _showTerms(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _NurseTermsSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final nurse = _nurse ?? authService.currentNurse;
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text('Profile',
            style: poppins(size: 20, weight: FontWeight.w700)),
        foregroundColor: Colors.white,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: MWColors.muted),
            onPressed: _load,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: MWColors.cyan))
          : nurse == null
              ? Center(
                  child: Text('Could not load profile.',
                      style: poppins(color: MWColors.muted)))
              : Stack(
                  children: [
                    // ── Ambient glow behind the hero ──────────────────
                    Positioned(
                      top: -60,
                      right: -60,
                      child: Container(
                        width: 260,
                        height: 260,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(colors: [
                            MWColors.cyan.withValues(alpha: 0.16),
                            Colors.transparent,
                          ]),
                        ),
                      ),
                    ),
                    SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                          16, MediaQuery.of(context).padding.top + 78, 16, 32),
                      child: Column(
                        children: [
                          // ── Hero card ──────────────────────────────
                          Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.topCenter,
                            children: [
                              Container(
                                width: double.infinity,
                                margin: const EdgeInsets.only(top: 44),
                                padding:
                                    const EdgeInsets.fromLTRB(20, 54, 20, 24),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(28),
                                  border: Border.all(
                                      color: MWColors.borderCyan, width: 1),
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFF061A33),
                                      Color(0xFF0D3958),
                                      Color(0xFF082A48),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          MWColors.cyan.withValues(alpha: 0.14),
                                      blurRadius: 32,
                                      offset: const Offset(0, 16),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  children: [
                                    Text(nurse.fullName,
                                        textAlign: TextAlign.center,
                                        style: poppins(
                                            size: 21,
                                            weight: FontWeight.w700)),
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: MWColors.cyanDim,
                                        borderRadius:
                                            BorderRadius.circular(20),
                                        border: Border.all(
                                            color: MWColors.borderCyan,
                                            width: 0.8),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.verified_rounded,
                                              size: 12,
                                              color: MWColors.cyanText),
                                          const SizedBox(width: 5),
                                          Text('REGISTERED NURSE',
                                              style: poppins(
                                                  size: 9.5,
                                                  weight: FontWeight.w600,
                                                  color: MWColors.cyanText,
                                                  spacing: 1.1)),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 22),
                                    StreamBuilder<QuerySnapshot>(
                                      stream: FirebaseService.questions
                                          .where('assignedNurseId',
                                              isEqualTo: uid)
                                          .where('status',
                                              isEqualTo: 'answered')
                                          .snapshots(),
                                      builder: (context, snap) {
                                        final count =
                                            snap.data?.docs.length ?? 0;
                                        return Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 16),
                                          decoration: BoxDecoration(
                                            color: Colors.white
                                                .withValues(alpha: 0.05),
                                            borderRadius:
                                                BorderRadius.circular(16),
                                            border: Border.all(
                                                color: Colors.white
                                                    .withValues(alpha: 0.09)),
                                          ),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Text('$count',
                                                  style: poppins(
                                                      size: 30,
                                                      weight: FontWeight.w700,
                                                      color:
                                                          MWColors.cyanText)),
                                              const SizedBox(width: 12),
                                              Text('Questions\nAnswered',
                                                  style: poppins(
                                                      size: 11.5,
                                                      color: MWColors.muted,
                                                      height: 1.35)),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              // ── Avatar overlapping the hero's top edge
                              Container(
                                width: 88,
                                height: 88,
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: const LinearGradient(
                                    colors: [
                                      MWColors.cyan,
                                      Color(0xFF6FE3FF),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          MWColors.cyan.withValues(alpha: 0.4),
                                      blurRadius: 24,
                                      offset: const Offset(0, 10),
                                    ),
                                  ],
                                ),
                                child: Container(
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: MWColors.bgDeep,
                                  ),
                                  alignment: Alignment.center,
                                  child: const Icon(
                                      Icons.medical_services_rounded,
                                      size: 36,
                                      color: MWColors.cyan),
                                ),
                              ),
                            ],
                          )
                              .animate()
                              .fadeIn(duration: 420.ms)
                              .slideY(begin: -0.06, curve: Curves.easeOutCubic),

                          const SizedBox(height: 18),

                          // ── Info card ──────────────────────────────
                          Container(
                            decoration: BoxDecoration(
                              color: MWColors.bgCard,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(color: MWColors.border),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.18),
                                  blurRadius: 18,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Column(children: [
                              _InfoRow(
                                label: 'Email',
                                value: nurse.email,
                                icon: Icons.email_rounded,
                                iconBg: MWColors.cyanDim,
                                iconColor: MWColors.cyan,
                              ),
                              _InfoRow(
                                label: 'Phone',
                                value: nurse.phoneNumber,
                                icon: Icons.phone_rounded,
                                iconBg: MWColors.blueDim,
                                iconColor: MWColors.blue,
                              ),
                              _InfoRow(
                                label: 'License Number',
                                value: nurse.licenseNumber.isEmpty
                                    ? 'Not set'
                                    : nurse.licenseNumber,
                                icon: Icons.badge_rounded,
                                iconBg: MWColors.greenDim,
                                iconColor: MWColors.green,
                              ),
                              _InfoRow(
                                label: 'Ghana Card',
                                value: nurse.ghanaCardNumber.isEmpty
                                    ? 'Not set'
                                    : nurse.ghanaCardNumber,
                                icon: Icons.credit_card_rounded,
                                iconBg: MWColors.amberDim,
                                iconColor: MWColors.amber,
                                isLast: true,
                              ),
                            ]),
                          ).animate().fadeIn(delay: 120.ms).slideY(
                              begin: 0.04, curve: Curves.easeOutCubic),

                          const SizedBox(height: 16),

                          // ── Actions card ─────────────────────────────
                          Container(
                            decoration: BoxDecoration(
                              color: MWColors.bgCard,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: MWColors.border),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.14),
                                  blurRadius: 14,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: () => _showTerms(context),
                                    borderRadius: BorderRadius.circular(20),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 14),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 38,
                                            height: 38,
                                            decoration: BoxDecoration(
                                              color: MWColors.amber
                                                  .withValues(alpha: 0.12),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            alignment: Alignment.center,
                                            child: const Icon(
                                                Icons.description_rounded,
                                                color: MWColors.amber,
                                                size: 18),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Text('Terms & Conditions',
                                                style: poppins(
                                                    size: 14,
                                                    weight: FontWeight.w500)),
                                          ),
                                          const Icon(
                                              Icons.chevron_right_rounded,
                                              color: MWColors.muted,
                                              size: 20),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const Divider(
                                    height: 1,
                                    color: MWColors.border,
                                    indent: 66,
                                    endIndent: 16),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 14),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 38,
                                        height: 38,
                                        decoration: BoxDecoration(
                                          color: MWColors.purple
                                              .withValues(alpha: 0.12),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        alignment: Alignment.center,
                                        child: const Icon(Icons.info_rounded,
                                            color: MWColors.purple, size: 18),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text('App Version',
                                            style: poppins(
                                                size: 14,
                                                weight: FontWeight.w500)),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 9, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: MWColors.bgDeep,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          border: Border.all(
                                              color: MWColors.border),
                                        ),
                                        child: Text('v1.0.0',
                                            style: poppins(
                                                size: 12,
                                                color: MWColors.muted)),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ).animate().fadeIn(delay: 170.ms).slideY(
                              begin: 0.04, curve: Curves.easeOutCubic),

                          const SizedBox(height: 26),

                          // ── Logout ───────────────────────────────────
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () => _logout(context),
                              borderRadius: BorderRadius.circular(18),
                              splashColor: MWColors.red.withValues(alpha: 0.12),
                              child: Container(
                                width: double.infinity,
                                height: 56,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  gradient: LinearGradient(
                                    colors: [
                                      MWColors.red.withValues(alpha: 0.16),
                                      MWColors.red.withValues(alpha: 0.06),
                                    ],
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                  ),
                                  border: Border.all(
                                      color:
                                          MWColors.red.withValues(alpha: 0.4)),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: 30,
                                      height: 30,
                                      decoration: BoxDecoration(
                                        color:
                                            MWColors.red.withValues(alpha: 0.16),
                                        shape: BoxShape.circle,
                                      ),
                                      alignment: Alignment.center,
                                      child: const Icon(Icons.logout_rounded,
                                          color: MWColors.red, size: 16),
                                    ),
                                    const SizedBox(width: 10),
                                    Text('LOG OUT',
                                        style: poppins(
                                            size: 14,
                                            weight: FontWeight.w700,
                                            color: MWColors.red,
                                            spacing: 1.5)),
                                  ],
                                ),
                              ),
                            ),
                          ).animate().fadeIn(delay: 220.ms),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }
}

// ── Info row ──────────────────────────────────────────────────────────────────
class _InfoRow extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color iconBg, iconColor;
  final bool isLast;
  const _InfoRow({
    required this.label,
    required this.value,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: iconColor.withValues(alpha: 0.25)),
                ),
                alignment: Alignment.center,
                child: Icon(icon, color: iconColor, size: 18),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label.toUpperCase(),
                        style: poppins(
                            size: 10.5,
                            weight: FontWeight.w600,
                            color: MWColors.muted,
                            spacing: 0.6)),
                    const SizedBox(height: 2),
                    Text(value.isNotEmpty ? value : '—',
                        style: poppins(size: 14.5, weight: FontWeight.w600)),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (!isLast)
          const Divider(
              height: 1, color: MWColors.border, indent: 70, endIndent: 16),
      ],
    );
  }
}

// ── Nurse Terms & Conditions sheet ────────────────────────────────────────────
class _NurseTermsSheet extends StatelessWidget {
  const _NurseTermsSheet();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.82,
      decoration: const BoxDecoration(
        color: MWColors.bgCard,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Container(
            width: 44,
            height: 4,
            margin: const EdgeInsets.only(top: 12, bottom: 16),
            decoration: BoxDecoration(
                color: MWColors.muted2,
                borderRadius: BorderRadius.circular(10)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                const Icon(Icons.description_rounded,
                    color: MWColors.amber, size: 20),
                const SizedBox(width: 8),
                Text('Terms & Conditions',
                    style: poppins(size: 18, weight: FontWeight.w700)),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text('For Registered Nurses — Last updated: January 2025',
                style: poppins(size: 11, color: MWColors.muted)),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _TermsSection(
                    title: '1. Professional Responsibility',
                    body:
                        'As a registered nurse on MediWatch, you are responsible for providing accurate, evidence-based health information. All responses must align with current nursing standards and guidelines set by the Ghana Nursing and Midwifery Council.',
                  ),
                  const _TermsSection(
                    title: '2. Scope of Practice',
                    body:
                        'You may only provide general health information and guidance within your scope of nursing practice. You must not prescribe medications, make clinical diagnoses, or replace in-person medical consultations. Always recommend patients seek in-person care for serious symptoms.',
                  ),
                  const _TermsSection(
                    title: '3. Patient Confidentiality',
                    body:
                        'All patient information shared on this platform is strictly confidential. You must not share, screenshot, or discuss any patient details outside the app. Violations may result in immediate removal and reporting to regulatory authorities.',
                  ),
                  const _TermsSection(
                    title: '4. Response Timeliness',
                    body:
                        'You are expected to respond to assigned questions promptly. Questions taken but left unanswered for more than 24 hours may be reassigned to another available nurse.',
                  ),
                  const _TermsSection(
                    title: '5. Conduct & Professionalism',
                    body:
                        'All interactions must remain professional, respectful, and free from discrimination. Inappropriate, misleading, or harmful responses will result in account suspension pending review.',
                  ),
                  const _TermsSection(
                    title: '6. Verification',
                    body:
                        'By registering, you confirm that your license number, Ghana Card, and all provided credentials are genuine. Providing false information is grounds for permanent removal and may be referred to law enforcement.',
                  ),
                  const _TermsSection(
                    title: '7. Liability',
                    body:
                        'MediWatch and its operators are not liable for any patient outcomes resulting from information provided through this platform. Nurses bear individual professional responsibility for their responses.',
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: MWColors.cyanDim,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: MWColors.borderCyan),
                    ),
                    child: Text(
                      'By using MediWatch as a nurse, you confirm you are a licensed healthcare professional and agree to uphold the highest standards of patient care and professional conduct.',
                      style: poppins(
                          size: 12,
                          color: MWColors.cyanText,
                          weight: FontWeight.w500),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
                20, 8, 20, MediaQuery.of(context).padding.bottom + 16),
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: double.infinity,
                height: 52,
                decoration: BoxDecoration(
                  gradient: MWColors.gradBtn,
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.check_rounded,
                        color: Color(0xFF003344), size: 18),
                    const SizedBox(width: 7),
                    Text('CLOSE',
                        style: poppins(
                            size: 14,
                            weight: FontWeight.w700,
                            color: const Color(0xFF003344))),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TermsSection extends StatelessWidget {
  final String title;
  final String body;
  const _TermsSection({required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: poppins(
                  size: 13, weight: FontWeight.w700, color: MWColors.cyanText)),
          const SizedBox(height: 6),
          Text(body,
              style: poppins(size: 13, color: MWColors.muted, height: 1.6)),
        ],
      ),
    );
  }
}
