import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/services/security_service.dart';
import '../../../../core/utils/constants/app_colors.dart';

class AppLockPage extends StatefulWidget {
  const AppLockPage({
    super.key,
    required this.biometricEnabled,
    required this.onUnlocked,
  });

  final bool biometricEnabled;
  final VoidCallback onUnlocked;

  @override
  State<AppLockPage> createState() => _AppLockPageState();
}

class _AppLockPageState extends State<AppLockPage> {
  final _pinController = TextEditingController();
  String? _error;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    if (widget.biometricEnabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _tryBiometric());
    }
  }

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _tryBiometric() async {
    final available = await sl<SecurityGateway>().isBiometricAvailable();
    if (!available || !mounted) return;
    final ok = await sl<SecurityGateway>().authenticateWithBiometrics(
      localizedReason: 'settings.unlock_subtitle'.tr(),
    );
    if (ok && mounted) {
      widget.onUnlocked();
    }
  }

  Future<void> _verifyPin() async {
    setState(() {
      _checking = true;
      _error = null;
    });
    final ok = await sl<SecurityGateway>().verifyPin(_pinController.text.trim());
    if (!mounted) return;
    setState(() => _checking = false);
    if (ok) {
      _pinController.clear();
      widget.onUnlocked();
    } else {
      setState(() => _error = 'settings.wrong_pin'.tr());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.lock_outline_rounded,
                      size: 42,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'settings.unlock_title'.tr(),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'settings.unlock_subtitle'.tr(),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _pinController,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    textAlign: TextAlign.center,
                    decoration: InputDecoration(
                      labelText: 'settings.enter_pin'.tr(),
                      errorText: _error,
                      counterText: '',
                    ),
                    onSubmitted: (_) => _verifyPin(),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _checking ? null : _verifyPin,
                    child: _checking
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text('common.confirm'.tr()),
                  ),
                  if (widget.biometricEnabled) ...<Widget>[
                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: _tryBiometric,
                      icon: const Icon(Icons.fingerprint_rounded),
                      label: Text('settings.unlock_biometric'.tr()),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
