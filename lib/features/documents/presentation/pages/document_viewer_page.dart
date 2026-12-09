import 'dart:io';
import 'dart:typed_data';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../domain/entities/document_entity.dart';

class DocumentViewerPage extends StatelessWidget {
  const DocumentViewerPage({super.key, required this.document});

  final DocumentEntity document;

  @override
  Widget build(BuildContext context) {
    final file = File(document.filePath);
    final exists = file.existsSync();

    return Scaffold(
      appBar: AppBar(title: Text(document.name)),
      body: !exists
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.broken_image_outlined,
                      size: 56,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'documents.file_missing'.tr(),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          : document.isPdf
              ? PdfPreview(
                  build: (_) async => Uint8List.fromList(await file.readAsBytes()),
                  allowSharing: true,
                  allowPrinting: true,
                  canChangeOrientation: false,
                  canChangePageFormat: false,
                  canDebug: false,
                  pdfFileName: '${document.name}.pdf',
                )
              : Center(
                  child: InteractiveViewer(
                    minScale: 0.5,
                    maxScale: 4.0,
                    child: Image.file(
                      file,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) =>
                          Text('documents.file_missing'.tr()),
                    ),
                  ),
                ),
    );
  }
}
