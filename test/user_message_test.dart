import 'package:flutter_test/flutter_test.dart';
import 'package:saaradhigo_rider/core/user_message.dart';

void main() {
  const fallback = 'Something went wrong.';

  test('field error goes to the field when the screen has it', () {
    final m = UserMessage.fromBody(
      {
        'status': 'error',
        'error': {
          'code': 'VALIDATION_ERROR',
          'message': 'Invalid.',
          'details': {'field': 'year', 'issue': 'Must be 2011 or later.'},
        },
      },
      fallback: fallback,
      fields: {'year', 'plate'},
    );
    expect(m.field, 'year');
    expect(m.text, 'Must be 2011 or later.');
  });

  test('field the screen lacks falls back to the server message', () {
    final m = UserMessage.fromBody(
      {
        'error': {
          'message': 'Plate already registered.',
          'details': {'field': 'plate', 'issue': 'dup'},
        },
      },
      fallback: fallback,
      fields: {'year'},
    );
    expect(m.field, isNull);
    expect(m.text, 'Plate already registered.');
  });

  test('no server message gives the translated fallback', () {
    expect(UserMessage.fromBody(null, fallback: fallback).text, fallback);
    expect(
      UserMessage.fromBody({'error': {}}, fallback: fallback).text,
      fallback,
    );
  });

  test('raw exception text is never shown', () {
    final m = UserMessage.fromBody({
      'error': {'message': 'DioException [bad response]: status 400'},
    }, fallback: fallback);
    expect(m.text, fallback);
    expect(
      UserMessage.fromException(Exception('boom'), fallback: fallback).text,
      fallback,
    );
  });
}
