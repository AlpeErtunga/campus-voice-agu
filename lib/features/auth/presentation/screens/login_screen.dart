import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/widgets/responsive_body.dart';
import '../../../settings/presentation/providers/settings_provider.dart';
import '../../data/auth_service.dart';
import '../providers/auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  final bool startInSignUp;

  const LoginScreen({
    super.key,
    this.startInSignUp = false,
  });

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final TextEditingController _nicknameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  late final TapGestureRecognizer _rulesTapRecognizer;

  late bool _isSignUp;
  bool _obscurePassword = true;
  bool _rulesAccepted = false;
  bool _isSubmitting = false;
  bool _confirmationSent = false;

  @override
  void initState() {
    super.initState();
    _isSignUp = widget.startInSignUp;
    _rulesTapRecognizer = TapGestureRecognizer()..onTap = _showRulesDialog;
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _rulesTapRecognizer.dispose();
    super.dispose();
  }

  void _showSnackBar(String message, {Color? backgroundColor}) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: backgroundColor,
        ),
      );
  }

  void _showRulesDialog() {
    final strings = ref.read(stringsProvider);
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(
                Icons.shield_outlined,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  strings.rulesDialogTitle,
                  style: const TextStyle(fontSize: 17),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Text(
              strings.rulesDialogBody,
              style: const TextStyle(height: 1.45, fontSize: 13.5),
            ),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(strings.understood),
            ),
          ],
        );
      },
    );
  }

  void _showAnonymityDialog() {
    final strings = ref.read(stringsProvider);
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.privacy_tip_outlined, color: Colors.teal),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  strings.howAnonymousTitle,
                  style: const TextStyle(fontSize: 17),
                ),
              ),
            ],
          ),
          content: Text(
            strings.howAnonymousBody,
            style: const TextStyle(height: 1.45, fontSize: 13.5),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(strings.understood),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showForgotPasswordDialog() async {
    final strings = ref.read(stringsProvider);

    final identifier = await showDialog<String>(
      context: context,
      builder: (_) => _ForgotPasswordDialog(
        initialValue: _emailController.text.trim(),
        title: strings.resetPasswordTitle,
        description: strings.resetPasswordDescription,
        labelText: strings.emailOrUsernameLabel,
        hintText: strings.emailOrUsernameHint,
        cancelLabel: strings.cancel,
        submitLabel: strings.sendResetLink,
      ),
    );

    if (identifier == null || identifier.isEmpty || !mounted) return;

    try {
      await ref.read(authProvider.notifier).resetPassword(identifier);
      if (mounted) {
        _showSnackBar(
          strings.resetPasswordSent,
          backgroundColor: Colors.green.shade700,
        );
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar(strings.operationFailed('$e'));
      }
    }
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    final strings = ref.read(stringsProvider);
    final identifier = _emailController.text.trim();
    final password = _passwordController.text;

    if (_isSignUp) {
      if (!isValidAguEmail(identifier)) {
        _showSnackBar(strings.invalidAguEmail);
        return;
      }
    } else {
      if (identifier.isEmpty) {
        _showSnackBar(strings.invalidEmailOrUsername);
        return;
      }
    }
    if (password.length < 6) {
      _showSnackBar(strings.invalidPassword);
      return;
    }

    setState(() {
      _isSubmitting = true;
      _confirmationSent = false;
    });

    try {
      if (_isSignUp) {
        final signedInImmediately = await ref.read(authProvider.notifier).signUp(
              email: identifier,
              password: password,
              username: _nicknameController.text,
            );
        if (!mounted) return;
        if (signedInImmediately) {
          ScaffoldMessenger.of(context).clearSnackBars();
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          }
        } else {
          setState(() => _confirmationSent = true);
          _showSnackBar(strings.signUpConfirmationSent);
        }
      } else {
        await ref.read(authProvider.notifier).signIn(
              identifier: identifier,
              password: password,
            );
        if (!mounted) return;
        ScaffoldMessenger.of(context).clearSnackBars();
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      }
    } on BannedUserException {
      if (mounted) {
        _showSnackBar(
          strings.accountBannedMessage,
          backgroundColor: Colors.red.shade700,
        );
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar(strings.operationFailed('$e'));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final auth = ref.watch(authProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final canSubmit = !_isSubmitting && (!_isSignUp || _rulesAccepted);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: ResponsiveBody(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: const Icon(
                          Icons.campaign_rounded,
                          color: Colors.white,
                          size: 36,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      strings.loginWelcome,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      strings.loginSubtitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: isDark
                            ? Colors.grey.shade400
                            : Colors.grey.shade600,
                      ),
                    ),
                    if (auth.isBannedNotice) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.withAlpha(26),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.red.withAlpha(110)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.block_rounded, color: Colors.red),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                strings.accountBannedMessage,
                                style: const TextStyle(
                                  color: Colors.red,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),

                    // Single clean authentication card
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SegmentedButton<bool>(
                              segments: [
                                ButtonSegment<bool>(
                                  value: false,
                                  label: Text(strings.signInTab),
                                ),
                                ButtonSegment<bool>(
                                  value: true,
                                  label: Text(strings.signUpTab),
                                ),
                              ],
                              selected: {_isSignUp},
                              onSelectionChanged: (selected) {
                                setState(() {
                                  _isSignUp = selected.first;
                                  _confirmationSent = false;
                                });
                              },
                            ),
                            const SizedBox(height: 18),
                            if (_isSignUp) ...[
                              TextField(
                                controller: _nicknameController,
                                textInputAction: TextInputAction.next,
                                decoration: InputDecoration(
                                  labelText: strings.nicknameLabel,
                                  hintText: strings.nicknameHint,
                                  prefixIcon: const Icon(Icons.person_outline),
                                ),
                              ),
                              const SizedBox(height: 14),
                            ],
                            TextField(
                              controller: _emailController,
                              keyboardType: _isSignUp
                                  ? TextInputType.emailAddress
                                  : TextInputType.text,
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                labelText: _isSignUp
                                    ? strings.aguEmailLabel
                                    : strings.emailOrUsernameLabel,
                                hintText: _isSignUp
                                    ? strings.aguEmailHint
                                    : strings.emailOrUsernameHint,
                                prefixIcon: Icon(
                                  _isSignUp
                                      ? Icons.school_outlined
                                      : Icons.alternate_email_rounded,
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.done,
                              onSubmitted: (_) => canSubmit ? _submit() : null,
                              decoration: InputDecoration(
                                labelText: strings.passwordLabel,
                                hintText: strings.passwordHint,
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _obscurePassword = !_obscurePassword;
                                    });
                                  },
                                ),
                              ),
                            ),
                            if (!_isSignUp) ...[
                              const SizedBox(height: 4),
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: _isSubmitting
                                      ? null
                                      : _showForgotPasswordDialog,
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: Text(
                                    strings.forgotPassword,
                                    style: const TextStyle(fontSize: 12.5),
                                  ),
                                ),
                              ),
                            ],
                            if (_isSignUp) ...[
                              const SizedBox(height: 12),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Checkbox(
                                    value: _rulesAccepted,
                                    onChanged: (checked) {
                                      setState(() {
                                        _rulesAccepted = checked ?? false;
                                      });
                                    },
                                  ),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.only(top: 10),
                                      child: Text.rich(
                                        TextSpan(
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            height: 1.35,
                                            color: isDark
                                                ? Colors.grey.shade300
                                                : Colors.grey.shade700,
                                          ),
                                          children: [
                                            if (strings
                                                .rulesPrefixText.isNotEmpty)
                                              TextSpan(
                                                text: strings.rulesPrefixText,
                                              ),
                                            TextSpan(
                                              text: strings.rulesLinkText,
                                              style: TextStyle(
                                                color:
                                                    theme.colorScheme.primary,
                                                fontWeight: FontWeight.bold,
                                                decoration:
                                                    TextDecoration.underline,
                                              ),
                                              recognizer: _rulesTapRecognizer,
                                            ),
                                            TextSpan(
                                              text: strings.rulesSuffixText,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if (_confirmationSent) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.teal.withAlpha(24),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.teal.withAlpha(90),
                                  ),
                                ),
                                child: Text(
                                  strings.signUpConfirmationSent,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    height: 1.35,
                                    color: isDark
                                        ? Colors.teal.shade200
                                        : Colors.teal.shade900,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 18),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: theme.colorScheme.primary,
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: canSubmit ? _submit : null,
                              child: _isSubmitting
                                  ? const SizedBox(
                                      height: 18,
                                      width: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      _isSignUp
                                          ? strings.signUpTab
                                          : strings.signInTab,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: TextButton.icon(
                        onPressed: _showAnonymityDialog,
                        icon: const Icon(
                          Icons.privacy_tip_outlined,
                          size: 16,
                          color: Colors.teal,
                        ),
                        label: Text(
                          strings.howAnonymousTitle,
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark
                                ? Colors.grey.shade300
                                : Colors.grey.shade700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ForgotPasswordDialog extends StatefulWidget {
  final String initialValue;
  final String title;
  final String description;
  final String labelText;
  final String hintText;
  final String cancelLabel;
  final String submitLabel;

  const _ForgotPasswordDialog({
    required this.initialValue,
    required this.title,
    required this.description,
    required this.labelText,
    required this.hintText,
    required this.cancelLabel,
    required this.submitLabel,
  });

  @override
  State<_ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<_ForgotPasswordDialog> {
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
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.description,
            style: const TextStyle(fontSize: 13, height: 1.4),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _controller,
            autofocus: true,
            decoration: InputDecoration(
              labelText: widget.labelText,
              hintText: widget.hintText,
              prefixIcon: const Icon(Icons.mail_outline),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(widget.cancelLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: Text(widget.submitLabel),
        ),
      ],
    );
  }
}
