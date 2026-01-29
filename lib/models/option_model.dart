class Option {
  final int? id;
  final int questionId;
  final String optionLabel; // e.g., 'A', 'B', 'C'
  final String optionText;

  Option({
    this.id,
    required this.questionId,
    required this.optionLabel,
    required this.optionText,
  });

  // Convert an Option into a Map for database operations
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'question_id': questionId,
      'option_label': optionLabel,
      'option_text': optionText,
    };
  }

  // Create an Option from a Map from the database
  factory Option.fromMap(Map<String, dynamic> map) {
    return Option(
      id: map['id'] as int?,
      questionId: map['question_id'] as int,
      optionLabel: map['option_label'] as String,
      optionText: map['option_text'] as String,
    );
  }
}
