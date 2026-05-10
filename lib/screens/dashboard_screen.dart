import 'package:flutter/material.dart';
import '../models/document_model.dart';
import '../services/pdf_service.dart';
import '../services/supabase_service.dart';
import '../theme/colors.dart';
import '../widgets/badges.dart';
import 'chat_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _db  = SupabaseService();
  final _pdf = PdfService();

  List<DocumentModel> _docs = [];
  bool _loading   = true;
  bool _uploading = false;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final docs = await _db.fetchDocuments();
      setState(() => _docs = docs);
    } catch (e) {
      _err('Failed to load: $e');
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _upload() async {
    setState(() => _uploading = true);
    try {
      final result = await _pdf.pickAndExtract();
      if (result == null) return;
      if (result.content.isEmpty) { _err('No text found. Scanned PDF?'); return; }
      await _db.saveDocument(
        name: result.name, content: result.content,
        pages: result.pages, sizeKb: result.sizeKb,
      );
      await _load();
      _snack('✅ ${result.name} uploaded!');
    } catch (e) {
      _err('Upload failed: $e');
    } finally {
      setState(() => _uploading = false);
    }
  }

  Future<void> _delete(DocumentModel doc) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: NQColors.surface,
        title: const Text('Delete document?',
            style: TextStyle(color: NQColors.text)),
        content: Text('All chat history for "${doc.name}" will be deleted.',
            style: const TextStyle(color: NQColors.text2)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel', style: TextStyle(color: NQColors.text3))),
          TextButton(onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete', style: TextStyle(color: NQColors.red))),
        ],
      ),
    );
    if (ok == true) { await _db.deleteDocument(doc.id); await _load(); }
  }

  void _openChat(DocumentModel doc) => Navigator.push(
      context, MaterialPageRoute(builder: (_) => ChatScreen(document: doc)));

  void _err(String m)  => ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(m), backgroundColor: NQColors.red));
  void _snack(String m) => ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(m), backgroundColor: NQColors.green));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NQColors.bg,
      body: SafeArea(
        child: Column(children: [

          // ── Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Row(children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('NoteQuery',
                    style: TextStyle(
                      fontSize: 26, fontWeight: FontWeight.w700,
                      color: NQColors.text, letterSpacing: -0.5,
                    )),
                const SizedBox(height: 3),
                const Text('Your study hub',
                    style: TextStyle(fontSize: 13, color: NQColors.text3)),
              ]),
              const Spacer(),
              NQIconBtn(label: '↻', onTap: _load),
            ]),
          ),

          // ── Body
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: NQColors.accent))
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    children: [

                      // ── Greeting card (matches mockup gradient card)
                      _GreetingCard(docCount: _docs.length),
                      const SizedBox(height: 16),

                      // ── Upload zone (dashed border, accent-pale bg)
                      _UploadZone(uploading: _uploading, onTap: _upload),
                      const SizedBox(height: 16),

                      // ── Section heading
                      const Text('MY DOCUMENTS',
                          style: TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w600,
                            color: NQColors.text3, letterSpacing: 1,
                          )),
                      const SizedBox(height: 10),

                      // ── Doc list
                      if (_docs.isEmpty)
                        const _EmptyState()
                      else
                        ..._docs.map((d) => _DocRow(
                              doc: d,
                              onTap: () => _openChat(d),
                              onDelete: () => _delete(d),
                            )),
                    ],
                  ),
          ),
        ]),
      ),
    );
  }
}

// ── Greeting card ────────────────────────────────────────────────────────────
class _GreetingCard extends StatelessWidget {
  final int docCount;
  const _GreetingCard({required this.docCount});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2A2456), Color(0xFF1E2130)],
          stops: [0.0, 0.6],
        ),
        border: Border.all(color: NQColors.accentB),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Welcome Back!,',
            style: TextStyle(fontSize: 13, color: NQColors.text3)),
        const SizedBox(height: 2),
        const Text('Hadiya M. Hadi (BDS-012)👋',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700,
                color: NQColors.text)),
        const SizedBox(height: 12),
        Row(children: [
          _GStat('$docCount', 'Documents'),
          const SizedBox(width: 16),
          Container(width: 1, height: 28, color: NQColors.border),
          const SizedBox(width: 16),
          const _GStat('10', 'Questions'),
          const SizedBox(width: 16),
          Container(width: 1, height: 28, color: NQColors.border),
          const SizedBox(width: 16),
          const _GStat('1.4s', 'Avg reply'),
        ]),
      ]),
    );
  }
}

