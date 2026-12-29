import 'package:meta/meta.dart';

/// A currency with its ISO 4217 code, display symbol and minor-unit digits.
///
/// All money in Kenta is an integer in the minor unit of its currency
/// (cents for USD, yen for JPY), so [decimals] is what turns an integer into
/// something a person reads.
@immutable
class Currency {
  const Currency({
    required this.code,
    required this.symbol,
    required this.decimals,
    required this.name,
  }) : assert(decimals >= 0 && decimals <= 6, 'decimals out of range');

  /// ISO 4217 code, e.g. `USD`.
  final String code;

  /// Symbol shown before the amount, e.g. `$`.
  final String symbol;

  /// Number of minor-unit digits (USD 2, JPY 0).
  final int decimals;

  /// English name. Localised names live in the ARB files of the UI.
  final String name;

  /// `10^decimals`: how many minor units make one major unit.
  int get minorPerMajor => pow10(decimals);

  @override
  bool operator ==(Object other) =>
      other is Currency && other.code == code && other.decimals == decimals;

  @override
  int get hashCode => Object.hash(code, decimals);

  @override
  String toString() => 'Currency($code)';
}

/// Exact integer power of ten (no floating point).
int pow10(int exponent) {
  if (exponent < 0) {
    throw ArgumentError.value(exponent, 'exponent', 'must be >= 0');
  }
  var result = 1;
  for (var i = 0; i < exponent; i++) {
    result *= 10;
  }
  return result;
}

const Currency usd = Currency(
  code: 'USD',
  symbol: r'$',
  decimals: 2,
  name: 'US dollar',
);

