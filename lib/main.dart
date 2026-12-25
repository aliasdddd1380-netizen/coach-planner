import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'screens/home_shell.dart';
import 'services/notification_service.dart';
import 'state/coach_provider.dart';
import 'theme/flowline_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: FlowlinePalette.obsidian,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  await NotificationService.instance.init();
  runApp(
    ChangeNotifierProvider(
      create: (_) => CoachProvider()..loadAll(),
      child: const CoachAliAsadiApp(),
    ),
  );
}

class CoachAliAsadiApp extends StatelessWidget {
  const CoachAliAsadiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'مربی علی اسدی',
      debugShowCheckedModeBanner: false,
      theme: FlowlinePalette.buildTheme(),
      locale: const Locale('fa', 'IR'),
      supportedLocales: const [Locale('fa', 'IR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const HomeShell(),
    );
  }
}
