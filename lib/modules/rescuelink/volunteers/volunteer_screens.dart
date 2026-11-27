import 'package:flutter/material.dart';

import '../donations/donor_home_screen.dart';
import '../widgets/rescuelink_background.dart';

// ============================================================================
// RESCUELINK LK — COMPLETE VOLUNTEER MODULE
// ALL 8 SCREENS WITH RESPONSIVE MOBILE LAYOUT
// ============================================================================

// Brand Colors
const Color _navy = Color(0xFF081344);
const Color _teal = Color(0xFF007C80);
const Color _emeraldTeal = Color(0xFF009B89);
const Color _paleAqua = Color(0xFFD9F5FA);
const Color _secondary = Color(0xFF4A5568);
const Color _cardBorder = Color(0xFFE5FBFC);

// Demo Notice Colors
const Color _orangeNoticeBg = Color(0xFFFFF4EC);
const Color _orangeNoticeBorder = Color(0xFFFFD8A8);
const Color _orangeText = Color(0xFFC05621);
const Color _orangeIcon = Color(0xFFDD6B20);

// Green Notice Colors
const Color _greenNoticeBg = Color(0xFFF0FDF4);
const Color _greenNoticeBorder = Color(0xFFDCFCE7);
const Color _greenNoticeText = Color(0xFF166534);
const Color _greenNoticeIcon = Color(0xFF15803D);

// Status Pill Colors
const Color _statusNotSentBg = Color(0xFFFFECE5);
const Color _statusNotSentFg = Color(0xFFE65100);

// Assets
const String _logoAsset = 'assets/images/rescuelink/rescuelink_logo.png';

// All 25 Sri Lankan Districts
const List<String> kSriLankaDistricts = [
  'Ampara',
  'Anuradhapura',
  'Badulla',
  'Batticaloa',
  'Colombo',
  'Galle',
  'Gampaha',
  'Hambantota',
  'Jaffna',
  'Kalutara',
  'Kandy',
  'Kegalle',
  'Kilinochchi',
  'Kurunegala',
  'Mannar',
  'Matale',
  'Matara',
  'Monaragala',
  'Mullaitivu',
  'Nuwara Eliya',
  'Polonnaruwa',
  'Puttalam',
  'Ratnapura',
  'Trincomalee',
  'Vavuniya',
];

// ============================================================================
// DATA MODELS & IN-MEMORY REPOSITORIES
// ============================================================================

class VolunteerOpportunity {
  final String id;
  final String title;
  final String description;
  final String location;
  final String dateText;
  final String timeText;
  final String neededSkills;
  final IconData icon;

  const VolunteerOpportunity({
    required this.id,
    required this.title,
    required this.description,
    required this.location,
    required this.dateText,
    required this.timeText,
    required this.neededSkills,
    required this.icon,
  });
}

const List<VolunteerOpportunity> kMannarOpportunities = [
  VolunteerOpportunity(
    id: 'opp_sorting',
    title: 'Sorting & Distribution (DEMO)',
    description: 'Help sort, check and organize donated items (e.g. food, water, clothing) at the Mannar Relief Centre (Demo).',
    location: 'Mannar Relief Centre (Demo)',
    dateText: 'Today, Dec 10, 2026',
    timeText: '02:00 PM - 05:00 PM',
    neededSkills: 'Organizing Items, Basic Packing, Teamwork',
    icon: Icons.inventory_2_outlined,
  ),
  VolunteerOpportunity(
    id: 'opp_packing',
    title: 'Packing Supplies (DEMO)',
    description: 'Assist in packing essential relief items (e.g. food, water, clothing) into standard distribution packs.',
    location: 'Mannar Relief Centre (Demo)',
    dateText: 'Tomorrow, Dec 11, 2026',
    timeText: '09:00 AM - 12:00 PM',
    neededSkills: 'Basic Packing, Fast Sorting, Carefulness',
    icon: Icons.all_inbox_rounded,
  ),
  VolunteerOpportunity(
    id: 'opp_logistics',
    title: 'Logistics Support (DEMO)',
    description: 'Help with loading, basic transport support and warehouse item organization at the central depot.',
    location: 'Mannar Logistics Hub (Demo)',
    dateText: 'Dec 12, 2026',
    timeText: '10:00 AM - 02:00 PM',
    neededSkills: 'Driving Support, Heavy Lifting, Coordination',
    icon: Icons.local_shipping_outlined,
  ),
  VolunteerOpportunity(
    id: 'opp_community',
    title: 'Community Support (DEMO)',
    description: 'Support awareness, volunteer check-in and general community assistance activities across nearby centers.',
    location: 'Mannar Town Centre (Demo)',
    dateText: 'Dec 12, 2026',
    timeText: '01:00 PM - 04:00 PM',
    neededSkills: 'Communication, Local Language, Information Desk',
    icon: Icons.volunteer_activism_outlined,
  ),
];

class VolunteerOffer {
  final String id;
  final String opportunityTitle;
  final List<String> skills;
  final List<String> helpTypes;
  final String district;
  final String preferredArea;
  final String availabilityDates;
  final bool allowContactSharing;
  final String savedDateTime;
  final String status;

  VolunteerOffer({
    required this.id,
    required this.opportunityTitle,
    required this.skills,
    required this.helpTypes,
    required this.district,
    required this.preferredArea,
    required this.availabilityDates,
    required this.allowContactSharing,
    required this.savedDateTime,
    this.status = 'Not Sent',
  });
}

class VolunteerOfferRepository {
  VolunteerOfferRepository._();
  static final VolunteerOfferRepository instance = VolunteerOfferRepository._();

  final List<VolunteerOffer> _offers = [
    VolunteerOffer(
      id: 'offer_demo_1',
      opportunityTitle: 'Sorting & Distribution (DEMO)',
      skills: ['Organizing Items', 'Basic Packing'],
      helpTypes: ['Sorting & Distribution'],
      district: 'Mannar',
      preferredArea: 'Mannar Town',
      availabilityDates: 'Dec 10 - Dec 12, 2026',
      allowContactSharing: true,
      savedDateTime: 'Dec 10, 2026, 10:24 AM',
      status: 'Not Sent',
    ),
  ];

