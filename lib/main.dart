import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'features/auth/auth_service.dart';
import 'features/drive/drive_service.dart';
import 'features/home/home_screen.dart';
import 'features/profile/profile_service.dart';
import 'features/timeline/timeline_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  runApp(const HappyTroublesApp());
}

class HappyTroublesApp extends StatelessWidget {
  const HappyTroublesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProxyProvider<AuthService, ProfileService>(
          create: (context) => ProfileService(Provider.of<AuthService>(context, listen: false)),
          update: (_, auth, prev) => prev!..update(auth),
        ),
        ChangeNotifierProvider(create: (_) => TimelineService()),
        ProxyProvider<AuthService, DriveService>(
          update: (_, auth, __) => DriveService(auth.googleSignIn),
          create: (context) => DriveService(Provider.of<AuthService>(context, listen: false).googleSignIn),
        ),
      ],
      child: MaterialApp(
        title: 'Happy Troubles',
        debugShowCheckedModeBanner: false,
        themeMode: ThemeMode.dark, // Force Dark Mode
        theme: ThemeData.dark(), // Fallback
        darkTheme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: const Color(0xFF121212), // Matte Black
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFFFFD700), // Gold
            secondary: Color(0xFFBB86FC), // Soft Purple accent
            surface: Color(0xFF1E1E1E), // Dark Gray cards
            background: Color(0xFF121212),
            onBackground: Colors.white,
          ),
          useMaterial3: true,
          fontFamily: 'Inter', // Will use GoogleFonts later or fallback
          appBarTheme: const AppBarTheme(
            centerTitle: true,
            backgroundColor: Colors.transparent,
            elevation: 0,
            titleTextStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
            iconTheme: IconThemeData(color: Colors.white),
          ),
          cardTheme: const CardThemeData(
            color: Color(0xFF1E1E1E),
            elevation: 0,
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
          ),
          textTheme: const TextTheme(
            headlineSmall: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            bodyMedium: TextStyle(color: Color(0xFFE0E0E0)),
          ),
        ),
        home: const AuthWrapper(),
      ),
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ProfileService>(context, listen: false).fetchBabyProfile();
    });
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    
    if (authService.currentUser == null) {
      return const HomeScreen(); // Or LoginScreen
    }

    return Consumer<ProfileService>(
      builder: (context, profileService, _) {
        if (profileService.currentBaby == null) {
          // If logged in but no profile, effectively show CreateProfileScreen
          // But for now, let's just let HomeScreen handle the decision or show a Create Button
          // A better pattern:
          return const HomeScreen();
        }
        return const HomeScreen();
      },
    );
  }
}
