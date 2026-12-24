// 24 Dec (owner): profile photos come through the signed-in API, never a
// storage link; the token goes to the API host only.
import 'package:cached_network_image_ce/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saaradhigo_rider/core/api_image.dart';
import 'package:saaradhigo_rider/ui/account_widgets.dart';

const base = 'https://api.qa.example/api/v1';

void main() {
  group('apiImageUrl', () {
    test('a relative API path gets the API host', () {
      expect(
        apiImageUrl('/api/v1/auth/users/7/avatar/?v=ab', baseUrl: base),
        'https://api.qa.example/api/v1/auth/users/7/avatar/?v=ab',
      );
    });

    test('an absolute URL is kept, nothing is null', () {
      expect(
        apiImageUrl('https://api.qa.example/api/v1/auth/users/7/avatar/'),
        'https://api.qa.example/api/v1/auth/users/7/avatar/',
      );
      expect(apiImageUrl(null), isNull);
      expect(apiImageUrl('  '), isNull);
    });
  });

  group('apiImageHeaders', () {
    test('the bearer token goes to the API host', () {
      expect(
        apiImageHeaders(
          'https://api.qa.example/api/v1/auth/users/7/avatar/',
          baseUrl: base,
          token: 'tok',
        ),
        {'Authorization': 'Bearer tok'},
      );
    });

    test('never to another host', () {
      expect(
        apiImageHeaders(
          'https://bucket.s3.ap-south-1.amazonaws.com/avatars/x.png',
          baseUrl: base,
          token: 'tok',
        ),
        isNull,
      );
      expect(
        apiImageHeaders(
          'http://api.qa.example/api/v1/auth/users/7/avatar/',
          baseUrl: base,
          token: 'tok',
        ),
        isNull,
      );
    });

    test('no token, no header', () {
      expect(
        apiImageHeaders('https://api.qa.example/x', baseUrl: base, token: ''),
        isNull,
      );
    });
  });

  testWidgets('SgAvatar shows initials without a photo', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: SgAvatar(name: 'Ravi Kumar')),
      ),
    );
    expect(find.byType(CachedNetworkImage), findsNothing);
    expect(find.text('RK'), findsOneWidget);
  });
}
