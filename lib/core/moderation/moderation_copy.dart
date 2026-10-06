String moderationBlockedMessage(Object error) {
  final s = error.toString().toLowerCase();
  if (s.contains('blocked') || s.contains('moderation')) {
    return 'That was blocked. Sexual or abusive content isn’t allowed and can get your account banned.';
  }
  return error.toString().replaceFirst('Exception: ', '');
}

bool isChatSafetyNotice(String? text) =>
    (text ?? '').startsWith('[AmoraLiv Safety]');

/// Must stay ≤ 240 chars to fit the live_comments.text attribute.
const liveCommentSafetyNotice =
    '[AmoraLiv Safety] This comment was removed. Sexual or abusive content isn’t allowed and can get your account banned.';

final _explicitLive = RegExp(
  r'\b(nudes?|porn|onlyfans|send\s*nudes?|explicit\s*pic|sex\s*chat|xxx)\b',
  caseSensitive: false,
);

bool looksLikeOffensiveLiveComment(String text) =>
    _explicitLive.hasMatch(text.trim());

String filterLiveCommentText(String text) {
  if (isChatSafetyNotice(text)) return text;
  if (looksLikeOffensiveLiveComment(text)) return liveCommentSafetyNotice;
  return text;
}
