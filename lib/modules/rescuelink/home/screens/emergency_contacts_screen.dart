import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/validators.dart';
import '../models/emergency_contact_model.dart';
import 'rescuelink_home_screen.dart' show RescueLinkColors;

class EmergencyContactsScreen extends ConsumerStatefulWidget {
  const EmergencyContactsScreen({super.key});

  @override
  ConsumerState<EmergencyContactsScreen> createState() =>
      _EmergencyContactsScreenState();
}

class _EmergencyContactsScreenState
    extends ConsumerState<EmergencyContactsScreen> {
  final CancelToken _cancelToken = CancelToken();
  List<EmergencyContactModel> _contacts = const [];
  bool _loading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _cancelToken.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final contacts = await ref
          .read(emergencyContactApiRepositoryProvider)
          .list(cancelToken: _cancelToken);
      if (!mounted) return;
      setState(() {
        _contacts = contacts;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = _errorMessage(error);
      });
    }
  }

  String _errorMessage(Object error) {
    if (error is AppException) return error.message;
    if (error is DioException) return 'Unable to connect. Please try again.';
    return 'Unable to load emergency contacts.';
  }

  String _normalizeSriLankanPhone(String input) {
    var digits = input.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length == 9 && digits.startsWith('7')) {
      digits = '94$digits';
    } else if (digits.length == 10 && digits.startsWith('0')) {
      digits = '94${digits.substring(1)}';
    } else if (digits.startsWith('94') && digits.length == 11) {
      // Already in 94 country-code format.
    }
    return '+$digits';
  }

  Future<void> _openEditor({EmergencyContactModel? contact}) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _EmergencyContactEditor(
        contact: contact,
        normalizePhone: _normalizeSriLankanPhone,
      ),
    );
    if (saved == true) await _load();
  }

  Future<void> _confirmRemove(EmergencyContactModel contact) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove emergency contact?'),
        content: Text(
          '${contact.name} will be removed from this account. '
          'Existing SOS records will remain unchanged.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'Remove',
              style: TextStyle(color: Color(0xFFB91C1C)),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref
          .read(emergencyContactApiRepositoryProvider)
          .delete(id: contact.id, cancelToken: _cancelToken);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Emergency contact removed')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_errorMessage(error)),
          backgroundColor: const Color(0xFFB91C1C),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RescueLinkColors.background,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: [
                _buildHeader(context),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _load,
                    color: RescueLinkColors.darkTeal,
                    child: _loading
                        ? const Center(child: CircularProgressIndicator())
                        : _buildContent(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openEditor(),
        backgroundColor: RescueLinkColors.darkTeal,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add_rounded),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return SizedBox(
      height: 58,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: RescueLinkColors.navy,
              ),
            ),
            const Expanded(
              child: Text(
                'Emergency Contacts',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: RescueLinkColors.navy,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(width: 48),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    if (_loadError != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              _loadError!,
              style: const TextStyle(color: RescueLinkColors.navy),
            ),
          ),
        ],
      );
    }
    if (_contacts.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 96),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE2E9F0)),
            ),
            child: const Column(
              children: [
                Icon(
                  Icons.contact_phone_outlined,
                  size: 48,
                  color: RescueLinkColors.darkTeal,
                ),
                SizedBox(height: 12),
                Text(
                  'No emergency contacts saved',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: RescueLinkColors.navy,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'SOS assistance remains available without an emergency contact.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFF66758D), fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      itemCount: _contacts.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final contact = _contacts[index];
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E9F0)),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 8,
            ),
            leading: const CircleAvatar(
              backgroundColor: Color(0xFFD9F5FA),
              foregroundColor: RescueLinkColors.darkTeal,
              child: Icon(Icons.person_outline_rounded),
            ),
            title: Text(
              contact.name,
              style: const TextStyle(
                color: RescueLinkColors.navy,
                fontWeight: FontWeight.w800,
              ),
            ),
            subtitle: Text(
              [
                contact.phoneNumber,
                if (contact.relationship?.trim().isNotEmpty == true)
                  contact.relationship!,
                contact.notifyOnSos
                    ? 'Selected for SOS'
                    : 'Not selected for SOS',
              ].join(' • '),
            ),
            trailing: PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit') {
                  _openEditor(contact: contact);
                } else if (value == 'remove') {
                  _confirmRemove(contact);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'remove', child: Text('Remove')),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _EmergencyContactEditor extends ConsumerStatefulWidget {
  final EmergencyContactModel? contact;
  final String Function(String input) normalizePhone;

  const _EmergencyContactEditor({required this.normalizePhone, this.contact});

  @override
  ConsumerState<_EmergencyContactEditor> createState() =>
      _EmergencyContactEditorState();
}

class _EmergencyContactEditorState
    extends ConsumerState<_EmergencyContactEditor> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _relationshipController;
  bool _notifyOnSos = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.contact?.name ?? '');
    _phoneController = TextEditingController(
      text: widget.contact?.phoneNumber ?? '',
    );
    _relationshipController = TextEditingController(
      text: widget.contact?.relationship ?? '',
    );
    _notifyOnSos = widget.contact?.notifyOnSos ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _relationshipController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final repository = ref.read(emergencyContactApiRepositoryProvider);
      final name = _nameController.text.trim();
      final phone = widget.normalizePhone(_phoneController.text);
      final relationship = _relationshipController.text.trim().isEmpty
          ? null
          : _relationshipController.text.trim();
      if (widget.contact == null) {
        await repository.create(
          name: name,
          phoneNumber: phone,
          relationship: relationship,
          notifyOnSos: _notifyOnSos,
        );
      } else {
        await repository.update(
          id: widget.contact!.id,
          name: name,
          phoneNumber: phone,
          relationship: relationship,
          notifyOnSos: _notifyOnSos,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is AppException
                ? error.message
                : 'Unable to save emergency contact.',
          ),
          backgroundColor: const Color(0xFFB91C1C),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.contact != null;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD2DCE6),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                isEditing ? 'Edit Emergency Contact' : 'Add Emergency Contact',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: RescueLinkColors.navy,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _nameController,
                validator: AppValidators.name,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Contact name',
                  hintText: 'Name',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneController,
                validator: AppValidators.phone,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Phone number',
                  hintText: '0712345678',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _relationshipController,
                maxLength: 60,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Relationship (optional)',
                  hintText: 'Parent, spouse, friend...',
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Selected for SOS'),
                subtitle: const Text(
                  'Management preference only; Task 32 does not send notifications.',
                ),
                value: _notifyOnSos,
                activeThumbColor: RescueLinkColors.darkTeal,
                onChanged: _saving
                    ? null
                    : (value) => setState(() => _notifyOnSos = value),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _saving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: RescueLinkColors.darkTeal,
                    foregroundColor: Colors.white,
                  ),
                  child: _saving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(isEditing ? 'Save Changes' : 'Add Contact'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
