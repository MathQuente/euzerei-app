import 'dart:convert';

const minPasswordLength = 8;
const maxPasswordBytes = 72;

final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

bool isEmail(String value) => _email.hasMatch(value);

bool fitsPasswordLimit(String value) =>
    utf8.encode(value).length <= maxPasswordBytes;
