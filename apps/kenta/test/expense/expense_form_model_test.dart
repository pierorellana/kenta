import 'package:core_storage/core_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kenta/src/expense/expense_form_model.dart';
import 'package:split_engine/split_engine.dart';

MemberRow member(String id, String name, int position, {bool me = false}) =>
    MemberRow(
      id: id,
      groupId: 'g',
      name: name,
      paymentInfo: '',
      isMe: me,
      position: position,
      updatedAt: DateTime.utc(2026),
    );

final members = [
  member('me', 'Tú', 0, me: true),
  member('ana', 'Ana', 1),
  member('luis', 'Luis', 2),
  member('carla', 'Carla', 3),
];

ExpenseFormModel newModel({Currency currency = usd}) => ExpenseFormModel(
  members: members,
  baseCurrency: currency,
  now: DateTime(2026, 12, 22, 15, 30),
);

void main() {
  group('defaults (4 taps or fewer)', () {
    test('"Tú" pays, everyone shares equally, today', () {
      final m = newModel();
      expect(m.payerIds, {'me'});
      expect(m.participantIds, {'me', 'ana', 'luis', 'carla'});
      expect(m.splitType, SplitType.equal);
      expect(m.date, DateTime(2026, 12, 22));
      expect(m.problem, FormProblem.amount);
    });

    test('typing amount and concept is enough to save', () {
      final m = newModel()
        ..setAmountText('68')
        ..setDescription('Cena en Olón');
      expect(m.problem, isNull);
      final draft = m.toDraft('g')!;
      expect(draft.breakdown.amountMinor, 6800);
      expect(draft.breakdown.shares.map((s) => s.shareMinor), [
        1700,
        1700,
        1700,
        1700,
      ]);
      expect(draft.breakdown.payers.single.memberId, 'me');
      expect(draft.description, 'Cena en Olón');
    });
  });

  group('problems are reported in a helpful order', () {
    test('amount first, then concept', () {
      final m = newModel();
      expect(m.problem, FormProblem.amount);
      m.setAmountText('0');
      expect(m.problem, FormProblem.amount);
      m.setAmountText('abc');
      expect(m.problem, FormProblem.amount);
      m.setAmountText('10');
      expect(m.problem, FormProblem.description);
      m.setDescription('   ');
      expect(m.problem, FormProblem.description);
      m.setDescription('Taxi');
      expect(m.problem, isNull);
      expect(m.canSave, isTrue);
    });

    test('nobody to split with', () {
      final m = newModel()
        ..setAmountText('10')
        ..setDescription('x');
      for (final id in ['me', 'ana', 'luis', 'carla']) {
        m.toggleParticipant(id, included: false);
      }
      expect(m.problem, FormProblem.participants);
      expect(m.toDraft('g'), isNull);
    });
  });

  group('rounding and ties follow the group order', () {
    test('USD 100.00 among 3: the extra cent goes to the first', () {
      final m = newModel()
        ..setAmountText('100')
        ..setDescription('x')
        ..toggleParticipant('carla', included: false);
      expect(
        m.toDraft('g')!.breakdown.shares.map((s) => s.shareMinor).toList(),
        [3334, 3333, 3333],
      );
    });

    test('previewShares shows the live amounts', () {
      final m = newModel()..setAmountText('10');
      expect(m.previewShares, {
        'me': 250,
        'ana': 250,
        'luis': 250,
        'carla': 250,
      });
      m.toggleParticipant('carla', included: false);
      expect(m.previewShares.values.fold<int>(0, (a, b) => a + b), 1000);
      expect(m.previewShares.containsKey('carla'), isFalse);
    });

    test('zero-decimal currency', () {
      final jpy = kCurrencies.firstWhere((c) => c.code == 'JPY');
      final m = newModel(currency: jpy)
        ..setAmountText('1000')
        ..setDescription('Ramen')
        ..toggleParticipant('carla', included: false);
      final shares = m.toDraft('g')!.breakdown.shares;
      expect(shares.map((s) => s.shareMinor), [334, 333, 333]);
      m.setAmountText('10.5');
      expect(m.problem, FormProblem.amount, reason: 'decimals not allowed');
    });
  });

  group('several payers', () {
    test('amounts must add up to the total', () {
      final m = newModel()
        ..setAmountText('100')
        ..setDescription('Hospedaje')
        ..togglePayer('ana', paid: true)
        ..setPayerAmountText('me', '60')
        ..setPayerAmountText('ana', '30');
      expect(m.hasSeveralPayers, isTrue);
      expect(m.problem, FormProblem.payersSum);
      expect(m.payersRemaining, 1000);
      m.setPayerAmountText('ana', '40');
      expect(m.payersRemaining, 0);
      expect(m.problem, isNull);
      final payers = m.toDraft('g')!.breakdown.payers;
      expect(payers.map((p) => (p.memberId, p.paidMinor)), [
        ('me', 6000),
        ('ana', 4000),
      ]);
    });

    test('paying too much is reported as negative remaining', () {
      final m = newModel()
        ..setAmountText('100')
        ..setDescription('x')
        ..togglePayer('ana', paid: true)
        ..setPayerAmountText('me', '80')
        ..setPayerAmountText('ana', '40');
      expect(m.payersRemaining, -2000);
      expect(m.problem, FormProblem.payersSum);
    });

    test('a ticked payer without an amount is simply not a payer', () {
      final m = newModel()
        ..setAmountText('50')
        ..setDescription('x')
        ..togglePayer('ana', paid: true)
        ..setPayerAmountText('me', '50');
      expect(m.problem, isNull);
      expect(m.toDraft('g')!.breakdown.payers.single.memberId, 'me');
    });

    test('unticking down to one payer pays the whole amount again', () {
      final m = newModel()
        ..setAmountText('50')
        ..setDescription('x')
        ..togglePayer('ana', paid: true)
        ..setPayerAmountText('me', '20')
        ..setPayerAmountText('ana', '30')
        ..togglePayer('me', paid: false);
      expect(m.payerIds, {'ana'});
      expect(m.payerAmountText, isEmpty);
      expect(m.toDraft('g')!.breakdown.payers.single.paidMinor, 5000);
    });

    test('there is always at least one payer', () {
      final m = newModel()..togglePayer('me', paid: false);
      expect(m.payerIds, {'me'});
    });

    test('setSinglePayer replaces everybody', () {
      final m = newModel()
        ..togglePayer('ana', paid: true)
        ..setSinglePayer('luis');
      expect(m.payerIds, {'luis'});
    });
  });

  group('split types', () {
    test('exact amounts start from the equal split and must add up', () {
      final m = newModel()
        ..setAmountText('10')
        ..setDescription('x')
        ..setSplitType(SplitType.exact);
      expect(m.weightText[SplitType.exact], {
        'me': '2.50',
        'ana': '2.50',
        'luis': '2.50',
        'carla': '2.50',
      });
      expect(m.problem, isNull);
      m.setWeightText('me', '4');
      expect(m.splitRemaining, -150);
      expect(m.problem, FormProblem.splitSum);
      m.setWeightText('carla', '1');
      expect(m.splitRemaining, 0);
      expect(m.problem, isNull);
      expect(m.toDraft('g')!.breakdown.shares.map((s) => s.shareMinor), [
        400,
        250,
        250,
        100,
      ]);
    });

    test('percentages start at 33.33 / 33.33 / 33.34 and must reach 100', () {
      final m = newModel()
        ..setAmountText('100')
        ..setDescription('x')
        ..toggleParticipant('carla', included: false)
        ..setSplitType(SplitType.percent);
      expect(m.weightText[SplitType.percent], {
        'me': '33.34',
        'ana': '33.33',
        'luis': '33.33',
      });
      expect(m.problem, isNull);
      m.setWeightText('me', '50');
      expect(m.splitRemaining, -1666);
      expect(m.problem, FormProblem.splitSum);
      m.setWeightText('ana', '30');
      m.setWeightText('luis', '20');
      expect(m.splitRemaining, 0);
      expect(m.toDraft('g')!.breakdown.shares.map((s) => s.shareMinor), [
        5000,
        3000,
        2000,
      ]);
    });

    test('shares start at 1 each; 2:1:1 of 10.00 is 5.00 / 2.50 / 2.50', () {
      final m = newModel()
        ..setAmountText('10')
        ..setDescription('x')
        ..toggleParticipant('carla', included: false)
        ..setSplitType(SplitType.shares)
        ..setWeightText('me', '2');
      expect(m.toDraft('g')!.breakdown.shares.map((s) => s.shareMinor), [
        500,
        250,
        250,
      ]);
    });

    test('shares with no values at all', () {
      final m = newModel()
        ..setAmountText('10')
        ..setDescription('x')
        ..setSplitType(SplitType.shares);
      for (final id in ['me', 'ana', 'luis', 'carla']) {
        m.setWeightText(id, '');
      }
      expect(m.problem, FormProblem.participants);
    });

    test('someone left at 0 or empty is excluded from a non-equal split', () {
      final m = newModel()
        ..setAmountText('10')
        ..setDescription('x')
        ..setSplitType(SplitType.shares)
        ..setWeightText('ana', '0')
        ..setWeightText('luis', '');
      final ids = m.toDraft('g')!.breakdown.shares.map((s) => s.memberId);
      expect(ids, ['me', 'carla']);
    });

    test('each type keeps what the user typed when switching tabs', () {
      final m = newModel()
        ..setAmountText('10')
        ..setSplitType(SplitType.shares)
        ..setWeightText('me', '3')
        ..setSplitType(SplitType.equal)
        ..setSplitType(SplitType.shares);
      expect(m.weightText[SplitType.shares]!['me'], '3');
    });

    test('exact amounts typed with the amount empty do not crash', () {
      final m = newModel()..setSplitType(SplitType.exact);
      expect(m.weightText[SplitType.exact], isEmpty);
      expect(m.problem, FormProblem.amount);
    });
  });

  group('editing', () {
    ExpenseDetail detail({
      required SplitType type,
      required List<(String, int, int)> shares,
      List<(String, int)> payers = const [('ana', 6800)],
    }) => ExpenseDetail(
      expense: ExpenseRow(
        id: 'e1',
        groupId: 'g',
        description: 'Cena en Olón',
        amountMinor: 6800,
        currency: 'USD',
        rateToBase: kRateScale,
        amountBaseMinor: 6800,
        date: DateTime.utc(2026, 12, 19, 12),
        category: 'food',
        note: 'sin propina',
        createdAt: DateTime.utc(2026, 12, 19),
        updatedAt: DateTime.utc(2026, 12, 19),
      ),
      payers: [
        for (final p in payers)
          ExpensePayerRow(
            expenseId: 'e1',
            memberId: p.$1,
            paidMinor: p.$2,
            paidBaseMinor: p.$2,
          ),
      ],
      shares: [
        for (final s in shares)
          ExpenseShareRow(
            expenseId: 'e1',
            memberId: s.$1,
            shareMinor: s.$2,
            splitType: type,
            weight: s.$3,
          ),
      ],
    );

    test('loads an equal split', () {
      final m = ExpenseFormModel(
        members: members,
        baseCurrency: usd,
        editing: detail(
          type: SplitType.equal,
          shares: [('me', 3400, 1), ('ana', 3400, 1)],
        ),
      );
      expect(m.description, 'Cena en Olón');
      expect(m.amountText, '68.00');
      expect(m.category, ExpenseCategory.food);
      expect(m.note, 'sin propina');
      expect(m.payerIds, {'ana'});
      expect(m.participantIds, {'me', 'ana'});
      expect(m.splitType, SplitType.equal);
      expect(m.problem, isNull);
    });

    test('loads percentages and several payers', () {
      final m = ExpenseFormModel(
        members: members,
        baseCurrency: usd,
        editing: detail(
          type: SplitType.percent,
          shares: [('me', 4760, 7000), ('ana', 2040, 3000)],
          payers: [('me', 4000), ('ana', 2800)],
        ),
      );
      expect(m.splitType, SplitType.percent);
      expect(m.weightText[SplitType.percent], {'me': '70.00', 'ana': '30.00'});
      expect(m.payerAmountText, {'me': '40.00', 'ana': '28.00'});
      expect(m.problem, isNull);
      final draft = m.toDraft('g', id: 'e1')!;
      expect(draft.id, 'e1');
      expect(draft.breakdown.shares.map((s) => s.shareMinor), [4760, 2040]);
    });

    test('loads exact amounts and shares', () {
      final exact = ExpenseFormModel(
        members: members,
        baseCurrency: usd,
        editing: detail(
          type: SplitType.exact,
          shares: [('me', 2800, 2800), ('luis', 4000, 4000)],
        ),
      );
      expect(exact.weightText[SplitType.exact], {
        'me': '28.00',
        'luis': '40.00',
      });
      expect(exact.problem, isNull);
      final shares = ExpenseFormModel(
        members: members,
        baseCurrency: usd,
        editing: detail(
          type: SplitType.shares,
          shares: [('me', 4533, 2), ('ana', 2267, 1)],
        ),
      );
      expect(shares.weightText[SplitType.shares], {'me': '2', 'ana': '1'});
    });
  });

  test('notifies listeners on every change', () {
    final m = newModel();
    var count = 0;
    m.addListener(() => count++);
    m
      ..setAmountText('1')
      ..setDescription('a')
      ..setNote('n')
      ..setCategory(ExpenseCategory.food)
      ..setDate(DateTime(2026, 12, 1))
      ..setSplitType(SplitType.shares)
      ..toggleParticipant('ana', included: false);
    expect(count, 7);
    expect(m.date, DateTime(2026, 12, 1));
  });

  group('another currency (Pro)', () {
    final eur = currencyByCode('EUR')!;
    final jpy = currencyByCode('JPY')!;

    test('the group currency needs no rate', () {
      final m = newModel();
      expect(m.isForeign, isFalse);
      expect(m.rateScaled, kRateScale);
      expect(m.amountBaseMinor, isNull); // no amount yet
    });

    test('a foreign amount needs a rate before anything else', () {
      final m = newModel()
        ..setCurrency(eur)
        ..setAmountText('100')
        ..setDescription('Hotel');
      expect(m.isForeign, isTrue);
      expect(m.problem, FormProblem.rate);
      m.setRateText('abc');
      expect(m.problem, FormProblem.rate);
      m.setRateText('0');
      expect(m.problem, FormProblem.rate);
      m.setRateText('1.085');
      expect(m.problem, isNull);
    });

    test('a rate that makes the amount absurd is refused as a typo', () {
      final m = newModel()
        ..setCurrency(eur)
        ..setAmountText('999999999.99')
        ..setDescription('Hotel')
        ..setRateText('9999999');
      expect(m.problem, FormProblem.rate);
      m.setRateText('1.1');
      expect(m.problem, isNull);
    });

    test('switching currency never keeps the previous rate', () {
      final m = newModel()
        ..setCurrency(eur)
        ..setRateText('1.1')
        ..setCurrency(jpy);
      expect(m.rateText, isEmpty);
      m
        ..setRateText('0.0067')
        ..setCurrency(usd);
      expect(m.rateText, isEmpty);
    });

    test('converts once, with integers: 100.00 EUR at 1.085 is 108.50 USD', () {
      final m = newModel()
        ..setCurrency(eur)
        ..setAmountText('100')
        ..setRateText('1.085')
        ..setDescription('Hotel');
      expect(m.rateScaled, 1085000);
      expect(m.amountBaseMinor, 10850);
      final draft = m.toDraft('g')!;
      expect(draft.currency.code, 'EUR');
      expect(draft.breakdown.amountMinor, 10000);
      expect(draft.breakdown.amountBaseMinor, 10850);
      expect(draft.breakdown.rateScaled, 1085000);
      // The shares add up to the converted amount, to the cent.
      expect(
        draft.breakdown.shares.fold<int>(0, (a, b) => a + b.shareMinor),
        10850,
      );
      expect(
        draft.breakdown.payers.fold<int>(0, (a, b) => a + b.paidBaseMinor),
        10850,
      );
    });

    test('rounds half up exactly once: 33.33 EUR at 1.0855', () {
      final m = newModel()
        ..setCurrency(eur)
        ..setAmountText('33.33')
        ..setRateText('1.0855')
        ..setDescription('Taxi');
      // 3333 * 1.0855 = 3617.9715 -> 3618
      expect(m.amountBaseMinor, 3618);
      expect(
        m
            .toDraft('g')!
            .breakdown
            .shares
            .fold<int>(0, (a, b) => a + b.shareMinor),
        3618,
      );
    });

    test('yen (no decimals) to dollars: 5000 JPY at 0.0067', () {
      final m = newModel()
        ..setCurrency(jpy)
        ..setAmountText('5000')
        ..setRateText('0.0067')
        ..setDescription('Ramen');
      expect(m.amountMinor, 5000);
      expect(m.amountBaseMinor, 3350); // 33.50 USD
    });

    test(
      'an amount that rounds to nothing in the group currency is refused',
      () {
        final m = newModel()
          ..setCurrency(jpy)
          ..setAmountText('1')
          ..setRateText('0.0001')
          ..setDescription('x');
        expect(m.amountBaseMinor, isNull);
        expect(m.canSave, isFalse);
      },
    );

    test(
      'changing the currency cuts the decimals and drops per-person texts',
      () {
        final m = newModel()
          ..setAmountText('12.34')
          ..togglePayer('ana', paid: true)
          ..setPayerAmountText('me', '5')
          ..setSplitType(SplitType.exact);
        expect(m.weightText[SplitType.exact], isNotEmpty);
        m.setCurrency(jpy);
        expect(m.amountText, '12');
        expect(m.payerAmountText, isEmpty);
        expect(m.weightText[SplitType.exact], isEmpty);
      },
    );

    test('going back to the group currency forgets the rate', () {
      final m = newModel()
        ..setCurrency(eur)
        ..setRateText('1.1');
      m.setCurrency(usd);
      expect(m.isForeign, isFalse);
      expect(m.rateText, '');
      expect(m.rateScaled, kRateScale);
    });

    test(
      'the equal preview is in the group currency even before payers add up',
      () {
        final m = newModel()
          ..setCurrency(eur)
          ..setAmountText('100')
          ..setRateText('1.085')
          ..togglePayer('ana', paid: true); // two payers, none typed yet
        expect(m.previewShares.values.fold<int>(0, (a, b) => a + b), 10850);
        m.setRateText('');
        expect(m.previewShares, isEmpty);
      },
    );

    test('several payers and an exact split work in the foreign currency', () {
      final m = newModel()
        ..setCurrency(eur)
        ..setAmountText('90')
        ..setRateText('1.1')
        ..setDescription('Cena')
        ..togglePayer('ana', paid: true)
        ..setPayerAmountText('me', '60')
        ..setPayerAmountText('ana', '30')
        ..setSplitType(SplitType.exact)
        ..setWeightText('me', '30')
        ..setWeightText('ana', '30')
        ..setWeightText('luis', '30')
        ..setWeightText('carla', '0');
      expect(m.problem, isNull);
      final b = m.toDraft('g')!.breakdown;
      expect(b.amountBaseMinor, 9900);
      expect(b.payers.fold<int>(0, (a, p) => a + p.paidBaseMinor), 9900);
      expect(b.shares.fold<int>(0, (a, p) => a + p.shareMinor), 9900);
    });

    test('editing a foreign expense loads its currency and rate', () {
      final m = ExpenseFormModel(
        members: members,
        baseCurrency: usd,
        editing: ExpenseDetail(
          expense: ExpenseRow(
            id: 'e2',
            groupId: 'g',
            description: 'Hotel',
            amountMinor: 10000,
            currency: 'EUR',
            rateToBase: 1085000,
            amountBaseMinor: 10850,
            date: DateTime.utc(2026, 12, 19, 12),
            category: 'lodging',
            note: '',
            createdAt: DateTime.utc(2026, 12, 19),
            updatedAt: DateTime.utc(2026, 12, 19),
          ),
          payers: const [
            ExpensePayerRow(
              expenseId: 'e2',
              memberId: 'me',
              paidMinor: 10000,
              paidBaseMinor: 10850,
            ),
          ],
          shares: const [
            ExpenseShareRow(
              expenseId: 'e2',
              memberId: 'me',
              shareMinor: 10850,
              splitType: SplitType.equal,
              weight: 1,
            ),
          ],
        ),
      );
      expect(m.currency.code, 'EUR');
      expect(m.amountText, '100.00');
      expect(m.rateText, '1.085');
      expect(m.amountBaseMinor, 10850);
      expect(m.problem, isNull);
    });
  });
}
