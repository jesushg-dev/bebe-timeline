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
          update: (_, auth, prev) => ProfileService(auth),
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
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF6B4FA0), // Premium Lavender
            brightness: Brightness.light,
            background: const Color(0xFFF9FAFB),
            surface: Colors.white,
          ),
          useMaterial3: true,
          fontFamily: 'Roboto', // Fallback, could use Google Fonts if added
          appBarTheme: const AppBarTheme(
            centerTitle: true,
            backgroundColor: Colors.transparent,
            elevation: 0,
            titleTextStyle: TextStyle(
              color: Color(0xFF1F2937),
              fontSize: 20,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.5,
            ),
            iconTheme: IconThemeData(color: Color(0xFF1F2937)),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6B4FA0),
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              textStyle: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          cardTheme: const CardThemeData(
            elevation: 2,
            shadowColor: Colors.black, 
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(20))),
            margin: EdgeInsets.zero,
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
