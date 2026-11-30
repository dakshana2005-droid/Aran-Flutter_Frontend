import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../l10n/nearfix_localizations.dart';
import '../../../../shared/widgets/app_button.dart';
import '../models/customer_demo_profile.dart';
import '../widgets/customer_information_page.dart';
import 'customer_help_support_screen.dart';

class CustomerAboutNearFixScreen extends StatefulWidget {
  const CustomerAboutNearFixScreen({super.key});

  @override
  State<CustomerAboutNearFixScreen> createState() =>
      _CustomerAboutNearFixScreenState();
}

class _CustomerAboutNearFixScreenState
    extends State<CustomerAboutNearFixScreen> {
  late final _projectVersion = _readProjectVersion();

  Future<String?> _readProjectVersion() async {
    try {
      final config = await rootBundle.loadString('pubspec.yaml');
      return RegExp(
        r'^version:[ \t]*(\S+)',
        multiLine: true,
      ).firstMatch(config)?.group(1);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) => CustomerInformationPage(
    title: 'About NearFix',
    children: [
      Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/icons/nearfix/nearfix_tools_logo.png',
                width: 28,
                height: 28,
                fit: BoxFit.contain,
                excludeFromSemantics: true,
              ),
              const SizedBox(width: 8),
              const Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: 'Near',
                      style: TextStyle(color: Color(0xFF10182B)),
                    ),
                    TextSpan(
                      text: 'Fix',
                      style: TextStyle(color: Color(0xFFFF5900)),
                    ),
                  ],
                ),
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 22),
              ),
            ],
          ),
        ),
      ),
      const NearFixCustomerText(
        'Local Services. Made Simple.',
        textAlign: TextAlign.center,
      ),
      const Center(child: Chip(label: NearFixCustomerText('Academic Project'))),
      const SizedBox(height: 8),
      const _InformationSection(
        icon: Icons.groups_outlined,
        title: 'Who We Are',
        description: 'NearFix is a Sri Lankan service platform designed to connect customers with nearby service professionals and simplify everyday service bookings.',
      ),
      const _InformationSection(
        icon: Icons.flag_outlined,
        title: 'Our Mission',
        description: 'Our mission is to make finding, booking and managing local services easier, more convenient and transparent.',
      ),
      CustomerInfoCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CustomerSectionTitle('Key Features'),
            for (final (icon, title, detail) in [
              (
                Icons.search_rounded,
                'Nearby Service Discovery',
                'Browse demo service categories and providers.',
              ),
              (
                Icons.badge_outlined,
                'Service Provider Profiles',
                'View demo provider profiles and reviews.',
              ),
              (
                Icons.event_available_outlined,
                'Easy Service Booking',
                'Booking requests run in the local demo.',
              ),
              (
                Icons.receipt_long_outlined,
                'Itemized Quotations',
                'Review example quotations and charges.',
              ),
              (
                Icons.timeline_rounded,
                'Job Status Tracking',
                'View updates on demo bookings.',
              ),
              (
                Icons.notifications_none_rounded,
                'Customer Notifications',
                'The inbox shows demo notifications. Live delivery is pending.',
              ),
              (
                Icons.bookmark_border_rounded,
                'Saved Addresses',
                'Manage addresses in the local customer preview.',
              ),
              (
                Icons.translate_rounded,
                'Multilingual Interface',
                'English and Tamil are available.',
              ),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CustomerInfoIcon(icon, radius: 16),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          NearFixCustomerText(
                            title,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          NearFixCustomerText(detail),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      const CustomerInfoCard(
        highlight: true,
        child: Column(
          children: [
            CustomerInfoIcon(Icons.groups_outlined),
            CustomerSectionTitle('DESIGNED & DEVELOPED BY'),
            Text(
              'Team Olympus',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            NearFixCustomerText('Sri Lanka'),
            NearFixCustomerText('Academic Software Project'),
          ],
        ),
      ),
      CustomerInfoCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CustomerSectionTitle('App Information'),
            const _AppDetail('Application Name', 'NearFix', translate: false),
            const _AppDetail('Project Team', 'Team Olympus', translate: false),
            const _AppDetail('Project Type', 'Academic Software Project'),
            const _AppDetail('Country', 'Sri Lanka'),
            const _AppDetail('Supported Languages', 'English and Tamil'),
            const _AppDetail('Sinhala', 'Coming Soon'),
            FutureBuilder<String?>(
              future: _projectVersion,
              builder: (context, snapshot) {
                final version = snapshot.data;
                return version == null
                    ? const SizedBox.shrink()
                    : _AppDetail('Project Version', version, translate: false);
              },
            ),
          ],
        ),
      ),
    ],
  );
}

