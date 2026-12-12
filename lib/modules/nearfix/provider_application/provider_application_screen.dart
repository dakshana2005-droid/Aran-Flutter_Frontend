import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import 'package:aran/app/theme/app_theme.dart';
import 'package:aran/l10n/nearfix_localizations.dart';

import '../feedback/models/service_concern.dart';
import '../home/models/customer_demo_profile.dart';
import '../home/repositories/customer_saved_address_repository.dart';
import '../service_discovery/screens/choose_service_screen.dart';
import 'provider_application_repository.dart';

const providerApplicationPath = '/nearfix/account/provider-application';

void openProviderApplication(
  BuildContext context, {
  CustomerDemoProfile? profile,
  String? applicationId,
}) {
  Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => ProviderApplicationScreen(
        profile: profile,
        applicationId: applicationId,
      ),
    ),
  );
}

void _customerHome(BuildContext context) {
  final router = GoRouter.maybeOf(context);
  if (router != null) {
    final preview =
        router.routeInformationProvider.value.uri.path ==
        '/debug/nearfix/home-preview';
    Navigator.of(context).popUntil((route) => route.isFirst);
    router.go(preview ? '/debug/nearfix/home-preview' : '/nearfix/home');
  } else {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }
}

Widget _primary(String label, VoidCallback? action) => DecoratedBox(
  decoration: BoxDecoration(
    borderRadius: BorderRadius.circular(14),
    gradient: action == null
        ? null
        : const LinearGradient(
            colors: [AppTheme.primaryOrange, Color(0xFFF59E0B)],
          ),
  ),
  child: ElevatedButton(
    onPressed: action,
    style: ElevatedButton.styleFrom(
      minimumSize: const Size(0, 48),
      backgroundColor: Colors.transparent,
      shadowColor: Colors.transparent,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    child: NearFixCustomerText(label, textAlign: TextAlign.center),
  ),
);

Future<void> showCustomerAccountModes(BuildContext context) async {
  final repository = ProviderApplicationRepository.instance;
  if (repository.current?.status != ProviderApplicationStatus.approved) return;
  var providerSelected = false;
  final customer = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    constraints: const BoxConstraints(maxWidth: 520),
    builder: (sheet) => StatefulBuilder(
      builder: (context, setSheetState) {
        Widget mode(bool provider, String title, String detail, IconData icon) {
          final selected = provider == providerSelected;
          return Card(
            color: selected ? const Color(0xFFFFF7ED) : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: selected
                    ? AppTheme.primaryOrange
                    : const Color(0xFFE2E8F0),
              ),
            ),
            child: ListTile(
              leading: Icon(icon),
              title: NearFixCustomerText(title),
              subtitle: NearFixCustomerText(detail),
              trailing: Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
              ),
              onTap: () => setSheetState(() => providerSelected = provider),
            ),
          );
        }

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: NearFixCustomerText(
                        'Switch Account Mode',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(sheet),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const NearFixCustomerText(
                  'Choose how you want to use NearFix.',
                ),
                mode(
                  false,
                  'Customer Mode',
                  'Find professionals and book services.',
                  Icons.shopping_bag_outlined,
                ),
                mode(
                  true,
                  'Provider Mode',
                  'Provide services and manage jobs.',
                  Icons.work_outline,
                ),
                if (providerSelected)
                  const NearFixCustomerText(
                    'Provider Mode requires authorized access. Demo approval does not activate it.',
                  ),
                const SizedBox(height: 12),
                _primary(
                  providerSelected
                      ? 'Continue as Provider'
                      : 'Continue as Customer',
                  providerSelected ? null : () => Navigator.pop(sheet, true),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(sheet),
                  child: const NearFixCustomerText('Cancel'),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
  if (customer == true && context.mounted) _customerHome(context);
}

class ProviderApplicationAccountCard extends StatelessWidget {
  const ProviderApplicationAccountCard({super.key, required this.profile});
  final CustomerDemoProfile profile;

  @override
  Widget build(BuildContext context) {
    final repository = ProviderApplicationRepository.instance;
    return ListenableBuilder(
      listenable: repository,
      builder: (context, _) {
        final application = repository.current;
        // The "Become a Service Provider" entry is removed from My Account.
        if (application == null) return const SizedBox.shrink();
        final (icon, title, detail, button) = switch (application.status) {
          ProviderApplicationStatus.approved => (
            Icons.swap_horiz,
            'Switch Account Mode',
            'Current Mode: Customer',
            'Switch to Provider',
          ),
          ProviderApplicationStatus.rejected => (
            Icons.work_outline,
            'Provider Application',
            'Application Not Approved',
            'View Feedback',
          ),
          ProviderApplicationStatus.underReview => (
            Icons.work_outline,
            'Provider Application',
            'Your application is awaiting approval.',
            'Track Application',
          ),
        };
        return Card(
          color: const Color(0xFFFFF7ED),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(icon, color: AppTheme.primaryOrange),
                  title: NearFixCustomerText(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: NearFixCustomerText(detail),
                ),
                if (application.status == ProviderApplicationStatus.underReview)
                  const NearFixCustomerText(
                    'Under Review',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                _primary(button, () {
                  if (application.status ==
                      ProviderApplicationStatus.approved) {
                    showCustomerAccountModes(context);
                  } else {
                    openProviderApplication(
                      context,
                      profile: profile,
                      applicationId: application.id,
                    );
                  }
                }),
              ],
            ),
          ),
        );
      },
    );
  }
}

