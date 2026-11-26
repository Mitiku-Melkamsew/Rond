import '../../../../core/result/failure.dart';

Failure? validateAnnouncementFields(String title, String body) {
  if (title.trim().isEmpty || title.trim().length > 100) {
    return const ValidationFailure('Title must be 1 to 100 characters');
  }
  if (body.trim().isEmpty) return const ValidationFailure('Write a message');
  if (body.length > 2000) {
    return const ValidationFailure(
      'Message is too long (2000 characters at most)',
    );
  }
  return null;
}
