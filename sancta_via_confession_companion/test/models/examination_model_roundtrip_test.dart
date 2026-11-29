import 'package:flutter_test/flutter_test.dart';
import 'package:confession_companion/features/examination/models/examination_model.dart';

void main() {
  test('ExaminationModel fromJson(toJson()) round-trips targetAudience', () {
    final m = ExaminationModel(
      targetAudience: 'all',
      title: 'Test Exam',
      description: 'desc',
      source: 'Test Source',
      categories: [],
      id: 'test-id',
    );
    final j = m.toJson();
    expect(j.containsKey('target_audience'), isTrue);
    expect(j.containsKey('targetAudience'), isFalse);
    expect(ExaminationModel.fromJson(j).targetAudience, equals('all'));
  });

  test('ExaminationModel round-trips preserves title and categories', () {
    final m = ExaminationModel(
      targetAudience: 'adults',
      title: 'Daily',
      description: 'Daily examination',
      source: 'Ten Commandments',
      categories: [
        ExaminationCategory(
          title: 'First',
          id: 'cat-1',
          items: [
            ExaminationItem(text: 'Have I lied?', id: 'item-1'),
          ],
        ),
      ],
      id: 'exam-1',
    );
    final restored = ExaminationModel.fromJson(m.toJson());
    expect(restored.targetAudience, 'adults');
    expect(restored.title, 'Daily');
    expect(restored.categories, hasLength(1));
    expect(restored.categories.first.items.first.text, 'Have I lied?');
  });
}
