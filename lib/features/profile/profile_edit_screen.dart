import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../core/api/api_exception.dart';
import '../../core/auth/auth_models.dart';
import '../../core/providers.dart';
import '../../shared/widgets/dawn_background.dart';
import '../../shared/widgets/gradient_button.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/soft_icon_button.dart';

import 'account_repository.dart';

import 'package:sela/app/theme/app_icons.dart';

class ProfileEditScreen extends ConsumerStatefulWidget {
  const ProfileEditScreen({super.key});

  @override
  ConsumerState<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends ConsumerState<ProfileEditScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _timezoneController;
  late final TextEditingController _cityController;
  late String _language;
  late String _style;
  bool _saving = false;
  String? _error;

  String? _gender;
  String? _birthDate;

  /// What the server has, to send only what was changed.
  AboutYou _saved = const AboutYou();

  /// The person's switch. Null until read, and on a server that does not keep
  /// these facts yet, which hides the whole section.
  bool? _useAbout;
  bool? _savedUseAbout;

  /// Personal context is turned off on the privacy screen, which wins.
  bool _contextOff = false;

  static const _styles = {
    'adaptive': 'Adaptif',
    'gentle': 'Lembut',
    'direct': 'Langsung',
    'balanced': 'Seimbang',
  };

  @override
  void initState() {
    super.initState();
    final me = ref.read(authControllerProvider).me;
    _nameController = TextEditingController(
      text: me?.profile.displayName ?? '',
    );
    _timezoneController = TextEditingController(
      text: me?.profile.timezone ?? 'Asia/Jakarta',
    );
    _language = me?.profile.language ?? 'id';
    _style = me?.profile.communicationStyle ?? 'adaptive';
    _saved = AboutYou(
      gender: me?.profile.gender,
      birthDate: me?.profile.birthDate,
      city: me?.profile.city,
    );
    _gender = _saved.gender;
    _birthDate = _saved.birthDate;
    _cityController = TextEditingController(text: _saved.city ?? '');
    _readSwitch();
  }

  Future<void> _readSwitch() async {
    try {
      final preferences = await ref.read(accountRepositoryProvider).privacy();
      if (!mounted) return;
      setState(() {
        _useAbout = preferences.profileContextEnabled;
        _savedUseAbout = _useAbout;
        _contextOff = preferences.aiContextMode == 'none';
      });
    } catch (_) {
      // Unreadable now: the rest of the profile can still be edited.
    }
  }

