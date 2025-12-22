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
import '../timeline/memory_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final baby = Provider.of<ProfileService>(context, listen: false).currentBaby;
      if (baby != null) {
        Provider.of<TimelineService>(context, listen: false).fetchMemories(baby.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final user = authService.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Happy Troubles'),
        actions: [
          if (user != null)
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () => authService.signOut(),
            ),
        ],
      ),
      body: Center(
        child: user == null
            ? ElevatedButton(
                onPressed: () => authService.signIn(),
                child: const Text('Sign in with Google'),
              )
            : Consumer<ProfileService>(
                builder: (context, profileService, _) {
                  final baby = profileService.currentBaby;
                  if (baby == null) {
                    return Center(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const CreateProfileScreen()),
                          ).then((_) {
                             if (mounted) {
                               final newBaby = Provider.of<ProfileService>(context, listen: false).currentBaby;
                               if (newBaby != null) {
                                  Provider.of<TimelineService>(context, listen: false).fetchMemories(newBaby.id);
                               }
                             }
                          });
                        },
                        child: const Text('Create Baby Profile'),
                      ),
                    );
                  }

                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(baby.name, style: Theme.of(context).textTheme.headlineSmall),
                            IconButton(
                              icon: const Icon(Icons.add_a_photo),
                              onPressed: () => _uploadPhoto(context, baby),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Consumer<TimelineService>(
                          builder: (context, timelineService, _) {
                            if (timelineService.isLoading) {
                              return const Center(child: CircularProgressIndicator());
                            }
                            if (timelineService.memories.isEmpty) {
                              return const Center(child: Text('No memories yet. Add one!'));
                            }
                            return ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: timelineService.memories.length,
                              separatorBuilder: (context, index) => const SizedBox(height: 0), // Spacing handled by card margin
                              itemBuilder: (context, index) {
                                final memory = timelineService.memories[index];
                                return MemoryCard(memory: memory);
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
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
