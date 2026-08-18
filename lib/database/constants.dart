const localUserId = 'local';

const currencyDisplayOptions = {
  'USD': r'USD ($)',
  'EUR': r'EUR (€)',
  'GBP': r'GBP (£)',
  'NPR': r'NPR (Rs)',
};

String currencyCodeFromDisplay(String display) {
  return display.split(' ').first;
}

String currencyDisplayFromCode(String code) {
  return currencyDisplayOptions[code] ?? currencyDisplayOptions['USD']!;
}

String currencySymbolFromCode(String code) {
  return switch (code) {
    'EUR' => '€',
    'GBP' => '£',
    'NPR' => 'Rs ',
    _ => r'$',
  };
}
