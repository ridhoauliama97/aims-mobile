class Attachment {
  const Attachment({
    required this.attachmentId,
    required this.fileName,
    required this.contentType,
    required this.sizeBytes,
    required this.createdAt,
  });

  factory Attachment.fromJson(Map<String, dynamic> json) {
    return Attachment(
      attachmentId: json['attachment_id'] as String,
      fileName: json['file_name'] as String? ?? '',
      contentType: json['content_type'] as String? ?? '',
      sizeBytes: json['size_bytes'] as int? ?? 0,
      createdAt: json['created_at'] as String? ?? '',
    );
  }

  final String attachmentId;
  final String fileName;
  final String contentType;
  final int sizeBytes;
  final String createdAt;
}
