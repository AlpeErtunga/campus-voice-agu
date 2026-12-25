import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/utils/color_utils.dart';
import '../../../../core/widgets/forum_badges.dart';
import '../../../../core/widgets/responsive_body.dart';
import '../../../admin/presentation/screens/admin_moderation_screen.dart';
import '../../../auth/data/auth_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/screens/login_screen.dart';
import '../../../feed/presentation/providers/feed_provider.dart';
import '../../../profile/presentation/screens/profile_screen.dart';
import '../providers/settings_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  void _showSnack(BuildContext context, String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _showChangeUsernameDialog(
    BuildContext context,
    WidgetRef ref,
    String currentUsername,
  ) async {
    final strings = ref.read(stringsProvider);
    final initial = currentUsername.startsWith('u/')
        ? currentUsername.substring(2)
        : currentUsername;

    final updated = await showDialog<String>(
      context: context,
      builder: (_) => _ChangeUsernameDialog(
        initialValue: initial,
        strings: strings,
      ),
    );

    if (updated == null || !context.mounted) return;
    if (updated.length < 2) {
      _showSnack(context, strings.invalidNickname);
      return;
    }

    try {
      await ref.read(authProvider.notifier).updateNickname(updated);
      await ref.read(feedProvider.notifier).refresh();
      if (context.mounted) {
        _showSnack(context, strings.nicknameUpdated);
      }
    } catch (e) {
      if (context.mounted) {
        _showSnack(context, strings.operationFailed('$e'));
      }
    }
  }

  Future<void> _showAvatarColorDialog(
    BuildContext context,
    WidgetRef ref,
    String currentHex,
  ) async {
    final strings = ref.read(stringsProvider);
    final normalizedCurrent = currentHex.trim().toUpperCase();

    final selectedHex = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(strings.selectAvatarColor),
          content: Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: kAvatarColorPalette.map((hex) {
              final color =
                  parseHexColor(hex) ?? Theme.of(dialogContext).colorScheme.primary;
              final isSelected = hex.toUpperCase() == normalizedCurrent;
              return InkWell(
                key: ValueKey('avatar_color_$hex'),
                customBorder: const CircleBorder(),
                onTap: () => Navigator.of(dialogContext).pop(hex),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: isSelected
                        ? Border.all(
                            color: Theme.of(dialogContext).colorScheme.onSurface,
                            width: 3,
                          )
                        : null,
                  ),
                  child: isSelected
                      ? const Icon(Icons.check_rounded, color: Colors.white)
                      : null,
                ),
              );
            }).toList(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(strings.cancel),
            ),
          ],
        );
      },
    );

    if (selectedHex == null || !context.mounted) return;
    try {
      await ref.read(authProvider.notifier).updateAvatarColor(selectedHex);
      await ref.read(feedProvider.notifier).refresh();
      if (context.mounted) {
        _showSnack(context, strings.avatarColorUpdated);
      }
    } catch (e) {
      if (context.mounted) {
        _showSnack(context, strings.operationFailed('$e'));
      }
    }
  }

  Future<void> _showChangePasswordDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final strings = ref.read(stringsProvider);
    final didUpdate = await showDialog<bool>(
      context: context,
      builder: (_) => _ChangePasswordDialog(
        strings: strings,
        onSubmit: (newPassword) => ref
            .read(authProvider.notifier)
            .changePassword(newPassword: newPassword),
      ),
    );

    if (didUpdate == true && context.mounted) {
      _showSnack(context, strings.passwordUpdated);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final strings = ref.watch(stringsProvider);
    final auth = ref.watch(authProvider);
    final user = auth.user;
    final theme = Theme.of(context);
    final avatarColor =
        parseHexColor(user.avatarColor) ?? theme.colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          strings.settings,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: ResponsiveBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            _SectionTitle(title: strings.appearance),
            const SizedBox(height: 8),
            Card(
              elevation: 0.5,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.palette_outlined, size: 20),
                        const SizedBox(width: 10),
                        Text(
                          strings.themeModeLabel,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<ThemeMode>(
                        segments: [
                          ButtonSegment(
                            value: ThemeMode.system,
                            icon: const Icon(Icons.brightness_auto, size: 18),
                            label: Text(strings.themeSystem),
                          ),
                          ButtonSegment(
                            value: ThemeMode.light,
                            icon: const Icon(Icons.light_mode_outlined,
                                size: 18),
                            label: Text(strings.themeLight),
                          ),
                          ButtonSegment(
                            value: ThemeMode.dark,
                            icon:
                                const Icon(Icons.dark_mode_outlined, size: 18),
                            label: Text(strings.themeDark),
                          ),
                        ],
                        selected: {settings.themeMode},
                        onSelectionChanged: (selected) {
                          ref
                              .read(settingsProvider.notifier)
                              .setThemeMode(selected.first);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            _SectionTitle(title: strings.languageLabel),
            const SizedBox(height: 8),
            Card(
              elevation: 0.5,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: AppLanguage.values.map((lang) {
                  final isSelected = settings.language == lang;
                  return RadioListTile<AppLanguage>(
                    value: lang,
                    groupValue: settings.language,
                    title: Text(
                      lang.displayName,
                      style: TextStyle(
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    secondary: Text(
                      lang == AppLanguage.tr ? '🇹🇷' : '🇬🇧',
                      style: const TextStyle(fontSize: 20),
                    ),
                    onChanged: (value) {
                      if (value != null) {
                        ref.read(settingsProvider.notifier).setLanguage(value);
                      }
                    },
                  );
                }).toList(),
              ),
            ),
            if (auth.isLoggedIn && user.isAdmin) ...[
              const SizedBox(height: 20),
              _SectionTitle(title: strings.moderationPanel),
              const SizedBox(height: 8),
              Card(
                elevation: 0.5,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: ListTile(
                  leading: Icon(
                    Icons.admin_panel_settings_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  title: Text(
                    strings.moderationPanel,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    strings.moderationSubtitle,
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    ScaffoldMessenger.of(context).clearSnackBars();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const AdminModerationScreen(),
                      ),
                    );
                  },
                ),
              ),
            ],
            if (auth.isLoggedIn && (user.isVerifiedAgu || user.isAdmin)) ...[
              const SizedBox(height: 20),
              _SectionTitle(title: strings.demoDataSection),
              const SizedBox(height: 8),
              Card(
                elevation: 0.5,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(
                        Icons.dataset_outlined,
                        color: theme.colorScheme.primary,
                      ),
                      title: Text(strings.loadSampleAguData),
                      subtitle: Text(
                        strings.loadSampleAguSubtitle,
                        style: const TextStyle(fontSize: 12),
                      ),
                      onTap: () async {
                        try {
                          await ref
                              .read(feedProvider.notifier)
                              .loadSampleAguData();
                          if (context.mounted) {
                            _showSnack(context, strings.sampleDataLoaded);
                          }
                        } catch (e) {
                          if (context.mounted) {
                            _showSnack(context, strings.operationFailed('$e'));
                          }
                        }
                      },
                    ),
                    if (user.isAdmin) ...[
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(
                          Icons.delete_sweep_outlined,
                          color: Colors.red,
                        ),
                        title: Text(strings.resetAllData),
                        subtitle: Text(
                          strings.resetAllDataSubtitle,
                          style: const TextStyle(fontSize: 12),
                        ),
                        onTap: () async {
                          try {
                            await ref
                                .read(feedProvider.notifier)
                                .clearAllData();
                            if (context.mounted) {
                              _showSnack(context, strings.allDataCleared);
                            }
                          } catch (e) {
                            if (context.mounted) {
                              _showSnack(
                                  context, strings.operationFailed('$e'));
                            }
                          }
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            _SectionTitle(
              title: auth.isLoggedIn
                  ? strings.profileCustomizations
                  : strings.account,
            ),
            const SizedBox(height: 8),
            Card(
              elevation: 0.5,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: auth.isLoggedIn
                  ? Column(
                      children: [
                        ListTile(
                          leading: CircleAvatar(
                            backgroundColor: avatarColor.withAlpha(42),
                            child: Text(
                              user.username.isNotEmpty
                                  ? user.username[0].toUpperCase()
                                  : '?',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: avatarColor,
                              ),
                            ),
                          ),
                          title: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                user.username,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                              if (user.isVerifiedAgu)
                                VerifiedAguBadge(
                                  label: strings.verifiedAguBadge,
                                  tooltip: strings.verifiedAguBadge,
                                ),
                              if (user.isAdmin)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primary
                                        .withAlpha(32),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    strings.adminBadge,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          subtitle: Text(strings.signedInAs),
                          trailing: TextButton.icon(
                            onPressed: () async {
                              await ref.read(authProvider.notifier).logout();
                              if (context.mounted) {
                                Navigator.of(context)
                                    .popUntil((route) => route.isFirst);
                              }
                            },
                            icon: const Icon(Icons.logout_rounded, size: 18),
                            label: Text(strings.logOut),
                          ),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.badge_outlined),
                          title: Text(strings.profile),
                          subtitle: Text(
                            strings.viewProfileSubtitle,
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {
                            ScaffoldMessenger.of(context).clearSnackBars();
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const ProfileScreen(),
                              ),
                            );
                          },
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.edit_outlined),
                          title: Text(strings.changeUsername),
                          subtitle: Text(
                            strings.changeUsernameSubtitle,
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _showChangeUsernameDialog(
                            context,
                            ref,
                            user.username,
                          ),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.color_lens_outlined),
                          title: Text(strings.avatarColor),
                          subtitle: Text(
                            strings.avatarColorSubtitle,
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: avatarColor,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: theme.colorScheme.outlineVariant,
                                width: 1.5,
                              ),
                            ),
                          ),
                          onTap: () => _showAvatarColorDialog(
                            context,
                            ref,
                            user.avatarColor,
                          ),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.lock_reset_rounded),
                          title: Text(strings.changePassword),
                          subtitle: Text(
                            strings.changePasswordSubtitle,
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _showChangePasswordDialog(context, ref),
                        ),
                      ],
                    )
                  : ListTile(
                      leading: CircleAvatar(
                        backgroundColor: theme.colorScheme.surfaceContainerHigh,
                        child: const Icon(Icons.person_outline),
                      ),
                      title: Text(
                        strings.notSignedIn,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        strings.signInToParticipate,
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: FilledButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const LoginScreen(),
                            ),
                          );
                        },
                        child: Text(strings.signInTab),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Colors.grey,
              fontWeight: FontWeight.bold,
            ),
      ),
    );
  }
}

