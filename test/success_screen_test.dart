import 'package:flutter_test/flutter_test.dart';
import 'package:unic_form_engine/unic_form_engine.dart';

void main() {
  group('SuccessIcon', () {
    test('fromWire resolve conhecidos e cai em check no desconhecido/nulo', () {
      expect(SuccessIcon.fromWire('CELEBRATION'), SuccessIcon.celebration);
      expect(SuccessIcon.fromWire('TROPHY'), SuccessIcon.trophy);
      expect(SuccessIcon.fromWire('GIFT'), SuccessIcon.gift);
      expect(SuccessIcon.fromWire('???'), SuccessIcon.check);
      expect(SuccessIcon.fromWire(null), SuccessIcon.check);
    });
  });

  group('SuccessScreenConfig', () {
    test('defaults sensatos', () {
      const c = SuccessScreenConfig();
      expect(c.title, SuccessScreenConfig.defaultTitle);
      expect(c.message, SuccessScreenConfig.defaultMessage);
      expect(c.icon, SuccessIcon.check);
      expect(c.buttonLabel, SuccessScreenConfig.defaultButtonLabel);
      expect(c.autoResetSeconds, isNull);
      expect(c.confetti, isFalse);
    });

    test('round-trip toJson/fromJson preserva tudo', () {
      const c = SuccessScreenConfig(
        title: 'Boa!',
        message: 'Recebido.',
        icon: SuccessIcon.trophy,
        buttonLabel: 'Novo',
        autoResetSeconds: 8,
        confetti: true,
      );
      expect(SuccessScreenConfig.fromJson(c.toJson()), c);
    });

    test('fromJson com textos vazios cai nos defaults', () {
      final c = SuccessScreenConfig.fromJson(const {
        'title': '   ',
        'message': '',
        'icon': 'STAR',
        'buttonLabel': null,
        'confetti': true,
      });
      expect(c.title, SuccessScreenConfig.defaultTitle);
      expect(c.message, SuccessScreenConfig.defaultMessage);
      expect(c.icon, SuccessIcon.star);
      expect(c.buttonLabel, SuccessScreenConfig.defaultButtonLabel);
      expect(c.autoResetSeconds, isNull);
      expect(c.confetti, isTrue);
    });

    test('toJson omite autoResetSeconds quando null', () {
      expect(const SuccessScreenConfig().toJson().containsKey('autoResetSeconds'),
          isFalse);
      expect(
        const SuccessScreenConfig(autoResetSeconds: 5)
            .toJson()['autoResetSeconds'],
        5,
      );
    });
  });
}