  List<VolunteerOffer> get offers => List.unmodifiable(_offers);

  void addOffer(VolunteerOffer offer) {
    _offers.insert(0, offer);
  }
}

class VolunteerProfile {
  String displayName;
  List<String> interests;
  List<String> skills;
  String district;
  List<String> languages;
  bool allowContactSharing;

  VolunteerProfile({
    this.displayName = 'Demo Volunteer',
    List<String>? interests,
    List<String>? skills,
    this.district = 'Mannar',
    List<String>? languages,
    this.allowContactSharing = true,
  }) : interests = interests ?? ['Relief support', 'Community help'],
       skills = skills ?? ['Organizing items', 'Basic packing'],
       languages = languages ?? ['English', 'Sinhala'];
}

class VolunteerProfileRepository {
  VolunteerProfileRepository._();
  static final VolunteerProfileRepository instance =
      VolunteerProfileRepository._();

  final VolunteerProfile profile = VolunteerProfile();
}

// ============================================================================
// COMMON REUSABLE WIDGETS
// ============================================================================

BoxDecoration _volunteerCardDecoration({Color bgColor = Colors.white}) {
  return BoxDecoration(
    color: bgColor,
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: _cardBorder, width: 1.5),
    boxShadow: const [
      BoxShadow(color: Color(0x0C081344), blurRadius: 12, offset: Offset(0, 4)),
    ],
  );
}

Widget _buildVolunteerAppHeader(
  BuildContext context, {
  bool showBack = false,
  VoidCallback? onBack,
  VoidCallback? onNotifications,
  VoidCallback? onProfile,
}) {
  return Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
    child: Row(
      children: [
        if (showBack) ...[
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onBack ?? () => Navigator.of(context).pop(),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: _cardBorder),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0C081344),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.arrow_back_rounded,
                  color: _navy,
                  size: 20,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],

        // RescueLink LK Logo Icon & Branding Text hidden with Opacity 0 so only background logo shows
        Opacity(
          opacity: 0.0,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                _logoAsset,
                width: 36,
                height: 36,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.health_and_safety_rounded,
                  color: _teal,
                  size: 32,
                ),
              ),
              const SizedBox(width: 8),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'RescueLink ',
                        style: TextStyle(
                          color: _navy,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.4,
                        ),
                      ),
                      Text(
                        'LK',
                        style: TextStyle(
                          color: _teal,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'Relief • Donate • Support',
                    style: TextStyle(
                      color: _navy,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Spacer(),

        // Notifications Icon
        _buildHeaderIcon(
          icon: Icons.notifications_none_rounded,
          onTap:
              onNotifications ??
              () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Notifications active in demo mode.'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
          showBadge: true,
        ),
        const SizedBox(width: 8),

        // Profile Icon
        _buildHeaderIcon(
          icon: Icons.person_outline_rounded,
          onTap:
              onProfile ??
              () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const VolunteerProfileScreen(),
                  ),
                );
              },
        ),
      ],
    ),
  );
}

Widget _buildHeaderIcon({
  required IconData icon,
  required VoidCallback onTap,
  bool showBadge = false,
}) {
  return Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFD8F2F6), width: 1.2),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A081344),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Icon(icon, color: _navy, size: 21),
            if (showBadge)
              Positioned(
                top: 7,
                right: 7,
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: Color(0xFFEF4444),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

Widget _buildDemoNoticeCard(String text) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    decoration: BoxDecoration(
      color: _orangeNoticeBg,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _orangeNoticeBorder, width: 1.2),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: const BoxDecoration(
            color: _orangeIcon,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: const Text(
            '!',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 13,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'DEMO / NOT LIVE',
                style: TextStyle(
                  color: _orangeText,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                text,
                style: const TextStyle(
                  color: Color(0xFF7B341E),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget _buildGreenFreeCard({
  String title = 'Volunteering is FREE',
  String subtitle =
      'There is no fee to register, offer help or join any activity.',
}) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: _greenNoticeBg,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _greenNoticeBorder, width: 1.2),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Icon(
          Icons.verified_user_outlined,
          color: _greenNoticeIcon,
          size: 24,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: _greenNoticeText,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  color: Color(0xFF14532D),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget _buildVolunteerBottomNav(BuildContext context, int activeIndex) {
  return Container(
    margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(32),
      border: Border.all(color: const Color(0xFFD6F3F7), width: 1.5),
      boxShadow: const [
        BoxShadow(
          color: Color(0x18007C80),
          blurRadius: 20,
          offset: Offset(0, 8),
        ),
      ],
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildNavPill(
          context,
          index: 0,
          label: 'Home',
          icon: Icons.home_rounded,
          active: activeIndex == 0,
          onTap: () {
            if (activeIndex != 0) {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(
                  builder: (context) => const VolunteerHomeScreen(),
                ),
                (route) => route.isFirst,
              );
            }
          },
        ),
        _buildNavPill(
          context,
          index: 1,
          label: 'Donations',
          icon: Icons.favorite_border_rounded,
          active: activeIndex == 1,
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (context) => const DonorHomeScreen()),
            );
          },
        ),
        _buildNavPill(
          context,
          index: 2,
          label: 'Activity',
          icon: Icons.show_chart_rounded,
          active: activeIndex == 2,
          onTap: () {
            if (activeIndex != 2) {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const VolunteerActivityScreen(),
                ),
              );
            }
          },
        ),
        _buildNavPill(
          context,
          index: 3,
          label: 'Profile',
          icon: Icons.person_outline_rounded,
          active: activeIndex == 3,
          onTap: () {
            if (activeIndex != 3) {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const VolunteerProfileScreen(),
                ),
              );
            }
          },
        ),
      ],
    ),
  );
}

Widget _buildNavPill(
  BuildContext context, {
  required int index,
  required String label,
  required IconData icon,
  required bool active,
  required VoidCallback onTap,
}) {
  if (active) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: _paleAqua,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: _teal, size: 20),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: _teal,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(20),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: _secondary, size: 20),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: _secondary,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
  );
}

