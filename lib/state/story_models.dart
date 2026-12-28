import 'dart:math';

import '../models/discover_models.dart';

/// Минутад 180 үг уншина гэж тооцно.
int countWords(String text) => text.split(RegExp(r'\s+')).where((word) => word.isNotEmpty).length;

int readingMinutes(int words) => (words / 180).ceil().clamp(1, 999);

String knownGenre(Object? genre) =>
    storyGenres.contains(genre) ? genre! as String : 'Literary Fiction';

final _random = Random();

/// Өөр төхөөрөмж, өөр хүний түүхтэй давхцахгүй дугаар
String newStoryId() =>
    'u${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(1 << 31).toRadixString(36)}';

/// Хэрэглэгчийн өөрөө бичсэн түүх
class UserStory {
  const UserStory({
    required this.id,
    required this.title,
    required this.body,
    required this.genre,
    required this.updatedAt,
    this.published = false,
    this.delta,
    this.cover,
  });

  static const maxTitleLength = 300;

  final String id;
  final String title;
  final String body;
  final String genre;
  final DateTime updatedAt;
  final bool published;

  /// Фонт, хэмжээ, өнгө зэрэг хэлбэржүүлэлт (Quill Delta JSON). Хуучин түүхэд байхгүй.
  final String? delta;

  /// 'art:<id>' бол бэлэн зураг, бусад нь серверт байгаа зургийн зам. null бол төрлийн зураг.
  final String? cover;

  int get words => countWords(body);

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'genre': genre,
    'updatedAt': updatedAt.toIso8601String(),
    'published': published,
    if (delta != null) 'delta': delta,
    if (cover != null) 'cover': cover,
  };

  factory UserStory.fromJson(Map<String, dynamic> json) => UserStory(
    id: json['id'] as String,
    title: json['title'] as String,
    body: json['body'] as String,
    genre: knownGenre(json['genre']),
    updatedAt: DateTime.parse(json['updatedAt'] as String),
    published: json['published'] as bool,
    delta: json['delta'] as String?,
    cover: json['cover'] as String?,
  );
}

/// Түүхийн доор бичсэн сэтгэгдэл. Сервергүй үед зохиогч нь үргэлж өөрөө (authorId null).
class StoryComment {
  const StoryComment({
    required this.id,
    required this.text,
    required this.createdAt,
    this.authorId,
    this.authorName,
    this.photoUrl,
  });

  final String id;
  final String text;
  final DateTime createdAt;
  final String? authorId;
  final String? authorName;
  final String? photoUrl;

  Map<String, dynamic> toJson() => {
    'id': id,
    'text': text,
    'createdAt': createdAt.toIso8601String(),
  };

  factory StoryComment.fromJson(Map<String, dynamic> json) => StoryComment(
    id: json['id'] as String,
    text: json['text'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
  );
}

/// Уншиж буй газар: бүлэг ба бүлэг доторх байрлал (0–1)
class ReadingPosition {
  const ReadingPosition(this.chapter, this.offset, this.chapterCount);

  final int chapter;
  final double offset;
  final int chapterCount;

  double get progress => ((chapter + offset) / chapterCount).clamp(0.0, 1.0);
}