/// Currencies offered by the app: the 20 most used in the region first, then
/// every other active ISO 4217 currency A–Z. Decimals follow ISO 4217.
const List<Currency> kCurrencies = <Currency>[
  usd,
  Currency(code: 'EUR', symbol: '€', decimals: 2, name: 'Euro'),
  Currency(code: 'GBP', symbol: '£', decimals: 2, name: 'Pound sterling'),
  Currency(code: 'MXN', symbol: r'MX$', decimals: 2, name: 'Mexican peso'),
  Currency(code: 'COP', symbol: r'COL$', decimals: 2, name: 'Colombian peso'),
  Currency(code: 'PEN', symbol: r'S/', decimals: 2, name: 'Peruvian sol'),
  Currency(code: 'ARS', symbol: r'AR$', decimals: 2, name: 'Argentine peso'),
  Currency(code: 'CLP', symbol: r'CLP$', decimals: 0, name: 'Chilean peso'),
  Currency(code: 'BRL', symbol: r'R$', decimals: 2, name: 'Brazilian real'),
  Currency(code: 'BOB', symbol: 'Bs', decimals: 2, name: 'Bolivian boliviano'),
  Currency(code: 'UYU', symbol: r'$U', decimals: 2, name: 'Uruguayan peso'),
  Currency(code: 'PYG', symbol: '₲', decimals: 0, name: 'Paraguayan guaraní'),
  Currency(code: 'CRC', symbol: '₡', decimals: 2, name: 'Costa Rican colón'),
  Currency(code: 'GTQ', symbol: 'Q', decimals: 2, name: 'Guatemalan quetzal'),
  Currency(code: 'DOP', symbol: r'RD$', decimals: 2, name: 'Dominican peso'),
  Currency(code: 'CAD', symbol: r'CA$', decimals: 2, name: 'Canadian dollar'),
  Currency(code: 'AUD', symbol: r'A$', decimals: 2, name: 'Australian dollar'),
  Currency(code: 'CHF', symbol: 'CHF', decimals: 2, name: 'Swiss franc'),
  Currency(code: 'JPY', symbol: '¥', decimals: 0, name: 'Japanese yen'),
  Currency(code: 'KRW', symbol: '₩', decimals: 0, name: 'South Korean won'),
  // The rest of the ISO 4217 list (active, circulating currencies), A–Z.
  Currency(code: 'AED', symbol: r'AED', decimals: 2, name: 'UAE dirham'),
  Currency(code: 'AFN', symbol: r'AFN', decimals: 2, name: 'Afghan afghani'),
  Currency(code: 'ALL', symbol: r'ALL', decimals: 2, name: 'Albanian lek'),
  Currency(code: 'AMD', symbol: r'AMD', decimals: 2, name: 'Armenian dram'),
  Currency(code: 'AOA', symbol: r'AOA', decimals: 2, name: 'Angolan kwanza'),
  Currency(code: 'AWG', symbol: r'AWG', decimals: 2, name: 'Aruban florin'),
  Currency(code: 'AZN', symbol: r'AZN', decimals: 2, name: 'Azerbaijani manat'),
  Currency(
    code: 'BAM',
    symbol: r'BAM',
    decimals: 2,
    name: 'Bosnia-Herzegovina convertible mark',
  ),
  Currency(code: 'BBD', symbol: r'BBD', decimals: 2, name: 'Barbadian dollar'),
  Currency(code: 'BDT', symbol: r'BDT', decimals: 2, name: 'Bangladeshi taka'),
  Currency(code: 'BHD', symbol: r'BHD', decimals: 3, name: 'Bahraini dinar'),
  Currency(code: 'BIF', symbol: r'BIF', decimals: 0, name: 'Burundian franc'),
  Currency(code: 'BMD', symbol: r'BMD', decimals: 2, name: 'Bermudian dollar'),
  Currency(code: 'BND', symbol: r'BND', decimals: 2, name: 'Brunei dollar'),
  Currency(code: 'BSD', symbol: r'BSD', decimals: 2, name: 'Bahamian dollar'),
  Currency(
    code: 'BTN',
    symbol: r'BTN',
    decimals: 2,
    name: 'Bhutanese ngultrum',
  ),
  Currency(code: 'BWP', symbol: r'BWP', decimals: 2, name: 'Botswana pula'),
  Currency(code: 'BYN', symbol: r'BYN', decimals: 2, name: 'Belarusian ruble'),
  Currency(code: 'BZD', symbol: r'BZD', decimals: 2, name: 'Belize dollar'),
  Currency(code: 'CDF', symbol: r'CDF', decimals: 2, name: 'Congolese franc'),
  Currency(code: 'CNY', symbol: r'CN¥', decimals: 2, name: 'Chinese yuan'),
  Currency(code: 'CUP', symbol: r'CUP', decimals: 2, name: 'Cuban peso'),
  Currency(
    code: 'CVE',
    symbol: r'CVE',
    decimals: 2,
    name: 'Cape Verdean escudo',
  ),
  Currency(code: 'CZK', symbol: r'Kč', decimals: 2, name: 'Czech koruna'),
  Currency(code: 'DJF', symbol: r'DJF', decimals: 0, name: 'Djiboutian franc'),
  Currency(code: 'DKK', symbol: r'DKK', decimals: 2, name: 'Danish krone'),
  Currency(code: 'DZD', symbol: r'DZD', decimals: 2, name: 'Algerian dinar'),
  Currency(code: 'EGP', symbol: r'E£', decimals: 2, name: 'Egyptian pound'),
  Currency(code: 'ERN', symbol: r'ERN', decimals: 2, name: 'Eritrean nakfa'),
  Currency(code: 'ETB', symbol: r'ETB', decimals: 2, name: 'Ethiopian birr'),
  Currency(code: 'FJD', symbol: r'FJD', decimals: 2, name: 'Fijian dollar'),
  Currency(code: 'GEL', symbol: r'GEL', decimals: 2, name: 'Georgian lari'),
  Currency(code: 'GHS', symbol: r'GHS', decimals: 2, name: 'Ghanaian cedi'),
  Currency(code: 'GIP', symbol: r'GIP', decimals: 2, name: 'Gibraltar pound'),
  Currency(code: 'GMD', symbol: r'GMD', decimals: 2, name: 'Gambian dalasi'),
  Currency(code: 'GNF', symbol: r'GNF', decimals: 0, name: 'Guinean franc'),
  Currency(code: 'GYD', symbol: r'GYD', decimals: 2, name: 'Guyanese dollar'),
  Currency(code: 'HKD', symbol: r'HK$', decimals: 2, name: 'Hong Kong dollar'),
  Currency(code: 'HNL', symbol: r'HNL', decimals: 2, name: 'Honduran lempira'),
  Currency(code: 'HTG', symbol: r'HTG', decimals: 2, name: 'Haitian gourde'),
  Currency(code: 'HUF', symbol: r'Ft', decimals: 2, name: 'Hungarian forint'),
  Currency(code: 'IDR', symbol: r'Rp', decimals: 2, name: 'Indonesian rupiah'),
  Currency(code: 'ILS', symbol: r'₪', decimals: 2, name: 'Israeli new shekel'),
  Currency(code: 'INR', symbol: r'₹', decimals: 2, name: 'Indian rupee'),
  Currency(code: 'IQD', symbol: r'IQD', decimals: 3, name: 'Iraqi dinar'),
  Currency(code: 'IRR', symbol: r'IRR', decimals: 2, name: 'Iranian rial'),
  Currency(code: 'ISK', symbol: r'ISK', decimals: 0, name: 'Icelandic króna'),
  Currency(code: 'JMD', symbol: r'JMD', decimals: 2, name: 'Jamaican dollar'),
  Currency(code: 'JOD', symbol: r'JOD', decimals: 3, name: 'Jordanian dinar'),
  Currency(code: 'KES', symbol: r'KES', decimals: 2, name: 'Kenyan shilling'),
  Currency(code: 'KGS', symbol: r'KGS', decimals: 2, name: 'Kyrgyzstani som'),
  Currency(code: 'KHR', symbol: r'KHR', decimals: 2, name: 'Cambodian riel'),
  Currency(code: 'KMF', symbol: r'KMF', decimals: 0, name: 'Comorian franc'),
  Currency(code: 'KWD', symbol: r'KWD', decimals: 3, name: 'Kuwaiti dinar'),
  Currency(
    code: 'KYD',
    symbol: r'KYD',
    decimals: 2,
    name: 'Cayman Islands dollar',
  ),
  Currency(code: 'KZT', symbol: r'KZT', decimals: 2, name: 'Kazakhstani tenge'),
  Currency(code: 'LAK', symbol: r'LAK', decimals: 2, name: 'Lao kip'),
  Currency(code: 'LBP', symbol: r'LBP', decimals: 2, name: 'Lebanese pound'),
  Currency(code: 'LKR', symbol: r'LKR', decimals: 2, name: 'Sri Lankan rupee'),
  Currency(code: 'LRD', symbol: r'LRD', decimals: 2, name: 'Liberian dollar'),
  Currency(code: 'LSL', symbol: r'LSL', decimals: 2, name: 'Lesotho loti'),
  Currency(code: 'LYD', symbol: r'LYD', decimals: 3, name: 'Libyan dinar'),
  Currency(code: 'MAD', symbol: r'MAD', decimals: 2, name: 'Moroccan dirham'),
  Currency(code: 'MDL', symbol: r'MDL', decimals: 2, name: 'Moldovan leu'),
  Currency(code: 'MGA', symbol: r'MGA', decimals: 2, name: 'Malagasy ariary'),
  Currency(code: 'MKD', symbol: r'MKD', decimals: 2, name: 'Macedonian denar'),
  Currency(code: 'MMK', symbol: r'MMK', decimals: 2, name: 'Myanmar kyat'),
  Currency(code: 'MNT', symbol: r'MNT', decimals: 2, name: 'Mongolian tögrög'),
  Currency(code: 'MOP', symbol: r'MOP', decimals: 2, name: 'Macanese pataca'),
  Currency(
    code: 'MRU',
    symbol: r'MRU',
    decimals: 2,
    name: 'Mauritanian ouguiya',
  ),
  Currency(code: 'MUR', symbol: r'MUR', decimals: 2, name: 'Mauritian rupee'),
  Currency(code: 'MVR', symbol: r'MVR', decimals: 2, name: 'Maldivian rufiyaa'),
  Currency(code: 'MWK', symbol: r'MWK', decimals: 2, name: 'Malawian kwacha'),
  Currency(code: 'MYR', symbol: r'RM', decimals: 2, name: 'Malaysian ringgit'),
  Currency(
    code: 'MZN',
    symbol: r'MZN',
    decimals: 2,
    name: 'Mozambican metical',
  ),
  Currency(code: 'NAD', symbol: r'NAD', decimals: 2, name: 'Namibian dollar'),
  Currency(code: 'NGN', symbol: r'₦', decimals: 2, name: 'Nigerian naira'),
  Currency(
    code: 'NIO',
    symbol: r'NIO',
    decimals: 2,
    name: 'Nicaraguan córdoba',
  ),
  Currency(code: 'NOK', symbol: r'NOK', decimals: 2, name: 'Norwegian krone'),
  Currency(code: 'NPR', symbol: r'NPR', decimals: 2, name: 'Nepalese rupee'),
  Currency(
    code: 'NZD',
    symbol: r'NZ$',
    decimals: 2,
    name: 'New Zealand dollar',
  ),
  Currency(code: 'OMR', symbol: r'OMR', decimals: 3, name: 'Omani rial'),
  Currency(code: 'PAB', symbol: r'PAB', decimals: 2, name: 'Panamanian balboa'),
  Currency(
    code: 'PGK',
    symbol: r'PGK',
    decimals: 2,
    name: 'Papua New Guinean kina',
  ),
  Currency(code: 'PHP', symbol: r'₱', decimals: 2, name: 'Philippine peso'),
  Currency(code: 'PKR', symbol: r'PKR', decimals: 2, name: 'Pakistani rupee'),
  Currency(code: 'PLN', symbol: r'zł', decimals: 2, name: 'Polish złoty'),
  Currency(code: 'QAR', symbol: r'QAR', decimals: 2, name: 'Qatari riyal'),
  Currency(code: 'RON', symbol: r'RON', decimals: 2, name: 'Romanian leu'),
  Currency(code: 'RSD', symbol: r'RSD', decimals: 2, name: 'Serbian dinar'),
  Currency(code: 'RUB', symbol: r'₽', decimals: 2, name: 'Russian ruble'),
  Currency(code: 'RWF', symbol: r'RWF', decimals: 0, name: 'Rwandan franc'),
  Currency(code: 'SAR', symbol: r'SAR', decimals: 2, name: 'Saudi riyal'),
  Currency(
    code: 'SBD',
    symbol: r'SBD',
    decimals: 2,
    name: 'Solomon Islands dollar',
  ),
  Currency(code: 'SCR', symbol: r'SCR', decimals: 2, name: 'Seychellois rupee'),
  Currency(code: 'SDG', symbol: r'SDG', decimals: 2, name: 'Sudanese pound'),
  Currency(code: 'SEK', symbol: r'SEK', decimals: 2, name: 'Swedish krona'),
  Currency(code: 'SGD', symbol: r'S$', decimals: 2, name: 'Singapore dollar'),
  Currency(
    code: 'SLE',
    symbol: r'SLE',
    decimals: 2,
    name: 'Sierra Leonean leone',
  ),
  Currency(code: 'SOS', symbol: r'SOS', decimals: 2, name: 'Somali shilling'),
  Currency(code: 'SRD', symbol: r'SRD', decimals: 2, name: 'Surinamese dollar'),
  Currency(
    code: 'SSP',
    symbol: r'SSP',
    decimals: 2,
    name: 'South Sudanese pound',
  ),
  Currency(
    code: 'STN',
    symbol: r'STN',
    decimals: 2,
    name: 'São Tomé and Príncipe dobra',
  ),
  Currency(code: 'SVC', symbol: r'SVC', decimals: 2, name: 'Salvadoran colón'),
  Currency(code: 'SYP', symbol: r'SYP', decimals: 2, name: 'Syrian pound'),
  Currency(code: 'SZL', symbol: r'SZL', decimals: 2, name: 'Swazi lilangeni'),
  Currency(code: 'THB', symbol: r'฿', decimals: 2, name: 'Thai baht'),
  Currency(
    code: 'TJS',
    symbol: r'TJS',
    decimals: 2,
    name: 'Tajikistani somoni',
  ),
  Currency(
    code: 'TMT',
    symbol: r'TMT',
    decimals: 2,
    name: 'Turkmenistani manat',
  ),
  Currency(code: 'TND', symbol: r'TND', decimals: 3, name: 'Tunisian dinar'),
  Currency(code: 'TOP', symbol: r'TOP', decimals: 2, name: 'Tongan paʻanga'),
  Currency(code: 'TRY', symbol: r'₺', decimals: 2, name: 'Turkish lira'),
  Currency(
    code: 'TTD',
    symbol: r'TTD',
    decimals: 2,
    name: 'Trinidad and Tobago dollar',
  ),
  Currency(code: 'TWD', symbol: r'NT$', decimals: 2, name: 'New Taiwan dollar'),
  Currency(
    code: 'TZS',
    symbol: r'TZS',
    decimals: 2,
    name: 'Tanzanian shilling',
  ),
  Currency(code: 'UAH', symbol: r'₴', decimals: 2, name: 'Ukrainian hryvnia'),
  Currency(code: 'UGX', symbol: r'UGX', decimals: 0, name: 'Ugandan shilling'),
  Currency(code: 'UZS', symbol: r'UZS', decimals: 2, name: 'Uzbekistani soʻm'),
  Currency(
    code: 'VES',
    symbol: r'VES',
    decimals: 2,
    name: 'Venezuelan bolívar',
  ),
  Currency(code: 'VND', symbol: r'₫', decimals: 0, name: 'Vietnamese đồng'),
  Currency(code: 'VUV', symbol: r'VUV', decimals: 0, name: 'Vanuatu vatu'),
  Currency(code: 'WST', symbol: r'WST', decimals: 2, name: 'Samoan tālā'),
  Currency(
    code: 'XAF',
    symbol: r'XAF',
    decimals: 0,
    name: 'Central African CFA franc',
  ),
  Currency(
    code: 'XCD',
    symbol: r'EC$',
    decimals: 2,
    name: 'East Caribbean dollar',
  ),
  Currency(code: 'XCG', symbol: r'XCG', decimals: 2, name: 'Caribbean guilder'),
  Currency(
    code: 'XOF',
    symbol: r'XOF',
    decimals: 0,
    name: 'West African CFA franc',
  ),
  Currency(code: 'XPF', symbol: r'XPF', decimals: 0, name: 'CFP franc'),
  Currency(code: 'YER', symbol: r'YER', decimals: 2, name: 'Yemeni rial'),
  Currency(code: 'ZAR', symbol: r'R', decimals: 2, name: 'South African rand'),
  Currency(code: 'ZMW', symbol: r'ZMW', decimals: 2, name: 'Zambian kwacha'),
];

/// Returns the currency with [code], or `null` when it is not in [kCurrencies].
Currency? currencyByCode(String code) {
  for (final currency in kCurrencies) {
    if (currency.code == code) return currency;
  }
  return null;
}