// Gradient Primary Button
Widget _buildPrimaryButton({
  required String label,
  required VoidCallback onTap,
  IconData icon = Icons.arrow_forward_rounded,
  Color textColor = Colors.white,
  bool isOutlined = false,
}) {
  if (isOutlined) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: _emeraldTeal, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C007C80),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(28),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: _emeraldTeal,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 6),
                Icon(icon, color: _emeraldTeal, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  return Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(28),
      gradient: const LinearGradient(
        colors: [_teal, _emeraldTeal],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0x33007C80),
          blurRadius: 14,
          offset: Offset(0, 5),
        ),
      ],
    ),
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: textColor,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 6),
              Icon(icon, color: textColor, size: 20),
            ],
          ),
        ),
      ),
    ),
  );
}

// ============================================================================
// SCREEN 1 — VOLUNTEER HOME
// ============================================================================

class VolunteerHomeScreen extends StatefulWidget {
  const VolunteerHomeScreen({super.key});

  @override
  State<VolunteerHomeScreen> createState() => _VolunteerHomeScreenState();
}

class _VolunteerHomeScreenState extends State<VolunteerHomeScreen> {
  String _selectedDistrict = 'Mannar';

  @override
  Widget build(BuildContext context) {
    final offerCount = VolunteerOfferRepository.instance.offers.length;

    return Scaffold(
      backgroundColor: const Color(0xFFECF7FD),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: RescueLinkBackground(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildVolunteerAppHeader(context),
                  const SizedBox(height: 4),
                  // Header Title & Subtitle with Hero Illustration
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  'Volunteer\nHome',
                                  style: TextStyle(
                                    color: _navy,
                                    fontSize: 27,
                                    fontWeight: FontWeight.w900,
                                    height: 1.15,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                                SizedBox(height: 6),
                                Text(
                                  'Be part of community support efforts in need.',
                                  style: TextStyle(
                                    color: _secondary,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 100, height: 85),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Orange Demo Notice
                      _buildDemoNoticeCard(
                        'This is a demonstration version for academic use only. No real coordination, deployment or rescue services.',
                      ),
                      const SizedBox(height: 12),

                      // Green Volunteering is Free Card
                      _buildGreenFreeCard(),
                      const SizedBox(height: 16),

                      // Choose District Dropdown
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: _volunteerCardDecoration(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  Icons.location_on_rounded,
                                  color: _teal,
                                  size: 20,
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Choose District (Demo)',
                                  style: TextStyle(
                                    color: _navy,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF7FDFC),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFC7EAE6),
                                ),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: _selectedDistrict,
                                  isExpanded: true,
                                  icon: const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    color: _teal,
                                  ),
                                  style: const TextStyle(
                                    color: _navy,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  items: kSriLankaDistricts.map((d) {
                                    return DropdownMenuItem<String>(
                                      value: d,
                                      child: Text(d),
                                    );
                                  }).toList(),
                                  onChanged: (val) {
                                    if (val != null) {
                                      setState(() => _selectedDistrict = val);
                                    }
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Primary Action Buttons
                      _buildPrimaryButton(
                        label: 'Find Opportunities',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) =>
                                  VolunteerOpportunitiesScreen(
                                    initialDistrict: _selectedDistrict,
                                  ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 10),
                      _buildPrimaryButton(
                        label: 'Offer My Help',
                        isOutlined: true,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => VolunteerAvailabilityScreen(
                                initialDistrict: _selectedDistrict,
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 18),

                      // My Volunteer Summary (Demo)
                      const Text(
                        'My Volunteer Summary (Demo)',
                        style: TextStyle(
                          color: _navy,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _buildSummaryTile(
                              icon: Icons.calendar_today_rounded,
                              count: '$offerCount',
                              label: 'Saved\nOffers',
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const VolunteerActivityScreen(),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildSummaryTile(
                              icon: Icons.star_border_rounded,
                              count: '0',
                              label: 'Activities\n(Demo)',
                              onTap: () {},
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildSummaryTile(
                              icon: Icons.check_circle_outline_rounded,
                              count: '0',
                              label: 'Completed\n(Demo)',
                              onTap: () {},
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ),
          bottomNavigationBar: _buildVolunteerBottomNav(context, 0),
        );
  }

  Widget _buildSummaryTile({
    required IconData icon,
    required String count,
    required String label,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: _volunteerCardDecoration(),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            child: Column(
              children: [
                Icon(icon, color: _teal, size: 22),
                const SizedBox(height: 4),
                Text(
                  count,
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _secondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    height: 1.15,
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

// ============================================================================
// SCREEN 2 — VOLUNTEER OPPORTUNITIES
// ============================================================================

class VolunteerOpportunitiesScreen extends StatefulWidget {
  final String initialDistrict;

  const VolunteerOpportunitiesScreen({
    super.key,
    this.initialDistrict = 'Mannar',
  });

  @override
  State<VolunteerOpportunitiesScreen> createState() =>
      _VolunteerOpportunitiesScreenState();
}

class _VolunteerOpportunitiesScreenState
    extends State<VolunteerOpportunitiesScreen> {
  late String _district;

  @override
  void initState() {
    super.initState();
    _district = widget.initialDistrict;
  }

  @override
  Widget build(BuildContext context) {
    final bool isMannar = _district.toLowerCase() == 'mannar';
    final opportunities = isMannar
        ? kMannarOpportunities
        : <VolunteerOpportunity>[];

    return Scaffold(
      backgroundColor: const Color(0xFFECF7FD),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: RescueLinkBackground(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildVolunteerAppHeader(context, showBack: true),
                  const SizedBox(height: 4),
                  const Text(
                    'Volunteer\nOpportunities',
                    style: TextStyle(
                      color: _navy,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      height: 1.15,
                      letterSpacing: -0.4,
                    ),
                  ),
                      const SizedBox(height: 4),
                      const Text(
                        'Nearby needs and support activities (Demo).',
                        style: TextStyle(
                          color: _secondary,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // District Selector with DEMO ONLY pill
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFC7EAE6),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.location_on_rounded,
                                  color: _teal,
                                  size: 18,
                                ),
                                const SizedBox(width: 4),
                                DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: _district,
                                    icon: const Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      color: _teal,
                                      size: 18,
                                    ),
                                    style: const TextStyle(
                                      color: _navy,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                    items: kSriLankaDistricts.map((d) {
                                      return DropdownMenuItem<String>(
                                        value: d,
                                        child: Text(d),
                                      );
                                    }).toList(),
                                    onChanged: (val) {
                                      if (val != null) {
                                        setState(() => _district = val);
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _orangeNoticeBg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: _orangeNoticeBorder),
                            ),
                            child: const Text(
                              'DEMO ONLY',
                              style: TextStyle(
                                color: _orangeText,
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Info Notice
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5FBFC),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFD6F0ED)),
                        ),
                        child: const Text(
                          'These are sample opportunities for demonstration only. Not live and not from any verified agency or rescue centres.',
                          style: TextStyle(
                            color: _secondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            height: 1.3,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // List of Opportunity Cards
                      if (opportunities.isNotEmpty) ...[
                        for (final opp in opportunities) ...[
                          _buildOpportunityCard(opp),
                          const SizedBox(height: 10),
                        ],
                        const SizedBox(height: 6),
                        Center(
                          child: Text(
                            'No other opportunities at the moment (Demo).\nNew sample entries may be added.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _secondary.withValues(alpha: 0.8),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ] else ...[
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: _volunteerCardDecoration(),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.info_outline_rounded,
                                color: _teal,
                                size: 36,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'No sample opportunities for $_district',
                                style: const TextStyle(
                                  color: _navy,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Sample opportunities are currently demonstrated for Mannar district only. Please select Mannar from the dropdown above to view demo activities.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: _secondary,
                                  fontSize: 12.5,
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
          ),
          bottomNavigationBar: _buildVolunteerBottomNav(context, 0),
        );
  }

  Widget _buildOpportunityCard(VolunteerOpportunity opp) {
    return Container(
      decoration: _volunteerCardDecoration(),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) =>
                    OpportunityDetailsScreen(opportunity: opp),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 44,
                    height: 44,
                    color: _paleAqua,
                    child: Icon(opp.icon, color: _teal, size: 24),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        opp.title,
                        style: const TextStyle(
                          color: _navy,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        opp.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _secondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: _teal,
                  size: 16,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// SCREEN 3 — OPPORTUNITY DETAILS
// ============================================================================

class OpportunityDetailsScreen extends StatelessWidget {
  final VolunteerOpportunity opportunity;

  const OpportunityDetailsScreen({super.key, required this.opportunity});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFECF7FD),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: RescueLinkBackground(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildVolunteerAppHeader(context, showBack: true),
                  const SizedBox(height: 4),
                  const Text(
                    'Opportunity Details',
                    style: TextStyle(
                      color: _navy,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.4,
                    ),
                  ),
                      const SizedBox(height: 3),
                      const Text(
                        'View details of this volunteer activity (Demo).',
                        style: TextStyle(
                          color: _secondary,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Selected Opportunity Banner Card
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: _volunteerCardDecoration(),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                width: 44,
                                height: 44,
                                color: _paleAqua,
                                child: Icon(
                                  opportunity.icon,
                                  color: _teal,
                                  size: 24,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    opportunity.title,
                                    style: const TextStyle(
                                      color: _navy,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    opportunity.location,
                                    style: const TextStyle(
                                      color: _secondary,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Orange Demo Notice
                      _buildDemoNoticeCard(
                        'This is a demonstration activity only. It is not connected to any live operation, agency or rescue service.',
                      ),
                      const SizedBox(height: 12),

                      // Activity Details Card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: _volunteerCardDecoration(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Activity Details (Demo)',
                              style: TextStyle(
                                color: _navy,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              opportunity.description,
                              style: const TextStyle(
                                color: _secondary,
                                fontSize: 13,
                                height: 1.35,
                              ),
                            ),
                            const Divider(height: 22, color: Color(0xFFE2F4F7)),

                            // Rows with Icons
                            _buildDetailRow(
                              Icons.location_on_outlined,
                              'Location (Demo)',
                              opportunity.location,
                            ),
                            const SizedBox(height: 10),
                            _buildDetailRow(
                              Icons.calendar_today_outlined,
                              'Date (Demo)',
                              opportunity.dateText,
                            ),
                            const SizedBox(height: 10),
                            _buildDetailRow(
                              Icons.access_time_rounded,
                              'Time (Demo)',
                              opportunity.timeText,
                            ),
                            const SizedBox(height: 10),
                            _buildDetailRow(
                              Icons.handshake_outlined,
                              'Needed Skills (Example)',
                              opportunity.neededSkills,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Volunteering is Free Card
                      _buildGreenFreeCard(
                        title: 'Volunteering is FREE',
                        subtitle:
                            'There is no payment or fee for this activity.',
                      ),
                      const SizedBox(height: 18),

                      // Button to Screen 4
                      _buildPrimaryButton(
                        label: 'Offer My Help for This Activity',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => VolunteerAvailabilityScreen(
                                initialOpportunity: opportunity.title,
                                initialDistrict: 'Mannar',
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
          ),
          bottomNavigationBar: _buildVolunteerBottomNav(context, 0),
        );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: _teal, size: 18),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: _navy,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                style: const TextStyle(
                  color: _secondary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// SCREEN 4 — VOLUNTEER AVAILABILITY & SKILLS
// ============================================================================

class VolunteerAvailabilityScreen extends StatefulWidget {
  final String? initialOpportunity;
  final String initialDistrict;

  const VolunteerAvailabilityScreen({
    super.key,
    this.initialOpportunity,
    this.initialDistrict = 'Mannar',
  });

  @override
  State<VolunteerAvailabilityScreen> createState() =>
      _VolunteerAvailabilityScreenState();
}

class _VolunteerAvailabilityScreenState
    extends State<VolunteerAvailabilityScreen> {
  final _formKey = GlobalKey<FormState>();

  final Set<String> _selectedSkills = {'Organizing Items', 'Basic Packing'};

  final Set<String> _selectedHelpTypes = {'Sorting & Distribution'};

  late String _district;
  final TextEditingController _preferredAreaController = TextEditingController(
    text: 'Mannar Town',
  );

  DateTimeRange _selectedDateRange = DateTimeRange(
    start: DateTime.now(),
    end: DateTime.now().add(const Duration(days: 2)),
  );

  bool _allowContactSharing = true;

  final List<String> _allSkills = [
    'Organizing Items',
    'Basic Packing',
    'Driving Support',
    'First Aid (Basic)',
    'Communication',
    'Other',
  ];

  final List<String> _allHelpTypes = [
    'Sorting & Distribution',
    'Packing Supplies',
    'Logistics Support',
    'Community Support',
  ];

  @override
  void initState() {
    super.initState();
    _district = widget.initialDistrict;
    if (widget.initialOpportunity != null) {
      if (widget.initialOpportunity!.contains('Sorting')) {
        _selectedHelpTypes.add('Sorting & Distribution');
      } else if (widget.initialOpportunity!.contains('Packing')) {
        _selectedHelpTypes.add('Packing Supplies');
      } else if (widget.initialOpportunity!.contains('Logistics')) {
        _selectedHelpTypes.add('Logistics Support');
      } else if (widget.initialOpportunity!.contains('Community')) {
        _selectedHelpTypes.add('Community Support');
      }
    }
  }

  @override
  void dispose() {
    _preferredAreaController.dispose();
    super.dispose();
  }

  String _formatDateRange(DateTimeRange range) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final s = '${months[range.start.month - 1]} ${range.start.day}';
    final e =
        '${months[range.end.month - 1]} ${range.end.day}, ${range.end.year}';
    return '$s - $e';
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
      initialDateRange: _selectedDateRange,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: _emeraldTeal,
              onPrimary: Colors.white,
              onSurface: _navy,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() => _selectedDateRange = picked);
    }
  }

  void _proceedToReview() {
    if (_selectedSkills.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one skill.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (_selectedHelpTypes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one type of help.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final oppTitle =
        widget.initialOpportunity ??
        (_selectedHelpTypes.isNotEmpty
            ? '${_selectedHelpTypes.first} (DEMO)'
            : 'General Volunteer (DEMO)');

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ReviewVolunteerOfferScreen(
          opportunityTitle: oppTitle,
          skills: _selectedSkills.toList(),
          helpTypes: _selectedHelpTypes.toList(),
          district: _district,
          preferredArea: _preferredAreaController.text.trim().isEmpty
              ? 'Not Specified'
              : _preferredAreaController.text.trim(),
          availabilityDates: _formatDateRange(_selectedDateRange),
          allowContactSharing: _allowContactSharing,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFECF7FD),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: RescueLinkBackground(
            child: Form(
              key: _formKey,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildVolunteerAppHeader(context, showBack: true),
                    const SizedBox(height: 4),
                    const Text(
                      'Volunteer Availability & Skills',
                      style: TextStyle(
                        color: _navy,
                        fontSize: 22,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 3),
                        const Text(
                          'Share your availability and skills for this opportunity.',
                          style: TextStyle(
                            color: _secondary,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Orange Demo Notice
                        _buildDemoNoticeCard(
                          'This information is saved locally on your device for demonstration only. It is not sent to any real system.',
                        ),
                        const SizedBox(height: 14),

                        // 1. Your Skills
                        _buildSectionHeader(
                          '1. Your Skills (Select all that apply)',
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _allSkills.map((skill) {
                            final selected = _selectedSkills.contains(skill);
                            return _buildCheckboxChip(
                              label: skill,
                              selected: selected,
                              onTap: () {
                                setState(() {
                                  if (selected) {
                                    _selectedSkills.remove(skill);
                                  } else {
                                    _selectedSkills.add(skill);
                                  }
                                });
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 16),

                        // 2. Type of Help
                        _buildSectionHeader(
                          '2. Type of Help (Select one or more)',
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _allHelpTypes.map((type) {
                            final selected = _selectedHelpTypes.contains(type);
                            return _buildCheckboxChip(
                              label: type,
                              selected: selected,
                              onTap: () {
                                setState(() {
                                  if (selected) {
                                    _selectedHelpTypes.remove(type);
                                  } else {
                                    _selectedHelpTypes.add(type);
                                  }
                                });
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 16),

                        // 3. District
                        _buildSectionHeader('3. District *'),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: _volunteerCardDecoration(),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _district,
                              isExpanded: true,
                              icon: const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: _teal,
                              ),
                              style: const TextStyle(
                                color: _navy,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                              items: kSriLankaDistricts.map((d) {
                                return DropdownMenuItem<String>(
                                  value: d,
                                  child: Text(d),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _district = val);
                                }
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // 4. Preferred Area
                        _buildSectionHeader('4. Preferred Area (Optional)'),
                        const SizedBox(height: 6),
                        Container(
                          decoration: _volunteerCardDecoration(),
                          child: TextFormField(
                            controller: _preferredAreaController,
                            style: const TextStyle(
                              color: _navy,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                            decoration: InputDecoration(
                              hintText: 'e.g. Mannar Town, Nanaddan',
                              hintStyle: TextStyle(
                                color: _secondary.withValues(alpha: 0.6),
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // 5. Your Available Dates
                        _buildSectionHeader('5. Your Available Dates *'),
                        const SizedBox(height: 6),
                        InkWell(
                          onTap: _pickDateRange,
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: _volunteerCardDecoration(),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.calendar_today_rounded,
                                  color: _teal,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _formatDateRange(_selectedDateRange),
                                    style: const TextStyle(
                                      color: _navy,
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.edit_calendar_rounded,
                                  color: _teal,
                                  size: 20,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // 6. Contact Sharing
                        _buildSectionHeader('6. Contact Sharing (Optional)'),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: _volunteerCardDecoration(),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: const [
                                    Text(
                                      'Allow sharing of your phone number only with authorized coordination roles (Demo only).',
                                      style: TextStyle(
                                        color: _navy,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        height: 1.25,
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Your number will never be shown publicly.',
                                      style: TextStyle(
                                        color: _secondary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Switch(
                                value: _allowContactSharing,
                                activeThumbColor: _emeraldTeal,
                                onChanged: (val) {
                                  setState(() => _allowContactSharing = val);
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Review My Offer Button
                        _buildPrimaryButton(
                          label: 'Review My Offer',
                          onTap: _proceedToReview,
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          bottomNavigationBar: _buildVolunteerBottomNav(context, 0),
        );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: _navy,
        fontSize: 14.5,
        fontWeight: FontWeight.w800,
      ),
    );
  }

  Widget _buildCheckboxChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? _paleAqua : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? _teal : const Color(0xFFC7EAE6),
            width: selected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              selected
                  ? Icons.check_box_rounded
                  : Icons.check_box_outline_blank,
              color: selected ? _teal : _secondary,
              size: 18,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: selected ? _navy : _secondary,
                fontSize: 13,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// SCREEN 5 — REVIEW VOLUNTEER OFFER
// ============================================================================

class ReviewVolunteerOfferScreen extends StatelessWidget {
  final String opportunityTitle;
  final List<String> skills;
  final List<String> helpTypes;
  final String district;
  final String preferredArea;
  final String availabilityDates;
  final bool allowContactSharing;

  const ReviewVolunteerOfferScreen({
    super.key,
    required this.opportunityTitle,
    required this.skills,
    required this.helpTypes,
    required this.district,
    required this.preferredArea,
    required this.availabilityDates,
    required this.allowContactSharing,
  });

  void _saveOffer(BuildContext context) {
    final now = DateTime.now();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final hour = now.hour > 12
        ? now.hour - 12
        : (now.hour == 0 ? 12 : now.hour);
    final period = now.hour >= 12 ? 'PM' : 'AM';
    final minute = now.minute.toString().padLeft(2, '0');
    final formattedTime =
        '${months[now.month - 1]} ${now.day}, ${now.year}, $hour:$minute $period';

    final offer = VolunteerOffer(
      id: 'offer_${now.millisecondsSinceEpoch}',
      opportunityTitle: opportunityTitle,
      skills: skills,
      helpTypes: helpTypes,
      district: district,
      preferredArea: preferredArea,
      availabilityDates: availabilityDates,
      allowContactSharing: allowContactSharing,
      savedDateTime: formattedTime,
      status: 'Not Sent',
    );

    VolunteerOfferRepository.instance.addOffer(offer);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Offer saved on this device (Demo).'),
        backgroundColor: _teal,
        behavior: SnackBarBehavior.floating,
      ),
    );

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const VolunteerActivityScreen()),
      (route) => route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFECF7FD),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: RescueLinkBackground(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildVolunteerAppHeader(context, showBack: true),
                  const SizedBox(height: 4),
                  const Text(
                    'Review Volunteer Offer',
                    style: TextStyle(
                      color: _navy,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.4,
                    ),
                  ),
                      const SizedBox(height: 3),
                      const Text(
                        'Check your details before saving (Demo).',
                        style: TextStyle(
                          color: _secondary,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Orange Demo Notice
                      _buildDemoNoticeCard(
                        'This is a demonstration flow. Your details will be saved locally on this device only.',
                      ),
                      const SizedBox(height: 14),

                      // Details Card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: _volunteerCardDecoration(),
                        child: Column(
                          children: [
                            _buildReviewRow(
                              Icons.handshake_outlined,
                              'Opportunity',
                              opportunityTitle,
                            ),
                            const Divider(height: 20, color: Color(0xFFE2F4F7)),
                            _buildReviewRow(
                              Icons.star_outline_rounded,
                              'Skills',
                              skills.join(', '),
                            ),
                            const Divider(height: 20, color: Color(0xFFE2F4F7)),
                            _buildReviewRow(
                              Icons.volunteer_activism_outlined,
                              'Type of Help',
                              helpTypes.join(', '),
                            ),
                            const Divider(height: 20, color: Color(0xFFE2F4F7)),
                            _buildReviewRow(
                              Icons.location_on_outlined,
                              'District',
                              district,
                            ),
                            const Divider(height: 20, color: Color(0xFFE2F4F7)),
                            _buildReviewRow(
                              Icons.near_me_outlined,
                              'Preferred Area',
                              preferredArea,
                            ),
                            const Divider(height: 20, color: Color(0xFFE2F4F7)),
                            _buildReviewRow(
                              Icons.calendar_today_outlined,
                              'Availability',
                              availabilityDates,
                            ),
                            const Divider(height: 20, color: Color(0xFFE2F4F7)),
                            _buildReviewRow(
                              Icons.phone_outlined,
                              'Contact Sharing',
                              allowContactSharing
                                  ? 'Yes — Share with authorized coordination roles (Demo only)'
                                  : 'No — Keep confidential',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Privacy & Use Notice
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: _greenNoticeBg,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _greenNoticeBorder,
                            width: 1.2,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Icon(
                              Icons.shield_outlined,
                              color: _greenNoticeIcon,
                              size: 22,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Privacy & Use (Demo)',
                                    style: TextStyle(
                                      color: _greenNoticeText,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Your information is saved only on this device for demonstration. No real coordination, assignment or deployment will take place.',
                                    style: TextStyle(
                                      color: Color(0xFF14532D),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500,
                                      height: 1.25,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Save on This Device Button
                      _buildPrimaryButton(
                        label: 'Save on This Device (Demo)',
                        icon: Icons.save_alt_rounded,
                        onTap: () => _saveOffer(context),
                      ),
                      const SizedBox(height: 8),

                      // Edit Details Button
                      Center(
                        child: TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text(
                            'Edit Details',
                            style: TextStyle(
                              color: _teal,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                  ),
                ),
              ),
            ),
          ),
          bottomNavigationBar: _buildVolunteerBottomNav(context, 0),
        );
  }

  Widget _buildReviewRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: _teal, size: 18),
        const SizedBox(width: 8),
        SizedBox(
          width: 105,
          child: Text(
            label,
            style: const TextStyle(
              color: _navy,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: _secondary,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// SCREEN 6 — MY VOLUNTEER ACTIVITY
// ============================================================================

class VolunteerActivityScreen extends StatefulWidget {
  const VolunteerActivityScreen({super.key});

  @override
  State<VolunteerActivityScreen> createState() =>
      _VolunteerActivityScreenState();
}

class _VolunteerActivityScreenState extends State<VolunteerActivityScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final offers = VolunteerOfferRepository.instance.offers;

    return Scaffold(
      backgroundColor: const Color(0xFFECF7FD),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: RescueLinkBackground(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildVolunteerAppHeader(context),
                  const SizedBox(height: 4),
                  const Text(
                    'My Volunteer Activity',
                    style: TextStyle(
                      color: _navy,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'Your volunteer offers saved on this device (Demo).',
                    style: TextStyle(
                      color: _secondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Orange Demo Notice
                  _buildDemoNoticeCard(
                    'This is a local record for demonstration only. It is not sent to any live system or coordination centre.',
                  ),
                  const SizedBox(height: 12),

                  // Tabs: Saved Offers & Activity History
                  Container(
                    height: 42,
                    decoration: BoxDecoration(
                      color: const Color(0xFFDFF5F8),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      indicator: BoxDecoration(
                        color: _emeraldTeal,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      labelColor: Colors.white,
                      unselectedLabelColor: _secondary,
                      labelStyle: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                      unselectedLabelStyle: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                      tabs: [
                        Tab(text: 'Saved Offers (${offers.length})'),
                        const Tab(text: 'Activity History (0)'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Tab Views
                  SizedBox(
                    height: offers.isEmpty
                        ? 260
                        : (offers.length * 150.0 + 80).clamp(260.0, 700.0),
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        // Tab 1: Saved Offers
                        offers.isNotEmpty
                            ? ListView.separated(
                                physics: const NeverScrollableScrollPhysics(),
                                shrinkWrap: true,
                                itemCount: offers.length,
                                separatorBuilder: (context, index) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  final item = offers[index];
                                  return _buildOfferCard(item);
                                },
                              )
                            : _buildEmptyState(
                                'No saved offers yet. Offer your help to see saved entries here.',
                              ),

                        // Tab 2: Activity History (0)
                        _buildEmptyState(
                          'No activity history yet (Demo). Once coordination is active in a production release, verified assignments will appear here.',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: _buildVolunteerBottomNav(context, 2),
    );
  }

  Widget _buildEmptyState(String text) {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(20),
        padding: const EdgeInsets.all(24),
        decoration: _volunteerCardDecoration(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.inbox_outlined, color: _teal, size: 36),
            const SizedBox(height: 10),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _secondary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOfferCard(VolunteerOffer offer) {
    return Container(
      decoration: _volunteerCardDecoration(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  offer.opportunityTitle,
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _statusNotSentBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Not Sent',
                  style: TextStyle(
                    color: _statusNotSentFg,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _buildInfoLine(
            Icons.access_time_rounded,
            'Saved on: ${offer.savedDateTime}',
          ),
          const SizedBox(height: 4),
          _buildInfoLine(
            Icons.location_on_outlined,
            'District: ${offer.district}',
          ),
          const SizedBox(height: 4),
          _buildInfoLine(
            Icons.near_me_outlined,
            'Preferred Area: ${offer.preferredArea}',
          ),
          const SizedBox(height: 4),
          _buildInfoLine(
            Icons.calendar_today_outlined,
            'Availability: ${offer.availabilityDates}',
          ),
          const SizedBox(height: 12),

          // Status Explanation Card
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF7FDFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFD6F0ED)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  color: _orangeIcon,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Status: Not Sent',
                        style: TextStyle(
                          color: _navy,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 1),
                      Text(
                        'Your offer is saved on this device. It will show as "Sent" only when a real server acknowledges it (not available in this demo).',
                        style: TextStyle(
                          color: _secondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoLine(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, color: _teal, size: 16),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: _secondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// SCREEN 7 — VOLUNTEER PROFILE
// ============================================================================

class VolunteerProfileScreen extends StatefulWidget {
  const VolunteerProfileScreen({super.key});

  @override
  State<VolunteerProfileScreen> createState() => _VolunteerProfileScreenState();
}

class _VolunteerProfileScreenState extends State<VolunteerProfileScreen> {
  @override
  Widget build(BuildContext context) {
    final profile = VolunteerProfileRepository.instance.profile;
    final offersCount = VolunteerOfferRepository.instance.offers.length;

    return Scaffold(
      backgroundColor: const Color(0xFFECF7FD),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: RescueLinkBackground(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildVolunteerAppHeader(context),
                  const SizedBox(height: 4),
                  const Text(
                    'Volunteer Profile',
                    style: TextStyle(
                          color: _navy,
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'Your volunteer information (Demo).',
                        style: TextStyle(
                          color: _secondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Avatar & Name Card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: _volunteerCardDecoration(),
                        child: Row(
                          children: [
                            Container(
                              width: 54,
                              height: 54,
                              decoration: const BoxDecoration(
                                color: _paleAqua,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.person_rounded,
                                color: _teal,
                                size: 32,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    profile.displayName,
                                    style: const TextStyle(
                                      color: _navy,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _orangeNoticeBg,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Text(
                                      'DEMO / NOT LIVE',
                                      style: TextStyle(
                                        color: _orangeText,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Profile Details Card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: _volunteerCardDecoration(),
                        child: Column(
                          children: [
                            _buildProfileRow(
                              Icons.favorite_border_rounded,
                              'Interests',
                              profile.interests.join(', '),
                            ),
                            const Divider(height: 22, color: Color(0xFFE2F4F7)),
                            _buildProfileRow(
                              Icons.star_outline_rounded,
                              'Skills',
                              profile.skills.join(', '),
                            ),
                            const Divider(height: 22, color: Color(0xFFE2F4F7)),
                            _buildProfileRow(
                              Icons.location_on_outlined,
                              'Chosen Districts',
                              profile.district,
                            ),
                            const Divider(height: 22, color: Color(0xFFE2F4F7)),
                            _buildProfileRow(
                              Icons.lock_outline_rounded,
                              'Contact Privacy',
                              profile.allowContactSharing
                                  ? 'Share only with authorized roles (Demo only)'
                                  : 'Private',
                            ),
                            const Divider(height: 22, color: Color(0xFFE2F4F7)),
                            _buildProfileRow(
                              Icons.inventory_2_outlined,
                              'Saved Offers',
                              '$offersCount offer (Demo)',
                            ),
                            const Divider(height: 22, color: Color(0xFFE2F4F7)),
                            _buildProfileRow(
                              Icons.settings_outlined,
                              'Settings',
                              'App preferences (Demo)',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Edit Profile Button
                      _buildPrimaryButton(
                        label: 'Edit Profile',
                        onTap: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) =>
                                  const EditVolunteerProfileScreen(),
                            ),
                          );
                          setState(() {});
                        },
                      ),
                      const SizedBox(height: 14),
                    ],
                  ),
                ),
              ),
            ),
          ),
          bottomNavigationBar: _buildVolunteerBottomNav(context, 3),
        );
  }

  Widget _buildProfileRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: _teal, size: 20),
        const SizedBox(width: 10),
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: const TextStyle(
              color: _navy,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: _secondary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// SCREEN 8 — EDIT VOLUNTEER PROFILE
// ============================================================================

class EditVolunteerProfileScreen extends StatefulWidget {
  const EditVolunteerProfileScreen({super.key});

  @override
  State<EditVolunteerProfileScreen> createState() =>
      _EditVolunteerProfileScreenState();
}

class _EditVolunteerProfileScreenState
    extends State<EditVolunteerProfileScreen> {
  late TextEditingController _nameController;
  late Set<String> _interests;
  late Set<String> _skills;
  late String _district;
  late Set<String> _languages;
  late bool _allowContactSharing;

  final List<String> _allInterests = [
    'Relief support',
    'Community help',
    'Logistics support',
    'Other',
  ];

  final List<String> _allSkills = [
    'Organizing items',
    'Basic packing',
    'Driving support',
    'First Aid (Basic)',
  ];

  final List<String> _allLanguages = ['English', 'Sinhala', 'Tamil'];

  @override
  void initState() {
    super.initState();
    final p = VolunteerProfileRepository.instance.profile;
    _nameController = TextEditingController(text: p.displayName);
    _interests = Set.from(p.interests);
    _skills = Set.from(p.skills);
    _district = p.district;
    _languages = Set.from(p.languages);
    _allowContactSharing = p.allowContactSharing;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _saveProfile() {
    final p = VolunteerProfileRepository.instance.profile;
    p.displayName = _nameController.text.trim().isEmpty
        ? 'Demo Volunteer'
        : _nameController.text.trim();
    p.interests = _interests.toList();
    p.skills = _skills.toList();
    p.district = _district;
    p.languages = _languages.toList();
    p.allowContactSharing = _allowContactSharing;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Profile saved locally (Demo).'),
        backgroundColor: _teal,
        behavior: SnackBarBehavior.floating,
      ),
    );

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFECF7FD),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: RescueLinkBackground(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildVolunteerAppHeader(context, showBack: true),
                  const SizedBox(height: 4),
                  const Text(
                    'Edit Volunteer Profile',
                    style: TextStyle(
                      color: _navy,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.4,
                    ),
                  ),
                      const SizedBox(height: 3),
                      const Text(
                        'Update your volunteer information (Demo).',
                        style: TextStyle(
                          color: _secondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Orange Demo Notice
                      _buildDemoNoticeCard(
                        'This information is saved locally on your device for demonstration only.',
                      ),
                      const SizedBox(height: 14),

                      // Display Name
                      const Text(
                        'Display Name (Optional)',
                        style: TextStyle(
                          color: _navy,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        decoration: _volunteerCardDecoration(),
                        child: TextFormField(
                          controller: _nameController,
                          style: const TextStyle(
                            color: _navy,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                          decoration: const InputDecoration(
                            hintText: 'Demo Volunteer',
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Interests
                      const Text(
                        'Interests (Select all that apply)',
                        style: TextStyle(
                          color: _navy,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _allInterests.map((interest) {
                          final selected = _interests.contains(interest);
                          return _buildFilterChip(
                            label: interest,
                            selected: selected,
                            onTap: () {
                              setState(() {
                                if (selected) {
                                  _interests.remove(interest);
                                } else {
                                  _interests.add(interest);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),

                      // Skills
                      const Text(
                        'Skills (Select all that apply)',
                        style: TextStyle(
                          color: _navy,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _allSkills.map((skill) {
                          final selected = _skills.contains(skill);
                          return _buildFilterChip(
                            label: skill,
                            selected: selected,
                            onTap: () {
                              setState(() {
                                if (selected) {
                                  _skills.remove(skill);
                                } else {
                                  _skills.add(skill);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),

                      // Preferred Area (District)
                      const Text(
                        'Preferred Area (District)',
                        style: TextStyle(
                          color: _navy,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: _volunteerCardDecoration(),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _district,
                            isExpanded: true,
                            icon: const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: _teal,
                            ),
                            style: const TextStyle(
                              color: _navy,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                            items: kSriLankaDistricts.map((d) {
                              return DropdownMenuItem<String>(
                                value: d,
                                child: Text(d),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _district = val);
                              }
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Languages
                      const Text(
                        'Languages (Select all that apply)',
                        style: TextStyle(
                          color: _navy,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _allLanguages.map((lang) {
                          final selected = _languages.contains(lang);
                          return _buildFilterChip(
                            label: lang,
                            selected: selected,
                            onTap: () {
                              setState(() {
                                if (selected) {
                                  _languages.remove(lang);
                                } else {
                                  _languages.add(lang);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),

                      // Contact Sharing
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: _volunteerCardDecoration(),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Allow sharing of my phone number only with authorized coordination roles (Demo).',
                                style: TextStyle(
                                  color: _navy,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Switch(
                              value: _allowContactSharing,
                              activeThumbColor: _emeraldTeal,
                              onChanged: (val) {
                                setState(() => _allowContactSharing = val);
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Save Locally Button
                      _buildPrimaryButton(
                        label: 'Save Locally (Demo)',
                        icon: Icons.save_alt_rounded,
                        onTap: _saveProfile,
                      ),
                      const SizedBox(height: 14),
                    ],
                  ),
                ),
              ),
            ),
          ),
          bottomNavigationBar: _buildVolunteerBottomNav(context, 3),
        );
  }

  Widget _buildFilterChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? _paleAqua : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? _teal : const Color(0xFFC7EAE6),
            width: selected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              selected
                  ? Icons.check_box_rounded
                  : Icons.check_box_outline_blank,
              color: selected ? _teal : _secondary,
              size: 18,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: selected ? _navy : _secondary,
                fontSize: 13,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
