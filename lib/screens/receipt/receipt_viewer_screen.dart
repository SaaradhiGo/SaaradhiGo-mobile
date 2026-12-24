import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';
import 'package:share_plus/share_plus.dart';

import '../../ui/appearance_settings.dart' show sgStrings;
import '../../ui/sg_banner.dart';
import '../../ui/sg_text.dart';
import '../../ui/sg_tokens.dart';
import '../../ui/sg_widgets.dart';

/// Tests replace the PDF widget (pdfium is not loaded under flutter test).
@visibleForTesting
Widget Function(Uint8List bytes)? debugReceiptPdfBuilder;

/// The receipt PDF, shown inside the app (never handed to a browser), with
/// Share and Download. The bytes come from our own server; nothing here
/// knows a storage address.
class ReceiptViewerScreen extends StatefulWidget {
  const ReceiptViewerScreen({
    super.key,
    required this.bytes,
    required this.fileName,
    this.viewerBuilder,
    this.shareFile,
    this.saveBytes,
  });

  final Uint8List bytes;
  final String fileName;

  /// Test seams: the PDF widget, the share sheet and the save dialog.
  final Widget Function(Uint8List bytes)? viewerBuilder;
  final Future<void> Function(File file)? shareFile;
  final Future<bool> Function(Uint8List bytes, String fileName)? saveBytes;

  @override
  State<ReceiptViewerScreen> createState() => _ReceiptViewerScreenState();
}

class _ReceiptViewerScreenState extends State<ReceiptViewerScreen> {
  Directory? _tempDir;
  PdfControllerPinch? _pdf;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if ((widget.viewerBuilder ?? debugReceiptPdfBuilder) == null) {
      _pdf = PdfControllerPinch(document: PdfDocument.openData(widget.bytes));
    }
  }

  @override
  void dispose() {
    _pdf?.dispose();
    // Temp copies live in the app cache only while this screen is open.
    final dir = _tempDir;
    if (dir != null) {
      dir.delete(recursive: true).catchError((_) => dir);
    }
    super.dispose();
  }

  Future<void> _share() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final dir = _tempDir ??= await Directory.systemTemp.createTemp(
        'receipt_',
      );
      final file = File('${dir.path}/${widget.fileName}');
      await file.writeAsBytes(widget.bytes, flush: true);
      if (widget.shareFile != null) {
        await widget.shareFile!(file);
      } else {
        await SharePlus.instance.share(
          ShareParams(files: [XFile(file.path, mimeType: 'application/pdf')]),
        );
      }
    } catch (_) {
      if (mounted) showSgBanner(context, sgStrings(context).receiptSaveFailed);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _download() async {
    if (_busy) return;
    setState(() => _busy = true);
    var ok = false;
    var cancelled = false;
    try {
      if (widget.saveBytes != null) {
        ok = await widget.saveBytes!(widget.bytes, widget.fileName);
      } else {
        // The system save dialog: no storage permission needed.
        final path = await FilePicker.saveFile(
          fileName: widget.fileName,
          type: FileType.custom,
          allowedExtensions: const ['pdf'],
          bytes: widget.bytes,
        );
        cancelled = path == null;
        ok = path != null;
      }
    } catch (_) {
      ok = false;
    }
    if (mounted && !cancelled) {
      final l = sgStrings(context);
      showSgBanner(context, ok ? l.receiptSaved : l.receiptSaveFailed);
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = sgStrings(context);
    return Scaffold(
      backgroundColor: SgColors.bg000,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                SgSpace.s4,
                SgSpace.s2,
                SgSpace.s4,
                SgSpace.s2,
              ),
              child: Row(
                children: [
                  SgMapButton(
                    icon: SgIcons.back,
                    label: l.back,
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                  SizedBox(width: SgSpace.s3),
                  Expanded(
                    child: Text(
                      l.receiptTitle,
                      style: SgText.title.copyWith(color: SgColors.ink),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child:
                  (widget.viewerBuilder ?? debugReceiptPdfBuilder)?.call(
                    widget.bytes,
                  ) ??
                  PdfViewPinch(controller: _pdf!),
            ),
            Padding(
              padding: EdgeInsets.all(SgSpace.s4),
              child: Row(
                children: [
                  Expanded(
                    child: SgOutlineButton(
                      key: const Key('receipt_download'),
                      label: l.receiptDownload,
                      onPressed: _busy ? null : _download,
                    ),
                  ),
                  SizedBox(width: SgSpace.s3),
                  Expanded(
                    child: SgPrimaryButton(
                      key: const Key('receipt_share'),
                      label: l.share,
                      onPressed: _busy ? null : _share,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
