import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/application/library/library_providers.dart';
import 'package:mood/domain/entities/book.dart';
import 'package:mood/presentation/screens/reader/pdf_reader_screen.dart';
import 'package:mood/presentation/screens/reader/reader_screen.dart';

class ReaderFormatDispatcher extends ConsumerWidget {
  const ReaderFormatDispatcher({
    required this.bookId,
    super.key,
    this.initialCfi,
  });

  final String bookId;
  final String? initialCfi;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final book = ref.watch(bookProvider(bookId)).value;
    if (book?.format == BookFormat.pdf) {
      return PdfReaderScreen(bookId: bookId, initialCfi: initialCfi);
    }
    return ReaderScreen(bookId: bookId, initialCfi: initialCfi);
  }
}
