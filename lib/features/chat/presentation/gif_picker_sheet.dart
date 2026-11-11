import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/tap_bounce.dart';

class GifItem {
  final String id;
  final String title;
  final String category;
  final List<String> tags;
  final String url;

  const GifItem({
    required this.id,
    required this.title,
    required this.category,
    required this.tags,
    required this.url,
  });
}

const List<GifItem> _kCuratedGifs = [
  // Trending
  GifItem(
    id: 'dance_party',
    title: 'Dance Party',
    category: 'Trending',
    tags: ['dance', 'party', 'happy', 'excited', 'fun'],
    url: 'https://i.giphy.com/l0HlHFRbmaZtBRhXG.gif',
  ),
  GifItem(
    id: 'thumbs_up',
    title: 'Thumbs Up',
    category: 'Trending',
    tags: ['thumbs', 'up', 'yes', 'agree', 'cool', 'ok', 'good'],
    url: 'https://i.giphy.com/3o7abKhOpu0NwenH3O.gif',
  ),
  GifItem(
    id: 'happy_cat',
    title: 'Happy Cat',
    category: 'Trending',
    tags: ['cat', 'happy', 'cute', 'vibes', 'kitten'],
    url: 'https://i.giphy.com/blSTtZehjAZ8I.gif',
  ),
  GifItem(
    id: 'confetti_blast',
    title: 'Confetti Blast',
    category: 'Trending',
    tags: ['celebrate', 'confetti', 'party', 'congrats', 'hooray'],
    url: 'https://i.giphy.com/artj92V8o75VPL7AeQ.gif',
  ),
  GifItem(
    id: 'applause',
    title: 'Applause Clap',
    category: 'Trending',
    tags: ['clap', 'applause', 'bravo', 'congrats', 'cheer'],
    url: 'https://i.giphy.com/26FLdmIp6wJr91JAI.gif',
  ),
  GifItem(
    id: 'popcorn',
    title: 'Popcorn Eating',
    category: 'Trending',
    tags: ['popcorn', 'eating', 'watching', 'drama', 'movie'],
    url: 'https://i.giphy.com/111ebonMs90YLu.gif',
  ),
  GifItem(
    id: 'carlton_dance',
    title: 'Carlton Dance',
    category: 'Trending',
    tags: ['carlton', 'dance', 'happy', 'classic', 'groove'],
    url: 'https://i.giphy.com/3o7btPCcdNniyf0ArS.gif',
  ),
  GifItem(
    id: 'dancing_skeleton',
    title: 'Dancing Skeleton',
    category: 'Trending',
    tags: ['skeleton', 'dance', 'spooky', 'vibes', 'fun'],
    url: 'https://i.giphy.com/xT9IgG50Fb7Mi0prBC.gif',
  ),
  GifItem(
    id: 'yes_fist_pump',
    title: 'Yes Fist Pump',
    category: 'Trending',
    tags: ['yes', 'fist', 'pump', 'win', 'success', 'boom'],
    url: 'https://i.giphy.com/3ohzdIuqJoo8QdKlnW.gif',
  ),
  GifItem(
    id: 'party_yay',
    title: 'Party Yay',
    category: 'Trending',
    tags: ['party', 'yay', 'celebration', 'fun', 'excited'],
    url: 'https://i.giphy.com/5GoVLqeAOo6PK.gif',
  ),

  // Reactions
  GifItem(
    id: 'shocked_wow',
    title: 'Shocked Wow',
    category: 'Reactions',
    tags: ['shocked', 'wow', 'omg', 'what', 'no way', 'gasp'],
    url: 'https://i.giphy.com/l3q2K5jinAlChoCLS.gif',
  ),
  GifItem(
    id: 'mind_blown',
    title: 'Mind Blown',
    category: 'Reactions',
    tags: ['mind', 'blown', 'boom', 'crazy', 'insane', 'whoa'],
    url: 'https://i.giphy.com/xT0xeJpnrWC4XWblEk.gif',
  ),
  GifItem(
    id: 'speechless',
    title: 'Speechless',
    category: 'Reactions',
    tags: ['speechless', 'blank', 'stare', 'huh', 'what'],
    url: 'https://i.giphy.com/26ufdipQqU2lhNA4g.gif',
  ),
  GifItem(
    id: 'nodding_yes',
    title: 'Nodding Yes',
    category: 'Reactions',
    tags: ['nod', 'yes', 'agree', 'exactly', 'sure', 'yup'],
    url: 'https://i.giphy.com/jpbnoe3UIa8TU8LM13.gif',
  ),
  GifItem(
    id: 'cheers_drink',
    title: 'Cheers Drink',
    category: 'Reactions',
    tags: ['cheers', 'drink', 'toast', 'celebrate', 'salute'],
    url: 'https://i.giphy.com/g9582DNuQppxC.gif',
  ),
  GifItem(
    id: 'facepalm',
    title: 'Facepalm',
    category: 'Reactions',
    tags: ['facepalm', 'smh', 'fail', 'disappointed', 'sigh'],
    url: 'https://i.giphy.com/3o7TKMt1VVNkHV2PaE.gif',
  ),
  GifItem(
    id: 'eye_roll',
    title: 'Eye Roll',
    category: 'Reactions',
    tags: ['eyeroll', 'eye', 'roll', 'whatever', 'annoyed'],
    url: 'https://i.giphy.com/l0Exk8EUzSLsrErEQ.gif',
  ),
  GifItem(
    id: 'shrug_idk',
    title: 'Shrug',
    category: 'Reactions',
    tags: ['shrug', 'idk', 'dunno', 'whatever', 'maybe'],
    url: 'https://i.giphy.com/3o85xGocUH8RY0Wo48.gif',
  ),
  GifItem(
    id: 'laughing_point',
    title: 'Laughing Point',
    category: 'Reactions',
    tags: ['laugh', 'point', 'lol', 'funny', 'haha'],
    url: 'https://i.giphy.com/3oEjHAUOqg3xSbK0MO.gif',
  ),
  GifItem(
    id: 'confused_what',
    title: 'Confused Travolta',
    category: 'Reactions',
    tags: ['confused', 'what', 'where', 'lost', 'travolta'],
    url: 'https://i.giphy.com/14aUO0Mf6LFuZ2.gif',
  ),

  // Love
  GifItem(
    id: 'heart_eyes',
    title: 'Heart Eyes',
    category: 'Love',
    tags: ['heart', 'love', 'crush', 'cute', 'adore', 'romantic'],
    url: 'https://i.giphy.com/M90mJvfWfd5mbUuULX.gif',
  ),
  GifItem(
    id: 'blowing_kiss',
    title: 'Blowing Kiss',
    category: 'Love',
    tags: ['kiss', 'love', 'muah', 'sweet', 'hearts', 'babe'],
    url: 'https://i.giphy.com/l0MYt5jPR6QX5pnqM.gif',
  ),
  GifItem(
    id: 'hearts_floating',
    title: 'Hearts Floating',
    category: 'Love',
    tags: ['hearts', 'floating', 'love', 'romance', 'in love'],
    url: 'https://i.giphy.com/3oEjI6SIIHBdRxXI40.gif',
  ),
  GifItem(
    id: 'warm_hug',
    title: 'Warm Hug',
    category: 'Love',
    tags: ['hug', 'cuddle', 'warm', 'love', 'comfort', 'friend'],
    url: 'https://i.giphy.com/26Ff941gYwO6x142Y.gif',
  ),
  GifItem(
    id: 'cuddle_love',
    title: 'Cuddle Love',
    category: 'Love',
    tags: ['cuddle', 'love', 'hug', 'snuggle', 'sweet'],
    url: 'https://i.giphy.com/l4pTfx2qLszoHsZDt.gif',
  ),
  GifItem(
    id: 'i_love_you',
    title: 'I Love You',
    category: 'Love',
    tags: ['love', 'ily', 'sweet', 'romance', 'care'],
    url: 'https://i.giphy.com/3oD3YqPcoGA6UEscCc.gif',
  ),
  GifItem(
    id: 'blushing_kiss',
    title: 'Blushing Kiss',
    category: 'Love',
    tags: ['blush', 'kiss', 'cute', 'shy', 'love'],
    url: 'https://i.giphy.com/l2R013GzqVIFahMA8.gif',
  ),
  GifItem(
    id: 'sweet_love',
    title: 'Sweet Love',
    category: 'Love',
    tags: ['sweet', 'hearts', 'sparkle', 'love', 'darling'],
    url: 'https://i.giphy.com/1081l3usHTETyE.gif',
  ),
  GifItem(
    id: 'heart_pulse',
    title: 'Heart Pulse',
    category: 'Love',
    tags: ['heart', 'pulse', 'beat', 'love', 'passion'],
    url: 'https://i.giphy.com/26BRv0ThflsKHqSKk.gif',
  ),
  GifItem(
    id: 'romantic_glance',
    title: 'Romantic Glance',
    category: 'Love',
    tags: ['glance', 'crush', 'smile', 'romantic', 'wink'],
    url: 'https://i.giphy.com/xT0xeuOy39Omqxb49W.gif',
  ),
  GifItem(
    id: 'love_kitten',
    title: 'Love Kitten',
    category: 'Love',
    tags: ['kitten', 'cat', 'love', 'cute', 'hearts'],
    url: 'https://i.giphy.com/3oEjI4sFl3stMN5BEs.gif',
  ),
  GifItem(
    id: 'send_love',
    title: 'Send Love',
    category: 'Love',
    tags: ['send', 'love', 'flying', 'hearts', 'sweet'],
    url: 'https://i.giphy.com/l0MYEqEzwMWFCg8rm.gif',
  ),

  // Happy
  GifItem(
    id: 'groovy_dance',
    title: 'Groovy Dance',
    category: 'Happy',
    tags: ['dance', 'groovy', 'happy', 'joy', 'vibe', 'groove'],
    url: 'https://i.giphy.com/3o6Zt6KHxJTbXCnSvu.gif',
  ),
  GifItem(
    id: 'happy_sway',
    title: 'Happy Sway',
    category: 'Happy',
    tags: ['sway', 'happy', 'smile', 'joy', 'cute', 'cheerful'],
    url: 'https://i.giphy.com/l41lI4bCh3LUV9OXS.gif',
  ),
  GifItem(
    id: 'excited_jump',
    title: 'Excited Jump',
    category: 'Happy',
    tags: ['jump', 'excited', 'yay', 'happy', 'joy'],
    url: 'https://i.giphy.com/3ohzdIuqJoo8QdKlnW.gif',
  ),
  GifItem(
    id: 'high_five',
    title: 'High Five',
    category: 'Happy',
    tags: ['highfive', 'celebrate', 'friends', 'team', 'happy'],
    url: 'https://i.giphy.com/5GoVLqeAOo6PK.gif',
  ),
  GifItem(
    id: 'beaming_smile',
    title: 'Beaming Smile',
    category: 'Happy',
    tags: ['smile', 'happy', 'grin', 'joy', 'bright'],
    url: 'https://i.giphy.com/blSTtZehjAZ8I.gif',
  ),
  GifItem(
    id: 'victory_cheer',
    title: 'Victory Cheer',
    category: 'Happy',
    tags: ['victory', 'cheer', 'happy', 'win', 'celebrate'],
    url: 'https://i.giphy.com/artj92V8o75VPL7AeQ.gif',
  ),
  GifItem(
    id: 'excited_wiggle',
    title: 'Excited Wiggle',
    category: 'Happy',
    tags: ['wiggle', 'excited', 'happy', 'bounce', 'fun'],
    url: 'https://i.giphy.com/l0HlHFRbmaZtBRhXG.gif',
  ),
  GifItem(
    id: 'happy_bounce',
    title: 'Happy Bounce',
    category: 'Happy',
    tags: ['bounce', 'happy', 'cheerful', 'cute', 'joy'],
    url: 'https://i.giphy.com/3oEjHYt60So7mgCQ7K.gif',
  ),

  // Funny
  GifItem(
    id: 'laughing_tears',
    title: 'Laughing Tears',
    category: 'Funny',
    tags: ['laugh', 'lol', 'rofl', 'haha', 'funny', 'tears', 'joke'],
    url: 'https://i.giphy.com/10JhviFuU2gWD6.gif',
  ),
  GifItem(
    id: 'giggle_lol',
    title: 'Giggle LOL',
    category: 'Funny',
    tags: ['giggle', 'lol', 'snicker', 'haha', 'funny'],
    url: 'https://i.giphy.com/bC9czlgCMtw4cj8RgH.gif',
  ),
  GifItem(
    id: 'silly_dance',
    title: 'Silly Dance',
    category: 'Funny',
    tags: ['silly', 'funny', 'dance', 'weird', 'lol'],
    url: 'https://i.giphy.com/26tP4145z3h0V8oc8.gif',
  ),
  GifItem(
    id: 'rolling_laugh',
    title: 'Rolling Laugh',
    category: 'Funny',
    tags: ['laugh', 'rolling', 'funny', 'hilarious', 'joke'],
    url: 'https://i.giphy.com/l0HlBO7ey56F288XY.gif',
  ),
  GifItem(
    id: 'wheezing_laugh',
    title: 'Wheezing Laugh',
    category: 'Funny',
    tags: ['wheeze', 'laugh', 'lol', 'dying', 'hysterical'],
    url: 'https://i.giphy.com/xUA7b4ArnboEHYRnWw.gif',
  ),
  GifItem(
    id: 'funny_fall',
    title: 'Funny Fall',
    category: 'Funny',
    tags: ['fall', 'clumsy', 'funny', 'fail', 'oops'],
    url: 'https://i.giphy.com/l3vRhaxUMSP55oxU4.gif',
  ),
  GifItem(
    id: 'chuckle',
    title: 'Chuckle',
    category: 'Funny',
    tags: ['chuckle', 'grin', 'smirk', 'funny', 'hehe'],
    url: 'https://i.giphy.com/3oEjI8degNqn5Ma5Ec.gif',
  ),
  GifItem(
    id: 'spitting_drink',
    title: 'Spit Take',
    category: 'Funny',
    tags: ['spit', 'spittake', 'water', 'shocked', 'funny'],
    url: 'https://i.giphy.com/26ufdipQqU2lhNA4g.gif',
  ),

  // Celebration
  GifItem(
    id: 'party_horns',
    title: 'Party Horns',
    category: 'Celebration',
    tags: ['party', 'horns', 'celebrate', 'birthday', 'yay'],
    url: 'https://i.giphy.com/26u4cqiYI30juCOGY.gif',
  ),
  GifItem(
    id: 'firework_spark',
    title: 'Firework Spark',
    category: 'Celebration',
    tags: ['fireworks', 'sparkler', 'celebrate', 'new year', 'party'],
    url: 'https://i.giphy.com/3o7TKDkDbIDJieKbVm.gif',
  ),
  GifItem(
    id: 'confetti_boom',
    title: 'Confetti Boom',
    category: 'Celebration',
    tags: ['confetti', 'boom', 'celebration', 'party', 'winner'],
    url: 'https://i.giphy.com/artj92V8o75VPL7AeQ.gif',
  ),
  GifItem(
    id: 'champagne_toast',
    title: 'Champagne Toast',
    category: 'Celebration',
    tags: ['champagne', 'toast', 'cheers', 'celebrate', 'drinks'],
    url: 'https://i.giphy.com/g9582DNuQppxC.gif',
  ),
  GifItem(
    id: 'disco_party',
    title: 'Disco Party',
    category: 'Celebration',
    tags: ['disco', 'party', 'lights', 'celebration', 'dance'],
    url: 'https://i.giphy.com/3o6Zt6KHxJTbXCnSvu.gif',
  ),
  GifItem(
    id: 'happy_new_year',
    title: 'Happy Celebration',
    category: 'Celebration',
    tags: ['celebrate', 'holiday', 'party', 'fireworks', 'cheer'],
    url: 'https://i.giphy.com/3ohzdIuqJoo8QdKlnW.gif',
  ),
  GifItem(
    id: 'woohoo_party',
    title: 'Woohoo Party',
    category: 'Celebration',
    tags: ['woohoo', 'party', 'fun', 'jump', 'cheer'],
    url: 'https://i.giphy.com/5GoVLqeAOo6PK.gif',
  ),
  GifItem(
    id: 'clapping_crowd',
    title: 'Clapping Crowd',
    category: 'Celebration',
    tags: ['clapping', 'crowd', 'applause', 'cheers', 'stadium'],
    url: 'https://i.giphy.com/26FLdmIp6wJr91JAI.gif',
  ),

  // Cute
  GifItem(
    id: 'cute_cat_wiggle',
    title: 'Cute Cat Wiggle',
    category: 'Cute',
    tags: ['cat', 'wiggle', 'cute', 'kitten', 'paws', 'kitty'],
    url: 'https://i.giphy.com/JIX9t2j0ZTN9S.gif',
  ),
  GifItem(
    id: 'cute_dog_smile',
    title: 'Cute Dog Smile',
    category: 'Cute',
    tags: ['dog', 'puppy', 'smile', 'cute', 'doggo', 'happy'],
    url: 'https://i.giphy.com/BzyTuYCmvSORqs1ABM.gif',
  ),
  GifItem(
    id: 'puppy_eyes',
    title: 'Puppy Eyes',
    category: 'Cute',
    tags: ['puppy', 'eyes', 'cute', 'please', 'sweet', 'dog'],
    url: 'https://i.giphy.com/MDJ9IbxxvDUQM.gif',
  ),
  GifItem(
    id: 'fluffy_kitten',
    title: 'Fluffy Kitten',
    category: 'Cute',
    tags: ['kitten', 'cat', 'fluffy', 'cute', 'adorable', 'meow'],
    url: 'https://i.giphy.com/vFKqnCdLPNOKc.gif',
  ),
  GifItem(
    id: 'cute_bunny',
    title: 'Cute Bunny',
    category: 'Cute',
    tags: ['bunny', 'rabbit', 'cute', 'ears', 'hops'],
    url: 'https://i.giphy.com/l4pTfx2qLszoHsZDt.gif',
  ),
  GifItem(
    id: 'tiny_paws',
    title: 'Tiny Paws',
    category: 'Cute',
    tags: ['paws', 'cat', 'tiny', 'cute', 'sweet'],
    url: 'https://i.giphy.com/26BRv0ThflsKHqSKk.gif',
  ),
  GifItem(
    id: 'duckling_waddle',
    title: 'Duckling Waddle',
    category: 'Cute',
    tags: ['duck', 'duckling', 'waddle', 'cute', 'baby'],
    url: 'https://i.giphy.com/3oD3YqPcoGA6UEscCc.gif',
  ),
  GifItem(
    id: 'sleepy_kitten',
    title: 'Sleepy Kitten',
    category: 'Cute',
    tags: ['kitten', 'sleepy', 'nap', 'cozy', 'cute'],
    url: 'https://i.giphy.com/1081l3usHTETyE.gif',
  ),

  // Sad
  GifItem(
    id: 'crying_rain',
    title: 'Crying Rain',
    category: 'Sad',
    tags: ['crying', 'rain', 'sad', 'tears', 'gloomy'],
    url: 'https://i.giphy.com/d2lcHJTG5Tscg.gif',
  ),
  GifItem(
    id: 'sad_puppy',
    title: 'Sad Puppy',
    category: 'Sad',
    tags: ['puppy', 'sad', 'dog', 'lonely', 'pout'],
    url: 'https://i.giphy.com/OPU6wzx8JrHna.gif',
  ),
  GifItem(
    id: 'heartbroken_tear',
    title: 'Heartbroken Tear',
    category: 'Sad',
    tags: ['tear', 'heartbreak', 'cry', 'sad', 'pain'],
    url: 'https://i.giphy.com/2WxWfiavndgcM.gif',
  ),
  GifItem(
    id: 'raining_alone',
    title: 'Raining Alone',
    category: 'Sad',
    tags: ['rain', 'alone', 'sad', 'melancholy', 'storm'],
    url: 'https://i.giphy.com/ISOckXUybVfQ4.gif',
  ),
  GifItem(
    id: 'sad_cat_pout',
    title: 'Sad Cat Pout',
    category: 'Sad',
    tags: ['cat', 'sad', 'pout', 'cry', 'upset'],
    url: 'https://i.giphy.com/l22ysSeqML35a.gif',
  ),
  GifItem(
    id: 'lonely_sigh',
    title: 'Lonely Sigh',
    category: 'Sad',
    tags: ['lonely', 'sigh', 'sad', 'quiet', 'depressed'],
    url: 'https://i.giphy.com/Y4z9wg7v9crq8.gif',
  ),
  GifItem(
    id: 'wiping_tears',
    title: 'Wiping Tears',
    category: 'Sad',
    tags: ['tears', 'wipe', 'sad', 'cry', 'emotional'],
    url: 'https://i.giphy.com/L9z5Pr8d3lS0g.gif',
  ),
  GifItem(
    id: 'disappointed_head',
    title: 'Disappointed Head Down',
    category: 'Sad',
    tags: ['disappointed', 'head', 'down', 'sad', 'bummed'],
    url: 'https://i.giphy.com/3o6Mb43TDU2U0HPpAc.gif',
  ),
  GifItem(
    id: 'comfort_hug_sad',
    title: 'Comfort Hug',
    category: 'Sad',
    tags: ['comfort', 'hug', 'sad', 'care', 'support'],
    url: 'https://i.giphy.com/qQdL532ZANbjy.gif',
  ),

  // Dance
  GifItem(
    id: 'carlton_groove',
    title: 'Carlton Groove',
    category: 'Dance',
    tags: ['carlton', 'dance', 'groove', 'fresh', 'moves'],
    url: 'https://i.giphy.com/3o7TKUM3IgJBX2as9O.gif',
  ),
  GifItem(
    id: 'disco_fever',
    title: 'Disco Fever',
    category: 'Dance',
    tags: ['disco', 'dance', 'moves', 'music', 'night'],
    url: 'https://i.giphy.com/3o6Zt6KHxJTbXCnSvu.gif',
  ),
  GifItem(
    id: 'hip_hop_bounce',
    title: 'Hip Hop Bounce',
    category: 'Dance',
    tags: ['hiphop', 'bounce', 'dance', 'beat', 'music'],
    url: 'https://i.giphy.com/l0HlHFRbmaZtBRhXG.gif',
  ),
  GifItem(
    id: 'funky_wiggle',
    title: 'Funky Wiggle',
    category: 'Dance',
    tags: ['funky', 'wiggle', 'dance', 'hilarious', 'moves'],
    url: 'https://i.giphy.com/26tP4145z3h0V8oc8.gif',
  ),
  GifItem(
    id: 'skeleton_groove',
    title: 'Skeleton Groove',
    category: 'Dance',
    tags: ['skeleton', 'dance', 'spooky', 'bones', 'fun'],
    url: 'https://i.giphy.com/xT9IgG50Fb7Mi0prBC.gif',
  ),
  GifItem(
    id: 'salsa_moves',
    title: 'Salsa Moves',
    category: 'Dance',
    tags: ['salsa', 'dance', 'latin', 'music', 'rhythm'],
    url: 'https://i.giphy.com/l41lI4bCh3LUV9OXS.gif',
  ),
  GifItem(
    id: 'celebration_dance',
    title: 'Celebration Dance',
    category: 'Dance',
    tags: ['celebration', 'dance', 'win', 'happy', 'excited'],
    url: 'https://i.giphy.com/3ohzdIuqJoo8QdKlnW.gif',
  ),
  GifItem(
    id: 'crazy_dance',
    title: 'Crazy Dance',
    category: 'Dance',
    tags: ['crazy', 'dance', 'wild', 'energy', 'hype'],
    url: 'https://i.giphy.com/5GoVLqeAOo6PK.gif',
  ),

  // Memes
  GifItem(
    id: 'popcorn_drama',
    title: 'Popcorn Drama',
    category: 'Memes',
    tags: ['popcorn', 'drama', 'watching', 'meme', 'tea'],
    url: 'https://i.giphy.com/111ebonMs90YLu.gif',
  ),
  GifItem(
    id: 'great_gatsby_toast',
    title: 'Gatsby Toast',
    category: 'Memes',
    tags: ['gatsby', 'toast', 'cheers', 'dicaprio', 'meme'],
    url: 'https://i.giphy.com/g9582DNuQppxC.gif',
  ),
  GifItem(
    id: 'mind_explosion',
    title: 'Mind Explosion',
    category: 'Memes',
    tags: ['mind', 'explosion', 'blown', 'galaxy', 'meme'],
    url: 'https://i.giphy.com/xT0xeJpnrWC4XWblEk.gif',
  ),
  GifItem(
    id: 'shocked_guy',
    title: 'Shocked Guy',
    category: 'Memes',
    tags: ['shocked', 'surprised', 'reaction', 'meme', 'face'],
    url: 'https://i.giphy.com/l3q2K5jinAlChoCLS.gif',
  ),
  GifItem(
    id: 'homer_bush',
    title: 'Homer in Bush',
    category: 'Memes',
    tags: ['homer', 'bush', 'simpsons', 'disappear', 'meme'],
    url: 'https://i.giphy.com/3o85xGocUH8RY0Wo48.gif',
  ),
  GifItem(
    id: 'spiderman_pointing',
    title: 'Spider-Man Pointing',
    category: 'Memes',
    tags: ['spiderman', 'pointing', 'same', 'copycat', 'meme'],
    url: 'https://i.giphy.com/3oEjHAUOqg3xSbK0MO.gif',
  ),
  GifItem(
    id: 'travolta_confused',
    title: 'Travolta Confused',
    category: 'Memes',
    tags: ['travolta', 'confused', 'pulpfiction', 'lost', 'meme'],
    url: 'https://i.giphy.com/14aUO0Mf6LFuZ2.gif',
  ),
  GifItem(
    id: 'laughing_leo',
    title: 'Laughing Leo',
    category: 'Memes',
    tags: ['leo', 'dicaprio', 'laugh', 'django', 'meme'],
    url: 'https://i.giphy.com/10JhviFuU2gWD6.gif',
  ),
  GifItem(
    id: 'this_is_fine',
    title: 'This is Fine Dog',
    category: 'Memes',
    tags: ['fine', 'fire', 'dog', 'calm', 'chaos', 'meme'],
    url: 'https://i.giphy.com/bC9czlgCMtw4cj8RgH.gif',
  ),
  GifItem(
    id: 'roll_safe_think',
    title: 'Roll Safe Think',
    category: 'Memes',
    tags: ['think', 'smart', 'brain', 'rollsafe', 'head', 'meme'],
    url: 'https://i.giphy.com/26ufdipQqU2lhNA4g.gif',
  ),
];