  AboutYou? _changedAbout() {
    if (_useAbout == null) return null;
    final typed = _cityController.text.trim();
    final city = typed.isEmpty ? null : typed;
    if (_gender == _saved.gender &&
        _birthDate == _saved.birthDate &&
        city == _saved.city) {
      return null;
    }
    return AboutYou(gender: _gender, birthDate: _birthDate, city: city);
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final youngest = DateTime(now.year - 17, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: youngest,
      initialDate:
          DateTime.tryParse(_birthDate ?? '') ?? DateTime(now.year - 25),
      initialDatePickerMode: DatePickerMode.year,
      helpText: 'Tanggal lahir',
    );
    if (picked != null && mounted) {
      setState(() => _birthDate = DateFormat('yyyy-MM-dd').format(picked));
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _timezoneController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final timezone = _timezoneController.text.trim();
    if (timezone.isEmpty) {
      setState(() => _error = 'Zona waktu tidak boleh kosong.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(authControllerProvider.notifier)
          .updateProfile(
            displayName: _nameController.text,
            language: _language,
            timezone: timezone,
            communicationStyle: _style,
            about: _changedAbout(),
          );
      final useAbout = _useAbout;
      if (useAbout != null && useAbout != _savedUseAbout) {
        await ref
            .read(accountRepositoryProvider)
            .updatePrivacy(profileContextEnabled: useAbout);
      }
      if (mounted) {
        context.pop(true);
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _error = error.userMessage);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Tidak bisa menyimpan profil.');
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  List<Widget> _aboutFields(ThemeData theme) {
    final birth = DateTime.tryParse(_birthDate ?? '');
    final muted = theme.textTheme.bodySmall?.copyWith(color: AppColors.muted);
    return [
      const SizedBox(height: 22),
      Align(
        alignment: Alignment.centerLeft,
        child: Text('Tentang kamu', style: theme.textTheme.titleMedium),
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: Text('Boleh dikosongkan.', style: muted),
      ),
      const SizedBox(height: 10),
      DropdownButtonFormField<String?>(
        initialValue: _gender,
        decoration: const InputDecoration(
          labelText: 'Gender',
          prefixIcon: Icon(AppIcons.person),
        ),
        items: const [
          DropdownMenuItem(value: null, child: Text('Tidak diisi')),
          DropdownMenuItem(value: 'female', child: Text('Perempuan')),
          DropdownMenuItem(value: 'male', child: Text('Laki-laki')),
        ],
        onChanged: (value) => setState(() => _gender = value),
      ),
      const SizedBox(height: 12),
      InkWell(
        onTap: _pickBirthDate,
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: 'Tanggal lahir',
            prefixIcon: const Icon(AppIcons.calendar),
            suffixIcon: _birthDate == null
                ? null
                : IconButton(
                    tooltip: 'Kosongkan tanggal lahir',
                    icon: const Icon(AppIcons.close, size: 18),
                    onPressed: () => setState(() => _birthDate = null),
                  ),
          ),
          child: Text(
            birth == null
                ? 'Tidak diisi'
                : DateFormat('d MMMM yyyy', 'id_ID').format(birth),
          ),
        ),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _cityController,
        maxLength: 80,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(
          labelText: 'Kota',
          counterText: '',
          prefixIcon: Icon(AppIcons.place),
        ),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('SELA menyesuaikan jawaban'),
        subtitle: Text(
          'Companion memakai usia, gender, dan kotamu. Tanggal lahirnya '
          'tidak ikut dikirim ke AI.',
          style: muted,
        ),
        value: _useAbout!,
        onChanged: (value) => setState(() => _useAbout = value),
      ),
      if (_contextOff)
        Text(
          'Konteks pribadi untuk AI sedang dimatikan di Privasi, jadi isian ini '
          'belum dipakai.',
          style: muted,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: DawnBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    SoftIconButton(
                      icon: AppIcons.arrowBack,
                      tooltip: 'Kembali',
                      onPressed: () => context.pop(),
                    ),
                    const SizedBox(width: 12),
                    Text('Edit profil', style: theme.textTheme.titleLarge),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
                  children: [
                    Text(
                      'Preferensi yang membuat SELA lebih terasa seperti kamu.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.muted,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 18),
                    SoftCard(
                      child: Column(
                        children: [
                          TextField(
                            controller: _nameController,
                            maxLength: 100,
                            decoration: const InputDecoration(
                              labelText: 'Nama tampilan',
                              prefixIcon: Icon(AppIcons.personSelected),
                            ),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            initialValue: _language,
                            decoration: const InputDecoration(
                              labelText: 'Bahasa',
                              prefixIcon: Icon(AppIcons.translate),
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'id',
                                child: Text('Indonesia'),
                              ),
                              DropdownMenuItem(
                                value: 'en',
                                child: Text('English'),
                              ),
                            ],
                            onChanged: (value) =>
                                setState(() => _language = value ?? 'id'),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _timezoneController,
                            decoration: const InputDecoration(
                              labelText: 'Zona waktu',
                              hintText: 'Asia/Jakarta',
                              prefixIcon: Icon(AppIcons.schedule),
                            ),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: _style,
                            decoration: const InputDecoration(
                              labelText: 'Gaya komunikasi',
                              prefixIcon: Icon(AppIcons.chat),
                            ),
                            items: [
                              for (final entry in _styles.entries)
                                DropdownMenuItem(
                                  value: entry.key,
                                  child: Text(entry.value),
                                ),
                            ],
                            onChanged: (value) =>
                                setState(() => _style = value ?? 'adaptive'),
                          ),
                          if (_useAbout != null) ..._aboutFields(theme),
                          if (_error != null) ...[
                            const SizedBox(height: 10),
                            Text(
                              _error!,
                              style: TextStyle(
                                color: theme.colorScheme.error,
                                fontSize: 13,
                              ),
                            ),
                          ],
                          const SizedBox(height: 18),
                          GradientButton(
                            label: 'Simpan profil',
                            icon: AppIcons.check,
                            loading: _saving,
                            onPressed: _saving ? null : _save,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
