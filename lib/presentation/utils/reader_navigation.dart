import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:mood/domain/entities/book.dart';

void openBookInReader(BuildContext context, Book book) {
  context.push('/reader/${book.id}');
}
