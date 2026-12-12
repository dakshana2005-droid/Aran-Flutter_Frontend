import 'package:aran/modules/rescuelink/home/services/rescue_account_profile_sync.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('adds the leading 0 to a 9-digit mobile so the account API accepts it', () {
    expect(accountMobileNumber('745879630'), '0745879630');
  });

  test('keeps formats the account API already accepts', () {
    expect(accountMobileNumber('0745879630'), '0745879630');
    expect(accountMobileNumber('94745879630'), '94745879630');
    expect(accountMobileNumber('+94745879630'), '+94745879630');
  });
}
