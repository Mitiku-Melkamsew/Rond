import '../../../../core/result/failure.dart';
import '../../../../core/result/result.dart';
import '../../../../core/text/name_casing.dart';

typedef NormalizedUserInput = ({
  String firstName,
  String lastName,
  String digits,
});

/// Shared validation & normalization for [CreateUser] and [UpdateUser].
Result<NormalizedUserInput> validateAndNormalizeUserInput({
  required String firstName,
  required String lastName,
  required String phone,
  required bool hasSmartphone,
  required bool isGeneralAdmin,
}) {
  final normFirst = NameCasing.normalizeForDb(firstName);
  final normLast = NameCasing.normalizeForDb(lastName);
  if (normFirst.isEmpty) {
    return const Err(ValidationFailure('First name is required'));
  }
  if (normLast.isEmpty) {
    return const Err(ValidationFailure('Last name is required'));
  }
  final digits = phone.replaceAll(RegExp(r'\D'), '');
  if (digits.length < 6 || digits.length > 15) {
    return const Err(
      ValidationFailure('Phone number must have 6 to 15 digits'),
    );
  }
  if (isGeneralAdmin && !hasSmartphone) {
    return const Err(
      ValidationFailure('A general admin must have a smartphone'),
    );
  }
  return Ok((firstName: normFirst, lastName: normLast, digits: digits));
}
