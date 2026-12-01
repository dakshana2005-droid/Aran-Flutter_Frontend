import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/nearfix_localizations.dart';
import '../../../../shared/widgets/app_button.dart';
import '../models/customer_demo_profile.dart';
import '../widgets/customer_information_page.dart';

enum _HelpCategory { booking, payment, account }

const _faqs = [
  (
    _HelpCategory.booking,
    'How do I book a service?',
    'Browse available services, select a professional and submit a booking request.',
  ),
  (
    _HelpCategory.booking,
    'How do I cancel a booking?',
    'Open My Bookings and check the cancellation options for the selected booking.',
  ),
  (
    _HelpCategory.payment,
    'How do payments work?',
    'Review the itemized quotation and approve the agreed charges. Payments in this preview are simulated.',
  ),
  (
    _HelpCategory.booking,
    'How do I track my booking?',
    'Open My Bookings to see your booking details and job status.',
  ),
  (
    _HelpCategory.booking,
    'What if I have a problem with a service?',
    'Keep your booking details and use Report an Issue to describe the problem. The form cannot send reports yet.',
  ),
  (
    _HelpCategory.account,
    'How do I update my profile?',
    'Open My Account and select Edit Profile. Changes are saved in the local preview.',
  ),
  (
    _HelpCategory.account,
    'How do I change my language?',
    'Open Language Settings and save English or Tamil.',
  ),
];

class CustomerHelpSupportScreen extends StatefulWidget {
  const CustomerHelpSupportScreen({super.key, this.profile});
  final CustomerDemoProfile? profile;

  @override
  State<CustomerHelpSupportScreen> createState() =>
      _CustomerHelpSupportScreenState();
}

