// ignore: avoid_web_libraries_in_flutter
import 'dart:async';
import 'dart:typed_data';
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'package:syncfusion_flutter_pdf/pdf.dart';

class PdfPickResult {
  final String name, content;
  final int pages, sizeKb;
  PdfPickResult({
    required this.name,
    required this.content,
    required this.pages,
    required this.sizeKb,
  });
}

class PdfService {
  Future<PdfPickResult?> pickAndExtract() {
    final completer = Completer<PdfPickResult?>();

    final input = html.FileUploadInputElement()
      ..accept = '.pdf'
      ..style.display = 'none';

    html.document.body!.append(input);

    input.onChange.listen((_) async {
      final files = input.files;
      if (files == null || files.isEmpty) {
        input.remove();
        completer.complete(null);
        return;
      }
      final file = files[0];
      final reader = html.FileReader();
      reader.onLoadEnd.listen((_) {
        try {
          final bytes = reader.result as Uint8List;
          final doc = PdfDocument(inputBytes: bytes);
          final text = PdfTextExtractor(doc).extractText();
          final pages = doc.pages.count;
          final sizeKb = (file.size / 1024).ceil();
          doc.dispose();
          input.remove();
          completer.complete(PdfPickResult(
            name: file.name,
            content: text.trim(),
            pages: pages,
            sizeKb: sizeKb,
          ));
        } catch (e) {
          input.remove();
          completer.completeError(e);
        }
      });
      reader.readAsArrayBuffer(file);
    });

    // If user closes picker without selecting, resolve after a short wait
    Future.delayed(const Duration(seconds: 60), () {
      if (!completer.isCompleted) {
        input.remove();
        completer.complete(null);
      }
    });

    input.click();
    return completer.future;
  }
}