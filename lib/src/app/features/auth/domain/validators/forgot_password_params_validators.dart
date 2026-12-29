import 'package:lucid_validation/lucid_validation.dart';

import '../dtos/forgot_password_params.dart';
import 'field_rules.dart';

class ForgotPasswordParamsValidators
    extends LucidValidator<ForgotPasswordParams> {
  ForgotPasswordParamsValidators() {
    ruleFor((params) => params.email, key: 'email')
        .must(isEmail, 'E-mail inválido', 'email');
  }
}