enum _Page { intro, personal, professional, area, review, submitted, status }

class ProviderApplicationScreen extends StatefulWidget {
  const ProviderApplicationScreen({
    super.key,
    this.profile,
    this.applicationId,
  });

  final CustomerDemoProfile? profile;
  final String? applicationId;

  @override
  State<ProviderApplicationScreen> createState() =>
      _ProviderApplicationScreenState();
}

class _ProviderApplicationScreenState extends State<ProviderApplicationScreen> {
  final _repository = ProviderApplicationRepository.instance;
  late final ProviderApplicationDraft _draft;
  late final String _owner;
  bool _loading = true;
  final _controllers = <String, TextEditingController>{};
  late _Page _page;
  String? _applicationId;
  String? _replaces;
  bool _editing = false;
  bool _readOnly = false;
  bool _acknowledged = false;
  bool _busy = false;
  String? _error;
  // NIC photos stay in memory only; they are never saved on the device.
  Uint8List? _nicFront;
  Uint8List? _nicBack;

  @override
  void initState() {
    super.initState();
    final profile = widget.profile;
    _owner = _repository.sessionId;
    final savedDraft = widget.applicationId == null
        ? _repository.currentDraft
        : null;
    _draft =
        savedDraft ??
        ProviderApplicationDraft({
          'name': profile?.name ?? '',
          'email': profile?.email ?? '',
          'phone': profile?.phoneNumber ?? '',
          if (profile?.photoBytes case final bytes?)
            if (bytes.length <= 300000) 'photo': base64Encode(bytes),
          if (profile?.photoRemoved == true) 'photoRemoved': true,
        });
    _applicationId = widget.applicationId;
    _page = _applicationId != null
        ? _Page.status
        : savedDraft != null
        ? _Page.personal
        : _Page.intro;
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      await _repository.load();
      if (_applicationId == null && _draft.text('address').isEmpty) {
        final addresses = await const CustomerSavedAddressRepository().load();
        final home = addresses
            .where(
              (address) =>
                  !address.isSample &&
                  address.label.trim().toLowerCase() == 'home',
            )
            .firstOrNull;
        if (mounted &&
            home != null &&
            _owner == _repository.sessionId &&
            _draft.text('address').isEmpty) {
          _draft.data['address'] = home.displayAddress;
          _controllers['address']?.text = home.displayAddress;
        }
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not load the application.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _show(_Page page) => setState(() {
    _page = page;
    _error = null;
  });

  void _back() {
    if (_busy) return;
    if (_editing &&
        [_Page.personal, _Page.professional, _Page.area].contains(_page)) {
      _editing = false;
      _show(_Page.review);
    } else if (_page == _Page.review && _readOnly) {
      _readOnly = false;
      _show(_Page.status);
    } else if (_page == _Page.review) {
      _show(_Page.area);
    } else if (_page == _Page.area) {
      _show(_Page.professional);
    } else if (_page == _Page.professional) {
      _show(_Page.personal);
    } else if (_page == _Page.personal) {
      _show(_replaces == null ? _Page.intro : _Page.status);
    } else {
      Navigator.of(context).maybePop();
    }
  }

  Widget _field(
    String key,
    String label, {
    int lines = 1,
    bool digits = false,
    bool locked = false,
  }) {
    final controller = _controllers.putIfAbsent(
      key,
      () => TextEditingController(text: _draft.text(key)),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        key: ValueKey('provider_application_$key'),
        controller: controller,
        readOnly: locked,
        minLines: lines,
        maxLines: lines,
        maxLength: lines > 1 ? 500 : 140,
        keyboardType: digits ? TextInputType.number : null,
        inputFormatters: digits
            ? [FilteringTextInputFormatter.digitsOnly]
            : null,
        decoration: InputDecoration(
          labelText: context.customerLabel(label),
          border: const OutlineInputBorder(),
          counterText: '',
        ),
        onChanged: (value) => setState(() => _draft.data[key] = value),
      ),
    );
  }

  Widget _choices(String key, Iterable<String> options) {
    final selected = _draft.choices(key);
    return Wrap(
      spacing: 8,
      runSpacing: 5,
      children: [
        for (final option in options)
          FilterChip(
            key: ValueKey('provider_application_${key}_$option'),
            selected: selected.contains(option),
            selectedColor: const Color(0xFFFFEDD5),
            side: BorderSide(
              color: selected.contains(option)
                  ? AppTheme.primaryOrange
                  : const Color(0xFFE2E8F0),
            ),
            avatar: key == 'categories' ? _categoryIcon(option) : null,
            label: NearFixCustomerText(option),
            onSelected: (value) => setState(() {
              value ? selected.add(option) : selected.remove(option);
              _draft.data[key] = selected.toList();
            }),
          ),
      ],
    );
  }

  Widget _categoryIcon(String option) {
    final item = ChooseServiceScreen.serviceCategories
        .where((item) => item.id == option)
        .firstOrNull;
    return item == null
        ? const Icon(Icons.handyman_outlined, size: 16)
        : Image.asset(item.assetPath, width: 18, height: 18);
  }

  Widget _photo(ProviderApplicationDraft draft) {
    final encoded = draft.text('photo');
    return CircleAvatar(
      radius: 32,
      foregroundImage: encoded.isNotEmpty
          ? MemoryImage(base64Decode(encoded))
          : draft.data['photoRemoved'] != true
          ? const AssetImage(CustomerDemoProfile.photoAssetPath)
          : null,
      child: const Icon(Icons.person_outline),
    );
  }

  Future<void> _changePhoto() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 450,
        maxHeight: 450,
      );
      if (file == null) return;
      final photo = await ConcernPhoto.fromFile(file);
      if (photo.bytes.length > 300000) {
        throw StateError('Photo exceeds local storage limit');
      }
      if (mounted) {
        setState(() => _draft.data['photo'] = base64Encode(photo.bytes));
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Choose a smaller JPG or PNG profile photo.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool get _nicReady =>
      !_repository.requiresNic ||
      (_nicFront != null &&
          _nicFront!.isNotEmpty &&
          _nicBack != null &&
          _nicBack!.isNotEmpty &&
          !listEquals(_nicFront, _nicBack));

  static bool _isJpgOrPng(Uint8List bytes) =>
      (bytes.length >= 8 &&
          listEquals(bytes.sublist(0, 8), const [
            0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
          ])) ||
      (bytes.length >= 3 &&
          bytes[0] == 0xFF &&
          bytes[1] == 0xD8 &&
          bytes[2] == 0xFF);

  Future<void> _pickNic(bool front) async {
    if (_busy) return;
    final canCapture =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    final source = canCapture
        ? await showModalBottomSheet<ImageSource>(
            context: context,
            showDragHandle: true,
            builder: (sheet) => SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: const Icon(Icons.photo_camera_outlined),
                    title: const NearFixCustomerText('Take Photo'),
                    onTap: () => Navigator.pop(sheet, ImageSource.camera),
                  ),
                  ListTile(
                    leading: const Icon(Icons.photo_library_outlined),
                    title: const NearFixCustomerText('Choose from Gallery'),
                    onTap: () => Navigator.pop(sheet, ImageSource.gallery),
                  ),
                ],
              ),
            ),
          )
        : ImageSource.gallery;
    if (source == null || !mounted) return;
    setState(() => _busy = true);
    try {
      const maxBytes = 10 * 1024 * 1024;
      final file = await ImagePicker().pickImage(
        source: source,
        requestFullMetadata: false,
      );
      if (file == null) return;
      if (await file.length() > maxBytes) {
        throw StateError('Please select an image smaller than 10 MB.');
      }
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty || bytes.length > maxBytes) {
        throw StateError('Please select an image smaller than 10 MB.');
      }
      if (!_isJpgOrPng(bytes)) {
        throw StateError('Supported formats are JPG, JPEG, or PNG.');
      }
      if (listEquals(bytes, front ? _nicBack : _nicFront)) {
        throw StateError(
          'Front and back images cannot be identical. Please upload distinct photos.',
        );
      }
      if (mounted) {
        setState(() {
          front ? _nicFront = bytes : _nicBack = bytes;
          _error = null;
        });
      }
    } on StateError catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Unable to open camera or image picker.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _nicCard(bool front) {
    final bytes = front ? _nicFront : _nicBack;
    final title = front ? 'NIC Front Side' : 'NIC Back Side';
    final hasImage = bytes != null && bytes.isNotEmpty;
    return Card(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: hasImage ? AppTheme.primaryOrange : const Color(0xFFE2E8F0),
        ),
      ),
      child: InkWell(
        key: ValueKey('provider_application_nic_${front ? 'front' : 'back'}'),
        borderRadius: BorderRadius.circular(14),
        onTap: _busy ? null : () => _pickNic(front),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    hasImage ? Icons.check_circle : Icons.badge_outlined,
                    color: hasImage ? Colors.green : AppTheme.primaryOrange,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: NearFixCustomerText(
                      '$title *',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  NearFixCustomerText(hasImage ? 'Change' : 'Upload'),
                ],
              ),
              if (hasImage) ...[
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.memory(
                    bytes,
                    height: 120,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox(
                      height: 120,
                      child: Icon(Icons.broken_image_outlined),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _nicSection() => [
    _section('NIC Verification'),
    _description(
      'Upload clear photos of both sides of your National Identity Card. Your ID remains confidential and is reviewed for verification.',
    ),
    _nicCard(true),
    _nicCard(false),
    const SizedBox(height: 12),
  ];

  Future<void> _pickLocation() async {
    final router = GoRouter.maybeOf(context);
    if (router == null || _draft.text('city').trim().isEmpty) return;
    final location = await router.push<String>(
      '/nearfix/location/set',
      extra: {
        'isPicker': true,
        'category': _draft.choices('categories').firstOrNull ?? 'Electrical',
        'initialLocation': _draft.text('city'),
      },
    );
    if (!mounted || location == null) return;
    setState(() {
      _draft.data['location'] = location;
      _controllers['location']?.text = location;
    });
  }

  Future<void> _time(String key) async {
    final value = _draft.data[key] as int? ?? (key == 'start' ? 540 : 1020);
    final selected = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: value ~/ 60, minute: value % 60),
    );
    if (selected != null && mounted) {
      setState(() => _draft.data[key] = selected.hour * 60 + selected.minute);
    }
  }

  String _timeLabel(ProviderApplicationDraft draft, String key) {
    final minutes = draft.data[key] as int?;
    return minutes == null
        ? ''
        : TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60).format(context);
  }

  void _next(_Page page) {
    final editing = _editing;
    _editing = false;
    _show(editing ? _Page.review : page);
  }

  Future<void> _submit() async {
    if (_busy || !_acknowledged || !_draft.isValid || !_nicReady) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final application = await _repository.submit(
        _draft,
        acknowledged: _acknowledged,
        replaces: _replaces,
        expectedOwner: _owner,
        nicFront: _nicFront,
        nicBack: _nicBack,
      );
      if (!mounted) return;
      _nicFront = null;
      _nicBack = null;
      _applicationId = application.id;
      _show(_Page.submitted);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Application could not be submitted. Your information is still available.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _description(String value) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: NearFixCustomerText(value),
  );

  Widget _section(String value) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 10),
    child: NearFixCustomerText(
      value,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w800,
        color: AppTheme.darkNavy,
      ),
    ),
  );

  Widget _panel(List<Widget> children) => Card(
    color: Colors.white,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );

  Widget _line(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text('${context.customerLabel(label)}: $value'),
  );

  String _labels(ProviderApplicationDraft draft, String field) =>
      draft.choices(field).map(context.customerLabel).join(', ');

  Widget _reviewPanel(String title, _Page page, List<Widget> content) =>
      _panel([
        _section(title),
        ...content,
        if (!_readOnly)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              key: ValueKey('provider_application_edit_${page.name}'),
              onPressed: _busy
                  ? null
                  : () {
                      _editing = true;
                      _show(page);
                    },
              child: const NearFixCustomerText('Edit'),
            ),
          ),
      ]);

  List<Widget> _review(ProviderApplicationDraft draft) => [
    if (!_readOnly)
      _description('Please review your information before submitting.'),
    _reviewPanel('Personal Information', _Page.personal, [
      Align(alignment: Alignment.centerLeft, child: _photo(draft)),
      _line('Full Name', draft.text('name')),
      _line('Email Address', draft.text('email')),
      _line('Phone Number', draft.text('phone')),
      _line('Residential Address', draft.text('address')),
      if (!_readOnly && _repository.requiresNic)
        _line(
          'NIC Photos',
          _nicReady ? 'Front and back added' : 'Required',
        ),
    ]),
    _reviewPanel('Professional Details', _Page.professional, [
      _line('Service Categories', _labels(draft, 'categories')),
      _line(
        'Years of Experience',
        context.customerLabel(draft.text('experience')),
      ),
      _line('Professional Title', draft.text('title')),
      _line('About Yourself', draft.text('about')),
      _line('Languages Spoken', _labels(draft, 'languages')),
    ]),
    _reviewPanel('Service Area & Availability', _Page.area, [
      _line('District', draft.text('district')),
      _line('City', draft.text('city')),
      _line('Service Radius', '${draft.text('radius')} km'),
      _line('Service Location', draft.text('location')),
      _line('Working Days', _labels(draft, 'days')),
      _line(
        'Working Hours',
        '${_timeLabel(draft, 'start')} – ${_timeLabel(draft, 'end')}',
      ),
    ]),
    if (!_readOnly) ...[
      CheckboxListTile(
        key: const ValueKey('provider_application_acknowledge'),
        value: _acknowledged,
        onChanged: _busy
            ? null
            : (value) => setState(() => _acknowledged = value == true),
        title: const NearFixCustomerText(
          'Demo acknowledgement: I confirm that my information is accurate for this local test.',
        ),
      ),
      _panel([
        _description(
          'Your application will be reviewed before your provider access is activated.',
        ),
      ]),
      _primary(
        _busy ? 'Submitting…' : 'Submit Application',
        !_busy &&
                _acknowledged &&
                _draft.isValid &&
                _nicReady &&
                _repository.enabled
            ? _submit
            : null,
      ),
    ],
  ];

  String _status(ProviderApplication app) => switch (app.status) {
    ProviderApplicationStatus.approved => 'Approved Provider',
    ProviderApplicationStatus.rejected => 'Application Not Approved',
    ProviderApplicationStatus.underReview => 'Under Review',
  };

  List<Widget> _details(ProviderApplication app) => [
    _line('Application ID', app.id),
    _line('Application Status', context.customerLabel(_status(app))),
    _line(
      'Submission Date',
      DateFormat.yMMMd().format(app.submittedAt.toLocal()),
    ),
  ];

  List<Widget> _statusContent(ProviderApplication? app) {
    if (app == null) {
      return [
        _description('Application unavailable.'),
        _primary('Back to My Account', _back),
      ];
    }
    final decided = app.status != ProviderApplicationStatus.underReview;
    final approved = app.status == ProviderApplicationStatus.approved;
    return [
      Icon(
        approved
            ? Icons.verified
            : decided
            ? Icons.warning_amber_rounded
            : Icons.schedule,
        size: 54,
        color: approved
            ? Colors.green
            : decided
            ? Colors.red.shade700
            : AppTheme.primaryOrange,
      ),
      _section(approved ? 'Congratulations!' : _status(app)),
      _description(
        approved
            ? 'Your NearFix provider application has been approved.'
            : decided
            ? 'Please review the feedback and update your application.'
            : 'Your provider application is awaiting review.',
      ),
      _panel([
        ..._details(app),
        for (final (index, label) in [
          'Application Submitted',
          'Application Review',
          'Application Decision',
          'Provider Access Activation',
        ].indexed)
          ListTile(
            dense: true,
            leading: Icon(
              index == 0 || (decided && index <= 2)
                  ? Icons.check_circle
                  : index == 1
                  ? Icons.radio_button_checked
                  : Icons.circle_outlined,
              color: index == 0 || (decided && index <= 2)
                  ? Colors.green
                  : AppTheme.primaryOrange,
            ),
            title: NearFixCustomerText(label),
          ),
        TextButton(
          onPressed: () {
            _readOnly = true;
            _show(_Page.review);
          },
          child: const NearFixCustomerText('View Submitted Application'),
        ),
      ]),
      if (approved) ...[
        _panel([
          for (final label in [
            'Use your professional profile',
            'Receive service requests',
            'Manage your jobs and availability',
            'Track your earnings',
            'Switch between account modes',
          ])
            ListTile(
              dense: true,
              leading: const Icon(Icons.check),
              title: NearFixCustomerText(label),
            ),
        ]),
        _primary(
          'Switch to Provider Mode',
          () => showCustomerAccountModes(context),
        ),
        TextButton(
          onPressed: () => _customerHome(context),
          child: const NearFixCustomerText('Continue as Customer'),
        ),
      ] else if (decided) ...[
        _panel([_section('Reason for Rejection'), Text(app.rejection ?? '')]),
        if (_repository.current?.id == app.id)
          _primary('Edit & Resubmit Application', () {
            _replaces = app.id;
            _draft.data
              ..clear()
              ..addAll(app.draft.data);
            for (final entry in _controllers.entries) {
              entry.value.text = _draft.text(entry.key);
            }
            _editing = true;
            _acknowledged = false;
            _show(switch (app.correction) {
              ProviderApplicationCorrection.personal => _Page.personal,
              ProviderApplicationCorrection.professional => _Page.professional,
              ProviderApplicationCorrection.area => _Page.area,
            });
          }),
        TextButton(
          onPressed: () => _customerHome(context),
          child: const NearFixCustomerText('Back to Customer Home'),
        ),
      ] else
        _primary('Back to My Account', _back),
    ];
  }

  (String, List<Widget>) _content(ProviderApplication? app) => switch (_page) {
    _Page.intro => (
      'Become a Provider',
      [
        const Icon(Icons.work_outline, color: AppTheme.primaryOrange, size: 54),
        _section('Grow with NearFix'),
        _description('Use your professional skills to earn through NearFix.'),
        for (final (icon, title, text) in [
          (
            Icons.person_outline,
            'Use your existing account',
            'No need to create another account.',
          ),
          (
            Icons.place_outlined,
            'Find nearby jobs',
            'Receive requests in your service area.',
          ),
          (
            Icons.schedule,
            'Flexible working hours',
            'Manage your own availability.',
          ),
          (
            Icons.handyman_outlined,
            'Earn from your skills',
            'Get paid for completed services.',
          ),
          (
            Icons.swap_horiz,
            'Switch account modes',
            'Continue using your customer account.',
          ),
        ])
          _panel([
            ListTile(
              leading: Icon(icon, color: AppTheme.primaryOrange),
              title: NearFixCustomerText(title),
              subtitle: NearFixCustomerText(text),
            ),
          ]),
        _panel([
          _section('Free Registration'),
          _description(
            'Commission applies only to eligible labor charges of completed and paid jobs.',
          ),
        ]),
        if (!_repository.enabled)
          _description('Provider applications are unavailable in this build.'),
        _primary(
          'Apply Now',
          !_repository.enabled || _loading
              ? null
              : () {
                  final active = _repository.current;
                  if (active != null) {
                    _applicationId = active.id;
                    _show(_Page.status);
                  } else {
                    _repository.keepDraft(_draft);
                    _show(_Page.personal);
                  }
                },
        ),
        TextButton(
          onPressed: _back,
          child: const NearFixCustomerText('Maybe Later'),
        ),
      ],
    ),
    _Page.personal => (
      'Provider Registration',
      [
        _description('Step 1 of 3'),
        _section('Personal Information'),
        Center(child: _photo(_draft)),
        TextButton(
          onPressed: _busy ? null : _changePhoto,
          child: const NearFixCustomerText('Change Profile Photo'),
        ),
        _panel([
          _description(
            'Your existing customer account details have been prefilled.',
          ),
        ]),
        _field('name', 'Full Name'),
        _field(
          'email',
          'Email Address',
          locked: widget.profile?.email.trim().isNotEmpty == true,
        ),
        _field(
          'phone',
          'Phone Number',
          locked: widget.profile?.phoneNumber.trim().isNotEmpty == true,
        ),
        _field('address', 'Residential Address', lines: 2),
        _description('Your residential address is private.'),
        ..._nicSection(),
        _primary(
          'Continue',
          _draft.personalValid && _nicReady && !_busy
              ? () => _next(_Page.professional)
              : null,
        ),
      ],
    ),
    _Page.professional => (
      'Professional Details',
      [
        _description('Step 2 of 3'),
        _section('Select Service Categories'),
        _choices('categories', ProviderApplicationDraft.categories),
        _section('Professional Information'),
        DropdownButtonFormField<String>(
          isExpanded: true,
          key: const ValueKey('provider_application_experience'),
          initialValue: _draft.text('experience').isEmpty
              ? null
              : _draft.text('experience'),
          decoration: InputDecoration(
            labelText: context.customerLabel('Years of Experience'),
          ),
          items: [
            for (final value in [
              'Less than 1 year',
              '1–2 years',
              '3–5 years',
              '6–10 years',
              'More than 10 years',
            ])
              DropdownMenuItem(value: value, child: NearFixCustomerText(value)),
          ],
          onChanged: (value) =>
              setState(() => _draft.data['experience'] = value),
        ),
        const SizedBox(height: 12),
        _field('title', 'Professional Title'),
        _field('about', 'About Yourself', lines: 3),
        _section('Languages Spoken'),
        _choices('languages', ProviderApplicationDraft.languages),
        const SizedBox(height: 12),
        _primary(
          'Continue',
          _draft.professionalValid ? () => _next(_Page.area) : null,
        ),
      ],
    ),
    _Page.area => (
      'Service Area & Availability',
      [
        _description('Step 3 of 3'),
        _section('Service Location'),
        _field('district', 'District'),
        _field('city', 'City'),
        _field('radius', 'Service Radius (km)', digits: true),
        _field('location', 'Service Location'),
        OutlinedButton(
          onPressed:
              _draft.text('city').trim().isNotEmpty &&
                  GoRouter.maybeOf(context) != null
              ? _pickLocation
              : null,
          child: const NearFixCustomerText('Set Service Location'),
        ),
        _section('Working Days'),
        _choices('days', ProviderApplicationDraft.days),
        _section('Working Hours'),
        for (final (key, label) in [
          ('start', 'Start Time'),
          ('end', 'End Time'),
        ])
          OutlinedButton(
            onPressed: () => _time(key),
            child: Text(
              '${context.customerLabel(label)} ${_timeLabel(_draft, key)}',
            ),
          ),
        _primary(
          'Review Application',
          _draft.areaValid ? () => _next(_Page.review) : null,
        ),
      ],
    ),
    _Page.review => (
      'Review Application',
      _readOnly && app == null
          ? [_description('Application unavailable.')]
          : _review(_readOnly ? app!.draft : _draft),
    ),
    _Page.submitted => (
      'Provider Application',
      [
        const Icon(Icons.check_circle, color: Colors.green, size: 56),
        _section('Application Submitted Successfully!'),
        _description('Your demo application has been submitted for review.'),
        _section('Pending Approval'),
        if (app != null) _panel(_details(app)),
        _description(
          'You will receive a notification when your application is reviewed.',
        ),
        _primary('Track Application', () => _show(_Page.status)),
        TextButton(
          onPressed: () => _customerHome(context),
          child: const NearFixCustomerText('Back to Customer Home'),
        ),
      ],
    ),
    _Page.status => (
      app?.status == ProviderApplicationStatus.approved
          ? 'Application Approved'
          : 'Application Status',
      _statusContent(app),
    ),
  };

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _repository,
    builder: (context, _) {
      final app = _applicationId == null
          ? null
          : _repository.find(_applicationId!);
      final (title, body) = _owner != _repository.sessionId
          ? (
              'Provider Application',
              <Widget>[_description('Application unavailable.')],
            )
          : _loading
          ? (
              'Provider Application',
              <Widget>[const Center(child: CircularProgressIndicator())],
            )
          : _content(app);
      final canPop =
          !_busy &&
          [_Page.intro, _Page.status, _Page.submitted].contains(_page);
      return PopScope(
        canPop: canPop,
        onPopInvokedWithResult: (popped, _) {
          if (!popped && !canPop) _back();
        },
        child: Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          appBar: AppBar(
            centerTitle: true,
            leading: IconButton(
              onPressed: _busy ? null : _back,
              icon: const Icon(Icons.arrow_back),
            ),
            title: NearFixCustomerText(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: ListView(
                key: ValueKey(_page),
                padding: const EdgeInsets.all(16),
                children: [
                  if (_repository.enabled)
                    const NearFixCustomerText(
                      'Demo Provider Application',
                      style: TextStyle(
                        color: Color(0xFF9A3412),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  if (_error != null)
                    NearFixCustomerText(
                      _error!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ...body,
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
