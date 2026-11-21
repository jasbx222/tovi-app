import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'design/kit.dart';
import 'screens/auth.dart';
import 'screens/shell.dart';
import 'session.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final session = Session(await SharedPreferences.getInstance());
  runApp(ToviStudentApp(session: session));
}

class ToviStudentApp extends StatelessWidget {
  const ToviStudentApp({super.key, required this.session});
  final Session session;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: session,
      builder: (context, _) {
        final theme = ThemeData(
          useMaterial3: true,
          fontFamily: B.font,
          scaffoldBackgroundColor: Colors.transparent,
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          colorScheme: const ColorScheme.light(primary: B.green, onPrimary: Colors.white, secondary: B.sky, surface: B.surface, onSurface: B.ink, error: B.coral),
          textTheme: const TextTheme(bodyMedium: T.body, bodyLarge: T.body, titleMedium: T.h3),
          progressIndicatorTheme: const ProgressIndicatorThemeData(color: B.green),
          tooltipTheme: TooltipThemeData(
            decoration: BoxDecoration(color: B.navy, borderRadius: BorderRadius.circular(10)),
            textStyle: const TextStyle(fontFamily: B.font, color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
          ),
          textSelectionTheme: const TextSelectionThemeData(cursorColor: B.sky, selectionColor: B.skySoft, selectionHandleColor: B.sky),
        );
        return MaterialApp(
          key: ValueKey(session.signedIn),
          debugShowCheckedModeBanner: false,
          title: session.copy.brand,
          theme: theme,
          locale: Locale(session.arabic ? 'ar' : 'en'),
          builder: (context, child) => Directionality(
            textDirection: session.arabic ? TextDirection.rtl : TextDirection.ltr,
            child: child ?? const SizedBox.shrink(),
          ),
          home: Paper(child: session.signedIn ? HomeShell(session: session) : AuthScreen(session: session)),
        );
      },
    );
  }
}
