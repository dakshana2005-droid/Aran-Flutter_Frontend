import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../aran/authentication/services/provider_registration_flow.dart';
import '../../aran/role_management/repositories/role_application_api_repository.dart';
import '../bookings/models/customer_chat.dart';
import '../service_discovery/screens/choose_service_screen.dart';

enum ProviderApplicationStatus { underReview, approved, rejected }

enum ProviderApplicationCorrection { personal, professional, area }

class ProviderApplicationDraft {
  ProviderApplicationDraft([Map<String, dynamic> initial = const {}])
    : data = {
        for (final entry in initial.entries)
          entry.key: entry.value is List
              ? List.of(entry.value as List)
              : entry.value,
      };

  final Map<String, dynamic> data;
  String text(String key) => data[key] as String? ?? '';
  Set<String> choices(String key) =>
      (data[key] as List? ?? const []).whereType<String>().toSet();

  static final categories = {
    ...ChooseServiceScreen.serviceCategories.map((category) => category.id),
    'Carpentry',
  };
  static const languages = {'English', 'Tamil', 'Sinhala'};
  static const days = {
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  };

  bool get personalValid =>
      text('name').trim().isNotEmpty &&
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(text('email').trim()) &&
      text('phone').replaceAll(RegExp(r'\D'), '').length >= 9 &&
      text('address').trim().isNotEmpty;

  bool get professionalValid =>
      choices('categories').isNotEmpty &&
      categories.containsAll(choices('categories')) &&
      choices('languages').isNotEmpty &&
      languages.containsAll(choices('languages')) &&
      text('experience').isNotEmpty &&
      text('title').trim().isNotEmpty &&
      text('about').trim().isNotEmpty;

  bool get areaValid {
    final radius = int.tryParse(text('radius'));
    final start = data['start'] as int?;
    final end = data['end'] as int?;
    return text('district').trim().isNotEmpty &&
        text('city').trim().isNotEmpty &&
        text('location').trim().isNotEmpty &&
        radius != null &&
        radius > 0 &&
        radius <= 100 &&
        choices('days').isNotEmpty &&
        days.containsAll(choices('days')) &&
        start != null &&
        end != null &&
        start >= 0 &&
        end < 1440 &&
        start < end;
  }

  bool get isValid => personalValid && professionalValid && areaValid;
}

class ProviderApplication {
  ProviderApplication._(this._data);

  final Map<String, dynamic> _data;
  String get id => _data['id'] as String;
  String get owner => _data['owner'] as String;
  DateTime get submittedAt => DateTime.parse(_data['submittedAt'] as String);
  DateTime? get decidedAt =>
      DateTime.tryParse(_data['decidedAt'] as String? ?? '');
  ProviderApplicationStatus get status =>
      ProviderApplicationStatus.values.byName(_data['status'] as String);
  String? get rejection => _data['rejection'] as String?;
  ProviderApplicationCorrection get correction =>
      ProviderApplicationCorrection.values.asNameMap()[_data['correction']] ??
      ProviderApplicationCorrection.professional;
  bool get decisionRead => _data['decisionRead'] == true;
  ProviderApplicationDraft get draft =>
      ProviderApplicationDraft(_data['fields'] as Map<String, dynamic>);
}

/// Device-local, debug-only application store. Its records grant no account roles.
class ProviderApplicationRepository extends ChangeNotifier {
  ProviderApplicationRepository({
    this.enabled = kDebugMode,
    String Function()? accountId,
  }) : _accountId = accountId ?? (() => CustomerChatSession.id);

  static final instance = ProviderApplicationRepository();
  RoleApplicationApiRepository? _apiRepository;

  void attachApiRepository(RoleApplicationApiRepository repository) {
    _apiRepository = repository;
  }

  /// NIC photos are required when the application is sent to the backend.
  bool get requiresNic => _apiRepository != null;

  final bool enabled;
  final String Function() _accountId;
  String? _loadedOwner;
  List<ProviderApplication> _records = [];
  bool _writing = false;
  String? _draftOwner;
  ProviderApplicationDraft? _draft;

  String get sessionId => _accountId();
  bool get hasDraft => enabled && _draftOwner == sessionId && _draft != null;
  ProviderApplicationDraft? get currentDraft => hasDraft ? _draft : null;

  void keepDraft(ProviderApplicationDraft draft) {
    if (!enabled) return;
    final hadDraft = hasDraft;
    _draftOwner = sessionId;
    _draft = draft;
    if (!hadDraft) notifyListeners();
  }

  List<ProviderApplication> get history =>
      enabled && _loadedOwner == _accountId()
      ? List.unmodifiable(_records)
      : const [];
  ProviderApplication? get current => history.lastOrNull;
  ProviderApplication? find(String id) =>
      history.where((item) => item.id == id).firstOrNull;

  String _key(String owner) => 'nearfix_demo_provider_applications_$owner';

