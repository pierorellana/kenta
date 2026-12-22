/// Split, balance and settlement engine for Kenta. Pure Dart, no Flutter.
///
/// All money is an `int` in the minor unit of its currency. Nothing here uses
/// `double`.
library;

export 'src/allocation.dart';
export 'src/balances.dart';
export 'src/expense.dart';
export 'src/money/amount_parser.dart';
export 'src/money/currency.dart';
export 'src/money/money_formatter.dart';
export 'src/money/rate.dart';
export 'src/outcome.dart';
export 'src/payers.dart';
export 'src/settle.dart';
export 'src/split.dart' hide ensureUniqueMembers;
