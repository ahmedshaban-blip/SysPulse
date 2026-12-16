import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/core/theme/quvlox_tokens.dart';
import 'package:syspulse/core/windows/protected_system_whitelist.dart';

void main() {
  test('ProtectedSystemWhitelist protects critical Windows processes', () {
    expect(ProtectedSystemWhitelist.isProtected('csrss.exe'), isTrue);
    expect(ProtectedSystemWhitelist.isProtected('lsass.exe'), isTrue);
    expect(ProtectedSystemWhitelist.isProtected('svchost.exe'), isTrue);
    expect(ProtectedSystemWhitelist.isProtected('explorer.exe'), isTrue);
    expect(ProtectedSystemWhitelist.isProtected('System', pid: 4), isTrue);
    expect(ProtectedSystemWhitelist.isProtected('brave.exe'), isFalse);
    expect(ProtectedSystemWhitelist.isProtected('chrome.exe'), isFalse);
  });

  test('QuvloxTokens defines light and dark palette tokens', () {
    expect(QuvloxTokens.light.background, const Color(0xFFF8FAFC));
    expect(QuvloxTokens.dark.background, const Color(0xFF081217));
    expect(QuvloxTokens.light.primary, const Color(0xFF0F4C5C));
    expect(QuvloxTokens.dark.primary, const Color(0xFF16A37F));
  });
}
