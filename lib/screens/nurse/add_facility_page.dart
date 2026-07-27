// lib/screens/nurse/add_facility_page.dart
// Separated from nurse_questions_page.dart to avoid import confusion
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/firebase_service.dart';
import '../patient/patient_dashboard.dart'
    show MWColors, poppins, GradientButton;

class AddFacilityPage extends StatefulWidget {
  final String nurseId;
  const AddFacilityPage({super.key, required this.nurseId});
  @override
  State<AddFacilityPage> createState() => _AddFacilityPageState();
}

class _AddFacilityPageState extends State<AddFacilityPage>
    with SingleTickerProviderStateMixin {
  // ── Tab controller ──────────────────────────────────────────────────────────
  late final TabController _tabCtrl;

  // ── Add-form controllers ────────────────────────────────────────────────────
  final _nameCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _regionCtrl = TextEditingController();
  final _hoursCtrl = TextEditingController();
  final _pricesCtrl = TextEditingController();
  String _type = 'hospital';
  bool _isSaving = false;

  // ── Search controllers ──────────────────────────────────────────────────────
  final _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _searchResults = [];
  bool _isSearching = false;
  bool _hasSearched = false;

  // ── Duplicate-check state ───────────────────────────────────────────────────
  bool _checkingDuplicate = false;
  String? _duplicateWarning;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    // Live duplicate check as the nurse types the name
    _nameCtrl.addListener(_onNameChanged);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _nameCtrl.removeListener(_onNameChanged);
    for (final c in [
      _nameCtrl,
      _locationCtrl,
      _regionCtrl,
      _hoursCtrl,
      _pricesCtrl,
      _searchCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  // ── Duplicate-name live check ────────────────────────────────────────────────
  void _onNameChanged() {
    final name = _nameCtrl.text.trim();
    if (name.length < 3) {
      if (_duplicateWarning != null) {
        setState(() => _duplicateWarning = null);
      }
      return;
    }
    _checkDuplicateName(name);
  }

  Future<void> _checkDuplicateName(String name) async {
    setState(() => _checkingDuplicate = true);
    try {
      final snap = await FirebaseService.facilities
          .where('nameLower', isEqualTo: name.toLowerCase())
          .limit(1)
          .get();
      if (mounted) {
        setState(() {
          _duplicateWarning = snap.docs.isNotEmpty
              ? 'A facility with this name already exists.'
              : null;
          _checkingDuplicate = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _checkingDuplicate = false);
    }
  }

  // ── Save ─────────────────────────────────────────────────────────────────────
  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty ||
        _locationCtrl.text.trim().isEmpty ||
        _regionCtrl.text.trim().isEmpty ||
        _hoursCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please fill in all required fields')));
      return;
    }

    // Hard duplicate check before saving
    setState(() => _isSaving = true);
    try {
      final dupSnap = await FirebaseService.facilities
          .where('nameLower', isEqualTo: name.toLowerCase())
          .limit(1)
          .get();

      if (dupSnap.docs.isNotEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text(
                  'A facility with this name already exists. Please use a unique name.'),
              backgroundColor: Colors.orange));
        }
        setState(() => _isSaving = false);
        return;
      }

      await FirebaseService.facilities.add({
        'name': name,
        'type': _type,
        'location': _locationCtrl.text.trim(),
        'region': _regionCtrl.text.trim(),
        'hours': _hoursCtrl.text.trim(),
        if (_pricesCtrl.text.trim().isNotEmpty)
          'prices': _pricesCtrl.text.trim(),
        'addedByNurseId': widget.nurseId,
        'createdAt': FieldValue.serverTimestamp(),
        'nameLower': name.toLowerCase(),
        'regionLower': _regionCtrl.text.trim().toLowerCase(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Facility added ✓'),
            backgroundColor: MWColors.green));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Error: $e'), backgroundColor: MWColors.red));
      }
    }
    if (mounted) setState(() => _isSaving = false);
  }

  // ── Search ───────────────────────────────────────────────────────────────────
  Future<void> _runSearch() async {
    final query = _searchCtrl.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _isSearching = true;
      _hasSearched = true;
      _searchResults = [];
    });

    try {
      final lower = query.toLowerCase();

      // Search by name prefix
      final byName = await FirebaseService.facilities
          .where('nameLower', isGreaterThanOrEqualTo: lower)
          .where('nameLower', isLessThan: '${lower}z')
          .limit(20)
          .get();

      // Search by region prefix
      final byRegion = await FirebaseService.facilities
          .where('regionLower', isGreaterThanOrEqualTo: lower)
          .where('regionLower', isLessThan: '${lower}z')
          .limit(20)
          .get();

      // Merge and de-duplicate
      final Map<String, Map<String, dynamic>> merged = {};
      for (final doc in [...byName.docs, ...byRegion.docs]) {
        merged[doc.id] = {'id': doc.id, ...doc.data() as Map<String, dynamic>};
      }

      if (mounted) {
        setState(() {
          _searchResults = merged.values.toList()
            ..sort(
                (a, b) => (a['name'] as String).compareTo(b['name'] as String));
          _isSearching = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  // ── Helpers ──────────────────────────────────────────────────────────────────
  Widget _field(TextEditingController ctrl, String label, IconData icon,
      {int maxLines = 1}) {
    return Container(
      decoration: BoxDecoration(
        color: MWColors.bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MWColors.border),
      ),
      child: TextField(
        controller: ctrl,
        style: poppins(size: 14),
        maxLines: maxLines,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: poppins(size: 12, color: MWColors.muted),
          prefixIcon: Icon(icon, color: MWColors.muted, size: 19),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        ),
      ),
    );
  }

  String _typeLabel(String t) {
    switch (t) {
      case 'chps':
        return 'CHPS Compound';
      case 'pharmacy':
        return 'Pharmacy';
      case 'lab':
        return 'Lab / Diagnostics';
      default:
        return 'Hospital';
    }
  }

  IconData _typeIcon(String t) {
    switch (t) {
      case 'pharmacy':
        return Icons.local_pharmacy_rounded;
      case 'lab':
        return Icons.biotech_rounded;
      case 'chps':
        return Icons.cottage_outlined;
      default:
        return Icons.local_hospital_rounded;
    }
  }

  // ── UI ────────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MWColors.bgDeep,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        title: Text('Facilities',
            style: poppins(size: 18, weight: FontWeight.w700)),
        bottom: TabBar(
          controller: _tabCtrl,
          indicatorColor: MWColors.green,
          labelColor: Colors.white,
          unselectedLabelColor: MWColors.muted,
          labelStyle: poppins(size: 13, weight: FontWeight.w600),
          tabs: const [
            Tab(text: 'Add Facility', icon: Icon(Icons.add_rounded, size: 18)),
            Tab(text: 'Search', icon: Icon(Icons.search_rounded, size: 18)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _buildAddTab(),
          _buildSearchTab(),
        ],
      ),
    );
  }

  // ────────────────────────────────────────────────────────────────────────────
  // ADD TAB
  // ────────────────────────────────────────────────────────────────────────────
  Widget _buildAddTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Name field + duplicate indicator
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _field(
                  _nameCtrl, 'Facility Name *', Icons.local_hospital_rounded),
              if (_checkingDuplicate)
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 8),
                  child: Row(children: [
                    const SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(
                          strokeWidth: 1.5, color: MWColors.muted),
                    ),
                    const SizedBox(width: 6),
                    Text('Checking name…',
                        style: poppins(size: 11, color: MWColors.muted)),
                  ]),
                ),
              if (_duplicateWarning != null && !_checkingDuplicate)
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 8),
                  child: Row(children: [
                    const Icon(Icons.warning_amber_rounded,
                        size: 14, color: Colors.orange),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(_duplicateWarning!,
                          style: poppins(size: 11, color: Colors.orange)),
                    ),
                  ]),
                ),
            ],
          ),
          const SizedBox(height: 12),

          // Type selector
          Container(
            decoration: BoxDecoration(
              color: MWColors.bgCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: MWColors.border),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _type,
                dropdownColor: MWColors.bgCard,
                style: poppins(size: 14),
                iconEnabledColor: MWColors.muted,
                isExpanded: true,
                onChanged: (v) => setState(() => _type = v ?? 'hospital'),
                items: const [
                  DropdownMenuItem(value: 'hospital', child: Text('Hospital')),
                  DropdownMenuItem(value: 'chps', child: Text('CHPS Compound')),
                  DropdownMenuItem(value: 'pharmacy', child: Text('Pharmacy')),
                  DropdownMenuItem(
                      value: 'lab', child: Text('Lab / Diagnostics')),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          _field(_regionCtrl, 'Region * (e.g. Northern Region)',
              Icons.map_rounded),
          const SizedBox(height: 12),
          _field(_locationCtrl, 'Location description *',
              Icons.location_on_rounded,
              maxLines: 2),
          const SizedBox(height: 12),
          _field(_hoursCtrl, 'Opening hours * (e.g. 8am–4pm, closed Sun)',
              Icons.access_time_rounded),
          const SizedBox(height: 12),
          _field(_pricesCtrl, 'Estimated prices (optional)',
              Icons.attach_money_rounded),
          const SizedBox(height: 24),

          GradientButton(
            label: 'ADD FACILITY',
            icon: Icons.add_rounded,
            isLoading: _isSaving,
            onPressed: (_isSaving || _duplicateWarning != null) ? null : _save,
          ),
        ],
      ),
    );
  }

  // ────────────────────────────────────────────────────────────────────────────
  // SEARCH TAB
  // ────────────────────────────────────────────────────────────────────────────
  Widget _buildSearchTab() {
    return Column(
      children: [
        // Search bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Container(
            decoration: BoxDecoration(
              color: MWColors.bgCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: MWColors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    style: poppins(size: 14),
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _runSearch(),
                    decoration: InputDecoration(
                      hintText: 'Search by name or region…',
                      hintStyle: poppins(size: 13, color: MWColors.muted),
                      prefixIcon: const Icon(Icons.search_rounded,
                          color: MWColors.muted, size: 20),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 14),
                    ),
                  ),
                ),
                // Clear button
                if (_searchCtrl.text.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.clear_rounded,
                        color: MWColors.muted, size: 18),
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() {
                        _searchResults = [];
                        _hasSearched = false;
                      });
                    },
                  ),
                // Search button
                GestureDetector(
                  onTap: _runSearch,
                  child: Container(
                    margin: const EdgeInsets.only(right: 6),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: MWColors.green,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text('Search',
                        style: poppins(
                            size: 13,
                            weight: FontWeight.w600,
                            color: Colors.white)),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Results
        Expanded(child: _buildSearchResults()),
      ],
    );
  }

  Widget _buildSearchResults() {
    if (_isSearching) {
      return const Center(
          child: CircularProgressIndicator(color: MWColors.green));
    }
    if (!_hasSearched) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_rounded, size: 56, color: MWColors.muted),
            const SizedBox(height: 12),
            Text('Search facilities by name or region',
                style: poppins(size: 13, color: MWColors.muted)),
          ],
        ),
      );
    }
    if (_searchResults.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.location_off_rounded, size: 56, color: MWColors.muted),
            const SizedBox(height: 12),
            Text('No facilities found',
                style: poppins(size: 14, color: MWColors.muted)),
            const SizedBox(height: 6),
            TextButton.icon(
              onPressed: () => _tabCtrl.animateTo(0),
              icon: const Icon(Icons.add_rounded, size: 16),
              label: Text('Add this facility',
                  style: poppins(size: 13, color: MWColors.green)),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      itemCount: _searchResults.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final f = _searchResults[i];
        return Container(
          decoration: BoxDecoration(
            color: MWColors.bgCard,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: MWColors.border),
          ),
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: MWColors.green.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(_typeIcon(f['type'] ?? ''),
                    color: MWColors.green, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(f['name'] ?? '',
                        style: poppins(size: 14, weight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(_typeLabel(f['type'] ?? ''),
                        style: poppins(size: 11, color: MWColors.green)),
                    const SizedBox(height: 6),
                    _infoRow(Icons.map_rounded, f['region'] ?? ''),
                    _infoRow(Icons.location_on_rounded, f['location'] ?? ''),
                    _infoRow(Icons.access_time_rounded, f['hours'] ?? ''),
                    if ((f['prices'] ?? '').toString().isNotEmpty)
                      _infoRow(Icons.attach_money_rounded, f['prices']),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _infoRow(IconData icon, String text) {
    if (text.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 13, color: MWColors.muted),
          const SizedBox(width: 4),
          Expanded(
            child: Text(text, style: poppins(size: 12, color: MWColors.muted)),
          ),
        ],
      ),
    );
  }
}
