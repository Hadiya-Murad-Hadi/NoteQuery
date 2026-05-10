class MessageModel {
  final String id, documentId, role, content;
  final DateTime createdAt;

  bool get isUser => role == 'user';

  MessageModel({
    required this.id,
    required this.documentId,
    required this.role,
    required this.content,
    required this.createdAt,
  });

  factory MessageModel.fromMap(Map<String, dynamic> m) => MessageModel(
        id: m['id'] as String,
        documentId: m['document_id'] as String,
        role: m['role'] as String,
        content: m['content'] as String,
        createdAt: DateTime.parse(m['created_at'] as String),
      );
}