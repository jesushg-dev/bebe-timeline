import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../auth/auth_service.dart';
import '../auth/login_screen.dart';
import '../profile/profile_service.dart';
import '../timeline/timeline_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final baby = Provider.of<ProfileService>(context).currentBaby;
    final authService = Provider.of<AuthService>(context, listen: false);
    final user = authService.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text('Configuración', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: ListView(
        children: [
          // Section 1: Baby Profile
          if (baby != null)
            _buildSection(
              title: 'Perfil del Bebé',
              children: [
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Colors.grey,
                    child: Icon(Icons.child_care, color: Colors.white),
                  ),
                  title: Text(baby.name, style: const TextStyle(color: Colors.white)),
                  subtitle: const Text('Tocar para editar (Próximamente)', style: TextStyle(color: Colors.grey)),
                  trailing: const Icon(Icons.edit, color: Colors.white54),
                  onTap: () {
                    // TODO: Navigate to EditProfileScreen
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Edición de perfil próximamente')),
                    );
                  },
                ),
              ],
            ),

          const Divider(color: Colors.white12),

          // Section 2: App Data
          _buildSection(
            title: 'Datos y Sincronización',
            children: [
              ListTile(
                leading: const Icon(Icons.sync, color: Colors.blueAccent),
                title: const Text('Sincronizar ahora', style: TextStyle(color: Colors.white)),
                subtitle: const Text('Buscar nuevas fotos en Drive', style: TextStyle(color: Colors.grey)),
                onTap: () {
                  final timelineService = Provider.of<TimelineService>(context, listen: false);
                  if (baby != null) {
                    timelineService.fetchMemories(baby.id);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Sincronizando...')),
                    );
                  }
                },
              ),
            ],
          ),

          const Divider(color: Colors.white12),

          // Section 3: Account
          _buildSection(
            title: 'Cuenta',
            children: [
              ListTile(
                leading: const Icon(Icons.person, color: Colors.white70),
                title: Text(user?.email ?? 'Usuario', style: const TextStyle(color: Colors.white)),
                subtitle: const Text('Sesión iniciada con Google', style: TextStyle(color: Colors.grey)),
              ),
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.redAccent),
                title: const Text('Cerrar Sesión', style: TextStyle(color: Colors.redAccent)),
                onTap: () async {
                  await authService.signOut();
                  if (context.mounted) {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (route) => false,
                    );
                  }
                },
              ),
            ],
          ),
          
          const SizedBox(height: 24),
          const Center(
            child: Text(
              'Bebe Album v1.0.0',
              style: TextStyle(color: Colors.white24, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection({required String title, required List<Widget> children}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(
            title,
            style: const TextStyle(
              color: Colors.blueAccent,
              fontSize: 14,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.0,
            ),
          ),
        ),
        ...children,
      ],
    );
  }
}
