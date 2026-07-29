import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import '../auth/auth_service.dart';

class SecureImage extends StatefulWidget {
  final String driveFileId;
  final double? width;
  final double? height;
  final BoxFit fit;

  const SecureImage({
    super.key,
    required this.driveFileId,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  @override
  State<SecureImage> createState() => _SecureImageState();
}

class _SecureImageState extends State<SecureImage> {
  Uint8List? _imageData;
  bool _loading = true;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _fetchImage();
  }

  Future<void> _fetchImage() async {
    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final headers = await authService.authHeaders;
      
      final response = await http.get(
        Uri.parse('https://www.googleapis.com/drive/v3/files/${widget.driveFileId}?alt=media'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        if (mounted) {
          setState(() {
            _imageData = response.bodyBytes;
            _loading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _error = true;
            _loading = false;
          });
          print('Error loading image ${widget.driveFileId}: ${response.statusCode} ${response.body}');
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = true;
          _loading = false;
        });
        print('Exception loading image: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return SizedBox(
        width: widget.width,
        height: widget.height,
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error || _imageData == null) {
      return Container(
        width: widget.width,
        height: widget.height,
        color: Colors.grey[900],
        child: const Center(child: Icon(Icons.broken_image, color: Colors.grey)),
      );
    }

    return Image.memory(
      _imageData!,
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
    );
  }
}
