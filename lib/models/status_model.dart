class StatusModel {
  final String id;
  final String path;
  final String fileName;
  final String type; // 'image' or 'video'
  final DateTime modifiedDate;
  final int size;
  final String? thumbnail;

  StatusModel({
    required this.id,
    required this.path,
    required this.fileName,
    required this.type,
    required this.modifiedDate,
    required this.size,
    this.thumbnail,
  });

  factory StatusModel.fromJson(Map<String, dynamic> json) {
    return StatusModel(
      id: json['id'],
      path: json['path'],
      fileName: json['fileName'],
      type: json['type'],
      modifiedDate: DateTime.parse(json['modifiedDate']),
      size: json['size'],
      thumbnail: json['thumbnail'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'path': path,
      'fileName': fileName,
      'type': type,
      'modifiedDate': modifiedDate.toIso8601String(),
      'size': size,
      'thumbnail': thumbnail,
    };
  }

  String get fileSize {
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)} KB';
    return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  bool get isVideo => type == 'video';
  bool get isImage => type == 'image';
}
