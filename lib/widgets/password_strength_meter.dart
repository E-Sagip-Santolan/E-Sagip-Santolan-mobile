import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Shared strict password policy:
/// - At least 8 characters
/// - At least 1 uppercase letter (A-Z)
/// - At least 1 lowercase letter (a-z)
/// - At least 1 number (0-9)
/// - At least 1 special character (!@#$%^&* etc.)
class PasswordPolicy {
  const PasswordPolicy._();

  static final RegExp _upperRegex = RegExp(r'[A-Z]');
  static final RegExp _lowerRegex = RegExp(r'[a-z]');
  static final RegExp _digitRegex = RegExp(r'[0-9]');
  static final RegExp _specialRegex = RegExp(r'[^A-Za-z0-9\s]');

  static bool hasMinLength(String value) => value.length >= 8;
  static bool hasUppercase(String value) => _upperRegex.hasMatch(value);
  static bool hasLowercase(String value) => _lowerRegex.hasMatch(value);
  static bool hasDigit(String value) => _digitRegex.hasMatch(value);
  static bool hasSpecialChar(String value) => _specialRegex.hasMatch(value);

  static int score(String value) {
    if (value.isEmpty) return 0;
    int s = 0;
    if (hasMinLength(value)) s++;
    if (hasUppercase(value)) s++;
    if (hasLowercase(value)) s++;
    if (hasDigit(value)) s++;
    if (hasSpecialChar(value)) s++;
    return s;
  }

  static String? validate(
    String? value, {
    String requiredMessage = 'Password is required.',
  }) {
    if (value == null || value.isEmpty) {
      return requiredMessage;
    }
    if (!hasMinLength(value)) {
      return 'Password must be at least 8 characters.';
    }
    if (!hasUppercase(value)) {
      return 'Password must include at least one uppercase letter.';
    }
    if (!hasLowercase(value)) {
      return 'Password must include at least one lowercase letter.';
    }
    if (!hasDigit(value)) {
      return 'Password must include at least one number.';
    }
    if (!hasSpecialChar(value)) {
      return 'Password must include at least one special character (!@#\$).';
    }
    return null;
  }
}

/// Live password strength meter with 5-segment progress bar and rule chips.
class PasswordStrengthMeter extends StatelessWidget {
  final TextEditingController controller;

  const PasswordStrengthMeter({
    super.key,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final text = value.text;
        final metLength = PasswordPolicy.hasMinLength(text);
        final metUpper = PasswordPolicy.hasUppercase(text);
        final metLower = PasswordPolicy.hasLowercase(text);
        final metDigit = PasswordPolicy.hasDigit(text);
        final metSpecial = PasswordPolicy.hasSpecialChar(text);
        final score = PasswordPolicy.score(text);

        final (strengthLabel, strengthColor) = switch (score) {
          0 => ('Enter a strong password', AppColors.secondaryText),
          1 || 2 => ('Weak', AppColors.softRedText),
          3 => ('Fair', AppColors.softAmberText),
          4 => ('Good', AppColors.softBlueFg),
          _ => ('Strong', AppColors.softGreenText),
        };

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: List.generate(5, (index) {
                      final active = index < score;
                      return Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          height: 4.5,
                          margin: EdgeInsets.only(right: index < 4 ? 4 : 0),
                          decoration: BoxDecoration(
                            color: active
                                ? strengthColor
                                : AppColors.elevatedSurface,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  strengthLabel,
                  style: TextStyle(
                    color: strengthColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _ruleChip('8+ chars', metLength),
                _ruleChip('Uppercase', metUpper),
                _ruleChip('Lowercase', metLower),
                _ruleChip('Number', metDigit),
                _ruleChip('Special (!@#\$)', metSpecial),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _ruleChip(String label, bool met) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: met ? AppColors.softGreenBg : AppColors.elevatedSurface,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: met ? AppColors.softGreenBorder : AppColors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            met ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
            size: 12,
            color: met ? AppColors.softGreenText : AppColors.secondaryText,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: met ? AppColors.softGreenText : AppColors.secondaryText,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
