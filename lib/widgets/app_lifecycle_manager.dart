import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/session_provider.dart';
import '../providers/login_session_provider.dart';

/// Wrapper widget that monitors app lifecycle and controls location tracking
/// Automatically switches between real-time and background tracking
class AppLifecycleManager extends StatefulWidget {
  final Widget child;

  const AppLifecycleManager({super.key, required this.child});

  @override
  State<AppLifecycleManager> createState() => _AppLifecycleManagerState();
}

class _AppLifecycleManagerState extends State<AppLifecycleManager>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Start session monitoring
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<LoginSessionProvider>().startSessionListener(context);
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final sessionProvider = Provider.of<SessionProvider>(
      context,
      listen: false,
    );

    switch (state) {
      case AppLifecycleState.resumed:
        // App came to foreground - switch to real-time tracking
        sessionProvider.onAppResumed();
        break;
      case AppLifecycleState.paused:
        // App went to background - switch to 10-min intervals
        sessionProvider.onAppPaused();
        break;
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        // No action needed for these states
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
