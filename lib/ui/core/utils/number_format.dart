/// Supported ways of rendering monetary amounts in the UI.
enum NumberFormatStyle {
  english,
  indian,
  bangla,
  whole,
}

/// A user-facing choice in the "Number Formatting" picker.
class NumberFormatChoice {
  const NumberFormatChoice({
    required this.style,
    required this.label,
    required this.sample,
  });

  final NumberFormatStyle style;
  final String label;
  final String sample;
}

/// Pure number formatting helpers used by every amount displayed in the app.
class AppNumberFormat {
  AppNumberFormat._();

  static const List<NumberFormatChoice> choices = [
    NumberFormatChoice(
      style: NumberFormatStyle.english,
      label: 'English (1,234.56)',
      sample: '1,234.56',
    ),
    NumberFormatChoice(
      style: NumberFormatStyle.indian,
      label: 'Indian (1,23,456.78)',
      sample: '1,23,456.78',
    ),
    NumberFormatChoice(
      style: NumberFormatStyle.bangla,
      label: 'Bangla (১,২৩,৪৫৬.৭৮)',
      sample: '১,২৩,৪৫৬.৭৮',
    ),
    NumberFormatChoice(
      style: NumberFormatStyle.whole,
      label: 'Whole numbers (1,234)',
      sample: '1,234',
    ),
  ];

  /// Formats [value] using [style]. No currency symbol is added.
  static String format(double value, NumberFormatStyle style) {
    final decimals = style == NumberFormatStyle.whole ? 0 : 2;
    final absolute = value.abs().toStringAsFixed(decimals);
    final parts = absolute.split('.');
    final grouped = _group(parts[0], style);
    final body = parts.length > 1 ? '$grouped.${parts[1]}' : grouped;
    final localised = style == NumberFormatStyle.bangla
        ? _toBanglaDigits(body)
        : body;
    return value < 0 ? '-$localised' : localised;
  }

  static String _group(String whole, NumberFormatStyle style) {
    if (whole.length <= 3) return whole;

    if (style == NumberFormatStyle.indian ||
        style == NumberFormatStyle.bangla) {
      final tail = whole.substring(whole.length - 3);
      var head = whole.substring(0, whole.length - 3);
      final groups = <String>[];
      while (head.length > 2) {
        groups.insert(0, head.substring(head.length - 2));
        head = head.substring(0, head.length - 2);
      }
      if (head.isNotEmpty) groups.insert(0, head);
      return '${groups.join(',')},$tail';
    }

    final buffer = StringBuffer();
    for (var i = 0; i < whole.length; i++) {
      if (i > 0 && (whole.length - i) % 3 == 0) buffer.write(',');
      buffer.write(whole[i]);
    }
    return buffer.toString();
  }

  static String _toBanglaDigits(String text) {
    const english = '0123456789';
    const bangla = '০১২৩৪৫৬৭৮৯';
    return text.split('').map((char) {
      final index = english.indexOf(char);
      return index == -1 ? char : bangla[index];
    }).join();
  }
}
