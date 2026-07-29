import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'dart:io';

import '../common/secure_image.dart';
import '../timeline/memory_model.dart';
import '../timeline/timeline_service.dart';
import '../auth/auth_service.dart';
import 'memory_detail_screen.dart';

class MemoryGroupDetailScreen extends StatefulWidget {
  final List<Memory> memories;
  final String ageString;

  const MemoryGroupDetailScreen({
    super.key,
    required this.memories,
    required this.ageString,
  });

  @override
  State<MemoryGroupDetailScreen> createState() => _MemoryGroupDetailScreenState();
}

class _MemoryGroupDetailScreenState extends State<MemoryGroupDetailScreen> {
  late Memory _activeMemory;
  final TextEditingController _commentController = TextEditingController();
  bool _isSharing = false;

  @override
  void initState() {
    super.initState();
    // Default to first memory as the "Hero"
    _activeMemory = widget.memories.first;
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  void _setActiveMemory(Memory memory) {
    setState(() {
      _activeMemory = memory;
    });
  }

  Future<void> _handleShare() async {
    setState(() => _isSharing = true);
    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final headers = await authService.authHeaders;
      final uri = Uri.parse('https://www.googleapis.com/drive/v3/files/${_activeMemory.driveFileId}?alt=media');
      
      final response = await http.get(uri, headers: headers);
      if (response.statusCode == 200) {
        final tempDir = await getTemporaryDirectory();
        final file = File('${tempDir.path}/${_activeMemory.fileName}');
        await file.writeAsBytes(response.bodyBytes);
        
        await Share.shareXFiles([XFile(file.path)], text: _activeMemory.notes ?? 'Recuerdo de mi bebé');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al compartir: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  void _showReactionPicker(BuildContext context, TimelineService service, Memory memory, String userId) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.grey[900],
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildReactionOption(context, service, memory, userId, 'Me gusta', '❤️', Colors.redAccent),
            _buildReactionOption(context, service, memory, userId, 'Lindo', '🥰', Colors.pinkAccent),
            _buildReactionOption(context, service, memory, userId, 'Divertido', '😂', Colors.yellowAccent),
            _buildReactionOption(context, service, memory, userId, 'Wow', '😮', Colors.orangeAccent),
          ],
        ),
      ),
    );
  }

  Widget _buildReactionOption(
    BuildContext context, 
    TimelineService service, 
    Memory memory, 
    String userId, 
    String label, 
    String emoji, 
    Color color
  ) {
    return GestureDetector(
      onTap: () {
        service.addReaction(memory.babyId, memory.id, userId, label);
        Navigator.pop(context);
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 32)),
          const SizedBox(height: 8),
          Text(label, style: TextStyle(color: color, fontSize: 12)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212), // Dark theme background
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: _isSharing 
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) 
              : const Icon(Icons.share, color: Colors.white),
            onPressed: _isSharing ? null : _handleShare,
          ),
          const SizedBox(width: 8),
        ],
      ),
      extendBodyBehindAppBar: true,
      body: Consumer<TimelineService>(
        builder: (context, timelineService, child) {
          // Get latest version of active memory to sync stats
          final currentMemory = timelineService.memories.firstWhere(
            (m) => m.id == _activeMemory.id,
            orElse: () => _activeMemory,
          );

          final userId = 'current_user_email@gmail.com'; // TODO: Replace with actual ID
          final hasReacted = currentMemory.reactions.containsKey(userId);
          
          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Hero Content Area
                      _buildHeroSection(currentMemory),
                      
                      const SizedBox(height: 2),

                      // 2. Thumbnails Grid
                      if (widget.memories.length > 1)
                        _buildThumbnailGrid(),

                      const SizedBox(height: 16),

                      // 3. Action Bar (Likes / Comments)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            GestureDetector(
                              onTap: () {
                                _showReactionPicker(context, timelineService, currentMemory, userId);
                              },
                              child: Row(
                                children: [
                                  Icon(
                                    hasReacted ? Icons.favorite : Icons.favorite_border,
                                    color: hasReacted ? Colors.redAccent : Colors.white,
                                    size: 28,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    hasReacted ? (currentMemory.reactions[userId] ?? 'Me gusta') : 'Me gusta', 
                                    style: TextStyle(
                                      color: hasReacted ? Colors.redAccent : Colors.white,
                                      fontSize: 16,
                                      fontWeight: hasReacted ? FontWeight.bold : FontWeight.normal
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  if (currentMemory.reactions.isNotEmpty)
                                    Text(
                                      '· ${currentMemory.reactions.length}',
                                      style: const TextStyle(color: Colors.white, fontSize: 16),
                                    ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            const Icon(Icons.mode_comment_outlined, color: Colors.white, size: 26),
                            const SizedBox(width: 8),
                            const Text(
                              'Comentario',
                              style: TextStyle(color: Colors.white, fontSize: 16),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      // 4. Notification Pill / Activity Feed (Mockup style logic)
                      if (currentMemory.reactions.isNotEmpty)
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E1E1E),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: Colors.blue,
                                  shape: BoxShape.circle
                                ),
                                child: const Icon(Icons.thumb_up, size: 12, color: Colors.white),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${currentMemory.reactions.length} personas reaccionaron',
                                style: const TextStyle(color: Colors.white70, fontSize: 14),
                              ),
                            ],
                          ),
                        ),

                      const SizedBox(height: 24),

                      // 5. Comments Section center graphic
                      if (currentMemory.comments.isEmpty)
                        Center(
                          child: Column(
                            children: [
                              Icon(Icons.chat_bubble, size: 48, color: Colors.grey[800]),
                              const SizedBox(height: 8),
                              Text(
                                'Sin comentarios',
                                style: TextStyle(color: Colors.grey[600]),
                              ),
                            ],
                          ),
                        )
                      else
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: currentMemory.comments.length,
                          itemBuilder: (context, index) {
                            final comment = currentMemory.comments[index];
                            return ListTile(
                              leading: const CircleAvatar(child: Icon(Icons.person)),
                              title: Text(comment.userName, style: const TextStyle(color: Colors.white)),
                              subtitle: Text(comment.text, style: const TextStyle(color: Colors.white70)),
                            );
                          },
                        ),
                      
                      const SizedBox(height: 100), // Space for bottom input
                    ],
                  ),
                ),
              ),
              
              // 6. Comments Input Bar (Sticky Bottom)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  color: Color(0xFF1E1E1E),
                  border: Border(top: BorderSide(color: Colors.white12)),
                ),
                child: SafeArea(
                  child: Row(
                    children: [
                       Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2C2C2C),
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: TextField(
                            controller: _commentController,
                            style: const TextStyle(color: Colors.white),
                            decoration: const InputDecoration(
                              hintText: 'Escribe un comentario...',
                              hintStyle: TextStyle(color: Colors.grey),
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.send, color: Colors.blueAccent),
                        onPressed: () {
                          if (_commentController.text.isNotEmpty) {
                            final newComment = Comment(
                              id: DateTime.now().millisecondsSinceEpoch.toString(),
                              userId: userId,
                              userName: 'Usuario', // TODO: Fetch real user name
                              text: _commentController.text,
                              timestamp: DateTime.now(),
                            );
                            
                            timelineService.addComment(
                              currentMemory.babyId,
                              currentMemory.id,
                              newComment,
                            );
                            _commentController.clear();
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeroSection(Memory memory) {
    return Stack(
      alignment: Alignment.bottomLeft,
      children: [
        // Main Image/Video
        GestureDetector(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => MemoryDetailScreen(
                  initialMemoryId: memory.id,
                ),
              ),
            );
          },
          child: AspectRatio(
            aspectRatio: 1.0, // Square hero logic or 4:5
            child: SecureImage(
              driveFileId: memory.driveFileId,
              fit: BoxFit.cover,
            ),
          ),
        ),
        
        // Gradient Overlay
        Container(
          height: 120,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, Colors.black54],
            ),
          ),
        ),

        // Text Info Overlay
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.ageString,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  shadows: [Shadow(color: Colors.black, blurRadius: 4)],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                DateFormat('d MMM yyyy').format(memory.date).toLowerCase(),
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                  shadows: [Shadow(color: Colors.black, blurRadius: 4)],
                ),
              ),
            ],
          ),
        ),
        
        // Play button if video (mock logic based on file type or extension)
        if (memory.type == 'video' || memory.fileName.endsWith('.mp4'))
           const Positioned(
             right: 16,
             bottom: 16,
             child: CircleAvatar(
               radius: 24,
               backgroundColor: Colors.white,
               child: Icon(Icons.play_arrow, size: 32, color: Colors.black),
             ),
           ),
      ],
    );
  }

  Widget _buildThumbnailGrid() {
    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3, // 3 columns as per mockup
        crossAxisSpacing: 2,
        mainAxisSpacing: 2,
      ),
      itemCount: widget.memories.length,
      itemBuilder: (context, index) {
        final memory = widget.memories[index];
        final isActive = memory.id == _activeMemory.id;
        
        return GestureDetector(
          onTap: () => _setActiveMemory(memory),
          child: Container(
            decoration: isActive ? BoxDecoration(
              border: Border.all(color: Colors.white, width: 3),
            ) : null,
            child: SecureImage(
              driveFileId: memory.driveFileId,
              fit: BoxFit.cover,
            ),
          ),
        );
      },
    );
  }
}