Future<void> showGifPickerSheet(
  BuildContext context, {
  required ValueChanged<String> onSelectGif,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _GifPickerSheetWidget(onSelectGif: onSelectGif),
  );
}

class _GifPickerSheetWidget extends StatefulWidget {
  final ValueChanged<String> onSelectGif;
  const _GifPickerSheetWidget({required this.onSelectGif});

  @override
  State<_GifPickerSheetWidget> createState() => _GifPickerSheetWidgetState();
}

class _GifPickerSheetWidgetState extends State<_GifPickerSheetWidget> {
  final TextEditingController _searchCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 5),
    ),
  );

  Timer? _debounceTimer;
  String _selectedCategory = 'All';
  String _searchQuery = '';
  List<GifItem> _apiGifs = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  int _apiOffset = 0;
  bool _hasMore = true;

  static const List<String> _categories = [
    'All',
    'Trending',
    'Reactions',
    'Love',
    'Happy',
    'Funny',
    'Celebration',
    'Cute',
    'Sad',
    'Dance',
    'Memes',
  ];

  @override
  void initState() {
    super.initState();
    _fetchGiphy(reset: true);
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    _dio.close();
    super.dispose();
  }

  List<GifItem> get _filteredCuratedGifs {
    return _kCuratedGifs.where((item) {
      if (_selectedCategory != 'All' && item.category != _selectedCategory) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchTitle = item.title.toLowerCase().contains(q);
        final matchCategory = item.category.toLowerCase().contains(q);
        final matchTags = item.tags.any((t) => t.toLowerCase().contains(q));
        if (!matchTitle && !matchCategory && !matchTags) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  List<GifItem> get _displayGifs {
    final curated = _filteredCuratedGifs;
    if (_apiGifs.isEmpty) return curated;
    final seen = <String>{};
    final result = <GifItem>[];
    for (final g in curated) {
      if (seen.add(g.id)) {
        result.add(g);
      }
    }
    for (final g in _apiGifs) {
      if (seen.add(g.id)) {
        result.add(g);
      }
    }
    return result;
  }

  Future<void> _fetchGiphy({required bool reset}) async {
    if (_isLoading || _isLoadingMore) return;
    if (reset) {
      setState(() {
        _isLoading = true;
        _apiOffset = 0;
        _hasMore = true;
      });
    } else {
      if (!_hasMore) return;
      setState(() => _isLoadingMore = true);
    }

    try {
      final query = _searchQuery.trim();
      final String endpoint;
      final Map<String, dynamic> params = {
        'api_key': 'sXpGFDGZs0Dv1mmNFvYaGUvYwKX0PWIh',
        'limit': 30,
        'offset': reset ? 0 : _apiOffset,
        'rating': 'g',
      };

      if (query.isNotEmpty) {
        endpoint = 'https://api.giphy.com/v1/gifs/search';
        params['q'] = query;
      } else if (_selectedCategory == 'All' || _selectedCategory == 'Trending') {
        endpoint = 'https://api.giphy.com/v1/gifs/trending';
      } else {
        endpoint = 'https://api.giphy.com/v1/gifs/search';
        params['q'] = _selectedCategory.toLowerCase();
      }

      final res = await _dio.get(endpoint, queryParameters: params);
      if (!mounted) return;

      if (res.statusCode == 200 && res.data is Map) {
        final dataList = (res.data['data'] as List?) ?? [];
        final newItems = <GifItem>[];
        for (final item in dataList) {
          if (item is Map) {
            final id = item['id']?.toString() ?? '';
            final title = item['title']?.toString() ?? 'GIF';
            final images = item['images'] as Map?;
            final fixedHeight = images?['fixed_height'] as Map?;
            final url = fixedHeight?['url']?.toString() ?? 'https://i.giphy.com/$id.gif';
            if (id.isNotEmpty && url.isNotEmpty) {
              newItems.add(GifItem(
                id: id,
                title: title,
                category: _selectedCategory,
                tags: [title.toLowerCase()],
                url: url,
              ));
            }
          }
        }

        setState(() {
          if (reset) {
            _apiGifs = newItems;
          } else {
            _apiGifs.addAll(newItems);
          }
          _apiOffset += newItems.length;
          _hasMore = newItems.length >= 25;
          _isLoading = false;
          _isLoadingMore = false;
        });
      } else {
        setState(() {
          _isLoading = false;
          _isLoadingMore = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isLoadingMore = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    final isDark = context.isDark;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final screenHeight = MediaQuery.of(context).size.height;
    final displayList = _displayGifs;

    return Container(
      height: (screenHeight * 0.65) + bottomInset,
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1A2B) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            const SizedBox(height: 10),
            // Drag handle pill
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF3E3A52) : const Color(0xFFD1D5DB),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Header title row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Text(
                    'Send GIF',
                    style: TextStyle(
                      color: isDark ? vox.ink : const Color(0xFF1E1E1E),
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: Icon(
                      Icons.close_rounded,
                      color: isDark ? vox.muted : const Color(0xFF8E8E93),
                      size: 22,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Search bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF282338) : const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(21),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.search_rounded,
                      color: isDark ? vox.muted : const Color(0xFF9CA3AF),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        textAlignVertical: TextAlignVertical.center,
                        onChanged: (val) {
                          setState(() {
                            _searchQuery = val.trim();
                          });
                          _debounceTimer?.cancel();
                          _debounceTimer = Timer(const Duration(milliseconds: 350), () {
                            _fetchGiphy(reset: true);
                          });
                        },
                        style: TextStyle(
                          color: isDark ? vox.ink : const Color(0xFF1E1E1E),
                          fontSize: 14,
                          fontFamily: 'Roboto',
                        ),
                        decoration: InputDecoration(
                          hintText: 'Search GIFs...',
                          hintStyle: TextStyle(
                            color: isDark ? vox.muted : const Color(0xFF9CA3AF),
                            fontSize: 14,
                            fontFamily: 'Roboto',
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          filled: false,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                    if (_searchQuery.isNotEmpty)
                      GestureDetector(
                        onTap: () {
                          _searchCtrl.clear();
                          setState(() => _searchQuery = '');
                          _debounceTimer?.cancel();
                          _fetchGiphy(reset: true);
                        },
                        child: Icon(
                          Icons.cancel_rounded,
                          color: isDark ? vox.muted : const Color(0xFF9CA3AF),
                          size: 18,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Categories horizontal list
            SizedBox(
              height: 34,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                scrollDirection: Axis.horizontal,
                itemCount: _categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final cat = _categories[idx];
                  final isSel = cat == _selectedCategory;
                  return TapBounce(
                    onTap: () {
                      if (_selectedCategory == cat) return;
                      setState(() => _selectedCategory = cat);
                      _fetchGiphy(reset: true);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: isSel
                            ? (isDark ? const Color(0xFF7C3AED) : const Color(0xFF6366F1))
                            : (isDark ? const Color(0xFF282338) : const Color(0xFFF3F4F6)),
                        borderRadius: BorderRadius.circular(17),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        cat,
                        style: TextStyle(
                          color: isSel
                              ? Colors.white
                              : (isDark ? vox.ink : const Color(0xFF4B5563)),
                          fontSize: 12.5,
                          fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),

            // Grid of GIFs
            Expanded(
              child: displayList.isEmpty
                  ? (_isLoading
                      ? const Center(child: CupertinoActivityIndicator())
                      : Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.sentiment_dissatisfied_rounded,
                                size: 44,
                                color: isDark ? vox.muted : const Color(0xFF9CA3AF),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'No GIFs found for "$_searchQuery"',
                                style: TextStyle(
                                  color: isDark ? vox.muted : const Color(0xFF6B7280),
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ))
                  : NotificationListener<ScrollNotification>(
                      onNotification: (scrollInfo) {
                        if (scrollInfo.metrics.pixels >=
                            scrollInfo.metrics.maxScrollExtent - 250) {
                          _fetchGiphy(reset: false);
                        }
                        return false;
                      },
                      child: GridView.builder(
                        controller: _scrollCtrl,
                        padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                        itemCount: displayList.length + (_isLoadingMore ? 2 : 0),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: 1.35,
                        ),
                        itemBuilder: (ctx, i) {
                          if (i >= displayList.length) {
                            return ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                color: isDark
                                    ? const Color(0xFF282338)
                                    : const Color(0xFFF3F4F6),
                                child: const Center(
                                  child: CupertinoActivityIndicator(),
                                ),
                              ),
                            );
                          }
                          final item = displayList[i];
                          return TapBounce(
                            onTap: () {
                              Navigator.of(context).pop();
                              widget.onSelectGif(item.url);
                            },
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                color: isDark
                                    ? const Color(0xFF282338)
                                    : const Color(0xFFF3F4F6),
                                child: CachedNetworkImage(
                                  imageUrl: item.url,
                                  fit: BoxFit.cover,
                                  placeholder: (_, _) => const Center(
                                    child: CupertinoActivityIndicator(),
                                  ),
                                  errorWidget: (_, _, _) => const Center(
                                    child: Icon(
                                      Icons.broken_image_rounded,
                                      color: Colors.grey,
                                      size: 28,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
