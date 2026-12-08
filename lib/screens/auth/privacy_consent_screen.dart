import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../guide/guide_screen.dart' show kGuidePrivacyAndSafetyNote;

class PrivacyConsentScreen extends StatefulWidget {
  /// When true, renders a view-only Privacy & Security screen for signed-in
  /// volunteers (hiding registration copy, consent checkboxes, and
  /// Accept/Decline buttons).
  final bool viewOnly;

  const PrivacyConsentScreen({
    super.key,
    this.viewOnly = false,
  });

  @override
  State<PrivacyConsentScreen> createState() => _PrivacyConsentScreenState();
}

class _PrivacyConsentScreenState extends State<PrivacyConsentScreen> {
  static const _logoAsset = 'assets/images/e-sagip_logo.png';
  static const _primaryBlue = Color(0xFF2563EB);
  static const _buttonBlue = Color(0xFF3B82F6);
  static const _brandBlue = Color(0xFF1D4ED8);
  static Color get _softBlue => AppColors.softBlueBg;
  static Color get _badgeBlue => AppColors.softBlueBg;
  static Color get _darkHeading => AppColors.darkHeading;

  bool _isEnglish = true;
  bool _confirmResident = false;
  bool _confirmConsent = false;
  bool _confirmVoluntary = false;

