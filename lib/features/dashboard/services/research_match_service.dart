
import 'package:scholar_match_app/features/discovery/models/professor.dart';

class ResearchMatch {
  const ResearchMatch(this.score,this.matchedTopics);
  final int score;
  final List<String> matchedTopics;
  bool get hasData=>matchedTopics.isNotEmpty;
}

/// Transparent keyword matching only; not an AI score or admission probability.
class ResearchMatchService {
  const ResearchMatchService();
  ResearchMatch calculate(Professor professor,List<String> interests) {
    final terms=interests.map((t)=>t.toLowerCase().trim()).where((t)=>t.length>=3).toSet();
    if(terms.isEmpty)return const ResearchMatch(0,[]);
    final matched=<String>[];
    for(final topic in professor.topics){
      final lower=topic.toLowerCase();
      if(terms.any((term)=>lower.contains(term)||term.contains(lower)))matched.add(topic);
    }
    // Score is percentage of user interests having at least one topic match.
    final covered=terms.where((term)=>professor.topics.any((t){final name=t.toLowerCase();return name.contains(term)||term.contains(name);})).length;
    return ResearchMatch((100*covered/terms.length).round(),matched);
  }
}
