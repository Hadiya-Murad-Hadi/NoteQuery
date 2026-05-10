class DocumentModel {
  final String id, name, content;
  final int pages, sizeKb;

  DocumentModel({
    required this.id,
    required this.name,
    required this.content,
    required this.pages,
    required this.sizeKb,
  });

  factory DocumentModel.fromMap(Map<String, dynamic> m) => DocumentModel(
        id: m['id'] as String,
        name: m['name'] as String,
        content: m['content'] as String,
        pages: (m['pages'] as num?)?.toInt() ?? 0,
        sizeKb: (m['size_kb'] as num?)?.toInt() ?? 0,
      );

  String get sizeLabel =>
      sizeKb < 1024 ? '${sizeKb} KB' : '${(sizeKb / 1024).toStringAsFixed(1)} MB';
}