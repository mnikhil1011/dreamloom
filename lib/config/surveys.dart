/// Five taps on day 3 and on day 10: how the game feels to the people
/// playing it. No typing, nothing personal; "Not now" is for good.
library;

class SurveyQuestion {
  const SurveyQuestion(this.id, this.text, this.answers);

  final String id;
  final String text;
  final List<String> answers;
}

abstract final class Surveys {
  static const List<int> days = [3, 10];

  /// What the answers are thanked with.
  static const int stars = 10;

  static const Map<int, List<SurveyQuestion>> questions = {
    3: [
      SurveyQuestion('fun', 'How much fun is it so far?', [
        'Not much',
        'Some',
        'A lot',
        'I can’t stop',
      ]),
      SurveyQuestion('clear', 'Do you know what to do next?', [
        'Mostly lost',
        'Sometimes',
        'Always',
      ]),
      SurveyQuestion('best', 'What do you like most?', [
        'Tapping and earning',
        'Seeing the town grow',
        'The islands',
        'Collecting',
        'Minigames',
      ]),
      SurveyQuestion('pace', 'How fast does it go?', [
        'Too slow',
        'Just right',
        'Too fast',
      ]),
      SurveyQuestion('look', 'How does it look and sound?', [
        'Not for me',
        'Fine',
        'Lovely',
      ]),
    ],
    10: [
      SurveyQuestion('fun', 'How much fun is it now?', [
        'Not much',
        'Some',
        'A lot',
        'I can’t stop',
      ]),
      SurveyQuestion('back', 'What brings you back?', [
        'Rewards waiting',
        'The next island',
        'Daily missions',
        'Festivals',
        'Habit',
      ]),
      SurveyQuestion('stuck', 'Is anything in your way?', [
        'Nothing',
        'Too much waiting',
        'Too much to tap',
        'Too hard to follow',
        'It’s slow on my phone',
      ]),
      SurveyQuestion('ads', 'How do the optional ads feel?', [
        'Annoying',
        'Fine',
        'Useful',
        'I never saw one',
      ]),
      SurveyQuestion('friend', 'Would you tell a friend?', [
        'No',
        'Maybe',
        'Yes',
      ]),
    ],
  };
}
