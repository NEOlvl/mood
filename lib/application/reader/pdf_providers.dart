import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mood/application/reader/pdf_engine.dart';
import 'package:mood/data/reader/pdfrx_pdf_engine.dart';

final pdfEngineFactoryProvider = Provider<PdfEngineController Function()>((
  ref,
) {
  return PdfrxPdfEngineController.new;
});
