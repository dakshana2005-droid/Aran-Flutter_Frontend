import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../widgets/rescuelink_background.dart';
import '../widgets/rescuelink_donor_bottom_nav.dart';
import 'donation_needs_screen.dart';

/// RescueLink LK Donor Activity screen showing Active and History donation
/// records with clean secondary background and navigation to View Details.
class DonationActivityScreen extends StatefulWidget {
  const DonationActivityScreen({
    super.key,
    this.area = 'Mannar',
    this.customPledges,
    this.initialTabIndex = 0,
  });

  final String area;
  final List<DonationPledge>? customPledges;
  final int initialTabIndex;

  @override
  State<DonationActivityScreen> createState() => _DonationActivityScreenState();
}

class _DonationActivityScreenState extends State<DonationActivityScreen> {
  static const Color _navy = Color(0xFF081344);
  static const Color _teal = Color(0xFF007C80);
  static const Color _secondary = Color(0xFF4A5568);
  static const Color _amber = Color(0xFFD97706);
  static const Color _amberLight = Color(0xFFFEF3C7);

  late int _selectedTab; // 0 = Active, 1 = History

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTabIndex == 1 ? 1 : 0;
  }

  List<DonationPledge> get _allPledges =>
      widget.customPledges ?? DemonstrationDonationStore.instance.pledges;

  List<DonationPledge> get _activePledges =>
      _allPledges.where((p) => !p.isSubmittedToBackend).toList();

  List<DonationPledge> get _historyPledges =>
      _allPledges.where((p) => p.isSubmittedToBackend).toList();

  String _statusLabel(DonationPledge pledge) {
    if (!pledge.isSubmittedToBackend) {
      return 'Not Submitted';
    }
    final raw = pledge.submissionStatus.trim();
    if (raw.isEmpty) {
      return 'Submitted';
    }
    return raw;
  }

  void _openDetails(DonationPledge pledge) {
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (context) => ActivityDonationDetailsScreen(
              pledge: pledge,
              area: widget.area,
            ),
          ),
        )
        .then((_) {
          if (mounted) setState(() {});
        });
  }

  @override
  Widget build(BuildContext context) {
    final records = _selectedTab == 0 ? _activePledges : _historyPledges;

    return Scaffold(
      backgroundColor: const Color(0xFFD6F0FC),
      body: RescueLinkSecondaryBackground(
        child: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                    child: RescueLinkSecondaryHeader(
                      title: 'My Donation Activity',
                      onBack: () => Navigator.of(context).pop(),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                    child: _buildTabSwitcher(),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 104),
                      child: records.isEmpty
                          ? _buildEmptyState(isHistory: _selectedTab == 1)
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (int i = 0; i < records.length; i++) ...[
                                  _buildActivityCard(records[i]),
                                  if (i < records.length - 1)
                                    const SizedBox(height: 12),
                                ],
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: RescueLinkDonorBottomNav(
        activeTab: RescueLinkDonorTab.activity,
        area: widget.area,
        onActivityTap: () {},
      ),
    );
  }

  Widget _buildTabSwitcher() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFB2E8E8), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0E081344),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          _buildTabButton(label: 'Active', index: 0),
          _buildTabButton(label: 'History', index: 1),
        ],
      ),
    );
  }

  Widget _buildTabButton({required String label, required int index}) {
    final isSelected = _selectedTab == index;
    return Expanded(
      child: Material(
        color: isSelected ? _teal : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            if (_selectedTab != index) {
              setState(() => _selectedTab = index);
            }
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isSelected ? Colors.white : _navy,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActivityCard(DonationPledge pledge) {
    final primaryItem = pledge.items.isNotEmpty ? pledge.items.first : null;
    final extraCount = pledge.items.length > 1 ? pledge.items.length - 1 : 0;
    final status = _statusLabel(pledge);
    final isNotSubmitted = !pledge.isSubmittedToBackend;

    final itemTitle = primaryItem != null
        ? (extraCount > 0
              ? '${primaryItem.title} +$extraCount more'
              : primaryItem.title)
        : 'Donation Pledge';

    final quantityText = primaryItem != null
        ? (extraCount > 0
              ? '${pledge.items.length} items (${primaryItem.quantity} ${primaryItem.unit}+)'
              : '${primaryItem.quantity} ${primaryItem.unit}')
        : '0 items';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFB2E8E8), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10081344),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 62,
                  height: 62,
                  color: const Color(0xFFF0FAFA),
                  child: primaryItem != null
                      ? Image.asset(
                          primaryItem.asset,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Center(
                            child: Icon(
                              primaryItem.fallback,
                              color: _teal,
                              size: 28,
                            ),
                          ),
                        )
                      : const Icon(
                          Icons.inventory_2_outlined,
                          color: _teal,
                          size: 28,
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      itemTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _navy,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Quantity: $quantityText',
                      style: const TextStyle(
                        color: _teal,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: _teal,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            pledge.area,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _secondary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFE6F4F4)),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: isNotSubmitted
                      ? _amberLight
                      : const Color(0xFFE0F2FE),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isNotSubmitted
                        ? const Color(0xFFFCD34D)
                        : const Color(0xFFBAE6FD),
                  ),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    color: isNotSubmitted ? _amber : const Color(0xFF0369A1),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => _openDetails(pledge),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: _teal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'View Details',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(Icons.arrow_forward_rounded, size: 15),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState({required bool isHistory}) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFB2E8E8), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10081344),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: Color(0xFFE6F7F8),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isHistory
                  ? Icons.history_rounded
                  : Icons.volunteer_activism_outlined,
              color: _teal,
              size: 36,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            isHistory
                ? 'No Previous Donation Records'
                : 'No Active Donation Records',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _navy,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isHistory
                ? 'Submitted donation history will appear here once recorded.'
                : 'Your active or pending donation pledges will appear here.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _secondary,
              fontSize: 13.5,
              height: 1.4,
            ),
          ),
          if (!isHistory) ...[
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: () =>
                  Navigator.of(context).popUntil((route) => route.isFirst),
              style: ElevatedButton.styleFrom(
                backgroundColor: _teal,
                foregroundColor: Colors.white,
                elevation: 0,
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Browse Nearby Needs',
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// View Details screen for a selected donation record in Activity.
class ActivityDonationDetailsScreen extends StatelessWidget {
  const ActivityDonationDetailsScreen({
    super.key,
    required this.pledge,
    this.area,
  });

  final DonationPledge pledge;
  final String? area;

  static const Color _navy = Color(0xFF081344);
  static const Color _teal = Color(0xFF007C80);
  static const Color _secondary = Color(0xFF4A5568);
  static const Color _amber = Color(0xFFD97706);
  static const Color _amberLight = Color(0xFFFEF3C7);

  String _submissionStatusText() {
    if (!pledge.isSubmittedToBackend) {
      return 'Not Submitted';
    }
    final raw = pledge.submissionStatus.trim();
    return raw.isEmpty ? 'Submitted' : raw;
  }

  String _handoverMethodText() {
    final method = pledge.fulfillmentType == DonationFulfillmentType.pickup
        ? 'Volunteer Pick-up'
        : 'Drop-off at Relief Centre';
    final slot = pledge.scheduledSlot.trim();
    if (slot.isNotEmpty) {
      return '$method • $slot';
    }
    return method;
  }

  void _editDraft(BuildContext context) {
    final titles = pledge.items.map((item) => item.title).toList();
    if (titles.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => DonationDetailsScreen(
          area: pledge.area,
          selectedItemTitles: titles,
          reliefCentre: pledge.reliefCentre,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditableDraft = !pledge.isSubmittedToBackend;
    final hasReference =
        pledge.isSubmittedToBackend &&
        pledge.referenceId.trim().isNotEmpty &&
        !pledge.referenceId.toUpperCase().contains('DEMO');
    final savedDateText = DateFormat('MMM dd, yyyy • hh:mm a').format(
      pledge.createdAt,
    );

    return Scaffold(
      backgroundColor: const Color(0xFFD6F0FC),
      body: RescueLinkSecondaryBackground(
        child: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                    child: RescueLinkSecondaryHeader(
                      title: 'Donation Details',
                      onBack: () => Navigator.of(context).pop(),
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 104),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildSummaryCard(
                            hasReference: hasReference,
                            savedDateText: savedDateText,
                          ),
                          const SizedBox(height: 16),
                          if (isEditableDraft && pledge.items.isNotEmpty) ...[
                            ElevatedButton.icon(
                              onPressed: () => _editDraft(context),
                              icon: const Icon(Icons.edit_outlined, size: 19),
                              label: const Text(
                                'Edit Draft',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _teal,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                minimumSize: const Size.fromHeight(50),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                          ],
                          OutlinedButton(
                            onPressed: () => Navigator.of(context).pop(),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _teal,
                              backgroundColor: Colors.white,
                              side: const BorderSide(color: _teal, width: 1.5),
                              minimumSize: const Size.fromHeight(50),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text(
                              'Back to Activity',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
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
          ),
        ),
      ),
      bottomNavigationBar: RescueLinkDonorBottomNav(
        activeTab: RescueLinkDonorTab.activity,
        area: area ?? pledge.area,
        onActivityTap: () => Navigator.of(context).pop(),
      ),
    );
  }

  Widget _buildSummaryCard({
    required bool hasReference,
    required String savedDateText,
  }) {
    final isNotSubmitted = !pledge.isSubmittedToBackend;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFB2E8E8), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10081344),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Donation Summary',
                style: TextStyle(
                  color: _navy,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: isNotSubmitted
                      ? _amberLight
                      : const Color(0xFFE0F2FE),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isNotSubmitted
                        ? const Color(0xFFFCD34D)
                        : const Color(0xFFBAE6FD),
                  ),
                ),
                child: Text(
                  _submissionStatusText(),
                  style: TextStyle(
                    color: isNotSubmitted ? _amber : const Color(0xFF0369A1),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (int i = 0; i < pledge.items.length; i++) ...[
            _buildItemRow(pledge.items[i]),
            if (i < pledge.items.length - 1) const SizedBox(height: 10),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(height: 1, color: Color(0xFFE6F4F4)),
          ),
          _buildInfoRow(
            icon: Icons.location_on_outlined,
            label: 'Selected District',
            value: pledge.area,
          ),
          if (hasReference) ...[
            const SizedBox(height: 10),
            _buildInfoRow(
              icon: Icons.tag_rounded,
              label: 'Donation Reference',
              value: pledge.referenceId,
            ),
          ],
          const SizedBox(height: 10),
          _buildInfoRow(
            icon: Icons.info_outline_rounded,
            label: 'Submission Status',
            value: _submissionStatusText(),
          ),
          const SizedBox(height: 10),
          _buildInfoRow(
            icon: pledge.fulfillmentType == DonationFulfillmentType.pickup
                ? Icons.local_shipping_outlined
                : Icons.storefront_outlined,
            label: 'Handover Method',
            value: _handoverMethodText(),
          ),
          if (savedDateText.isNotEmpty) ...[
            const SizedBox(height: 10),
            _buildInfoRow(
              icon: Icons.calendar_today_outlined,
              label: 'Saved Date',
              value: savedDateText,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildItemRow(DonationItemPledge item) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FEFE),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE0F4F4)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 54,
              height: 54,
              color: const Color(0xFFF0FAFA),
              child: Image.asset(
                item.asset,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Center(
                  child: Icon(item.fallback, color: _teal, size: 24),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Quantity: ${item.quantity} ${item.unit}',
                  style: const TextStyle(
                    color: _teal,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: _teal, size: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: _secondary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  color: _navy,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
