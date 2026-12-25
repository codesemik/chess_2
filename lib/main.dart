import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'l10n/localization_service.dart';
import 'models/auth_service.dart';
import 'models/cloud_sync_service.dart';
import 'screens/main_shell.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    await AuthService.instance.ensureSignedIn();
    await CloudSyncService.instance.loadAndAttach();
  } catch (e) {
    debugPrint('Firebase başlatılamadı, çevrimdışı modda devam ediliyor: $e');
  }

  runApp(const Chess2App());
}

class Chess2App extends StatelessWidget {
  const Chess2App({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LocalizationService.instance,
      builder: (context, _) {
        return MaterialApp(
          title: loc('app_title'),
          debugShowCheckedModeBanner: false,
          theme: AppTheme.darkTheme,
          home: const MainShell(),
        );
      },
    );
  }
}