  bool get _allAccepted =>
      _confirmResident && _confirmConsent && _confirmVoluntary;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Top brand bar
                  Row(
                    children: [
                      _buildLogoBrand(),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: () => widget.viewOnly
                            ? Navigator.pop(context)
                            : Navigator.pop(context, false),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.secondaryText,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                        ),
                        icon: const Icon(Icons.arrow_back, size: 16),
                        label: Text(
                          widget.viewOnly
                              ? (_isEnglish
                                  ? 'Back to profile'
                                  : 'Bumalik sa profile')
                              : (_isEnglish
                                  ? 'Back to login'
                                  : 'Bumalik sa login'),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Shield badge
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: _badgeBlue,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.verified_user_outlined,
                        size: 28,
                        color: _primaryBlue,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  Text(
                    widget.viewOnly
                        ? (_isEnglish
                            ? 'PRIVACY & SECURITY'
                            : 'PRIVACY AT SEGURIDAD')
                        : (_isEnglish
                            ? 'DATA PRIVACY & CONSENT'
                            : 'DATA PRIVACY AT PAHINTULOT'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: _primaryBlue,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(height: 8),

                  Text(
                    widget.viewOnly
                        ? (_isEnglish
                            ? 'Privacy & Security'
                            : 'Privacy at Seguridad')
                        : (_isEnglish
                            ? 'Before you register'
                            : 'Bago ka magparehistro'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _darkHeading,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      _isEnglish
                          ? 'Review how Barangay Santolan BDRRMC collects, uses, and protects your volunteer information under RA 10173.'
                          : 'Basahin kung paano kinokolekta, ginagamit, at pinoprotektahan ng Barangay Santolan BDRRMC ang iyong datos sa ilalim ng RA 10173.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 12,
                        height: 1.45,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Language toggle pill
                  _buildLanguageToggle(),
                  const SizedBox(height: 20),

                  // Main white card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.border),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isEnglish
                              ? 'WHAT WE COLLECT & WHY'
                              : 'ANO ANG KINOKOLEKTA AT BAKIT',
                          style: TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.9,
                          ),
                        ),
                        const SizedBox(height: 16),

                        _buildInfoRow(
                          icon: Icons.badge_outlined,
                          title: _isEnglish
                              ? 'What we collect & why'
                              : 'Mga datos na kinokolekta',
                          body: _isEnglish
                              ? 'Name, email, contact number, Santolan address, birthdate, skills, availability, and training to verify 18+ residency and coordinate disaster response.'
                              : 'Pangalan, email, contact number, address sa Santolan, petsa ng kapanganakan, kasanayan, availability, at pagsasanay para sa 18+ residency at pagtugon sa sakuna.',
                        ),
                        const SizedBox(height: 16),

                        _buildInfoRow(
                          icon: Icons.lock_outline_rounded,
                          title: _isEnglish
                              ? 'BDRRMC administrators only'
                              : 'Para sa BDRRMC admins lamang',
                          body: _isEnglish
                              ? 'Only authorized Barangay Santolan BDRRMC administrators can view your personal details. Your data is never shared publicly.'
                              : 'Mga awtorisadong administrator lamang ng Barangay Santolan BDRRMC ang makakakita ng iyong personal na detalye.',
                        ),
                        const SizedBox(height: 16),

                        _buildInfoRow(
                          icon: Icons.notifications_none_rounded,
                          title: _isEnglish
                              ? 'Voluntary & your data rights'
                              : 'Boluntaryo at karapatan sa datos',
                          body: _isEnglish
                              ? 'Taking part is completely voluntary. You may ask Barangay Santolan BDRRMC to correct or delete your information at any time.'
                              : 'Boluntaryo ang pagsali. Maaari kang humiling na itama o burahin ang iyong impormasyon anumang oras sa Barangay Santolan BDRRMC.',
                        ),
                        const SizedBox(height: 16),

                        _buildInfoRow(
                          icon: Icons.smart_toy_outlined,
                          title: _isEnglish
                              ? 'E-Sagip Guide AI Assistant'
                              : 'E-Sagip Guide (Katulong na AI)',
                          body: _isEnglish
                              ? kGuidePrivacyAndSafetyNote
                              : 'Ang mga sagot ay mula sa aprubadong impormasyon ng barangay, ngunit maaaring hindi tumpak ang mga sagot ng AI, kaya laging i-double check ang mahahalagang tagubilin sa kaligtasan. Sa emerhensiya, tumawag sa 911. Ang mga tanong sa Guide ay pinoproseso ng Google Gemini service, at maaaring gamitin ito ng Google upang mapabuti ang kanilang mga produkto. Huwag maglagay ng personal na detalye.',
                        ),
                        const SizedBox(height: 16),

                        _buildInfoRow(
                          icon: Icons.restore_outlined,
                          title: _isEnglish
                              ? 'Account lifecycle & 60-day recovery'
                              : 'Tagal ng account at 60-araw na pagbawi',
                          body: _isEnglish
                              ? 'You may deactivate your account anytime from Profile. Deactivated accounts have a 60-day recovery window through Barangay Santolan BDRRMC before personal data is permanently anonymized under RA 10173. Inactive accounts may be archived after 12 months.'
                              : 'Maaari mong i-deactivate ang iyong account anumang oras sa Profile. May 60 araw kang palugit sa Barangay Santolan BDRRMC upang maibalik ito bago tuluyang i-anonymize ang personal na datos sa ilalim ng RA 10173.',
                        ),
                        const SizedBox(height: 16),

                        _buildInfoRow(
                          icon: Icons.offline_pin_outlined,
                          title: _isEnglish
                              ? 'Offline local storage'
                              : 'Offline na lokal na imbakan',
                          body: _isEnglish
                              ? 'Active tasks, emergency contacts, evacuation centers, preparedness tips, and offline check-in/out records are temporarily saved on your device so you can keep using E-Sagip without signal and sync when reconnected.'
                              : 'Ang mga aktibong gawain, emergency contacts, evacuation centers, preparedness tips, at offline check-in/out ay pansamantalang sine-save sa iyong device upang magamit kahit walang signal at ma-sync pagbalik ng koneksyon.',
                        ),

                        Padding(
                          padding: EdgeInsets.symmetric(vertical: 18),
                          child: Divider(height: 1, color: AppColors.border),
                        ),

                        if (widget.viewOnly) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(13),
                            decoration: BoxDecoration(
                              color: AppColors.softGreenBg,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppColors.softGreenBorder,
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Padding(
                                  padding: EdgeInsets.only(top: 1),
                                  child: Icon(
                                    Icons.check_circle_outline_rounded,
                                    size: 18,
                                    color: Color(0xFF15803D),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _isEnglish
                                            ? 'Consent on file · Policy v1.1'
                                            : 'Nakatala ang pahintulot · Policy v1.1',
                                        style: TextStyle(
                                          color: AppColors.softGreenText,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _isEnglish
                                            ? 'You accepted this privacy notice when you registered as a Barangay Santolan volunteer.'
                                            : 'Tinanggap mo ang abisong ito nang magparehistro ka bilang boluntaryo ng Barangay Santolan.',
                                        style: TextStyle(
                                          color: AppColors.softGreenText,
                                          fontSize: 11,
                                          height: 1.4,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            height: 46,
                            child: OutlinedButton.icon(
                              onPressed: () => Navigator.pop(context),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _primaryBlue,
                                side: BorderSide(
                                  color: AppColors.softBlueBorder,
                                ),
                                backgroundColor: _softBlue,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              icon: const Icon(Icons.arrow_back, size: 17),
                              label: Text(
                                _isEnglish
                                    ? 'Back to profile'
                                    : 'Bumalik sa profile',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ] else ...[
                          _buildConsentTile(
                            value: _confirmResident,
                            text: _isEnglish
                                ? 'I confirm that I am at least 18 years old and a resident of Barangay Santolan, Pasig City.'
                                : 'Kinukumpirma kong ako ay 18 taong gulang pataas at residente ng Barangay Santolan, Pasig City.',
                            onChanged: (v) =>
                                setState(() => _confirmResident = v),
                          ),
                          const SizedBox(height: 10),

                          _buildConsentTile(
                            value: _confirmConsent,
                            text: _isEnglish
                                ? 'I consent to Barangay Santolan BDRRMC collecting and using my information for E-Sagip volunteer coordination.'
                                : 'Sumasang-ayon akong kolektahin at gamitin ng Barangay Santolan BDRRMC ang aking impormasyon para sa E-Sagip.',
                            onChanged: (v) =>
                                setState(() => _confirmConsent = v),
                          ),
                          const SizedBox(height: 10),

                          _buildConsentTile(
                            value: _confirmVoluntary,
                            text: _isEnglish
                                ? 'I understand that volunteering is voluntary and I may request to correct or delete my data at any time.'
                                : 'Nauunawaan kong boluntaryo ito at maaari kong ipatama o ipabura ang aking datos anumang oras.',
                            onChanged: (v) =>
                                setState(() => _confirmVoluntary = v),
                          ),
                          const SizedBox(height: 20),

                          // Accept & Continue button
                          Container(
                            width: double.infinity,
                            height: 48,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: _allAccepted
                                  ? [
                                      BoxShadow(
                                        color:
                                            _buttonBlue.withValues(alpha: 0.35),
                                        blurRadius: 12,
                                        offset: const Offset(0, 5),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: _buttonBlue,
                                disabledBackgroundColor:
                                    const Color(0xFFCBD5E1),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: _allAccepted
                                  ? () => Navigator.pop(context, true)
                                  : null,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    _isEnglish
                                        ? 'Accept & Continue'
                                        : 'Sumang-ayon at Magpatuloy',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Icon(Icons.arrow_forward, size: 17),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          Center(
                            child: TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.secondaryText,
                              ),
                              child: Text(
                                _isEnglish
                                    ? 'Decline and return to login'
                                    : 'Tanggihan at bumalik sa login',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // RA 10173 footer card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.elevatedSurface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 1),
                          child: Icon(
                            Icons.shield_outlined,
                            size: 18,
                            color: _primaryBlue,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Data Privacy Act (RA 10173)',
                                style: TextStyle(
                                  color: AppColors.primaryText,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _isEnglish
                                    ? 'Policy v1.1 · Contact Barangay Santolan BDRRMC anytime to correct, restore (within 60 days), or delete your volunteer records.'
                                    : 'Policy v1.1 · Makipag-ugnayan sa Barangay Santolan BDRRMC anumang oras upang itama, ibalik (sa loob ng 60 araw), o burahin ang iyong datos.',
                                style: TextStyle(
                                  color: AppColors.secondaryText,
                                  fontSize: 10.5,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogoBrand() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.asset(
            _logoAsset,
            width: 34,
            height: 34,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: const Color(0xFF003B36),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.volunteer_activism,
                size: 18,
                color: AppColors.accentOrange,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          'E-Sagip',
          style: TextStyle(
            color: AppColors.isDark ? Colors.white : _brandBlue,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _buildLanguageToggle() {
    Widget chip(String label, bool selected, VoidCallback onTap) {
      return GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? _primaryBlue : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AppColors.secondaryText,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.elevatedSurface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          chip('English', _isEnglish, () => setState(() => _isEnglish = true)),
          chip(
              'Filipino', !_isEnglish, () => setState(() => _isEnglish = false)),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String title,
    required String body,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: _softBlue,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, size: 19, color: _primaryBlue),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: _darkHeading,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                body,
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 11.5,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildConsentTile({
    required bool value,
    required String text,
    required ValueChanged<bool> onChanged,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => onChanged(!value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: value ? _softBlue : AppColors.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: value ? AppColors.softBlueBorder : AppColors.border,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 22,
              height: 22,
              child: Checkbox(
                value: value,
                activeColor: _primaryBlue,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
                onChanged: (v) => onChanged(v ?? false),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: AppColors.primaryText,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
