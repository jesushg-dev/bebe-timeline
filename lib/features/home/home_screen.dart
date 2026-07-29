import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../auth/auth_service.dart';
import '../drive/drive_service.dart';
import '../profile/profile_service.dart';
import '../profile/create_profile_screen.dart';
import '../profile/baby_model.dart';
import '../timeline/timeline_service.dart';
import '../timeline/memory_model.dart';
// import '../timeline/memory_card.dart'; // Replaced by Collage
import '../timeline/collage_memory_card.dart';
import 'baby_dashboard_header.dart';
import 'calendar_tab.dart'; // Import Calendar Tab

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // Initial fetch
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndFetchMemories();
    });
  }

  void _checkAndFetchMemories() {
    final baby = Provider.of<ProfileService>(context, listen: false).currentBaby;
    if (baby != null) {
      // Defer the fetch to the next frame to avoid "setState() called during build"
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Provider.of<TimelineService>(context, listen: false).fetchMemories(baby.id);
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Re-fetch if dependency changes (e.g. auth state or profile update)
    _checkAndFetchMemories();
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final user = authService.currentUser;

    if (user == null) {
      return Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () => authService.signIn(),
            child: const Text('Sign in with Google'),
          ),
        ),
      );
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            color: Color(0xFF121212), // Matte Black Background
          ),
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                // 1. Dashboard Header
                Consumer<ProfileService>(
                  builder: (context, profileService, _) {
                    return BabyDashboardHeader(
                      baby: profileService.currentBaby,
                      memoriesCount: Provider.of<TimelineService>(context).memories.length,
                      familyCount: 1, // Placeholder
                    );
                  },
                ),

                // 2. Tab Bar
                const TabBar(
                  indicatorColor: Colors.white,
                  indicatorSize: TabBarIndicatorSize.label,
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.grey,
                  tabs: [
                    Tab(text: 'Timeline', icon: Icon(Icons.view_timeline)),
                    Tab(text: 'Calendar', icon: Icon(Icons.calendar_month)),
                  ],
                ),

                // 3. Tab Views
                Expanded(
                  child: TabBarView(
                    children: [
                      // Timeline Tab
                      Consumer<TimelineService>(
                        builder: (context, timelineService, _) {
                          if (timelineService.isLoading) {
                            return const Center(child: CircularProgressIndicator());
                          }
                          if (timelineService.memories.isEmpty) {
                            return const Center(child: Text('No memories yet. Add one!', style: TextStyle(color: Colors.white)));
                          }

                          // GROUPING LOGIC
                          final groupedMemories = <String, List<Memory>>{};
                          for (var m in timelineService.memories) {
                            // Key: "yyyy-MM-dd"
                            final key = "${m.date.year}-${m.date.month}-${m.date.day}";
                            if (!groupedMemories.containsKey(key)) {
                              groupedMemories[key] = [];
                            }
                            groupedMemories[key]!.add(m);
                          }
                          
                          final sortedKeys = groupedMemories.keys.toList()..sort((a, b) => b.compareTo(a)); // Newest first

                          return ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: sortedKeys.length,
                            separatorBuilder: (context, index) => const SizedBox(height: 16),
                            itemBuilder: (context, index) {
                              final key = sortedKeys[index];
                              final memories = groupedMemories[key]!;
                              
                              // Calculate Age for this specific memory group
                              // (Assuming all memories in group are same day, so same age)
                              final baby = Provider.of<ProfileService>(context, listen: false).currentBaby;
                              String ageString = "";
                              if (baby != null) {
                                final diff = memories.first.date.difference(baby.birthDate);
                                final days = diff.inDays;
                                if (days < 30) {
                                  ageString = "$days days";
                                } else {
                                  final months = (days / 30).floor();
                                  final remDays = days % 30;
                                  ageString = "$months months $remDays days";
                                }
                              }

                              return CollageMemoryCard(
                                memories: memories,
                                ageString: ageString,
                              );
                            },
                          );
                        },
                      ),
                      
                      // Calendar Tab
                      const CalendarTab(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () {
            final profileService = Provider.of<ProfileService>(context, listen: false);
            if (profileService.currentBaby != null) {
              _uploadPhoto(context, profileService.currentBaby!);
            }
          },
          backgroundColor: const Color(0xFFFFD700), // Gold
          child: const Icon(Icons.camera_alt, color: Colors.black),
        ),
      ),
    );
  }

  Future<void> _uploadPhoto(BuildContext context, Baby baby) async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    
    if (image != null && context.mounted) {
      // Show dialog to add details
      final details = await showDialog<Map<String, String>>(
        context: context,
        builder: (context) => _UploadDetailsDialog(),
      );

      if (details == null) return; // User cancelled

      final driveService = Provider.of<DriveService>(context, listen: false);
      final timelineService = Provider.of<TimelineService>(context, listen: false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Uploading...')),
      );

      try {
        final folderId = await driveService.ensureUploadPath(baby.name, DateTime.now());
        if (folderId != null) {
          final fileId = await driveService.uploadFile(File(image.path), folderId, image.name);
          
          if (fileId != null) {
            final memory = Memory(
              id: '', // Firestore generates ID
              babyId: baby.id,
              driveFileId: fileId,
              fileName: image.name,
              date: DateTime.now(),
              type: 'photo',
              notes: details['notes'],
              milestone: details['milestone']!.isEmpty ? null : details['milestone'],
            );
            await timelineService.addMemory(memory);
            
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Upload successful!')),
              );
            }
          }
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Upload failed: $e')),
          );
        }
      }
    }
  }
}

class _UploadDetailsDialog extends StatefulWidget {
  @override
  State<_UploadDetailsDialog> createState() => _UploadDetailsDialogState();
}

class _UploadDetailsDialogState extends State<_UploadDetailsDialog> {
  final _notesController = TextEditingController();
  String? _selectedMilestone;

  final List<String> _milestones = [
    'First Smile',
    'First Step',
    'First Word',
    'First Solid Food',
    'First Tooth',
    'Month 1',
    'Month 6',
    'Birthday',
  ];

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Details'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _notesController,
              decoration: const InputDecoration(labelText: 'Notes / Caption'),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _selectedMilestone,
              decoration: const InputDecoration(labelText: 'Milestone (Optional)'),
              items: _milestones.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
              onChanged: (val) => setState(() => _selectedMilestone = val),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, {
            'notes': _notesController.text,
            'milestone': _selectedMilestone ?? '',
          }),
          child: const Text('Upload'),
        ),
      ],
    );
  }
}