class _AppDetail extends StatelessWidget {
  const _AppDetail(this.title, this.value, {this.translate = true});
  final String title;
  final String value;
  final bool translate;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: NearFixCustomerText(
            title,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: translate ? NearFixCustomerText(value) : Text(value)),
      ],
    ),
  );
}

class CustomerPrivacyPolicyScreen extends StatelessWidget {
  const CustomerPrivacyPolicyScreen({super.key, this.profile});
  final CustomerDemoProfile? profile;

  @override
  Widget build(BuildContext context) => CustomerInformationPage(
    title: 'Privacy Policy',
    children: [
      const Center(
        child: CustomerInfoIcon(Icons.verified_user_outlined, radius: 27),
      ),
      const SizedBox(height: 8),
      const NearFixCustomerText(
        'Your Privacy Matters',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
      ),
      const NearFixCustomerText(
        'Understand how your personal information is intended to be handled.',
        textAlign: TextAlign.center,
      ),
      const Center(child: Chip(label: NearFixCustomerText('Draft Policy'))),
      const SizedBox(height: 8),
      for (final (icon, title, description) in const [
        (
          Icons.list_alt_outlined,
          'Information We Collect',
          'Depending on the features used, NearFix may require account details, contact information, saved addresses, location information, booking details and quotation information.',
        ),
        (
          Icons.info_outline_rounded,
          'How Information Is Used',
          'Information is intended to support account management, nearby service discovery, bookings, quotations, job tracking and service updates.',
        ),
        (
          Icons.location_on_outlined,
          'Location Privacy',
          'Location access should depend on your permission. You should be able to manage access and choose a location manually where supported. Precise location should only be used when necessary for the service.',
        ),
        (
          Icons.share_outlined,
          'Information Sharing',
          'Only information necessary for an authorized booking should be shared with its service provider. Contact details and private addresses should never be public.',
        ),
        (
          Icons.lock_outline_rounded,
          'Data Security',
          'Personal information should be protected through appropriate authentication, authorization, access controls and secure handling.',
        ),
        (
          Icons.credit_card_outlined,
          'Payment Information',
          'The current payment flow is simulated. Future payment integration should use authorized payment mechanisms. The customer app should never collect or store raw payment card credentials.',
        ),
        (
          Icons.tune_rounded,
          'Your Privacy Choices',
          'Customers should be able to manage their profiles, saved addresses, location permissions and available notification preferences.',
        ),
        (
          Icons.delete_outline_rounded,
          'Data Retention and Deletion',
          'Data retention periods and account deletion procedures require project team review and approval.',
        ),
        (
          Icons.headset_mic_outlined,
          'Contact Us',
          'Privacy questions may be directed to Help & Support when the support service becomes available.',
        ),
      ])
        _InformationSection(icon: icon, title: title, description: description),
      AppButton.gradient(
        fitText: true,
        text: context.customerLabel('Help & Support'),
        onPressed: () => openCustomerPage<void>(
          context,
          CustomerHelpSupportScreen(profile: profile),
        ),
      ),
      const SizedBox(height: 12),
      const CustomerInfoCard(
        highlight: true,
        child: NearFixCustomerText(
          'This is a proposed academic project privacy policy, pending review and approval. Actual data handling practices depend on the implemented features and backend integration.',
        ),
      ),
    ],
  );
}

class _InformationSection extends StatelessWidget {
  const _InformationSection({
    required this.icon,
    required this.title,
    required this.description,
  });
  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) => CustomerInfoCard(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CustomerInfoIcon(icon),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CustomerSectionTitle(title),
              NearFixCustomerText(description),
            ],
          ),
        ),
      ],
    ),
  );
}
