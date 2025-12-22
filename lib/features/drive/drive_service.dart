import 'dart:io';
import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

class DriveService {
  final GoogleSignIn _googleSignIn;
  drive.DriveApi? _driveApi;

  DriveService(this._googleSignIn);

  Future<drive.DriveApi?> getDriveApi() async {
    if (_driveApi != null) return _driveApi;
    final http.Client? client = await _googleSignIn.authenticatedClient();
    if (client != null) {
      _driveApi = drive.DriveApi(client);
    }
    return _driveApi;
  }

  /// Creates a folder if it doesn't exist, returns the folder ID.
  Future<String?> createFolder(String folderName, {String? parentId}) async {
    final api = await getDriveApi();
    if (api == null) return null;

    // Check if folder exists
    final query = "mimeType = 'application/vnd.google-apps.folder' and name = '$folderName' and '${parentId ?? 'root'}' in parents and trashed = false";
    final fileList = await api.files.list(q: query);

    if (fileList.files != null && fileList.files!.isNotEmpty) {
      return fileList.files!.first.id;
    }

    // Create folder
    final folder = drive.File()
      ..name = folderName
      ..mimeType = 'application/vnd.google-apps.folder';
    
    if (parentId != null) {
      folder.parents = [parentId];
    }

    final createdFolder = await api.files.create(folder);
    return createdFolder.id;
  }

  /// Uploads a file to a specific folder.
  Future<String?> uploadFile(File file, String folderId, String fileName) async {
    final api = await getDriveApi();
    if (api == null) return null;

    final driveFile = drive.File()
      ..name = fileName
      ..parents = [folderId];

    final media = drive.Media(file.openRead(), file.lengthSync());
    final uploadedFile = await api.files.create(driveFile, uploadMedia: media);
    return uploadedFile.id;
  }

  /// Lists files in a folder.
  Future<drive.FileList?> listFiles(String folderId) async {
    final api = await getDriveApi();
    if (api == null) return null;

    final query = "'$folderId' in parents and trashed = false";
    return await api.files.list(q: query, $fields: 'files(id, name, mimeType, thumbnailLink, webContentLink)');
  }

  /// Ensures the folder structure exists: Happy Troubles -> Baby Name -> Year -> Month
  /// Returns the ID of the Month folder.
  Future<String?> ensureUploadPath(String babyName, DateTime date) async {
    final rootId = await createFolder('Happy Troubles');
    if (rootId == null) return null;

    final babyFolderId = await createFolder(babyName, parentId: rootId);
    if (babyFolderId == null) return null;

    final year = date.year.toString();
    final yearFolderId = await createFolder(year, parentId: babyFolderId);
    if (yearFolderId == null) return null;

    final month = date.month.toString().padLeft(2, '0');
    final monthFolderId = await createFolder(month, parentId: yearFolderId);
    
    return monthFolderId;
  }
}