class _ChangeUsernameDialog extends StatefulWidget {
  final String initialValue;
  final AppStrings strings;

  const _ChangeUsernameDialog({
    required this.initialValue,
    required this.strings,
  });

  @override
  State<_ChangeUsernameDialog> createState() => _ChangeUsernameDialogState();
}

class _ChangeUsernameDialogState extends State<_ChangeUsernameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    return AlertDialog(
      title: Text(strings.changeUsername),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(
          labelText: strings.nicknameLabel,
          prefixText: 'u/',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(strings.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: Text(strings.save),
        ),
      ],
    );
  }
}

class _ChangePasswordDialog extends StatefulWidget {
  final AppStrings strings;
  final Future<void> Function(String newPassword) onSubmit;

  const _ChangePasswordDialog({
    required this.strings,
    required this.onSubmit,
  });

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _isSaving = false;
  String? _errorText;

  @override
  void dispose() {
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final strings = widget.strings;
    final next = _newPasswordController.text;
    final confirm = _confirmPasswordController.text;
    if (next.length < 6) {
      setState(() => _errorText = strings.invalidPassword);
      return;
    }
    if (next != confirm) {
      setState(() => _errorText = strings.passwordsDoNotMatch);
      return;
    }

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    try {
      await widget.onSubmit(next);
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorText = strings.operationFailed('$e');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    return AlertDialog(
      title: Text(strings.changePassword),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _newPasswordController,
              obscureText: _obscureNew,
              autofocus: true,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: strings.newPasswordLabel,
                hintText: strings.passwordHint,
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscureNew
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () => setState(() => _obscureNew = !_obscureNew),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _confirmPasswordController,
              obscureText: _obscureConfirm,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _isSaving ? null : _submit(),
              decoration: InputDecoration(
                labelText: strings.confirmPasswordLabel,
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscureConfirm
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () =>
                      setState(() => _obscureConfirm = !_obscureConfirm),
                ),
              ),
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorText!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: Text(strings.cancel),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _submit,
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(strings.save),
        ),
      ],
    );
  }
}
