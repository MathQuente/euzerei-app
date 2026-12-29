import '../errors/errors.dart';

class RestClientException extends BaseException {
  const RestClientException({
    required super.message,
    super.statusCode,
    super.data,
    super.stackTracing,
  });
}
