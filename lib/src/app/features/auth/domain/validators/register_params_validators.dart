import 'package:lucid_validation/lucid_validation.dart';

import '../dtos/register_params.dart';
import 'field_rules.dart';

class RegisterParamsValidators extends LucidValidator<RegisterParams> {
  RegisterParamsValidators() {
    ruleFor((params) => params.email, key: 'email')
        .must(isEmail, 'E-mail inválido', 'email');
    ruleFor((params) => params.password, key: 'password')
        .must(
          (value) => value.length >= minPasswordLength,
          'A senha precisa ter pelo menos $minPasswordLength caracteres',
          'passwordLength',
        )
        .must(
          fitsPasswordLimit,
          'A senha pode ter no máximo $maxPasswordBytes caracteres',
          'passwordBytes',
        );
    ruleFor((params) => params.acceptedTerms, key: 'acceptedTerms')
        .must((value) => value, 'Confirme que aceita os Termos.', 'terms');
  }
}
