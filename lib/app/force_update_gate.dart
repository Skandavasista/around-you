import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:url_launcher/url_launcher.dart';

enum _UpdateStatus { checking, allowed, requiredUpdate, unavailable }

/// Gates the entire router, regardless of account type or login status.
class ForceUpdateGate extends StatefulWidget {
  const ForceUpdateGate({super.key, required this.child});

  final Widget child;

  @override
  State<ForceUpdateGate> createState() => _ForceUpdateGateState();
}

class _ForceUpdateGateState extends State<ForceUpdateGate>
    with WidgetsBindingObserver {
  static const _packageId = 'com.arounds.you';
  // Debug/profile builds are not normally distributed through Google Play.
  // QA-only APKs may opt out via --dart-define=SKIP_PLAY_UPDATE_CHECK=true.
  static const _skipCheck =
      bool.fromEnvironment('SKIP_PLAY_UPDATE_CHECK', defaultValue: false);

  bool get _enabled =>
      kReleaseMode &&
      !_skipCheck &&
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android;

  _UpdateStatus _status = _UpdateStatus.checking;
  bool _routerMounted = false;
  bool _checking = false;
  bool _openingStore = false;
  bool _knownUpdateRequired = false;
  bool _recheckPending = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    if (!_enabled) {
      _status = _UpdateStatus.allowed;
      _routerMounted = true;
      return;
    }
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _checkForUpdate();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkForUpdate();
    }
  }

  Future<void> _checkForUpdate() async {
    if (!mounted || !_enabled) return;
    if (_checking) {
      _recheckPending = true;
      return;
    }
    _checking = true;
    setState(() {
      _status = _knownUpdateRequired
          ? _UpdateStatus.requiredUpdate
          : _UpdateStatus.checking;
      _message = null;
    });

    try {
      final info = await InAppUpdate.checkForUpdate()
          .timeout(const Duration(seconds: 12));
      if (!mounted) return;
      debugPrint('[FORCE_UPDATE] availability=${info.updateAvailability} '
          'available_version_code=${info.availableVersionCode}');

      switch (info.updateAvailability) {
        case UpdateAvailability.updateAvailable:
        case UpdateAvailability.developerTriggeredUpdateInProgress:
          setState(() {
            _knownUpdateRequired = true;
            _status = _UpdateStatus.requiredUpdate;
          });
          break;
        case UpdateAvailability.updateNotAvailable:
          setState(() {
            _knownUpdateRequired = false;
            _status = _UpdateStatus.allowed;
            _routerMounted = true;
          });
          break;
        case UpdateAvailability.unknown:
          _showCheckFailure();
          break;
      }
    } catch (error) {
      if (!mounted) return;
      debugPrint('[FORCE_UPDATE] check failed: ${error.runtimeType}');
      _showCheckFailure();
    } finally {
      _checking = false;
      if (_recheckPending && mounted) {
        _recheckPending = false;
        _checkForUpdate();
      }
    }
  }

  void _showCheckFailure() {
    setState(() {
      // An unsuccessful check must never unlock an already confirmed update.
      _status = _knownUpdateRequired
          ? _UpdateStatus.requiredUpdate
          : _UpdateStatus.unavailable;
      _message = 'Could not check Google Play. Check your connection and try again.';
    });
  }

  Future<void> _openPlayStore() async {
    if (_openingStore || !mounted) return;
    setState(() {
      _openingStore = true;
      _message = null;
    });
    var opened = false;
    try {
      // Native Play Store first, with a browser fallback.
      try {
        opened = await launchUrl(
          Uri.parse('market://details?id=$_packageId'),
          mode: LaunchMode.externalApplication,
        );
      } catch (_) {
        // Some devices do not have a market:// handler.
      }
      if (!opened) {
        opened = await launchUrl(
          Uri.https('play.google.com', '/store/apps/details',
              {'id': _packageId}),
          mode: LaunchMode.externalApplication,
        );
      }
    } catch (_) {
      opened = false;
    } finally {
      if (mounted) {
        setState(() {
          _openingStore = false;
          if (!opened) {
            _message = 'Unable to open Google Play. Please try again.';
          }
        });
      }
    }
  }

  @override
  void dispose() {
    if (_enabled) WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_enabled) return widget.child;

    final allowed = _status == _UpdateStatus.allowed;
    // Mount the router only after the first successful check. Preserve it
    // thereafter so an app-resume check does not reset login or navigation.
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_routerMounted)
          Positioned.fill(
            child: Offstage(
              offstage: !allowed,
              child: TickerMode(
                enabled: allowed,
                child: ExcludeFocus(
                  excluding: !allowed,
                  child: widget.child,
                ),
              ),
            ),
          ),
        if (!allowed)
          Positioned.fill(child: _buildGate(context)),
      ],
    );
  }

  Widget _buildGate(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final green = dark ? const Color(0xFF4CDB77) : const Color(0xFF148D44);
    final background = dark ? const Color(0xFF080B09) : const Color(0xFFF7FAF8);
    final foreground = dark ? const Color(0xFFF0F5F1) : const Color(0xFF14261B);
    final muted = dark ? const Color(0xFFB4C0B7) : const Color(0xFF58665D);
    final required = _status == _UpdateStatus.requiredUpdate;
    final waiting = _status == _UpdateStatus.checking;
    final title = waiting
        ? 'Checking for updates'
        : required
            ? 'Update required'
            : 'Unable to check for updates';
    final description = waiting
        ? 'Checking Google Play for the latest version.'
        : required
            ? 'A new version of Around You is available. Please update to continue.'
            : 'Connect to the internet and try checking Google Play again.';

    return Material(
      color: background,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text.rich(
                    TextSpan(
                      text: 'Around ',
                      style: TextStyle(
                        color: foreground, fontSize: 26,
                        fontWeight: FontWeight.w700, fontFamily: 'Poppins',
                      ),
                      children: [
                        TextSpan(text: 'You', style: TextStyle(color: green)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: green.withOpacity(.12),
                    ),
                    child: Center(
                      child: waiting
                          ? CircularProgressIndicator(color: green)
                          : Icon(
                              required
                                  ? Icons.system_update_rounded
                                  : Icons.wifi_off_rounded,
                              color: green,
                              size: 36,
                            ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: foreground, fontSize: 23,
                      fontWeight: FontWeight.w700, fontFamily: 'Poppins',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    description,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: muted, fontSize: 15, height: 1.5),
                  ),
                  if (_message != null) ...[
                    const SizedBox(height: 12),
                    Text(_message!,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: muted, fontSize: 13)),
                  ],
                  if (!waiting) ...[
                    const SizedBox(height: 28),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: required
                            ? (_openingStore ? null : _openPlayStore)
                            : (_checking ? null : _checkForUpdate),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF148D44),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: Icon(required ? Icons.shop_rounded : Icons.refresh),
                        label: Text(
                          required ? 'Update now' : 'Retry',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    if (required)
                      TextButton(
                        onPressed: _checking || _openingStore ? null : _checkForUpdate,
                        child: Text('Check again', style: TextStyle(color: green)),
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
