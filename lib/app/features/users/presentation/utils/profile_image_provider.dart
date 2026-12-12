import 'dart:io';

import 'package:bokrah_retailer/app/config/app_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Resolves an [ImageProvider] from in-memory bytes or a persisted profile
/// picture path/URL.
ImageProvider? resolveProfileImageProvider({
  Uint8List? localBytes,
  String? profilePicture,
}) {
  if (localBytes != null && localBytes.isNotEmpty) {
    return MemoryImage(localBytes);
  }
  final pic = profilePicture?.trim();
  if (pic == null || pic.isEmpty) {
    return null;
  }
  if (pic.startsWith('http://') || pic.startsWith('https://')) {
    return NetworkImage(pic);
  }
  if (pic.startsWith('/') || pic.contains(RegExp(r'^[a-zA-Z]:'))) {
    return FileImage(File(pic));
  }
  final base = AppConfig.apiBaseUrl.replaceAll(RegExp(r'/+$'), '');
  final normalizedPath = pic.startsWith('/') ? pic.substring(1) : pic;
  return NetworkImage('$base/$normalizedPath');
}
