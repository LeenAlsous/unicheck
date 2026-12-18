/// What happened when an instructor imported an Excel file of students.
class ImportResult {
  final int added;
  final int alreadyInClass;
  final int newAccounts;
  final List<String> problems; // e.g. "Row 7: no university ID."

  ImportResult({
    required this.added,
    required this.alreadyInClass,
    required this.newAccounts,
    required this.problems,
  });

  factory ImportResult.fromJson(Map<String, dynamic> json) {
    return ImportResult(
      added: json['added'],
      alreadyInClass: json['already_in_class'],
      newAccounts: json['new_accounts'],
      problems: List<String>.from(json['problems']),
    );
  }
}
