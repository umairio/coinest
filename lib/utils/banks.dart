/// Pakistani banks and digital wallets that have a logo in assets/banks. The
/// images are the trademarks of their owners.
class Bank {
  const Bank(this.slug, this.name, [this.otherNames = const []]);

  final String slug;
  final String name;
  final List<String> otherNames;

  String get asset => 'assets/banks/$slug.png';

  /// How a wallet remembers its bank in its icon key.
  String get iconKey => '$_prefix$slug';
}

const _prefix = 'bank:';

const banks = [
  Bank('aft', 'AFT'),
  Bank('al_baraka', 'Al Baraka', ['albarakah']),
  Bank('allied', 'Allied Bank', ['abl']),
  Bank('apna', 'Apna Microfinance Bank'),
  Bank('askari', 'Askari Bank'),
  Bank('al_habib', 'Bank Al Habib', ['bahl']),
  Bank('alfalah', 'Bank Alfalah', ['alfalah']),
  Bank('ajk', 'Bank of AJK'),
  Bank('khyber', 'Bank of Khyber'),
  Bank('punjab', 'Bank of Punjab', ['bop']),
  Bank('bank_islami', 'BankIslami'),
  Bank('citi', 'Citi Bank'),
  Bank('deutsche', 'Deutsche Bank'),
  Bank('dubai_islamic', 'Dubai Islamic Bank', ['dib']),
  Bank('easypaisa', 'Easypaisa'),
  Bank('faysal', 'Faysal Bank'),
  Bank('finca', 'FINCA Microfinance'),
  Bank('finja', 'Finja'),
  Bank('first_microfinance', 'First MicroFinance Bank'),
  Bank('first_women', 'First Women Bank'),
  Bank('habib_metro', 'Habib Metro'),
  Bank('hbl', 'HBL', ['habib bank']),
  Bank('hbl_microfinance', 'HBL Microfinance Bank'),
  Bank('icbc', 'ICBC'),
  Bank('idbp', 'IDBP'),
  Bank('jazzcash', 'JazzCash'),
  Bank('js', 'JS Bank'),
  Bank('keenu', 'Keenu'),
  Bank('khushhali', 'Khushhali Microfinance Bank'),
  Bank('mcb', 'MCB', ['muslim commercial bank']),
  Bank('mcb_arif_habib', 'MCB Arif Habib'),
  Bank('mcb_islamic', 'MCB Islamic'),
  Bank('meezan', 'Meezan Bank', ['meezan']),
  Bank('mufg', 'MUFG'),
  Bank('national', 'National Bank', ['nbp']),
  Bank('nayapay', 'NayaPay'),
  Bank('nbp_funds', 'NBP Funds'),
  Bank('nrsp', 'NRSP'),
  Bank('nrsp_bank', 'NRSP Microfinance Bank'),
  Bank('paymax', 'PayMax'),
  Bank('sadapay', 'SadaPay'),
  Bank('samba', 'Samba Bank'),
  Bank('silk', 'Silkbank'),
  Bank('sindh', 'Sindh Bank'),
  Bank('soneri', 'Soneri Bank'),
  Bank('soneri_mustaqeem', 'Soneri Mustaqeem'),
  Bank('standard_chartered', 'Standard Chartered', ['scb']),
  Bank('summit', 'Summit Bank'),
  Bank('telenor', 'Telenor Microfinance Bank'),
  Bank('u_bank', 'U Microfinance Bank', ['u bank', 'ubank']),
  Bank('ubl', 'UBL', ['united bank']),
  Bank('upaisa', 'UPaisa'),
  Bank('zindigi', 'Zindigi'),
  Bank('ztbl', 'ZTBL'),
];

/// Ignores case, spaces and punctuation: "Easy Paisa" is "easypaisa".
String _plain(String text) =>
    text.toLowerCase().replaceAll(RegExp('[^a-z0-9]'), '');

/// The bank a wallet belongs to: the one picked for it, or else the one it is
/// named after, so wallets made before there were logos get one too. A wallet
/// with a generic icon chosen on purpose keeps it only if its name matches no
/// bank.
Bank? bankFor(String name, String iconKey) {
  final wanted = _plain(name);
  for (final bank in banks) {
    if (iconKey.startsWith(_prefix)) {
      if (bank.iconKey == iconKey) return bank;
    } else if ([bank.name, ...bank.otherNames]
        .any((n) => _plain(n) == wanted)) {
      return bank;
    }
  }
  return null;
}

/// Banks whose name contains what has been typed, best matches first.
List<Bank> suggestBanks(String typed) {
  final wanted = _plain(typed);
  if (wanted.isEmpty) return const [];
  final found = [
    for (final bank in banks)
      if ([bank.name, ...bank.otherNames]
          .any((n) => _plain(n).contains(wanted)))
        bank,
  ];
  int rank(Bank b) => _plain(b.name).startsWith(wanted) ? 0 : 1;
  return found..sort((a, b) => rank(a) - rank(b));
}
