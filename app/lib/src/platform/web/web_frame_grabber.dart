import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:auditor_lib/auditor_lib.dart';
import 'package:web/web.dart' as web;

/// Takes pictures of what the user chose to share with this tab.
///
/// The browser decides what is shared: [open] makes it show its own picker,
/// and the user picks a screen, a window or a tab, or says no. While the
/// share lasts the browser shows its own sign, and the user can end it from
/// there at any time; [ended] tells the app when that happens.
///
/// A picture is one frame of the shared stream drawn on a canvas at the
/// chosen size and encoded by the browser. Nothing is recorded as video.
class WebFrameGrabber implements FrameGrabber {
  final StreamController<void> _ended = StreamController<void>.broadcast();
  web.MediaStream? _stream;
  web.HTMLVideoElement? _video;

  @override
  Future<void> open() async {
    if (_stream != null) return;
    final web.MediaStream stream;
    try {
      stream = await web.window.navigator.mediaDevices
          .getDisplayMedia(
            web.DisplayMediaStreamOptions(video: true.toJS, audio: false.toJS),
          )
          .toDart;
    } on Object catch (e) {
      // The browser names the reason. "Not allowed" is the user's no, or a
      // page that may not ask; anything else means it cannot be done here.
      final text = e.toString();
      final refused = text.contains('NotAllowed') || text.contains('Abort');
      throw FrameGrabException(
        refused ? FrameGrabProblem.denied : FrameGrabProblem.unsupported,
        text,
      );
    }
    final web.HTMLVideoElement video;
    try {
      video = web.HTMLVideoElement()
        ..muted = true
        ..autoplay = true
        ..srcObject = stream;
      for (final track in stream.getVideoTracks().toDart) {
        track.addEventListener(
          'ended',
          ((web.Event _) {
            if (identical(_stream, stream)) _ended.add(null);
          }).toJS,
        );
      }
      await video.play().toDart;
    } on Object catch (e) {
      // The share is already running; do not leave it on when set-up fails.
      _stopTracks(stream);
      throw FrameGrabException(FrameGrabProblem.failed, 'open failed: $e');
    }
    _stream = stream;
    _video = video;
  }

  @override
  Future<GrabbedFrame> grab(CaptureConfig config) async {
    try {
      return await _grab(config);
    } on FrameGrabException {
      rethrow;
    } on Object catch (e) {
      // JS errors, a failed encode or a bad state must not escape as other
      // types: the session only knows how to handle FrameGrabException.
      throw FrameGrabException(FrameGrabProblem.failed, 'grab failed: $e');
    }
  }

  Future<GrabbedFrame> _grab(CaptureConfig config) async {
    final video = _video;
    if (video == null) {
      throw const FrameGrabException(FrameGrabProblem.failed, 'not open');
    }
    final sourceWidth = video.videoWidth;
    final sourceHeight = video.videoHeight;
    if (sourceWidth == 0 || sourceHeight == 0) {
      throw const FrameGrabException(FrameGrabProblem.failed, 'no frame yet');
    }
    final size = config.scaledSize(sourceWidth, sourceHeight);
    final canvas = web.HTMLCanvasElement()
      ..width = size.width
      ..height = size.height;
    final context = canvas.getContext('2d');
    if (context == null) {
      throw const FrameGrabException(FrameGrabProblem.failed, 'no canvas');
    }
    (context as web.CanvasRenderingContext2D).drawImage(
      video,
      0,
      0,
      size.width,
      size.height,
    );

    // WebP where the browser can write it, JPEG where it cannot. A browser
    // that does not know a type answers with PNG, which is far too large.
    var blob = await _encode(canvas, 'image/webp', config.quality);
    if (blob == null || blob.type != 'image/webp') {
      blob = await _encode(canvas, 'image/jpeg', config.quality);
    }
    if (blob == null) {
      throw const FrameGrabException(FrameGrabProblem.failed, 'not encoded');
    }
    final buffer = await blob.arrayBuffer().toDart;
    return GrabbedFrame(
      bytes: Uint8List.fromList(buffer.toDart.asUint8List()),
      width: size.width,
      height: size.height,
      format: switch (blob.type) {
        'image/webp' => ImageFormat.webp,
        'image/jpeg' => ImageFormat.jpeg,
        _ => ImageFormat.png,
      },
    );
  }

  Future<web.Blob?> _encode(
    web.HTMLCanvasElement canvas,
    String type,
    int quality,
  ) {
    final done = Completer<web.Blob?>();
    canvas.toBlob(
      // A tear-off of `complete` has no JS-compatible signature.
      // ignore: unnecessary_lambdas
      ((web.Blob? blob) => done.complete(blob)).toJS,
      type,
      (quality / 100).toJS,
    );
    return done.future;
  }

  void _stopTracks(web.MediaStream stream) {
    for (final track in stream.getTracks().toDart) {
      track.stop();
    }
  }

  @override
  Future<void> close() async {
    final stream = _stream;
    _stream = null;
    final video = _video;
    _video = null;
    video?.srcObject = null;
    if (stream != null) _stopTracks(stream);
  }

  @override
  Stream<void> get ended => _ended.stream;
}
