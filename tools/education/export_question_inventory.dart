/// Export one canonical (unshuffled) record per learning question pattern.
///
/// Usage from the repository root:
///   dart run tools/education/export_question_inventory.dart
///
/// Outputs CSV to stdout. Redirect to a file when a snapshot is needed.
/// The competency label describes the task, not a demonstrated learning effect.
import 'dart:io';

import 'package:manabi_pet/games/learning_questions.dart';
import 'package:manabi_pet/games/shape_questions.dart';

String csv(Object? value) =>
    '"${(value ?? '').toString().replaceAll('"', '""')}"';

void emit(List<Object?> values) => stdout.writeln(values.map(csv).join(','));

String shapeChoice(ShapeChoice item) => [
      item.shape.name,
      item.color.name,
      item.size.name,
      item.turns,
      item.second?.name ?? '',
    ].join(':');

void main() {
  emit([
    'id',
    'domain',
    'level',
    'competency',
    'prompt',
    'visual_or_choices',
    'answer',
    'distractors_or_options',
    'hint',
    'example',
  ]);
  var total = 0;
  for (final (topic, domain, competency) in [
    (LearningTopic.counting, 'counting', 'quantity_and_number'),
    (LearningTopic.sorting, 'sorting', 'classification_and_comparison'),
    (LearningTopic.pattern, 'pattern', 'pattern_recognition'),
  ]) {
    for (var level = 1; level <= 3; level++) {
      final pool = LearningQuestionFactory.auditPool(topic, level);
      for (final (i, question) in pool.indexed) {
        emit([
          '$domain-L$level-${(i + 1).toString().padLeft(3, '0')}',
          domain,
          level,
          competency,
          question.prompt,
          question.visual,
          question.correct,
          question.options.join(' | '),
          question.hint,
          question.example,
        ]);
        total++;
      }
    }
  }
  for (var level = 1; level <= 3; level++) {
    final pool = ShapeQuestionFactory.auditPool(level);
    for (final (i, question) in pool.indexed) {
      emit([
        'shape-L$level-${(i + 1).toString().padLeft(3, '0')}',
        'shape',
        level,
        'shape_and_spatial_relations',
        question.prompt,
        '',
        shapeChoice(question.answer),
        question.choices.map(shapeChoice).join(' | '),
        question.hint,
        '',
      ]);
      total++;
    }
  }
  if (total != 348) {
    stderr.writeln('Expected 348 educational patterns; exported $total');
    exitCode = 1;
  } else {
    stderr.writeln('Exported $total educational question patterns');
  }
}
