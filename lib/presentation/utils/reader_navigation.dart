import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:mood/domain/entities/book.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/components/mood_toast.dart';

void openBookInReader(BuildContext context, Book book) {
  if (book.format == BookFormat.pdf) {
    MoodToast.show(context, AppLocalizations.of(context).pdfReaderComingSoon);
    return;
  }
  context.push('/reader/${book.id}');
}
