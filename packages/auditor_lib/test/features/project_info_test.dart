import 'package:auditor_lib/src/features/about/domain/project_info.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the card number is shown in groups of four and nothing else', () {
    expect(ProjectInfo.bankCard, matches(RegExp(r'^\d{16}$')));
    expect(ProjectInfo.bankCardGrouped, matches(RegExp(r'^(\d{4} ){3}\d{4}$')));
    expect(
      ProjectInfo.bankCardGrouped.replaceAll(' ', ''),
      ProjectInfo.bankCard,
    );
  });

  test('the wallet address has the form of a BEP20 address', () {
    expect(ProjectInfo.usdtAddress, matches(RegExp(r'^0x[0-9a-fA-F]{40}$')));
  });

  test('contact values have their expected shapes', () {
    expect(
      ProjectInfo.authorEmail,
      matches(RegExp(r'^[^@\s]+@[^@\s]+\.[a-z]+$')),
    );
    expect(ProjectInfo.authorTelegram, startsWith('@'));
    expect(Uri.parse(ProjectInfo.authorGithub).host, 'github.com');
    expect(ProjectInfo.authorPhone, matches(RegExp(r'^(\+\d{8,15})?$')));
  });
}
