/// A short motivational quote shown on the Home screen.
class Quote {
  const Quote({required this.text, required this.author});

  final String text;
  final String author;

  /// Reads the DummyJSON shape: `{"id": 1, "quote": "...", "author": "..."}`.
  factory Quote.fromJson(Map<String, dynamic> json) {
    final text = (json['quote'] as String?)?.trim() ?? '';
    final author = (json['author'] as String?)?.trim() ?? '';
    if (text.isEmpty) {
      throw const FormatException('Quote text is missing');
    }
    return Quote(text: text, author: author.isEmpty ? 'Unknown' : author);
  }
}
