import 'dart:convert';
import 'dart:io';

import 'package:firebase_functions/firebase_functions.dart';
import 'package:http/http.dart' as http;

final resendApiKey = defineSecret('RESEND_API_KEY');

const _fromEmail = 'Jaspr Contact Form <contact@jaspr.site>';
const _toEmail = 'kilian@schultek.dev';
final _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
final _resendUri = Uri.parse('https://api.resend.com/emails');
const _jsonHeaders = {'content-type': 'application/json'};

void main(List<String> args) async {
  await runFunctions((firebase) {
    firebase.https.onRequest(
      name: 'contact',
      // ignore: non_const_argument_for_const_parameter
      options: HttpsOptions(
        region: const DeployOption(SupportedRegion.europeWest3),
        invoker: const Invoker.public(),
        cors: const Cors([
          'https://jaspr.site',
          CorsPattern(r'^http://localhost(:\d+)?$'),
          CorsPattern(r'^http://127\.0\.0\.1(:\d+)?$'),
        ]),
        secrets: [resendApiKey],
        minInstances: const DeployOption(0),
        maxInstances: const DeployOption(3),
      ),
      _handleContact,
    );
  });
}

Future<Response> _handleContact(Request request) async {
  if (request.method != 'POST') {
    return Response(
      405,
      body: jsonEncode({'error': 'Method not allowed.'}),
      headers: {..._jsonHeaders, 'allow': 'POST'},
    );
  }

  final rawBody = await request.readAsString();
  if (rawBody.length > 16 * 1024) {
    return _badRequest('Request body is too large.');
  }

  final Object? decoded;
  try {
    decoded = jsonDecode(rawBody);
  } on FormatException {
    return _badRequest('Invalid JSON body.');
  }

  if (decoded is! Map<String, dynamic>) {
    return _badRequest('Expected a JSON object.');
  }

  final honeypot = (decoded['website'] as String?)?.trim() ?? '';
  if (honeypot.isNotEmpty) {
    return Response.ok(jsonEncode({'ok': true}), headers: _jsonHeaders);
  }

  final rawName = (decoded['name'] as String?)?.trim() ?? '';
  final safeName = rawName.replaceAll(RegExp(r'[\r\n]+'), ' ');
  final email =
      (decoded['email'] as String?)
          ?.replaceAll(RegExp(r'[\r\n]+'), '')
          .trim() ??
      '';
  final message = (decoded['message'] as String?)?.trim() ?? '';
  final source = (decoded['source'] as String?)?.trim();
  final subjectPrefix = source == 'contact' ? 'Website Contact Inquiry' : 'Consulting Inquiry';

  if (safeName.isEmpty || safeName.length > 120) {
    return _badRequest('Please provide a valid name.');
  }
  if (email.isEmpty || email.length > 254 || !_emailRegex.hasMatch(email)) {
    return _badRequest('Please provide a valid email address.');
  }
  if (message.isEmpty || message.length > 5000) {
    return _badRequest('Please provide a valid message.');
  }

  try {
    final res = await http
        .post(
          _resendUri,
          headers: {
            'Authorization': 'Bearer ${resendApiKey.value()}',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'from': _fromEmail,
            'to': [_toEmail],
            'reply_to': email,
            'subject': '$subjectPrefix from $safeName',
            'text': 'Name: $safeName\nEmail: $email\n\n$message',
          }),
        )
        .timeout(const Duration(seconds: 10));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      stderr.writeln('Resend API error (${res.statusCode}): ${res.body}');
      return Response.internalServerError(
        body: jsonEncode({'error': 'Failed to send message.'}),
        headers: _jsonHeaders,
      );
    }

    return Response.ok(jsonEncode({'ok': true}), headers: _jsonHeaders);
  } catch (error) {
    stderr.writeln('Failed to send contact email: $error');
    return Response.internalServerError(
      body: jsonEncode({'error': 'Failed to send message.'}),
      headers: _jsonHeaders,
    );
  }
}

Response _badRequest(String message) {
  return Response.badRequest(
    body: jsonEncode({'error': message}),
    headers: _jsonHeaders,
  );
}
