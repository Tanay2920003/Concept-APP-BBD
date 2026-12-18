import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

import '../data/bbdu_data.dart';

class BbduPublicSite {
  BbduPublicSite._();

  static final HttpClient _client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 8)
    ..maxConnectionsPerHost = 2;

  static final RegExp _anchorPattern = RegExp(
    r'<a\b[^>]*href="([^"]+)"[^>]*>([\s\S]*?)</a>',
    caseSensitive: false,
  );
  static final RegExp _datePattern = RegExp(
    r'\b(?:Jan(?:uary)?|Feb(?:ruary)?|Mar(?:ch)?|Apr(?:il)?|May|Jun(?:e)?|Jul(?:y)?|Aug(?:ust)?|Sep(?:tember)?|Oct(?:ober)?|Nov(?:ember)?|Dec(?:ember)?)\s+\d{1,2},?\s+20\d{2}\b',
    caseSensitive: false,
  );

  static Future<List<AppEntry>> fetchLatestNotices() async {
    final request = await _client
        .getUrl(Uri.https('bbdu.ac.in', '/category/notices'))
        .timeout(const Duration(seconds: 10));
    request.headers.set(
      HttpHeaders.userAgentHeader,
      'BBDU One/1.0 (public university notices reader)',
    );
    request.headers.set(HttpHeaders.acceptHeader, 'text/html');

    final response = await request.close().timeout(const Duration(seconds: 12));
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException('BBDU notices returned HTTP ${response.statusCode}');
    }

    final html = await utf8
        .decodeStream(response)
        .timeout(const Duration(seconds: 12));
    final noticesByUrl = <String, AppEntry>{};
    for (final anchor in _anchorPattern.allMatches(html)) {
      final rawHref = _decodeEntities(anchor.group(1)!);
      if (!rawHref.startsWith('/') || rawHref.startsWith('//')) continue;

      final rawText = anchor.group(2)!.replaceAll(RegExp(r'<[^>]+>'), ' ');
      final text = _decodeEntities(rawText).replaceAll(RegExp(r'\s+'), ' ');
      final dateMatch = _datePattern.firstMatch(text);
      if (dateMatch == null) continue;

      final path = Uri.parse(rawHref).path;
      if (path == '/category/notices' || path.startsWith('/category/')) {
        continue;
      }
      final sourceUrl = Uri.https('bbdu.ac.in', path).toString();
      if (noticesByUrl.containsKey(sourceUrl)) continue;

      var title = text.substring(dateMatch.end).trim();
      title = title
          .replaceAll(RegExp(r'\bread\b.*$', caseSensitive: false), '')
          .replaceAll(RegExp(r'\s+notices?\s*$', caseSensitive: false), '')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      if (title.isEmpty || title.length > 180) continue;

      final examRelated = RegExp(
        r'exam|result|re.?evaluation|scrutiny|form submission',
        caseSensitive: false,
      ).hasMatch(title);
      final slug = path.split('/').where((part) => part.isNotEmpty).join('-');
      noticesByUrl[sourceUrl] = AppEntry(
        id: 'live-notice-$slug',
        title: title,
        subtitle: 'BBDU notice · ${dateMatch.group(0)}',
        category: examRelated ? 'Examinations' : 'Announcements',
        description: 'Public notice preview. BBDU One loads the notice details here when the public page is available.',
        type: EntryType.notice,
        icon: examRelated ? Icons.assignment_rounded : Icons.event_note_rounded,
        url: sourceUrl,
      );
    }

    if (noticesByUrl.isEmpty) {
      throw const FormatException('No dated notices found on the BBDU page.');
    }
    return noticesByUrl.values.take(12).toList(growable: false);
  }

  static Future<String?> fetchNoticeBody(AppEntry entry) async {
    final url = entry.url;
    if (url == null) return null;
    final uri = Uri.tryParse(url);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host != 'bbdu.ac.in' ||
        uri.path.startsWith('/category/')) {
      return null;
    }

    try {
      final request = await _client
          .getUrl(uri)
          .timeout(const Duration(seconds: 8));
      request.headers.set(
        HttpHeaders.userAgentHeader,
        'BBDU One/1.0 (public university notice preview)',
      );
      request.headers.set(HttpHeaders.acceptHeader, 'text/html');
      final response = await request.close().timeout(
        const Duration(seconds: 10),
      );
      if (response.statusCode != HttpStatus.ok) return null;
      final html = await utf8
          .decodeStream(response)
          .timeout(const Duration(seconds: 10));

      final article = RegExp(
        r'<(?:article|main)\b[^>]*>([\s\S]*?)</(?:article|main)>',
        caseSensitive: false,
      ).firstMatch(html)?.group(1);
      if (article == null) return null;

      final text =
          _decodeEntities(
                article
                    .replaceAll(
                      RegExp(
                        r'<(script|style|svg|nav|header|footer|form)\b[^>]*>[\s\S]*?</\1>',
                        caseSensitive: false,
                      ),
                      ' ',
                    )
                    .replaceAll(
                      RegExp(
                        r'<br\s*/?>|</(?:p|div|li|h[1-6]|tr)>',
                        caseSensitive: false,
                      ),
                      '\n',
                    )
                    .replaceAll(RegExp(r'<[^>]+>'), ' '),
              )
              .replaceAll(RegExp(r'[\t\u00a0 ]+'), ' ')
              .replaceAll(RegExp(r' *\n *'), '\n')
              .replaceAll(RegExp(r'\n{3,}'), '\n\n')
              .trim();
      if (text.length < 40) return null;
      return text.length > 6000
          ? '${text.substring(0, 6000).trimRight()}…'
          : text;
    } catch (_) {
      return null;
    }
  }

  static String _decodeEntities(String value) {
    return value.replaceAllMapped(
      RegExp(
        r'&(#(?:x[\da-f]+|\d+)|amp|lt|gt|quot|apos|nbsp);',
        caseSensitive: false,
      ),
      (match) {
        final entity = match.group(1)!.toLowerCase();
        if (entity.startsWith('#x')) {
          final codePoint = int.tryParse(entity.substring(2), radix: 16);
          return codePoint == null
              ? match.group(0)!
              : String.fromCharCode(codePoint);
        }
        if (entity.startsWith('#')) {
          final codePoint = int.tryParse(entity.substring(1));
          return codePoint == null
              ? match.group(0)!
              : String.fromCharCode(codePoint);
        }
        return switch (entity) {
          'amp' => '&',
          'lt' => '<',
          'gt' => '>',
          'quot' => '"',
          'apos' => "'",
          'nbsp' => ' ',
          _ => match.group(0)!,
        };
      },
    );
  }
}
