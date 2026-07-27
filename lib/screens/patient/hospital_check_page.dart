// lib/screens/patient/hospital_check_page.dart
// ─────────────────────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/firebase_service.dart';
import '../../models/question_model.dart';
import 'patient_dashboard.dart';

class HospitalCheckPage extends StatefulWidget {
  const HospitalCheckPage({super.key});
  @override
  State<HospitalCheckPage> createState() => _HospitalCheckPageState();
}

class _HospitalCheckPageState extends State<HospitalCheckPage> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text('Hospital Check',
            style: poppins(size: 20, weight: FontWeight.w700)),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Container(
              decoration: BoxDecoration(
                color: MWColors.bgCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: MWColors.border),
              ),
              child: TextField(
                controller: _searchCtrl,
                style: poppins(size: 14),
                cursorColor: MWColors.cyan,
                onChanged: (v) => setState(() => _query = v.toLowerCase()),
                decoration: InputDecoration(
                  hintText: 'Search by name or region...',
                  hintStyle: poppins(size: 13, color: MWColors.muted),
                  prefixIcon: const Icon(Icons.search_rounded,
                      color: MWColors.cyan, size: 20),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded,
                              color: MWColors.muted, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          })
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ).animate().fadeIn(delay: 50.ms),

          // Common symptoms quick links
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children:
                    ['All', 'Hospital', 'CHPS', 'Pharmacy', 'Lab'].map((t) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () => setState(
                          () => _query = t == 'All' ? '' : t.toLowerCase()),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: (_query == t.toLowerCase() ||
                                  (t == 'All' && _query.isEmpty))
                              ? MWColors.cyanDim
                              : MWColors.bgCard,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: (_query == t.toLowerCase() ||
                                    (t == 'All' && _query.isEmpty))
                                ? MWColors.borderCyan
                                : MWColors.border,
                          ),
                        ),
                        child: Text(t,
                            style: poppins(
                                size: 12,
                                color: (_query == t.toLowerCase() ||
                                        (t == 'All' && _query.isEmpty))
                                    ? MWColors.cyanText
                                    : MWColors.muted)),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // Facilities list
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseService.facilities.orderBy('name').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                      child: CircularProgressIndicator(color: MWColors.cyan));
                }
                var docs = snapshot.data?.docs ?? [];

                if (_query.isNotEmpty) {
                  docs = docs.where((doc) {
                    final d = doc.data() as Map<String, dynamic>;
                    final name = (d['name'] ?? '').toString().toLowerCase();
                    final region = (d['region'] ?? '').toString().toLowerCase();
                    final type = (d['type'] ?? '').toString().toLowerCase();
                    return name.contains(_query) ||
                        region.contains(_query) ||
                        type.contains(_query);
                  }).toList();
                }

                if (docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.local_hospital_outlined,
                            size: 56, color: MWColors.muted2),
                        const SizedBox(height: 12),
                        Text(
                          _query.isNotEmpty
                              ? 'No facilities found for "$_query"'
                              : 'No facilities added yet.\nNurses add facilities.',
                          textAlign: TextAlign.center,
                          style: poppins(size: 14, color: MWColors.muted),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: docs.length,
                  itemBuilder: (context, i) {
                    final f = FacilityModel.fromDoc(docs[i]);
                    return _FacilityCard(facility: f, index: i);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FacilityCard extends StatelessWidget {
  final FacilityModel facility;
  final int index;
  const _FacilityCard({required this.facility, required this.index});

  IconData get _typeIcon {
    switch (facility.type) {
      case 'pharmacy':
        return Icons.local_pharmacy_rounded;
      case 'chps':
        return Icons.house_rounded;
      case 'lab':
        return Icons.science_rounded;
      default:
        return Icons.local_hospital_rounded;
    }
  }

  Color get _typeColor {
    switch (facility.type) {
      case 'pharmacy':
        return MWColors.green;
      case 'chps':
        return MWColors.amber;
      case 'lab':
        return const Color(0xFFB07AFF);
      default:
        return MWColors.cyan;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: MWColors.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MWColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _typeColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(_typeIcon, color: _typeColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(facility.name,
                    style: poppins(size: 15, weight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(facility.region,
                    style: poppins(size: 12, color: _typeColor)),
                const SizedBox(height: 6),
                Row(children: [
                  const Icon(Icons.location_on_outlined,
                      size: 13, color: MWColors.muted),
                  const SizedBox(width: 4),
                  Expanded(
                      child: Text(facility.location,
                          style: poppins(size: 12, color: MWColors.muted),
                          maxLines: 2)),
                ]),
                const SizedBox(height: 4),
                Row(children: [
                  const Icon(Icons.access_time_rounded,
                      size: 13, color: MWColors.muted),
                  const SizedBox(width: 4),
                  Text(facility.hours,
                      style: poppins(size: 12, color: MWColors.muted)),
                ]),
                if (facility.prices != null && facility.prices!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(facility.prices!,
                      style: poppins(size: 11, color: MWColors.amber)),
                ],
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: (50 * index).ms).slideX(begin: -0.03);
  }
}
