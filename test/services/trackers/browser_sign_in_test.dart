import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mangayomi/models/manga.dart';
import 'package:mangayomi/models/track_preference.dart';
import 'package:mangayomi/services/trackers/anilist.dart';
import 'package:mangayomi/services/trackers/myanimelist.dart';
import 'package:mangayomi/services/trackers/simkl.dart';
import 'package:mangayomi/services/trackers/trakt_tv.dart';

import '../../support/platform.dart';
import '../../support/trackers.dart';
import '../../support/web_answers.dart';

const _browser = MethodChannel('flutter_web_auth_2');

final Map<String, Future<bool?> Function(KeptSignIn)> _trackers = {
  'AniList': (signIn) => Anilist(signIn, ItemType.anime).login(),
  'MyAnimeList': (signIn) => MyAnimeList(signIn, ItemType.anime).login(),
  'Simkl': (signIn) => Simkl(signIn, ItemType.anime).login(),
  'Trakt': (signIn) => TraktTv(signIn, ItemType.anime).login(),
};

void main() {
  for (final MapEntry(key: name, value: login) in _trackers.entries) {
    testWidgets('$name: the code from the browser becomes an account', (
      tester,
    ) async {
      final tokens = <String>[];
      answerWeb((request) async {
        if (request.method == 'POST' && request.url.path.endsWith('/token')) {
          tokens.add(Uri.decodeFull(request.body));
          return http.Response(
            jsonEncode({'access_token': 'theirs', 'expires_in': 3600}),
            200,
          );
        }
        expect(request.headers['authorization'], 'Bearer theirs');
        final user = {'id': 7, 'name': 'someone', 'username': 'someone'};
        return http.Response(
          jsonEncode({
            ...user,
            'user': user,
            'account': {'id': 7},
            'data': {
              'Viewer': {
                ...user,
                'mediaListOptions': {'scoreFormat': 'POINT_10'},
              },
            },
          }),
          200,
        );
      });
      final asked = <Map>[];
      Object? answer = 'mangayomi://success?code=abc';
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_browser, (
        call,
      ) async {
        if (call.method != 'authenticate') return null;
        asked.add(call.arguments as Map);
        return answer ?? (throw PlatformException(code: 'CANCELED'));
      });
      final account = KeptSignIn(1, null);

      expect(await tester.runAsync(() => login(account)), isTrue);
      expect(asked.single['callbackUrlScheme'], 'mangayomi');
      expect(tokens.single, contains('abc'));
      final TrackPreference(:username, :oAuth) = account.account!;
      expect(username, isNotEmpty);
      expect(jsonDecode(oAuth!)['access_token'], 'theirs');

      answer = null;
      account.account = null;
      expect(await tester.runAsync(() => login(account)), isNull);
      expect(account.account, isNull);
      expect(tokens, hasLength(1));
    }, variant: onIPhone);
  }
}