  Future<void> load() async {
    if (!enabled) return;
    final owner = _accountId();
    if (_loadedOwner == owner) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(owner));
    final decoded = raw == null ? const [] : jsonDecode(raw) as List;
    if (owner != _accountId() || _loadedOwner == owner) return;
    _records = decoded
        .whereType<Map<String, dynamic>>()
        .map(ProviderApplication._)
        .where((item) => item.owner == owner)
        .toList();
    _loadedOwner = owner;
    notifyListeners();
  }

  Future<void> _write(String owner, List<ProviderApplication> next) async {
    final prefs = await SharedPreferences.getInstance();
    if (_accountId() != owner ||
        !await prefs.setString(
          _key(owner),
          jsonEncode(next.map((a) => a._data).toList()),
        )) {
      throw StateError('Application could not be saved');
    }
    if (_accountId() == owner) {
      _records = next;
      notifyListeners();
    }
  }

  Future<ProviderApplication> submit(
    ProviderApplicationDraft draft, {
    required bool acknowledged,
    String? replaces,
    String? expectedOwner,
    Uint8List? nicFront,
    Uint8List? nicBack,
  }) async {
    if (!enabled || _writing || !acknowledged || !draft.isValid) {
      throw StateError('Application cannot be submitted');
    }
    if (requiresNic &&
        (nicFront == null ||
            nicFront.isEmpty ||
            nicBack == null ||
            nicBack.isEmpty ||
            listEquals(nicFront, nicBack))) {
      throw StateError('NIC front and back photos are required');
    }
    final owner = _accountId();
    if (expectedOwner != null && expectedOwner != owner) {
      throw StateError('Application owner changed');
    }
    final fields = jsonDecode(jsonEncode(draft.data)) as Map<String, dynamic>;
    _writing = true;
    try {
      await load();
      if (owner != _accountId() ||
          (current != null &&
              (current!.status != ProviderApplicationStatus.rejected ||
                  current!.id != replaces)) ||
          (current == null && replaces != null)) {
        throw StateError(
          'An application already exists or the account changed',
        );
      }
      final random = Random.secure();
      final id = List.generate(
        12,
        (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join().toUpperCase();
      String recordId = 'NF-DEMO-$id';
      final api = _apiRepository;
      if (api != null) {
        // Reuse a pending application whose NIC upload did not finish.
        final providerStatus = await api.getProviderStatus();
        final pendingId = providerStatus.applicationStatus == 'Pending'
            ? providerStatus.applicationId
            : null;
        recordId = pendingId != null && pendingId.isNotEmpty
            ? pendingId
            : await _createApiApplication(api, draft);
        await _submitNic(api, recordId, nicFront!, nicBack!);
      }
      final application = ProviderApplication._({
        'id': recordId,
        'owner': owner,
        'fields': fields,
        'status': ProviderApplicationStatus.underReview.name,
        'submittedAt': DateTime.now().toIso8601String(),
        'replaces': replaces,
      });
      await _write(owner, [...history, application]);
      if (_draftOwner == owner) {
        _draftOwner = null;
        _draft = null;
      }
      return application;
    } finally {
      _writing = false;
    }
  }

  Future<String> _createApiApplication(
    RoleApplicationApiRepository api,
    ProviderApplicationDraft draft,
  ) async {
    final apiResult = await api.submitApplication(
      roleCode: 'service_provider',
      reason: draft.text('title').trim(),
      specialization: draft.choices('categories').join(', '),
      experienceYears: ProviderRegistrationFlow.experienceLowerBound(
            draft.text('experience'),
          ) ?? (throw StateError('Experience is unavailable')),
      serviceArea: '${draft.text('city').trim()}, ${draft.text('district').trim()}',
      professionalDescription: draft.text('about').trim(),
    );
    if (apiResult.applicationId.isEmpty || apiResult.status != 'Pending') {
      throw StateError('Application response is invalid');
    }
    return apiResult.applicationId;
  }

  Future<void> _submitNic(
    RoleApplicationApiRepository api,
    String applicationId,
    Uint8List front,
    Uint8List back,
  ) async {
    var identity = await api.getIdentity(applicationId);
    if (identity.status == 'Submitted' || identity.status == 'Approved') {
      return;
    }
    if (identity.status != 'Draft' && identity.status != 'CorrectionRequired') {
      throw StateError('Provider identity needs review');
    }
    if (!identity.frontUploaded) {
      identity = await api.uploadIdentity(applicationId, 'front', front);
    }
    if (!identity.backUploaded) {
      identity = await api.uploadIdentity(applicationId, 'back', back);
    }
    if (!identity.frontUploaded || !identity.backUploaded) {
      throw StateError('Both identity images are required');
    }
    final submitted = await api.submitIdentity(applicationId);
    if (submitted.status != 'Submitted' && submitted.status != 'Approved') {
      throw StateError('Provider identity submission was not confirmed');
    }
  }

  /// Development fixture entry point. It is never called from customer controls.
  Future<void> recordDemoDecision(
    String id, {
    required bool approved,
    String? reason,
    ProviderApplicationCorrection correction = ProviderApplicationCorrection.professional,
  }) async {
    if (!enabled ||
        _writing ||
        (!approved && (reason?.trim().isEmpty ?? true))) {
      throw StateError('Invalid demo decision');
    }
    final owner = _accountId();
    _writing = true;
    try {
      await load();
      final active = current;
      if (owner != _accountId() ||
          active == null ||
          active.id != id ||
          active.status != ProviderApplicationStatus.underReview) {
        throw StateError('No matching pending application');
      }
      await _write(owner, [
        ...history.take(history.length - 1),
        ProviderApplication._({
          ...active._data,
          'status':
              (approved
                      ? ProviderApplicationStatus.approved
                      : ProviderApplicationStatus.rejected)
                  .name,
          'decidedAt': DateTime.now().toIso8601String(),
          if (!approved) ...{'rejection': reason!.trim(), 'correction': correction.name},
        }),
      ]);
    } finally {
      _writing = false;
    }
  }

  Future<void> markDecisionRead(String? id) async {
    if (!enabled || _writing) return;
    final owner = _accountId();
    _writing = true;
    try {
      await load();
      if (!history.any(
        (item) =>
            (id == null || item.id == id) &&
            item.decidedAt != null &&
            !item.decisionRead,
      )) {
        return;
      }
      await _write(owner, [
        for (final record in history)
          if ((id == null || record.id == id) && record.decidedAt != null)
            ProviderApplication._({...record._data, 'decisionRead': true})
          else
            record,
      ]);
    } finally {
      _writing = false;
    }
  }
}