class _CustomerHelpSupportScreenState extends State<CustomerHelpSupportScreen> {
  final _search = TextEditingController();
  _HelpCategory? _category;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _openReport() {
    FocusScope.of(context).unfocus();
    openCustomerPage<void>(
      context,
      CustomerReportIssueScreen(profile: widget.profile),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final matches = _faqs.where((faq) {
      final (category, question, answer) = faq;
      final words =
          '$question $answer ${context.customerLabel(question)} ${context.customerLabel(answer)}';
      return (_category == null || _category == category) &&
          words.toLowerCase().contains(query);
    }).toList();
    return CustomerInformationPage(
      title: 'Help & Support',
      children: [
        const Center(
          child: CustomerInfoIcon(Icons.headset_mic_outlined, radius: 27),
        ),
        const SizedBox(height: 8),
        const NearFixCustomerText(
          'How can we help you?',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: AppTheme.darkNavy,
          ),
        ),
        const NearFixCustomerText(
          'Find answers and get help with NearFix.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey('customer_help_search'),
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: context.customerLabel('Search for help...'),
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _search.text.isEmpty
                ? null
                : IconButton(
                    tooltip: context.customerLabel('Clear search'),
                    onPressed: () => setState(_search.clear),
                    icon: const Icon(Icons.close_rounded),
                  ),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) => Wrap(
            spacing: 8,
            children: [
              for (final (icon, label, category) in [
                (
                  Icons.calendar_today_outlined,
                  'Booking Help',
                  _HelpCategory.booking,
                ),
                (
                  Icons.account_balance_wallet_outlined,
                  'Payment Help',
                  _HelpCategory.payment,
                ),
                (
                  Icons.person_outline_rounded,
                  'Account Help',
                  _HelpCategory.account,
                ),
                (Icons.flag_outlined, 'Report an Issue', null),
              ])
                SizedBox(
                  width: (constraints.maxWidth - 8) / 2,
                  child: CustomerInfoCard(
                    padding: EdgeInsets.zero,
                    highlight: category != null && _category == category,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: category == null
                          ? _openReport
                          : () => setState(() {
                              _category = _category == category
                                  ? null
                                  : category;
                            }),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          children: [
                            CustomerInfoIcon(icon),
                            const SizedBox(height: 5),
                            NearFixCustomerText(
                              label,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const CustomerSectionTitle('Frequently Asked Questions'),
        if (matches.isEmpty)
          const CustomerInfoCard(
            child: NearFixCustomerText('No matching help articles.'),
          ),
        for (final (_, question, answer) in matches)
          CustomerInfoCard(
            key: ValueKey(question),
            padding: EdgeInsets.zero,
            child: ExpansionTile(
              key: PageStorageKey(question),
              title: NearFixCustomerText(question),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: NearFixCustomerText(answer),
                ),
              ],
            ),
          ),
        CustomerInfoCard(
          highlight: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const CustomerSectionTitle('Still need help?'),
              const NearFixCustomerText(
                'Describe your issue to our support team.',
              ),
              const NearFixCustomerText(
                'Support submission is not available yet.',
              ),
              const SizedBox(height: 10),
              AppButton.gradient(
                fitText: true,
                text: context.customerLabel('Contact Support'),
                onPressed: _openReport,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class CustomerReportIssueScreen extends StatefulWidget {
  const CustomerReportIssueScreen({super.key, this.profile});
  final CustomerDemoProfile? profile;

  @override
  State<CustomerReportIssueScreen> createState() =>
      _CustomerReportIssueScreenState();
}

class _CustomerReportIssueScreenState extends State<CustomerReportIssueScreen> {
  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.profile?.name);
  late final _email = TextEditingController(text: widget.profile?.email);
  final _booking = TextEditingController();
  final _subject = TextEditingController();
  final _issue = TextEditingController();
  String? _category;
  bool _feedback = false;
  bool _confirming = false;

  bool get _dirty =>
      _name.text != (widget.profile?.name ?? '') ||
      _email.text != (widget.profile?.email ?? '') ||
      _booking.text.isNotEmpty ||
      _subject.text.isNotEmpty ||
      _issue.text.isNotEmpty ||
      _category != null;

  @override
  void dispose() {
    for (final controller in [_name, _email, _booking, _subject, _issue]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _exit() async {
    if (_confirming) return;
    if (!_dirty) {
      Navigator.of(context).pop();
      return;
    }
    _confirming = true;
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const NearFixCustomerText('Discard unsaved changes?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const NearFixCustomerText('Keep editing'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const NearFixCustomerText('Discard changes'),
          ),
        ],
      ),
    );
    _confirming = false;
    if (mounted && discard == true) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => PopScope<void>(
    canPop: !_dirty,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _exit();
    },
    child: CustomerInformationPage(
      title: 'Report an Issue',
      onBack: _exit,
      children: [
        CustomerInfoCard(
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _field('Full Name', _name),
                _field('Email Address', _email, email: true),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  decoration: _decoration('Issue Category'),
                  items: [
                    for (final category in [
                      'Booking Issue',
                      'Payment Issue',
                      'Service Provider Issue',
                      'Account Issue',
                      'Technical Issue',
                      'Other',
                    ])
                      DropdownMenuItem(
                        value: category,
                        child: NearFixCustomerText(category),
                      ),
                  ],
                  validator: (value) => value == null
                      ? context.customerLabel('Choose an issue category.')
                      : null,
                  onChanged: (value) => setState(() {
                    _category = value;
                    _feedback = false;
                  }),
                ),
                const SizedBox(height: 10),
                _field('Booking ID (Optional)', _booking, required: false),
                _field('Subject', _subject),
                _field('Describe Your Issue', _issue, minLines: 3),
                if (_feedback)
                  Semantics(
                    liveRegion: true,
                    child: const CustomerInfoCard(
                      highlight: true,
                      child: NearFixCustomerText(
                        'Support submission is not available yet. Your request has not been sent.',
                      ),
                    ),
                  ),
                AppButton.gradient(
                  fitText: true,
                  text: context.customerLabel('Submit Request'),
                  onPressed: () {
                    if (!_form.currentState!.validate()) return;
                    FocusScope.of(context).unfocus();
                    setState(() => _feedback = true);
                  },
                ),
                TextButton(
                  onPressed: _exit,
                  child: const NearFixCustomerText('Cancel'),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  InputDecoration _decoration(String label) => InputDecoration(
    labelText: context.customerLabel(label),
    errorMaxLines: 3,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
  );

  Widget _field(
    String label,
    TextEditingController controller, {
    bool required = true,
    bool email = false,
    int minLines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextFormField(
      controller: controller,
      decoration: _decoration(label),
      minLines: minLines,
      maxLines: minLines == 1 ? 1 : 6,
      keyboardType: email
          ? TextInputType.emailAddress
          : minLines == 1
          ? TextInputType.text
          : TextInputType.multiline,
      textInputAction: minLines == 1
          ? TextInputAction.next
          : TextInputAction.newline,
      onChanged: (_) => setState(() => _feedback = false),
      validator: (raw) {
        final value = raw?.trim() ?? '';
        if (required && value.isEmpty) {
          return context.customerLabel('This field is required.');
        }
        if (email && !_emailPattern.hasMatch(value)) {
          return context.customerLabel('Enter a valid email address.');
        }
        return null;
      },
    ),
  );
}
