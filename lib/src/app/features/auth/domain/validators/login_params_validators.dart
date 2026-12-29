import 'package:lucid_validation/lucid_validation.dart';

import '../dtos/login_params.dart';
import 'field_rules.dart';

class LoginParamsValidators extends LucidValidator<LoginParams> {
  LoginParamsValidators() {
    ruleFor((params) => params.email, key: 'email')
        .must(isEmail, 'E-mail inválido', 'email');
    ruleFor((params) => params.password, key: 'password')
        .notEmpty(message: 'Informe a senha');
  }
}
