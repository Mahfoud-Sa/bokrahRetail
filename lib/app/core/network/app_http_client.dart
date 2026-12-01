import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:pretty_http_logger/pretty_http_logger.dart';

/// Creates the shared application [http.Client].
///
/// In debug builds ([kDebugMode]), wraps requests with [pretty_http_logger]
/// at [LogLevel.BODY] so URLs, headers, status codes, timings, and formatted
/// JSON payloads are printed cleanly to the debug console.
/// In release/profile builds, returns a plain [http.Client] with zero logging
/// overhead.
http.Client createAppHttpClient() {
  if (kDebugMode) {
    return HttpClientWithMiddleware.build(
      middlewares: [
        HttpLogger(logLevel: LogLevel.BODY),
      ],
    );
  }
  return http.Client();
}
