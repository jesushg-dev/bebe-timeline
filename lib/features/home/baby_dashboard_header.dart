import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../profile/baby_model.dart';
import '../settings/settings_screen.dart';
class BabyDashboardHeader extends StatelessWidget {
  final Baby? baby;
  final int familyCount; // Example stat
  final int memoriesCount; // Example stat

  const BabyDashboardHeader({
    super.key,
    required this.baby,
    this.familyCount = 0,
    this.memoriesCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    if (baby == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.fromLTRB(16, 40, 16, 16), // Top margin for Status Bar
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E), // Dark Card
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar (Placeholder for now)
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  color: Colors.grey[800], // Fallback background
                ),
                child: const Icon(Icons.person, color: Colors.white, size: 30),
              ),
              const SizedBox(width: 16),
              
              // Name & Stats
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          baby!.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _calculateAge(baby!.birthDate),
                      style: TextStyle(
                        color: Colors.grey[400],
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$memoriesCount memories | $familyCount members',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              
              // Settings Icon
              IconButton(
                icon: const Icon(Icons.settings, color: Colors.white),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  );
                },
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          // Hitos / Milestones Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF2A2A2A),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(Icons.star, color: Color(0xFFFF8A80), size: 20), // Reddish Star
                const SizedBox(width: 12),
                const Text(
                  'Milestones',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                const Text(
                  '11 tags',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
                const Icon(Icons.chevron_right, color: Colors.grey, size: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _calculateAge(DateTime birthDate) {
    final now = DateTime.now();
    final difference = now.difference(birthDate);
    final days = difference.inDays;
    
    // Very simplified age logic for MVP (TODO: Precise Month/Day calc)
    if (days < 30) return '$days days';
    final months = (days / 30).floor();
    final remainingDays = days % 30;
    
    if (months < 12) {
      return '$months months ${remainingDays > 0 ? "$remainingDays days" : ""}';
    }
    final years = (months / 12).floor();
    final remainingMonths = months % 12;
    return '$years years ${remainingMonths > 0 ? "$remainingMonths months" : ""}';
  }
}
