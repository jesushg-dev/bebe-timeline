import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../features/timeline/memory_model.dart';
import '../../features/timeline/timeline_service.dart';
import '../../features/auth/auth_service.dart';
import '../../features/common/secure_image.dart';

class MemoryDetailScreen extends StatefulWidget {
  final String initialMemoryId;

  const MemoryDetailScreen({
    super.key,
    required this.initialMemoryId,
  });

  @override
  State<MemoryDetailScreen> createState() => _MemoryDetailScreenState();
}

class _MemoryDetailScreenState extends State<MemoryDetailScreen> {
  late PageController _pageController;
  late int _currentIndex;
  bool _showControls = true;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
  }
  
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInitialized) {
      final service = Provider.of<TimelineService>(context, listen: false);
      final index = service.memories.indexWhere((m) => m.id == widget.initialMemoryId);
      _currentIndex = index != -1 ? index : 0;
      _pageController = PageController(initialPage: _currentIndex);
      _isInitialized = true;
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _toggleControls() {
    setState(() {
      _showControls = !_showControls;
    });
  }

  Future<void> _shareMemory(Memory memory) async {
    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final headers = await authService.authHeaders;
      
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Preparing to share...')),
      );

      final response = await http.get(
        Uri.parse('https://www.googleapis.com/drive/v3/files/${memory.driveFileId}?alt=media'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final tempDir = await getTemporaryDirectory();
        final fileName = memory.fileName.isNotEmpty 
            ? memory.fileName 
            : 'memory_${memory.date.millisecondsSinceEpoch}.jpg';
            
        final file = await File('${tempDir.path}/$fileName').create();
        await file.writeAsBytes(response.bodyBytes);
        
        final text = memory.notes ?? 'Check out this memory!';
        await Share.shareXFiles([XFile(file.path)], text: text);
      } else {
         throw Exception('Failed to download image (Status: ${response.statusCode})');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error sharing: $e')));
      }
    }
  }

  void _showCommentsModal(BuildContext context, Memory memory, String userId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.grey[900],
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          expand: false,
          builder: (_, controller) {
            return _CommentsSheet(
              memory: memory, 
              scrollController: controller,
              currentUserId: userId,
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<TimelineService>(
      builder: (context, timelineService, child) {
        final memories = timelineService.memories;
        if (memories.isEmpty) return const Scaffold(backgroundColor: Colors.black);

        // Safety check if index is out of bounds (can happen if filtering changes)
        if (_currentIndex >= memories.length) {
          _currentIndex = 0;
        }

        return Scaffold(
          backgroundColor: Colors.black,
          body: GestureDetector(
            onTap: _toggleControls,
            child: Stack(
              children: [
                // Main Image Slider
                PageView.builder(
                  controller: _pageController,
                  itemCount: memories.length,
                  onPageChanged: (index) {
                    setState(() {
                      _currentIndex = index;
                    });
                  },
                  itemBuilder: (context, index) {
                    return _buildMemoryItem(memories[index]);
                  },
                ),

                // Top Bar (Back Button)
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 200),
                  top: _showControls ? 0 : -80,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.arrow_back, color: Colors.white),
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Bottom Bar (Info & Actions)
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 200),
                  bottom: _showControls ? 0 : -200,
                  left: 0,
                  right: 0,
                  child: _buildBottomBar(memories[_currentIndex]),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMemoryItem(Memory memory) {
    return Center(
      child: InteractiveViewer(
        minScale: 1.0,
        maxScale: 4.0,
        child: Hero(
          tag: 'memory_${memory.id}',
          child: SecureImage(
            driveFileId: memory.driveFileId,
            fit: BoxFit.contain,
            width: double.infinity,
            height: double.infinity,
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar(Memory memory) {
    final authService = Provider.of<AuthService>(context, listen: false);
    final timelineService = Provider.of<TimelineService>(context, listen: false);
    final currentUser = authService.currentUser;
    final userId = currentUser?.email ?? '';

    // Check user reaction
    final userReaction = memory.reactions[userId];

    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.6),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 10,
            spreadRadius: 5,
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Date & Milestone
          if (memory.milestone != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4.0),
              child: Text(
                memory.milestone!,
                style: const TextStyle(
                  color: Colors.amberAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          Text(
            DateFormat('MMMM d, yyyy').format(memory.date),
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 8),

          // Notes
          if (memory.notes != null && memory.notes!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: Text(
                memory.notes!,
                style: const TextStyle(color: Colors.white, fontSize: 15),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),

          // Action Buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              // Reaction Button
              _ActionButton(
                icon: userReaction != null ? Icons.favorite : Icons.favorite_border,
                color: userReaction != null ? Colors.redAccent : Colors.white,
                label: '${memory.reactions.length}',
                onTap: () {
                  if (userId.isNotEmpty) {
                    timelineService.addReaction(memory.babyId, memory.id, userId, 'heart');
                  }
                },
              ),

              // Comment Button
              _ActionButton(
                icon: Icons.chat_bubble_outline,
                color: Colors.white,
                label: '${memory.comments.length}',
                onTap: () {
                  _showCommentsModal(context, memory, userId);
                },
              ),

              // Share Button
              _ActionButton(
                icon: Icons.share,
                color: Colors.white,
                label: 'Share',
                onTap: () => _shareMemory(memory),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Helper Widget for Action Buttons
class _ActionButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ],
      ),
    );
  }
}

// Comments Sheet Widget
class _CommentsSheet extends StatefulWidget {
  final Memory memory;
  final ScrollController scrollController;
  final String currentUserId;

  const _CommentsSheet({
    required this.memory,
    required this.scrollController,
    required this.currentUserId,
  });

  @override
  State<_CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<_CommentsSheet> {
  final TextEditingController _commentController = TextEditingController();

  void _submitComment() {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    final timelineService = Provider.of<TimelineService>(context, listen: false);
    
    // Generate a simple ID since we aren't using UUID package
    final commentId = '${DateTime.now().millisecondsSinceEpoch}_${widget.currentUserId}';

    final comment = Comment(
      id: commentId,
      userId: widget.currentUserId,
      userName: 'User', // TODO: Get actual user name in future
      text: text,
      timestamp: DateTime.now(),
    );

    timelineService.addComment(widget.memory.babyId, widget.memory.id, comment);
    _commentController.clear();
    // Close keyboard? FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    // Re-fetch memory from provider to get live updates
    // Using select or consumer inside would be better but this works for now if parent is rebuilding or if we are just checking provider
    final timelineService = Provider.of<TimelineService>(context); // Listen to updates
    final memory = timelineService.memories.firstWhere(
      (m) => m.id == widget.memory.id, 
      orElse: () => widget.memory
    );

    return Column(
      children: [
        // Handle
        Container(
          height: 5,
          width: 40,
          margin: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: Colors.grey[600],
            borderRadius: BorderRadius.circular(5),
          ),
        ),
        
        // Title
        const Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: Text('Comments', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        ),
        const Divider(color: Colors.white24),

        // List
        Expanded(
          child: memory.comments.isEmpty 
          ? const Center(child: Text('No comments yet', style: TextStyle(color: Colors.white30)))
          : ListView.builder(
            controller: widget.scrollController,
            itemCount: memory.comments.length,
            itemBuilder: (context, index) {
              final comment = memory.comments[index];
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.blueAccent,
                  child: Text(comment.userName.isNotEmpty ? comment.userName[0].toUpperCase() : '?'),
                ),
                title: Text(comment.userName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                subtitle: Text(comment.text, style: const TextStyle(color: Colors.white70)),
                trailing: Text(
                  DateFormat('MMM d, h:mm a').format(comment.timestamp),
                  style: const TextStyle(color: Colors.white30, fontSize: 10),
                ),
              );
            },
          ),
        ),

        // Input
        Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, MediaQuery.of(context).viewInsets.bottom + 16),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _commentController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Add a comment...',
                    hintStyle: const TextStyle(color: Colors.white30),
                    filled: true,
                    fillColor: Colors.grey[800],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.send, color: Colors.blueAccent),
                onPressed: _submitComment,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
