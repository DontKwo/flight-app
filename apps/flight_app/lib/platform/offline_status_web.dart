import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

Stream<String>? watchOfflineStatus() {
  const String eventName = 'flight-offline-status';
  late final StreamController<String> status;

  void publish() => status.add(
    web.document.documentElement?.getAttribute('data-flight-offline') ??
        'unavailable',
  );

  final JSFunction handleStatus = ((web.Event _) => publish()).toJS;
  status = StreamController<String>(
    onListen: () {
      web.window.addEventListener(eventName, handleStatus);
      publish();
    },
    onCancel: () => web.window.removeEventListener(eventName, handleStatus),
  );
  return status.stream;
}
