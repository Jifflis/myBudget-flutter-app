import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app_lock/app_lock.dart';
import '../../controller/introduction_controller.dart';
import '../../enum/status.dart';
import '../../model/currency.dart';
import '../../repository/currency_repository.dart';
import '../../repository/settings_repository.dart';
import '../../routes.dart';
import 'app_lock_settings_screen.dart';

class IntroductionScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    Get.lazyPut(
      () => IntroductionController(CurrencyRepository(), SettingsRepository()),
    );
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[colors.primaryContainer, colors.surface],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) =>
                SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: SizedBox(
                      width: 440,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Image.asset(
                            'images/my-budget-logo.png',
                            width: 84,
                            height: 84,
                            excludeFromSemantics: true,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Welcome to My Budget',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: colors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 24),
                          Card(
                            margin: EdgeInsets.zero,
                            elevation: 0,
                            color: colors.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                              side: BorderSide(color: colors.outlineVariant),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: _buildForm(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForm() => GetBuilder<IntroductionController>(
        builder: (IntroductionController controller) {
          final bool saving = controller.status == Status.LOADING;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              DropdownButtonFormField<Currency>(
                initialValue: controller.selectedCurrency,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Currency'),
                items: controller.currencyList
                    .map(
                      (Currency currency) => DropdownMenuItem<Currency>(
                        value: currency,
                        child: Text(currency.name),
                      ),
                    )
                    .toList(),
                onChanged: saving
                    ? null
                    : (Currency? currency) {
                        if (currency != null) {
                          controller.selectedCurrency = currency;
                        }
                      },
              ),
              _AppLockSetupOption(saving: saving),
              if (controller.status == Status.ERROR) ...<Widget>[
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  child: const Text(
                      'Could not save your setup. Please try again.'),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        final Status status = await controller.save();
                        if (status == Status.COMPLETED) {
                          Routes.pushReplacementNamed(
                            Routes.SCREEN_FIRST_LAUNCH_TUTORIAL,
                          );
                        }
                      },
                child: Text(saving ? 'Saving…' : 'Continue'),
              ),
            ],
          );
        },
      );
}

class _AppLockSetupOption extends StatefulWidget {
  const _AppLockSetupOption({required this.saving});

  final bool saving;

  @override
  State<_AppLockSetupOption> createState() => _AppLockSetupOptionState();
}

class _AppLockSetupOptionState extends State<_AppLockSetupOption> {
  final bool _supported = AppLock.supported;
  Future<bool>? _availability;
  AppLifecycleListener? _lifecycle;
  bool? _biometricsEnabled;

  @override
  void initState() {
    super.initState();
    if (_supported) {
      _availability = appLock.hasBiometrics();
      _lifecycle = AppLifecycleListener(
        onResume: () => setState(() => _availability = appLock.hasBiometrics()),
      );
    }
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _availability,
      builder: (BuildContext context, AsyncSnapshot<bool> snapshot) {
        final bool available =
            snapshot.connectionState == ConnectionState.done &&
                snapshot.data == true;
        final bool configured = _biometricsEnabled != null;
        final String subtitle =
            switch ((_biometricsEnabled, _supported, available)) {
          (true, _, _) => 'Biometric unlock and passcode enabled',
          (false, _, _) => 'Passcode enabled',
          (_, false, _) => 'Unavailable on this device',
          (_, _, true) => 'Optional · Passcode and biometric unlock',
          _ => 'Optional · Set a passcode. You can add biometrics in Settings.',
        };
        return Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Card(
            margin: EdgeInsets.zero,
            elevation: 0,
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            child: ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              leading: const Icon(Icons.lock_outline),
              title: Text(configured ? 'App Lock enabled' : 'Set up App Lock'),
              subtitle: Text(subtitle),
              trailing: configured
                  ? const Icon(Icons.check_circle_outline)
                  : _supported
                      ? const Icon(Icons.chevron_right)
                      : null,
              onTap: widget.saving || configured || !_supported
                  ? null
                  : () async {
                      final bool? enabled =
                          await Navigator.of(context).push<bool>(
                        MaterialPageRoute<bool>(
                          settings: const RouteSettings(
                            name: Routes.SCREEN_SET_PASSCODE,
                          ),
                          builder: (_) =>
                              AppLockSettingsScreen(fromOnboarding: true),
                        ),
                      );
                      if (mounted && enabled != null) {
                        setState(() => _biometricsEnabled = enabled);
                      }
                    },
            ),
          ),
        );
      },
    );
  }
}
