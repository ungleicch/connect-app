import 'package:characters/characters.dart';

/// Result of checking an outgoing chat message.
class MessageValidation {
  const MessageValidation.accepted(this.text, {this.strippedEmoji = false})
    : error = null;

  const MessageValidation.rejected(this.error)
    : text = null,
      strippedEmoji = false;

  final String? text;
  final String? error;
  final bool strippedEmoji;

  bool get isValid => error == null;
}

/// Text-only rules for messages a person sends.
///
/// Trims whitespace, rejects empty text, and caps the message at
/// [maxLength] user-perceived characters. Unicode emoji pictographs are
/// removed. ASCII emoticons and ordinary non-English text stay.
class MessageValidator {
  const MessageValidator._();

  static const int maxLength = 500;

  static const String emptyMessage = 'Enter a message.';
  static const String emojiMessage =
      'Emoji are not allowed. Use an ASCII emoticon instead.';

  static const harmfulMessage =
    'This message contains language that is not allowed.';

  static const blockedTerms = <String>[
    'cacozealous',
    'empleomania',
    'filipendulous',
    'fugacious',
    'jentacular',
    'matutinal',
    'noctivagant',
    'peristeronic',
    'scripturient',
    'sialoquent'
  ];

  static const String lengthMessage =
      'Messages are limited to 500 characters.';

  /// Pictograph ranges plus the joiners and selectors that only exist to
  /// build emoji sequences.
  ///
  /// `\p{Emoji}` is the wrong test here: it also matches digits, `#`, and `*`
  /// because of keycap sequences, so it would delete ordinary text.
  static final RegExp emojiPictographs = RegExp(
    '(?:'
    '[\u{1F1E6}-\u{1F1FF}]'
    '|[\u{1F300}-\u{1F5FF}]'
    '|[\u{1F600}-\u{1F64F}]'
    '|[\u{1F680}-\u{1F6FF}]'
    '|[\u{1F700}-\u{1F77F}]'
    '|[\u{1F780}-\u{1F7FF}]'
    '|[\u{1F800}-\u{1F8FF}]'
    '|[\u{1F900}-\u{1F9FF}]'
    '|[\u{1FA00}-\u{1FAFF}]'
    '|[\u{2600}-\u{26FF}]'
    '|[\u{2700}-\u{27BF}]'
    '|[\u{FE00}-\u{FE0F}]'
    '|[\u{200D}]'
    '|[\u{20E3}]'
    '|[\u{E0020}-\u{E007F}]'
    ')',
    unicode: true,
  );

  /// Placeholder some keyboards insert when a paste contains an image.
  static const String objectReplacement = '\uFFFC';

  static String stripEmojiPictographs(String input) {
    return input.replaceAll(emojiPictographs, '');
  }

  static MessageValidation validate(String raw) {
    final hadEmoji = emojiPictographs.hasMatch(raw);
    final hadAttachment = raw.contains(objectReplacement);
    var cleaned = stripEmojiPictographs(raw).replaceAll(objectReplacement, '');
    if (hadEmoji || hadAttachment) {
      cleaned = cleaned.replaceAll(RegExp(r'[ \t]{2,}'), ' ');
    }
    final text = cleaned.trim();
    if (text.isEmpty) {
      if (raw.trim().isNotEmpty && (hadEmoji || hadAttachment)) {
        return const MessageValidation.rejected(emojiMessage);
      }
      return const MessageValidation.rejected(emptyMessage);
    }
    if (containsBlockedTerm(text)) {
      return const MessageValidation.rejected(harmfulMessage);
    }
    if (text.characters.length > maxLength) {
      return const MessageValidation.rejected(lengthMessage);
    }
    return MessageValidation.accepted(
      text,
      strippedEmoji: hadEmoji || hadAttachment,
    );
  }

  static bool containsBlockedTerm(String text) {
    final normalized = text.toLowerCase();

    return blockedTerms.any((term) {
      final escaped = RegExp.escape(term.toLowerCase());
      final pattern = RegExp(
        r'(^|[^a-z0-9])' + escaped + r'($|[^a-z0-9])',
      );
      return pattern.hasMatch(normalized);
    });
  }
}
