import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../common/secure_image.dart';
import '../timeline/memory_model.dart';
import 'timeline_service.dart';
import 'memory_detail_screen.dart';
import 'memory_group_detail_screen.dart';

class CollageMemoryCard extends StatelessWidget {
  final List<Memory> memories;
  final String ageString; // e.g. "4 months 19 days"

  const CollageMemoryCard({
    super.key,
    required this.memories,
    required this.ageString,
  });

  @override
  Widget build(BuildContext context) {
    if (memories.isEmpty) return const SizedBox.shrink();

    final date = memories.first.date;
    final dateString = DateFormat('d MMM yyyy').format(date);
    
    // Determine title (notes/milestone)
    String? title = memories.first.milestone ?? memories.first.notes;

    // Calculate aggregated stats
    final totalReactions = memories.fold(0, (sum, m) => sum + m.reactions.length);
    final totalComments = memories.fold(0, (sum, m) => sum + m.comments.length);

    return Card(
      margin: const EdgeInsets.only(bottom: 24),
      color: Colors.transparent, // We draw directly on background in mockup style
      elevation: 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Header (Timeline Dot + Date)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 0),
            child: Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary, // Gold
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  ageString,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  dateString.toLowerCase(),
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 12),

          // 2. Image Grid / Collage
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
            ),
            child: _buildCollage(context),
          ),

          // 3. Footer (Title + Actions)
          if (title != null && title.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12, left: 4),
              child: Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            
          const SizedBox(height: 12),
          
          // Action Buttons (Mockup style -> Real implementation)
          GestureDetector(
            onTap: () => _openDetail(context, memories.first),
            child: Row(
              children: [
                Icon(
                  totalReactions > 0 ? Icons.favorite : Icons.favorite_border, 
                  color: totalReactions > 0 ? Colors.redAccent : Colors.white, 
                  size: 24
                ),
                const SizedBox(width: 8),
                Text('$totalReactions', style: const TextStyle(color: Colors.white)),
                const SizedBox(width: 24),
                const Icon(Icons.chat_bubble_outline, color: Colors.white, size: 24),
                const SizedBox(width: 8),
                Text('$totalComments', style: const TextStyle(color: Colors.white)),
                const Spacer(),
                // Placeholder for 'By Author' if we had user names
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openDetail(BuildContext context, Memory memory) {
    // Instead of opening a single memory in a paging view, we now open the Group Detail View
    // which shows this specific memory as the "Hero" initially?
    // Actually, usually tapping a collage opens the group view. 
    // The previous implementation passed 'initialMemoryId' to MemoryDetailScreen.
    // The new implementation passes the whole list to MemoryGroupDetailScreen.

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MemoryGroupDetailScreen(
          memories: memories,
          ageString: ageString,
        ),
      ),
    );
  }

  Widget _buildCollage(BuildContext context) {
    if (memories.length == 1) {
      return _buildImage(context, memories.first, height: 350);
    } else if (memories.length == 2) {
      return Row(
        children: [
          Expanded(child: _buildImage(context, memories[0], height: 250)),
          const SizedBox(width: 2),
          Expanded(child: _buildImage(context, memories[1], height: 250)),
        ],
      );
    } else if (memories.length >= 3) {
      // 1 big on left, 2 small on right
      return SizedBox(
        height: 300,
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child: _buildImage(context, memories[0], height: 300),
            ),
            const SizedBox(width: 2),
            Expanded(
              flex: 1,
              child: Column(
                children: [
                  Expanded(child: _buildImage(context, memories[1], width: double.infinity)),
                  const SizedBox(height: 2),
                  Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _buildImage(context, memories[2], width: double.infinity),
                        if (memories.length > 3)
                          GestureDetector(
                             onTap: () => _openDetail(context, memories[2]), // Open from the 3rd image
                             child: Container(
                              color: Colors.black54,
                              alignment: Alignment.center,
                              child: Text(
                                '+${memories.length - 3} Photos',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildImage(BuildContext context, Memory memory, {double? height, double? width}) {
    return GestureDetector(
      onTap: () => _openDetail(context, memory),
      child: Container(
        height: height,
        width: width,
        color: Colors.grey[900],
        child: SecureImage(
          driveFileId: memory.driveFileId,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}