class _GStat extends StatelessWidget {
  final String v, l;
  const _GStat(this.v, this.l);
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(v, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600,
          color: NQColors.accent2, height: 1)),
      const SizedBox(height: 2),
      Text(l, style: const TextStyle(fontSize: 10, color: NQColors.text3)),
    ],
  );
}

// ── Upload zone ───────────────────────────────────────────────────────────────
class _UploadZone extends StatelessWidget {
  final bool uploading;
  final VoidCallback onTap;
  const _UploadZone({required this.uploading, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: uploading ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        decoration: BoxDecoration(
          color: NQColors.accentP,
          // Dashed border to match the mockup
          borderRadius: BorderRadius.circular(16),
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Stack(children: [
          // Dashed border painted manually
          Positioned.fill(
            child: CustomPaint(painter: _DashedBorderPainter()),
          ),
          Column(children: [
            const Text('☁️', style: TextStyle(fontSize: 28)),
            const SizedBox(height: 8),
            const Text('Upload Study Material',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500,
                    color: NQColors.text)),
            const SizedBox(height: 4),
            const Text('PDF documents up to 50MB',
                style: TextStyle(fontSize: 12, color: NQColors.text3)),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
              decoration: BoxDecoration(
                  color: NQColors.accent,
                  borderRadius: BorderRadius.circular(10)),
              child: uploading
                  ? const SizedBox(width: 16, height: 16,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Row(mainAxisSize: MainAxisSize.min, children: [
                      Text('📎', style: TextStyle(fontSize: 14)),
                      SizedBox(width: 6),
                      Text('Browse Files',
                          style: TextStyle(fontSize: 13,
                              fontWeight: FontWeight.w500, color: Colors.white)),
                    ]),
            ),
          ]),
        ]),
      ),
    );
  }
}

// Dashed border painter
class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = NQColors.accentB
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    const dashWidth = 6.0;
    const dashSpace = 4.0;
    const r = 16.0;

    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
          Offset.zero & size, const Radius.circular(r)));

    final dashPath = Path();
    final metricsPath = path.computeMetrics();
    for (final metric in metricsPath) {
      double dist = 0;
      while (dist < metric.length) {
        dashPath.addPath(
            metric.extractPath(dist, dist + dashWidth), Offset.zero);
        dist += dashWidth + dashSpace;
      }
    }
    canvas.drawPath(dashPath, paint);
  }

  @override
  bool shouldRepaint(_) => false;
}

// ── Doc row ───────────────────────────────────────────────────────────────────
class _DocRow extends StatelessWidget {
  final DocumentModel doc;
  final VoidCallback onTap, onDelete;
  const _DocRow({required this.doc, required this.onTap, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: NQColors.surface,
          border: Border.all(color: NQColors.border),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(children: [
          // Icon box
          Container(
            width: 38, height: 38,
            decoration: BoxDecoration(
                color: NQColors.accentL,
                borderRadius: BorderRadius.circular(10)),
            child: const Center(
                child: Text('📄', style: TextStyle(fontSize: 18))),
          ),
          const SizedBox(width: 12),

          // Name + meta
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(doc.name,
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13,
                      fontWeight: FontWeight.w500, color: NQColors.text)),
              const SizedBox(height: 3),
              Row(children: [
                Text('${doc.pages} pages · ${doc.sizeLabel}',
                    style: const TextStyle(fontSize: 11, color: NQColors.text3)),
                const SizedBox(width: 6),
                const NQBadge(
                    label: 'Ready',
                    color: NQColors.green,
                    bg: NQColors.greenL),
              ]),
            ]),
          ),

          // Delete btn
          GestureDetector(
            onTap: onDelete,
            child: Container(
              width: 28, height: 28,
              margin: const EdgeInsets.only(right: 6),
              decoration: BoxDecoration(
                  color: NQColors.redL,
                  borderRadius: BorderRadius.circular(8)),
              child: const Center(
                  child: Text('🗑', style: TextStyle(fontSize: 13))),
            ),
          ),

          // Chevron
          const Text('›',
              style: TextStyle(fontSize: 18, color: NQColors.text3)),
        ]),
      ),
    );
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  const _EmptyState();
  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 40),
      child: Column(children: [
        Text('📂', style: TextStyle(fontSize: 48)),
        SizedBox(height: 14),
        Text('No documents yet',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500,
                color: NQColors.text2)),
        SizedBox(height: 4),
        Text('Upload a PDF above to get started',
            style: TextStyle(fontSize: 13, color: NQColors.text3)),
      ]),
    );
  }
}