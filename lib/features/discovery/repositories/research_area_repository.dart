import '../models/professor.dart';
import '../models/research_area.dart';
import '../models/university.dart';
import 'professor_repository.dart';

/// OpenAlex has institution research topics, but no reliable faculty/department
/// directory. Areas below are thematic groups, NOT official faculty rosters.
class ResearchAreaRepository {
  const ResearchAreaRepository();

  List<ResearchArea> forUniversity(University university) {
    final seen = <String>{};
    final areas = <ResearchArea>[];
    for (final name in university.topics) {
      final text = name.trim();
      if (text.isEmpty || !seen.add(text.toLowerCase())) continue;
      areas.add(ResearchArea(name: text, index: areas.length));
    }
    return areas;
  }

  bool belongsToArea(Professor author, ResearchArea area) {
    String normalize(String value) => value
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final wanted = normalize(area.name);
    if (wanted.isEmpty) return false;
    final words = wanted.split(' ').where((word) => word.length >= 4).toSet();
    return author.topics.any((topic) {
      final name = normalize(topic);
      if (name == wanted || name.contains(wanted) || wanted.contains(name)) {
        return true;
      }
      final topicWords = name.split(' ').toSet();
      return words.length >= 2 &&
          topicWords.intersection(words).length >= 2;
    });
  }

  Future<ProfessorPage> universityAuthors(
    ProfessorRepository repository,
    String universityId, {
    required int page,
  }) => repository.forUniversity(universityId, page: page);
}
