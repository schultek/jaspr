import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_functions/firebase_functions.dart';
import 'package:http/http.dart' as http;

final resendApiKey = defineSecret('RESEND_API_KEY');

const _fromEmail = 'Jaspr Contact Form <contact@jaspr.site>';
const _toEmail = 'kilian@schultek.dev';
const _maxBodyBytes = 16 * 1024;
final _emailRegex = RegExp(r'''^[^\s@<>,;"']+@[^\s@<>,;"']+\.[^\s@<>,;"']+$''');
final _controlChars = RegExp(r'[\x00-\x1f\x7f]+');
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

  final contentType = request.headers['content-type']?.toLowerCase() ?? '';
  if (!contentType.startsWith('application/json')) {
    return Response(
      415,
      body: jsonEncode({'error': 'Content-Type must be application/json.'}),
      headers: _jsonHeaders,
    );
  }

  final contentLength = request.contentLength;
  if (contentLength != null && contentLength > _maxBodyBytes) {
    return Response(
      413,
      body: jsonEncode({'error': 'Request body is too large.'}),
      headers: _jsonHeaders,
    );
  }

  final bytesBuilder = BytesBuilder(copy: false);
  await for (final chunk in request.read()) {
    bytesBuilder.add(chunk);
    if (bytesBuilder.length > _maxBodyBytes) {
      return Response(
        413,
        body: jsonEncode({'error': 'Request body is too large.'}),
        headers: _jsonHeaders,
      );
    }
  }

  final String rawBody;
  try {
    rawBody = utf8.decode(bytesBuilder.takeBytes());
  } on FormatException {
    return _badRequest('Invalid UTF-8 body.');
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

  final rawHoneypot = decoded['company_fax'];
  if (rawHoneypot != null && rawHoneypot is! String) {
    return _badRequest('Invalid field type.');
  }
  if (rawHoneypot is String && rawHoneypot.trim().isNotEmpty) {
    return Response.ok(jsonEncode({'ok': true}), headers: _jsonHeaders);
  }

  final rawName = decoded['name'];
  final rawEmail = decoded['email'];
  final rawMessage = decoded['message'];
  final rawSource = decoded['source'];
  if (rawName is! String ||
      rawEmail is! String ||
      rawMessage is! String ||
      (rawSource != null && rawSource is! String)) {
    return _badRequest('Expected string values for name, email, and message.');
  }

  final safeName = rawName.replaceAll(_controlChars, ' ').trim();
  final email = rawEmail.replaceAll(_controlChars, '').trim();
  final message = rawMessage
      .replaceAll(RegExp(r'[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]'), '')
      .trim();
  final source = (rawSource as String?)?.trim();
  final subjectPrefix = source == 'contact'
      ? 'Website Contact Inquiry'
      : 'Consulting Inquiry';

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
