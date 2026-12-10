import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/nearfix_localizations.dart';
import '../../../../shared/widgets/app_button.dart';
import '../models/customer_saved_address.dart';
import '../repositories/customer_saved_address_repository.dart';

class CustomerSavedAddressesScreen extends StatefulWidget {
  const CustomerSavedAddressesScreen({super.key});

  @override
  State<CustomerSavedAddressesScreen> createState() =>
      _CustomerSavedAddressesScreenState();
}

class _CustomerSavedAddressesScreenState
    extends State<CustomerSavedAddressesScreen> {
  static const _repository = CustomerSavedAddressRepository();
  static const _pageColor = Color(0xFFF8F6F2);
  static const _accent = Color(0xFFF07800);
  static const _lightOrange = Color(0xFFFCEBD9);
  static const _secondaryText = Color(0xFF596078);
  static final _postalPattern = RegExp(r'^[0-9]{5}$');
  final _formKey = GlobalKey<FormState>();
  final _label = TextEditingController();
  final _street = TextEditingController();
  final _city = TextEditingController();
  final _postal = TextEditingController();
  List<CustomerSavedAddress> _addresses = const [];
  CustomerSavedAddress? _editing;
  bool _formOpen = true;
  bool _default = false;
  bool _busy = false;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _busy = true;
      _loadFailed = false;
    });
    try {
      final addresses = await _repository.load();
      if (mounted) setState(() => _addresses = addresses);
    } catch (_) {
      if (mounted) setState(() => _loadFailed = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _label.dispose();
    _street.dispose();
    _city.dispose();
    _postal.dispose();
    super.dispose();
  }

  void _openForm([CustomerSavedAddress? address]) {
    _formKey.currentState?.reset();
    setState(() {
      _editing = address;
      _label.text = address?.label ?? '';
      _street.text = address?.street ?? '';
      _city.text = address?.city ?? '';
      _postal.text = address?.postalCode ?? '';
      _default = address?.isDefault ?? _addresses.isEmpty;
      _formOpen = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final formContext = _formKey.currentContext;
      if (!mounted || formContext == null) return;
      Scrollable.ensureVisible(
        formContext,
        duration: const Duration(milliseconds: 200),
      );
    });
  }

  void _closeForm() {
    FocusScope.of(context).unfocus();
    setState(() {
      _formOpen = false;
      _editing = null;
      _label.clear();
      _street.clear();
      _city.clear();
      _postal.clear();
    });
  }

  Future<void> _saveForm() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    final original = _editing;
    final label = _label.text.trim();
    final street = _street.text.trim();
    final city = _city.text.trim();
    final postal = _postal.text.trim();
    final address = CustomerSavedAddress(
      id: original?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      label: label,
      street: street,
      city: city,
      postalCode: postal,
      isDefault:
          _default ||
          _addresses.isEmpty ||
          _addresses.any((item) => item.id == original?.id && item.isDefault),
      isSample:
          original?.isSample == true &&
          label == original?.label &&
          street == original?.street &&
          city == original?.city &&
          postal == original?.postalCode,
    );
    final updated = [
      for (final existing in _addresses)
        if (existing.id == address.id)
          address
        else if (address.isDefault && existing.isDefault)
          existing.withDefault(false)
        else
          existing,
      if (original == null) address,
    ];
    if (await _persist(updated) && mounted) {
      _closeForm();
      _notice('Address saved locally.');
    }
  }

  Future<void> _delete(CustomerSavedAddress address) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const NearFixCustomerText('Delete Address'),
        content: const NearFixCustomerText(
          'Are you sure you want to delete this saved address?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const NearFixCustomerText('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const NearFixCustomerText('Delete'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || _busy) return;
    final remaining = _addresses
        .where((item) => item.id != address.id)
        .toList();
    if (address.isDefault && remaining.isNotEmpty) {
      remaining[0] = remaining.first.withDefault(true);
    }
    if (await _persist(remaining) && mounted) {
      if (_editing?.id == address.id) _closeForm();
      _notice('Address deleted.');
    }
  }

  Future<bool> _persist(List<CustomerSavedAddress> addresses) async {
    setState(() => _busy = true);
    try {
      await _repository.save(addresses);
      if (mounted) setState(() => _addresses = addresses);
      return true;
    } catch (_) {
      if (mounted) _notice('Could not save addresses on this device.');
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _notice(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: NearFixCustomerText(message)));
  }

  @override
  Widget build(BuildContext context) => PopScope<void>(
    canPop: !_busy,
    child: Scaffold(
      backgroundColor: _pageColor,
      appBar: AppBar(
        backgroundColor: _pageColor,
        surfaceTintColor: _pageColor,
        foregroundColor: AppTheme.darkNavy,
        leadingWidth: 64,
        leading: Center(
          child: IconButton(
            tooltip: context.customerLabel('Back'),
            onPressed: _busy ? null : () => Navigator.of(context).pop(),
            icon: const CircleAvatar(
              radius: 17,
              backgroundColor: _lightOrange,
              foregroundColor: _accent,
              child: Icon(Icons.arrow_back_rounded, size: 20),
            ),
          ),
        ),
        flexibleSpace: const SafeArea(
          bottom: false,
          child: Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 60),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: NearFixCustomerText(
                  'Saved Addresses',
                  style: TextStyle(
                    color: AppTheme.darkNavy,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_busy) const LinearProgressIndicator(),
                  if (_loadFailed) ...[
                    const NearFixCustomerText(
                      'Could not load addresses on this device.',
                      textAlign: TextAlign.center,
                    ),
                    TextButton(
                      onPressed: _load,
                      child: const NearFixCustomerText('Try Again'),
                    ),
                  ] else ...[
                    if (_addresses.isEmpty && !_busy)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: NearFixCustomerText(
                          'No saved addresses yet.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    for (final address in _addresses) _addressCard(address),
                    CustomPaint(
                      foregroundPainter: const _DashedAddressBorder(),
                      child: TextButton.icon(
                        key: const ValueKey('add_saved_address'),
                        onPressed: _busy ? null : () => _openForm(),
                        icon: const Icon(
                          Icons.add_circle_outline_rounded,
                          color: _accent,
                          size: 20,
                        ),
                        label: const NearFixCustomerText(
                          'Add New Address',
                          style: _headingStyle,
                        ),
                        style: TextButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                          backgroundColor: const Color(0xFFFFFAF4),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    if (_formOpen) ...[
                      const SizedBox(height: 10),
                      _buildForm(),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _addressCard(CustomerSavedAddress address) => _card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              switch (address.label.toLowerCase()) {
                'home' => Icons.home_outlined,
                'work' => Icons.business_outlined,
                _ => Icons.location_on_outlined,
              },
              size: 20,
              color: _accent,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Wrap(
                spacing: 7,
                runSpacing: 3,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (address.isSample)
                    NearFixCustomerText(address.label, style: _headingStyle)
                  else
                    Text(address.label, style: _headingStyle),
                  if (address.isDefault)
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        color: _lightOrange,
                        borderRadius: BorderRadius.all(Radius.circular(20)),
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        child: NearFixCustomerText(
                          'DEFAULT',
                          style: TextStyle(
                            color: Color(0xFF9B4200),
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            IconButton(
              key: ValueKey('edit_address_${address.id}'),
              tooltip: context.customerLabel('Edit Address'),
              onPressed: _busy ? null : () => _openForm(address),
              icon: const Icon(Icons.edit_outlined, size: 19),
              color: _accent,
            ),
            IconButton(
              key: ValueKey('delete_address_${address.id}'),
              tooltip: context.customerLabel('Delete Address'),
              onPressed: _busy ? null : () => _delete(address),
              icon: const Icon(Icons.delete_outline_rounded, size: 19),
              color: _accent,
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(left: 28, bottom: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                address.displayAddress,
                style: const TextStyle(color: _secondaryText, fontSize: 13),
              ),
              if (address.isSample)
                const Padding(
                  padding: EdgeInsets.only(top: 3),
                  child: NearFixCustomerText(
                    'Demo address',
                    style: TextStyle(color: _secondaryText, fontSize: 11),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _buildForm() => _card(
    child: Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: NearFixCustomerText(
                  _editing == null ? 'New Location' : 'Edit Location',
                  style: _headingStyle,
                ),
              ),
              IconButton(
                tooltip: context.customerLabel('Close'),
                onPressed: _busy ? null : _closeForm,
                icon: const Icon(Icons.close_rounded, size: 20),
                color: _accent,
              ),
            ],
          ),
          const Divider(height: 1, color: Color(0xFFE8E3DC)),
          const SizedBox(height: 10),
          _field('address_label', _label, 'Label (e.g. Gym, Parents)'),
          const SizedBox(height: 8),
          _field('address_street', _street, 'Street Address'),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final city = _field('address_city', _city, 'City');
              final postal = _field(
                'address_postal',
                _postal,
                'Postal Code',
                postal: true,
              );
              return constraints.maxWidth >= 250
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: city),
                        const SizedBox(width: 12),
                        Expanded(child: postal),
                      ],
                    )
                  : Column(
                      children: [city, const SizedBox(height: 12), postal],
                    );
            },
          ),
          SwitchListTile(
            key: const ValueKey('address_default'),
            contentPadding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            title: const NearFixCustomerText('Set as default address'),
            value: _default,
            onChanged:
                _busy || _addresses.isEmpty || _editing?.isDefault == true
                ? null
                : (value) => setState(() => _default = value),
          ),
          AppButton.gradient(
            key: const ValueKey('save_address'),
            fitText: true,
            height: 48,
            borderRadius: const BorderRadius.all(Radius.circular(28)),
            text: context.customerLabel(
              _editing == null ? 'Save Address' : 'Update Address',
            ),
            onPressed: _busy ? null : _saveForm,
          ),
        ],
      ),
    ),
  );

  static const _headingStyle = TextStyle(
    color: AppTheme.darkNavy,
    fontSize: 16,
    fontWeight: FontWeight.w800,
  );

  Widget _card({required Widget child}) => Card(
    margin: const EdgeInsets.only(bottom: 8),
    color: Colors.white,
    elevation: 1,
    shadowColor: const Color(0x220F172A),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
    child: Padding(padding: const EdgeInsets.all(12), child: child),
  );

  Widget _field(
    String key,
    TextEditingController controller,
    String label, {
    bool postal = false,
  }) => TextFormField(
    key: ValueKey(key),
    enabled: !_busy,
    controller: controller,
    keyboardType: postal ? TextInputType.number : TextInputType.streetAddress,
    textInputAction: postal ? TextInputAction.done : TextInputAction.next,
    decoration: InputDecoration(
      labelText: context.customerLabel(label),
      labelStyle: const TextStyle(color: _secondaryText, fontSize: 13),
      filled: true,
      fillColor: const Color(0xFFFAF9F7),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      errorMaxLines: 3,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE4E0DA)),
      ),
    ),
    validator: (value) {
      final trimmed = value?.trim() ?? '';
      if (trimmed.isEmpty) {
        return context.customerLabel('This field is required.');
      }
      if (postal && !_postalPattern.hasMatch(trimmed)) {
        return context.customerLabel('Enter a five-digit postal code.');
      }
      return null;
    },
  );
}

class _DashedAddressBorder extends CustomPainter {
  const _DashedAddressBorder();

  @override
  void paint(Canvas canvas, Size size) {
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(1),
          const Radius.circular(14),
        ),
      );
    final paint = Paint()
      ..color = _CustomerSavedAddressesScreenState._accent
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    for (final segment in outline.computeMetrics()) {
      for (double start = 0; start < segment.length; start += 10) {
        canvas.drawPath(segment.extractPath(start, start + 5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedAddressBorder oldDelegate) => false;
}
