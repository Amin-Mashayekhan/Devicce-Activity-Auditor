import 'package:auditor_lib/src/core/ui/app_theme.dart';
import 'package:auditor_lib/src/core/ui/formatters.dart';
import 'package:auditor_lib/src/features/about/domain/project_info.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Who makes Ayna, how to reach them and how to support the project.
///
/// Every value can be copied; nothing is opened. The app makes no network
/// connection of its own, and opening links would need a plugin.
class ProjectScreen extends StatelessWidget {
  const ProjectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final language = Localizations.localeOf(context).languageCode;
    final name = language == 'fa' || language == 'ar'
        ? ProjectInfo.authorNameFa
        : ProjectInfo.authorNameLatin;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.projectScreenTitle)),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: Insets.xl),
          child: ReadableWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionTitle(l10n.projectAuthorTitle),
                _Paragraph(l10n.projectAuthorIntro),
                _CopyRow(
                  icon: Icons.person_outline,
                  label: l10n.projectContactName,
                  value: name,
                ),
                _CopyRow(
                  icon: Icons.code,
                  label: l10n.projectContactGithub,
                  value: ProjectInfo.authorGithub,
                ),
                _CopyRow(
                  icon: Icons.send_outlined,
                  label: l10n.projectContactTelegram,
                  value: ProjectInfo.authorTelegram,
                ),
                _CopyRow(
                  icon: Icons.email_outlined,
                  label: l10n.projectContactEmail,
                  value: ProjectInfo.authorEmail,
                ),
                if (ProjectInfo.authorPhone.isNotEmpty)
                  _CopyRow(
                    icon: Icons.phone_outlined,
                    label: l10n.projectContactPhone,
                    value: ProjectInfo.authorPhone,
                    note: l10n.projectPhoneNote,
                  ),
                _Paragraph(l10n.projectLicenceNote),
                SectionTitle(l10n.supportTitle),
                _Paragraph(l10n.supportIntro),
                _SupportCard(
                  title: l10n.supportCardTitle,
                  availability: l10n.supportCardCountries,
                  children: [
                    _CopyRow(
                      icon: Icons.credit_card,
                      label: l10n.supportCardNumberLabel,
                      value: ProjectInfo.bankCardGrouped,
                      copies: ProjectInfo.bankCard,
                    ),
                  ],
                ),
                _SupportCard(
                  title: l10n.supportCryptoTitle,
                  availability: l10n.supportCryptoCountries,
                  warning: l10n.supportCryptoWarning,
                  children: [
                    ListTile(
                      leading: const Icon(Icons.hub_outlined),
                      title: Text(l10n.supportCryptoNetworkLabel),
                      subtitle: Text(l10n.supportCryptoNetworkValue),
                    ),
                    _CopyRow(
                      icon: Icons.account_balance_wallet_outlined,
                      label: l10n.supportCryptoAddressLabel,
                      value: ProjectInfo.usdtAddress,
                    ),
                  ],
                ),
                _Paragraph(l10n.supportCheckNote),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Paragraph extends StatelessWidget {
  const _Paragraph(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Insets.m,
        vertical: Insets.s,
      ),
      child: Text(
        text,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// One labelled value with a copy button. Values (addresses, numbers) are
/// written left to right in every language, and line up with the label.
class _CopyRow extends StatelessWidget {
  const _CopyRow({
    required this.icon,
    required this.label,
    required this.value,
    this.copies,
    this.note,
  });

  final IconData icon;
  final String label;

  /// What is shown.
  final String value;

  /// What is copied, when it differs from [value] (a card number shown in
  /// groups of four is copied without the spaces).
  final String? copies;

  final String? note;

  Future<void> _copy(BuildContext context) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    var copied = true;
    try {
      await Clipboard.setData(ClipboardData(text: copies ?? value));
    } on PlatformException {
      copied = false;
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(copied ? l10n.projectCopied : l10n.projectCopyFailed),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SelectableText(
            value,
            textDirection: TextDirection.ltr,
            textAlign: rtl ? TextAlign.right : TextAlign.left,
            style: theme.textTheme.bodyLarge,
          ),
          if (note != null)
            Padding(
              padding: const EdgeInsets.only(top: Insets.xs),
              child: Text(note!),
            ),
        ],
      ),
      trailing: IconButton(
        icon: const Icon(Icons.copy_outlined),
        tooltip: context.l10n.projectCopy,
        onPressed: () => _copy(context),
      ),
    );
  }
}

/// One way to give: where it works, its values, and any warning.
class _SupportCard extends StatelessWidget {
  const _SupportCard({
    required this.title,
    required this.availability,
    required this.children,
    this.warning,
  });

  final String title;
  final String availability;
  final List<Widget> children;
  final String? warning;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: Insets.m,
        vertical: Insets.s,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Insets.s),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Insets.m),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: Insets.xs),
                  Text(
                    '${l10n.supportAvailableIn} $availability',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            ...children,
            if (warning != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Insets.m),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.warning_amber_outlined,
                      color: theme.colorScheme.error,
                    ),
                    const SizedBox(width: Insets.s),
                    Expanded(
                      child: Text(
                        warning!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
