import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/document_model.dart';
import '../models/message_model.dart';

class SupabaseService {
  final _c = Supabase.instance.client;

  Future<List<DocumentModel>> fetchDocuments() async {
    final r = await _c
        .from('documents')
        .select()
        .order('created_at', ascending: false);
    return (r as List).map((e) => DocumentModel.fromMap(e)).toList();
  }

  Future<DocumentModel> saveDocument({
    required String name,
    required String content,
    required int pages,
    required int sizeKb,
  }) async {
    final r = await _c
        .from('documents')
        .insert({'name': name, 'content': content, 'pages': pages, 'size_kb': sizeKb})
        .select()
        .single();
    return DocumentModel.fromMap(r);
  }

  Future<void> deleteDocument(String id) async =>
      await _c.from('documents').delete().eq('id', id);

  Future<List<MessageModel>> fetchMessages(String docId) async {
    final r = await _c
        .from('messages')
        .select()
        .eq('document_id', docId)
        .order('created_at', ascending: true);
    return (r as List).map((e) => MessageModel.fromMap(e)).toList();
  }

  Future<MessageModel> saveMessage({
    required String documentId,
    required String role,
    required String content,
  }) async {
    final r = await _c
        .from('messages')
        .insert({'document_id': documentId, 'role': role, 'content': content})
        .select()
        .single();
    return MessageModel.fromMap(r);
  }

  Future<void> clearMessages(String docId) async =>
      await _c.from('messages').delete().eq('document_id', docId);
}