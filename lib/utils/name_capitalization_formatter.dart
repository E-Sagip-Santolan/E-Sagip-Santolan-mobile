import 'package:flutter/services.dart';

/// Formats a person's name so the first letter of each word is capitalized
/// and all subsequent letters in the word are lowercase.
///
/// Words start at index 0 or immediately after a space, hyphen, or apostrophe
/// (e.g. `"juan dela cruz"` -> `"Juan Dela Cruz"`,
/// `"MARVIN SOLEYBAR"` -> `"Marvin Soleybar"`,
/// `"anna-marie"` -> `"Anna-Marie"`).
String formatTitleCaseName(String input) {
  if (input.isEmpty) return input;

  final buffer = StringBuffer();
  var capitalizeNext = true;

  for (var i = 0; i < input.length; i++) {
    final char = input[i];
    if (char == ' ' || char == '-' || char == "'") {
      buffer.write(char);
      capitalizeNext = true;
    } else if (capitalizeNext) {
      buffer.write(char.toUpperCase());
      capitalizeNext = false;
    } else {
      buffer.write(char.toLowerCase());
    }
  }

  return buffer.toString();
}

/// [TextInputFormatter] that enforces title-case capitalization while typing
/// (only the first letter of each word is uppercase, rest lowercase) without
/// disrupting cursor position or IME composing ranges.
class NameCapitalizationFormatter extends TextInputFormatter {
  const NameCapitalizationFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final formatted = formatTitleCaseName(newValue.text);
    if (formatted == newValue.text) {
      return newValue;
    }

    // Preserve selection & composing when code-unit length is unchanged.
    if (formatted.length == newValue.text.length) {
      return newValue.copyWith(text: formatted);
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
