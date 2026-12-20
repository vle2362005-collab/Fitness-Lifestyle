import 'dart:async';
import 'dart:io' show Platform;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:permission_handler/permission_handler.dart';

import 'api.dart';
import 'models.dart';
import 'replay_page.dart';

/// Inference stays on the phone. Only normalized joints go to ASP.NET.
class AndroidPoseInput {
  static InputImage fromCamera(CameraImage image, InputImageRotation rotation) {
    final width = image.width, height = image.height;
    if (width <= 0 || height <= 0 || width.isOdd || height.isOdd) {
      throw const FormatException(
        'Kích thước khung hình camera không phù hợp.',
      );
    }

    if (image.format.group == ImageFormatGroup.bgra8888 &&
        image.planes.length == 1) {
      final plane = image.planes.first;
      return InputImage.fromBytes(
        bytes: plane.bytes,
        metadata: InputImageMetadata(
          size: Size(width.toDouble(), height.toDouble()),
          rotation: rotation,
          format: InputImageFormat.bgra8888,
          bytesPerRow: plane.bytesPerRow,
        ),
      );
    }

    final length = width * height * 3 ~/ 2;
    final Uint8List bytes;
    if (image.planes.length == 1) {
      final plane = image.planes.first;
      final rowStride = plane.bytesPerRow;
      final rows = height * 3 ~/ 2;
      if (rowStride == width && plane.bytes.length >= length) {
        bytes = Uint8List.sublistView(plane.bytes, 0, length);
      } else if (rowStride > width &&
          plane.bytes.length >= (rows - 1) * rowStride + width) {
        bytes = Uint8List(length);
        for (var row = 0; row < rows; row++) {
          final srcStart = row * rowStride;
          bytes.setRange(
            row * width,
            (row + 1) * width,
            plane.bytes,
            srcStart,
          );
        }
      } else {
        throw const FormatException('Dữ liệu khung hình NV21 không hợp lệ.');
      }
    } else if (image.planes.length == 3) {
      // Android YUV_420_888 planes are Y, U, V. Respect row and pixel strides.
      final y = image.planes[0], u = image.planes[1], v = image.planes[2];
      final yStride = y.bytesPerPixel ?? 1,
          uStride = u.bytesPerPixel ?? 1,
          vStride = v.bytesPerPixel ?? 1;
      final lastY = (height - 1) * y.bytesPerRow + (width - 1) * yStride;
      final lastU =
          (height ~/ 2 - 1) * u.bytesPerRow + (width ~/ 2 - 1) * uStride;
      final lastV =
          (height ~/ 2 - 1) * v.bytesPerRow + (width ~/ 2 - 1) * vStride;
      if (lastY >= y.bytes.length ||
          lastU >= u.bytes.length ||
          lastV >= v.bytes.length) {
        throw const FormatException('Không đọc được các lớp ảnh YUV.');
      }
      bytes = Uint8List(length);
      var offset = 0;
      for (var row = 0; row < height; row++) {
        for (var col = 0; col < width; col++) {
          bytes[offset++] = y.bytes[row * y.bytesPerRow + col * yStride];
        }
      }
      for (var row = 0; row < height ~/ 2; row++) {
        for (var col = 0; col < width ~/ 2; col++) {
          bytes[offset++] = v.bytes[row * v.bytesPerRow + col * vStride];
          bytes[offset++] = u.bytes[row * u.bytesPerRow + col * uStride];
        }
      }
    } else {
      throw const FormatException(
        'Camera không trả NV21 hoặc YUV 3 lớp. Thử bằng điện thoại Android thật.',
      );
    }

    return InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(width.toDouble(), height.toDouble()),
        rotation: rotation,
        format: InputImageFormat.nv21,
        bytesPerRow: width,
      ),
    );
  }
}

enum _CameraStatus {
  idle,
  requestingPermission,
  permissionDenied,
  permissionPermanentlyDenied,
  noCamera,
  initializing,
  ready,
  error,
}

class _CameraStageException implements Exception {
  const _CameraStageException(this.status, this.message);
  final _CameraStatus status;
  final String message;
}

class _Capture {
  String? id;
  CameraController? camera;
  PoseDetector? detector;
  Future<void>? inFlight;
  Future<void>? initFuture;
  Future<void>? _closing;
  VoidCallback? controllerListener;
  final clock = Stopwatch();
  int sequence = 0;
  int lastSample = -100;
  int lastSentTime = -1;
  bool isFrontLens = false;
  bool stopped = false;
  bool ready = false;

  Future<void> close() {
    stopped = true;
    return _closing ??= _close();
  }

  Future<void> _close() async {
    try {
      await initFuture;
    } catch (_) {}
    final controller = camera;
    final listener = controllerListener;
    if (controller != null && listener != null) {
      try {
        controller.removeListener(listener);
      } catch (_) {}
      controllerListener = null;
    }
    if (controller != null &&
        controller.value.isInitialized &&
        controller.value.isStreamingImages) {
      try {
        await controller.stopImageStream();
      } catch (_) {}
    }
    try {
      await inFlight;
    } catch (_) {}
    try {
      await detector?.close();
    } catch (_) {}
    detector = null;
    if (controller != null) {
      try {
        await controller.dispose();
      } catch (_) {}
      camera = null;
    }
    clock.stop();
  }
}

class LiveCoachPage extends StatefulWidget {
  const LiveCoachPage({
    super.key,
    required this.exercise,
    required this.api,
    required this.account,
    required this.onShare,
  });
  final Exercise exercise;
  final FitnessApi api;
  final Account account;
  final void Function(BuildContext, int) onShare;

  @override
  State<LiveCoachPage> createState() => _LiveCoachPageState();
}

class _LiveCoachPageState extends State<LiveCoachPage>
    with WidgetsBindingObserver {
  static const landmarks = <PoseLandmarkType, String>{
    PoseLandmarkType.leftShoulder: 'left_shoulder',
    PoseLandmarkType.rightShoulder: 'right_shoulder',
    PoseLandmarkType.leftElbow: 'left_elbow',
    PoseLandmarkType.rightElbow: 'right_elbow',
    PoseLandmarkType.leftWrist: 'left_wrist',
    PoseLandmarkType.rightWrist: 'right_wrist',
    PoseLandmarkType.leftHip: 'left_hip',
    PoseLandmarkType.rightHip: 'right_hip',
    PoseLandmarkType.leftKnee: 'left_knee',
    PoseLandmarkType.rightKnee: 'right_knee',
    PoseLandmarkType.leftAnkle: 'left_ankle',
    PoseLandmarkType.rightAnkle: 'right_ankle',
  };
  static const _initTimeout = Duration(seconds: 12);

  _Capture? _capture;
  PoseFrame? _frame;
  PoseStep? _step;
  SavedWorkout? _saved;
  String? _error;
  _CameraStatus _status = _CameraStatus.idle;
  CameraLensDirection _preferredLens = CameraLensDirection.back;
  bool _busy = false;
  bool _preview = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_recheckPermissionOnResume());
      return;
    }
    if (state != AppLifecycleState.paused &&
        state != AppLifecycleState.hidden &&
        state != AppLifecycleState.detached) {
      return;
    }
    if (_status == _CameraStatus.requestingPermission) return;

    final capture = _capture;
    if (capture == null || capture.stopped) return;
    _capture = null;
    unawaited(_disposeSession(capture));
    if (mounted) {
      setState(() {
        _preview = false;
        _busy = false;
        _status = _CameraStatus.error;
        _error =
            'Camera đã tắt khi ứng dụng chuyển ra nền. Bấm Thử lại để mở lại.';
      });
    }
  }

  Future<void> _recheckPermissionOnResume() async {
    if (_status != _CameraStatus.permissionDenied &&
        _status != _CameraStatus.permissionPermanentlyDenied) {
      return;
    }
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) return;
    try {
      final status = await Permission.camera.status;
      if (!mounted) return;
      if (status.isGranted) {
        setState(() {
          _status = _CameraStatus.idle;
          _error = null;
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final capture = _capture;
    _capture = null;
    if (capture != null) {
      unawaited(_disposeSession(capture));
    }
    super.dispose();
  }

  Future<void> _disposeSession(
    _Capture capture, {
    bool cancelRemote = true,
  }) async {
    await capture.close();
    final id = capture.id;
    capture.id = null;
    if (cancelRemote && id != null) {
      try {
        await widget.api.cancelCoach(id, widget.account);
      } catch (_) {}
    }
  }

  String _message(Object error) {
    if (error is _CameraStageException) return error.message;
    if (error is TimeoutException) {
      return 'Khởi tạo camera quá lâu. Kiểm tra thiết bị hoặc thử lại.';
    }
    if (error is ApiException) return error.message;
    if (error is FormatException) return error.message;
    if (error is CameraException) {
      return switch (error.code) {
        'CameraAccessDenied' ||
        'cameraPermission' =>
          'Quyền truy cập camera bị từ chối. Vui lòng cấp quyền để tiếp tục.',
        'CameraAccessDeniedWithoutPrompt' ||
        'CameraAccessRestricted' =>
          'Quyền camera đã bị chặn trong hệ thống. Vui lòng mở Cài đặt để cấp quyền.',
        'CameraPermissionsRequestOngoing' =>
          'Hệ thống đang chờ xác nhận quyền camera. Vui lòng thử lại.',
        'CameraAccess' ||
        'CameraAccessException' =>
          'Không thể truy cập camera. Thiết bị có thể đang bận hoặc thiếu quyền.',
        _ => error.description ?? 'Không mở được camera (${error.code}).',
      };
    }
    if (error is PlatformException) {
      return error.message ?? 'Lỗi phần cứng camera (${error.code}).';
    }
    return 'Không xử lý được camera. Thử lại hoặc dùng ca phát lại.';
  }

  _CameraStatus _statusForError(Object error) {
    if (error is _CameraStageException) return error.status;
    if (error is CameraException) {
      return switch (error.code) {
        'CameraAccessDenied' ||
        'cameraPermission' ||
        'CameraPermissionsRequestOngoing' =>
          _CameraStatus.permissionDenied,
        'CameraAccessDeniedWithoutPrompt' ||
        'CameraAccessRestricted' =>
          _CameraStatus.permissionPermanentlyDenied,
        _ => _CameraStatus.error,
      };
    }
    return _CameraStatus.error;
  }

  Future<void> _ensureCameraPermission() async {
    if (kIsWeb) {
      throw const _CameraStageException(
        _CameraStatus.error,
        'Camera AI trên ứng dụng di động chỉ hỗ trợ Android/iOS. Hãy dùng bản Web hoặc ca phát lại.',
      );
    }
    if (!(Platform.isAndroid || Platform.isIOS)) {
      throw const _CameraStageException(
        _CameraStatus.error,
        'Thiết bị hiện tại chưa hỗ trợ ML Kit camera trực tiếp. Hãy thử trên Android/iOS hoặc dùng ca phát lại.',
      );
    }
    try {
      var status = await Permission.camera.status;
      if (status.isGranted) return;
      if (status.isPermanentlyDenied || status.isRestricted) {
        throw const _CameraStageException(
          _CameraStatus.permissionPermanentlyDenied,
          'Quyền camera đã bị từ chối vĩnh viễn. Mở Cài đặt ứng dụng để cấp quyền Camera.',
        );
      }
      status = await Permission.camera.request();
      if (status.isGranted) return;
      if (status.isPermanentlyDenied || status.isRestricted) {
        throw const _CameraStageException(
          _CameraStatus.permissionPermanentlyDenied,
          'Quyền camera đã bị chặn. Vui lòng mở Cài đặt ứng dụng để bật quyền Camera.',
        );
      }
      throw const _CameraStageException(
        _CameraStatus.permissionDenied,
        'Bạn đã từ chối quyền truy cập camera. Vui lòng cấp quyền để mở AI Coach.',
      );
    } on MissingPluginException {
      // Fallback to camera plugin's native permission check when permission_handler is unavailable (e.g. tests).
    } on UnsupportedError {
      // Fallback on unsupported platforms.
    }
  }

  Future<CameraDescription> _selectCamera() async {
    final devices = await availableCameras().timeout(
      const Duration(seconds: 8),
      onTimeout: () => throw const _CameraStageException(
        _CameraStatus.error,
        'Tìm kiếm camera quá lâu. Vui lòng thử lại.',
      ),
    );
    if (devices.isEmpty) {
      throw const _CameraStageException(
        _CameraStatus.noCamera,
        'Không tìm thấy camera nào trên thiết bị này.',
      );
    }
    final preferred = devices.where((d) => d.lensDirection == _preferredLens);
    if (preferred.isNotEmpty) return preferred.first;
    return devices.first;
  }

  Future<CameraController> _initializeController(
    _Capture capture,
    CameraDescription desc,
  ) async {
    final configs = Platform.isIOS
        ? const [(ResolutionPreset.medium, ImageFormatGroup.bgra8888)]
        : const [
            (ResolutionPreset.medium, ImageFormatGroup.nv21),
            (ResolutionPreset.medium, ImageFormatGroup.yuv420),
            (ResolutionPreset.low, ImageFormatGroup.yuv420),
          ];

    Object? lastError;
    for (final (preset, format) in configs) {
      if (capture.stopped || !mounted) {
        throw const ApiException('Đã dừng mở camera.');
      }
      final controller = CameraController(
        desc,
        preset,
        enableAudio: false,
        imageFormatGroup: format,
      );
      capture.camera = controller;

      final errorCompleter = Completer<void>();
      void listener() {
        if (!controller.value.hasError) return;
        final errDesc =
            controller.value.errorDescription ??
            'Thiết bị camera báo lỗi khi kết nối.';
        if (!errorCompleter.isCompleted) {
          errorCompleter.completeError(
            CameraException('CameraError', errDesc),
          );
          return;
        }
        if (capture.ready && !capture.stopped && mounted && _capture == capture) {
          _capture = null;
          unawaited(_disposeSession(capture));
          setState(() {
            _preview = false;
            _busy = false;
            _status = _CameraStatus.error;
            _error = errDesc;
          });
        }
      }

      capture.controllerListener = listener;
      controller.addListener(listener);

      try {
        final initTask = controller.initialize();
        capture.initFuture = initTask;
        await Future.any<void>([initTask, errorCompleter.future]).timeout(
          _initTimeout,
          onTimeout: () => throw TimeoutException(
            'Hết thời gian chờ khởi tạo camera.',
            _initTimeout,
          ),
        );
        if (!controller.value.isInitialized) {
          throw CameraException(
            'CameraInitFailed',
            'Không thể khởi tạo phiên xem trước camera.',
          );
        }
        if (!controller.supportsImageStreaming()) {
          throw const _CameraStageException(
            _CameraStatus.error,
            'Thiết bị không hỗ trợ luồng khung hình camera trực tiếp.',
          );
        }
        try {
          await controller.lockCaptureOrientation(DeviceOrientation.portraitUp);
        } catch (_) {}
        return controller;
      } catch (error) {
        lastError = error;
        controller.removeListener(listener);
        capture.controllerListener = null;
        capture.camera = null;
        try {
          await controller.dispose();
        } catch (_) {}
        capture.initFuture = null;
        if (error is _CameraStageException ||
            error is TimeoutException ||
            (error is CameraException &&
                const {
                  'CameraAccessDenied',
                  'CameraAccessDeniedWithoutPrompt',
                  'CameraAccessRestricted',
                  'cameraPermission',
                  'CameraPermissionsRequestOngoing',
                }.contains(error.code))) {
          rethrow;
        }
      }
    }
    throw lastError ?? CameraException('CameraInitFailed', 'Không mở được camera.');
  }

  Future<void> _start() async {
    if (_capture != null || _busy) return;
    final capture = _Capture();
    _capture = capture;
    setState(() {
      _busy = true;
      _preview = false;
      _status = _CameraStatus.requestingPermission;
      _error = null;
      _frame = null;
      _step = null;
      _saved = null;
    });
    try {
      await _ensureCameraPermission();
      if (capture.stopped || !mounted) {
        throw const ApiException('Đã dừng mở camera.');
      }
      setState(() => _status = _CameraStatus.initializing);
      final desc = await _selectCamera();
      capture.isFrontLens = desc.lensDirection == CameraLensDirection.front;
      final rotation =
          InputImageRotationValue.fromRawValue(desc.sensorOrientation) ??
          InputImageRotation.rotation0deg;
      if (capture.stopped || !mounted) {
        throw const ApiException('Đã dừng mở camera.');
      }

      final controller = await _initializeController(capture, desc);
      if (capture.stopped || !mounted) {
        throw const ApiException('Đã dừng mở camera.');
      }

      capture.detector = PoseDetector(
        options: PoseDetectorOptions(
          mode: PoseDetectionMode.stream,
          model: PoseDetectionModel.base,
        ),
      );
      capture.id = await widget.api.startCoach(widget.exercise, widget.account);
      if (capture.stopped || !mounted) {
        throw const ApiException('Đã dừng mở camera.');
      }

      capture.clock.start();
      await controller.startImageStream(
        (image) => _onImage(capture, image, rotation),
      );
      if (capture.stopped || !mounted) {
        throw const ApiException('Đã dừng mở camera.');
      }
      capture.ready = true;
      setState(() {
        _preview = true;
        _status = _CameraStatus.ready;
      });
    } catch (error) {
      await _disposeSession(capture);
      if (mounted && _capture == capture) {
        setState(() {
          _capture = null;
          _preview = false;
          _status = _statusForError(error);
          _error = _message(error);
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _onImage(
    _Capture capture,
    CameraImage image,
    InputImageRotation rotation,
  ) {
    if (!mounted || capture.stopped || capture.inFlight != null) return;
    final time = capture.clock.elapsedMilliseconds;
    if (time >= 595000) {
      _capture = null;
      unawaited(_disposeSession(capture));
      setState(() {
        _preview = false;
        _status = _CameraStatus.idle;
        _error = 'Phiên camera đã tự dừng sau giới hạn 10 phút.';
      });
      return;
    }
    if (time - capture.lastSample < 100) return;
    capture.lastSample = time;
    capture.inFlight = _sample(
      capture,
      image,
      rotation,
      time,
    ).whenComplete(() => capture.inFlight = null);
  }

  Future<void> _sample(
    _Capture capture,
    CameraImage image,
    InputImageRotation rotation,
    int time,
  ) async {
    try {
      final detector = capture.detector;
      final id = capture.id;
      if (detector == null || id == null) return;
      final poses = await detector.processImage(
        AndroidPoseInput.fromCamera(image, rotation),
      );
      if (!mounted || capture.stopped) return;
      final rotated =
          rotation == InputImageRotation.rotation90deg ||
          rotation == InputImageRotation.rotation270deg;
      final width = rotated ? image.height : image.width,
          height = rotated ? image.width : image.height;
      final joints = <String, Joint>{};
      if (poses.isNotEmpty) {
        for (final entry in landmarks.entries) {
          final p = poses.first.landmarks[entry.key];
          if (p == null ||
              !p.x.isFinite ||
              !p.y.isFinite ||
              !p.likelihood.isFinite) {
            continue;
          }
          joints[entry.value] = Joint(
            (p.x / width).clamp(0.0, 1.0).toDouble(),
            (p.y / height).clamp(0.0, 1.0).toDouble(),
            p.likelihood.clamp(0.0, 1.0).toDouble(),
          );
        }
      }
      final frame = PoseFrame(width, height, joints);
      setState(() => _frame = frame);
      final safeTime = time <= capture.lastSentTime ? capture.lastSentTime + 1 : time;
      capture.lastSentTime = safeTime;
      final result = await widget.api.sendFrame(id, widget.account, {
        'sequence': capture.sequence++,
        'timestampMs': safeTime,
        'width': width,
        'height': height,
        'points': joints.map(
          (name, p) => MapEntry(name, {'x': p.x, 'y': p.y, 'score': p.score}),
        ),
      });
      if (mounted && !capture.stopped) {
        setState(() {
          _step = result;
          _error = null;
        });
      }
    } catch (error) {
      if (!mounted || capture.stopped) return;
      final fatalApi =
          error is ApiException && [401, 404, 409].contains(error.status);
      if (error is FormatException || fatalApi) {
        _capture = null;
        // Closing waits for this callback; do not await close inside the frame task.
        unawaited(_disposeSession(capture, cancelRemote: !fatalApi));
        setState(() {
          _preview = false;
          _status = _CameraStatus.error;
          _error = _message(error);
        });
      } else {
        setState(() => _error = _message(error));
      }
    }
  }

  Future<void> _end(bool save) async {
    final capture = _capture;
    if (capture == null || _busy) return;
    setState(() {
      _busy = true;
      _preview = false;
      _error = null;
    });
    await capture.close();
    if (!mounted) return;
    try {
      final id = capture.id;
      capture.id = null;
      if (id != null) {
        if (save) {
          final result = await widget.api.finishCoach(id, widget.account);
          if (mounted) {
            setState(() {
              _saved = result;
              _step = result.result;
            });
          }
        } else {
          await widget.api.cancelCoach(id, widget.account);
        }
      }
      if (mounted) {
        setState(() {
          _capture = null;
          _status = _CameraStatus.idle;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = _message(error);
          if (!save || (error is ApiException && error.status == 404)) {
            _capture = null;
            _status = _CameraStatus.error;
          } else {
            _status = _CameraStatus.error;
          }
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openSettings() async {
    try {
      await openAppSettings();
    } catch (_) {}
  }

  Widget _buildCameraPlaceholder(BuildContext context) {
    final (IconData icon, String title, bool showProgress) = switch (_status) {
      _CameraStatus.requestingPermission => (
        Icons.verified_user_outlined,
        'Đang xin quyền truy cập camera…',
        true,
      ),
      _CameraStatus.permissionDenied => (
        Icons.no_photography_outlined,
        'Chưa có quyền truy cập camera',
        false,
      ),
      _CameraStatus.permissionPermanentlyDenied => (
        Icons.settings_applications_outlined,
        'Quyền camera đã bị chặn trong Cài đặt',
        false,
      ),
      _CameraStatus.noCamera => (
        Icons.videocam_off_outlined,
        'Không tìm thấy thiết bị camera',
        false,
      ),
      _CameraStatus.initializing => (
        Icons.camera_alt_outlined,
        'Đang kết nối camera và AI Coach…',
        true,
      ),
      _CameraStatus.error => (
        Icons.error_outline,
        'Không thể kết nối camera',
        false,
      ),
      _CameraStatus.idle || _CameraStatus.ready => (
        Icons.videocam_outlined,
        'Camera đang tắt',
        false,
      ),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (showProgress) ...[
              const SizedBox(height: 12),
              const CircularProgressIndicator(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildControls() {
    if (_capture != null) {
      return Wrap(
        spacing: 10,
        children: [
          FilledButton(
            onPressed: _busy ? null : () => _end(true),
            child: const Text('Kết thúc và lưu'),
          ),
          OutlinedButton(
            onPressed: _busy ? null : () => _end(false),
            child: const Text('Hủy'),
          ),
        ],
      );
    }

    final retryLabel = switch (_status) {
      _CameraStatus.permissionDenied => 'Cấp quyền & thử lại',
      _CameraStatus.permissionPermanentlyDenied ||
      _CameraStatus.noCamera ||
      _CameraStatus.error =>
        'Thử lại',
      _ => 'Bắt đầu camera',
    };

    return Wrap(
      spacing: 10,
      runSpacing: 8,
      children: [
        FilledButton.icon(
          onPressed: _busy ? null : _start,
          icon: Icon(
            _status == _CameraStatus.idle
                ? Icons.videocam_outlined
                : Icons.refresh,
          ),
          label: Text(retryLabel),
        ),
        if (_status == _CameraStatus.permissionPermanentlyDenied)
          OutlinedButton.icon(
            onPressed: _busy ? null : _openSettings,
            icon: const Icon(Icons.settings_outlined),
            label: const Text('Mở Cài đặt'),
          ),
        if (_status == _CameraStatus.idle || _status == _CameraStatus.error)
          OutlinedButton.icon(
            onPressed: _busy
                ? null
                : () => setState(() {
                      _preferredLens =
                          _preferredLens == CameraLensDirection.back
                              ? CameraLensDirection.front
                              : CameraLensDirection.back;
                    }),
            icon: const Icon(Icons.cameraswitch_outlined),
            label: Text(
              _preferredLens == CameraLensDirection.back
                  ? 'Camera sau'
                  : 'Camera trước',
            ),
          ),
        if (_status == _CameraStatus.noCamera || _status == _CameraStatus.error)
          OutlinedButton(
            onPressed: _busy
                ? null
                : () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ReplayPage(
                          exercise: widget.exercise,
                          api: widget.api,
                          account: widget.account,
                        ),
                      ),
                    ),
            child: const Text('Thử dữ liệu mẫu'),
          ),
      ],
    );
  }

  String _jointPairText(PoseFrame? frame, String a, String v, String c) {
    if (frame == null) return '—';
    final l = calcJointAngleDeg(frame.joints['left_$a'], frame.joints['left_$v'], frame.joints['left_$c']);
    final r = calcJointAngleDeg(frame.joints['right_$a'], frame.joints['right_$v'], frame.joints['right_$c']);
    if (l != null && r != null) return '${l.round()}° / ${r.round()}°';
    if (l != null) return '${l.round()}°';
    if (r != null) return '${r.round()}°';
    return '—';
  }

  Widget _angleTile(String label, String value, bool highlight) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: highlight ? const Color(0x1f3b82f6) : const Color(0xff07080d),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: highlight ? const Color(0x523b82f6) : const Color(0x14eef0f5)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Color(0xff7a8296), fontSize: 12)),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'JetBrainsMono',
            color: highlight ? const Color(0xff93c5fd) : const Color(0xffeef0f5),
            fontSize: 14.5,
            fontWeight: FontWeight.w500,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final frame = _frame,
        camera = _capture?.camera,
        step = _step,
        saved = _saved;
    final hint = step?.feedbackLabel;
    final canPreview =
        _preview &&
        camera != null &&
        camera.value.isInitialized &&
        !camera.value.hasError &&
        camera.value.previewSize != null;
    final primary = widget.exercise.primaryJoint;

    return Scaffold(
      appBar: AppBar(title: Text('AI Coach · ${widget.exercise.name}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xff11141c),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0x14eef0f5)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    'Đặt máy cố định và giữ đủ các khớp trong khung hình',
                    style: TextStyle(color: Color(0xffa3a9b8), fontSize: 13),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  widget.exercise.angleGuide,
                  style: const TextStyle(
                    fontFamily: 'JetBrainsMono',
                    color: Color(0xff4cc38a),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (canPreview)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AspectRatio(
                aspectRatio: frame == null
                    ? 1 / camera.value.aspectRatio
                    : frame.width / frame.height,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CameraPreview(camera),
                    if (frame != null)
                      IgnorePointer(
                        child: CustomPaint(
                          painter: SkeletonPainter(
                            frame,
                            transparent: true,
                            mirrorX: _capture?.isFrontLens ?? false,
                            primaryJoint: primary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            )
          else
            _buildCameraPlaceholder(context),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  step?.phaseLabel ?? 'Chờ bắt đầu',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                step?.angle == null ? 'Góc —' : '${step?.angle?.toStringAsFixed(1)}°',
                style: const TextStyle(
                  fontFamily: 'JetBrainsMono',
                  color: Color(0xff3b82f6),
                  fontSize: 17,
                  fontWeight: FontWeight.w500,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Builder(
            builder: (context) {
              final isTimeBased = widget.exercise.isTimeBased || (step?.isTimeBased ?? false);
              final holdSec = step?.holdSeconds ?? 0;
              final goodHoldSec = step?.goodHoldSeconds ?? 0;
              final liveCal = widget.exercise.caloriesPerMin * (holdSec / 60.0);
              final alerts = step?.repAlerts ?? const <RepAlert>[];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (isTimeBased)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Chip(label: Text('Giữ ${holdSec.toStringAsFixed(1)}s')),
                        Chip(label: Text('Chuẩn trục ${goodHoldSec.toStringAsFixed(1)}s')),
                        Chip(label: Text('${liveCal.toStringAsFixed(1)} kcal')),
                      ],
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Chip(label: Text('${step?.completed ?? 0} rep')),
                        Chip(label: Text('${step?.formOk ?? 0} đạt chuẩn')),
                        Chip(label: Text('${alerts.length} rep cần chỉnh')),
                      ],
                    ),
                  if (!isTimeBased && alerts.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0x22e5484d),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0x80e5484d)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Cảnh báo tư thế (${alerts.length} rep chưa chuẩn: ${alerts.map((a) => '#${a.repNumber}').join(', ')})',
                            style: const TextStyle(
                              fontFamily: 'SpaceGrotesk',
                              color: Color(0xffffb4b6),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          for (final a in alerts.reversed.take(5))
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: const Color(0x3de5484d),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      'Rep #${a.repNumber}',
                                      style: const TextStyle(
                                        fontFamily: 'JetBrainsMono',
                                        color: Color(0xffff9ea1),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      a.message.replaceFirst(RegExp(r'^Rep #\d+ chưa chuẩn:\s*'), ''),
                                      style: const TextStyle(color: Color(0xffe2e8f0), fontSize: 12, height: 1.35),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
          if (hint != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(hint, style: const TextStyle(color: Color(0xffa3a9b8))),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                _error ?? '',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          const SizedBox(height: 10),
          _buildControls(),
          if (_busy)
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: LinearProgressIndicator(),
            ),
          if (saved != null) ...[
            const SizedBox(height: 12),
            Text(
              saved.feedbackSummary ??
                  (saved.result.isTimeBased
                      ? 'Đã lưu phiên giữ ${saved.durationSeconds.toStringAsFixed(1)}s · ${saved.caloriesBurned.toStringAsFixed(1)} kcal'
                      : 'Đã lưu phiên tập vào lịch sử'),
              style: const TextStyle(color: Color(0xff4cc38a)),
            ),
            const SizedBox(height: 6),
            OutlinedButton(
              onPressed: () => widget.onShare(context, saved.analysisId),
              child: const Text('Chia sẻ lên Cộng đồng'),
            ),
          ],
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.35,
            children: [
              _angleTile('Khuỷu tay', _jointPairText(frame, 'shoulder', 'elbow', 'wrist'), primary == 'elbow'),
              _angleTile('Khớp vai', _jointPairText(frame, 'hip', 'shoulder', 'elbow'), primary == 'shoulder'),
              _angleTile('Khớp hông', _jointPairText(frame, 'shoulder', 'hip', 'knee'), primary == 'hip'),
              _angleTile('Đầu gối', _jointPairText(frame, 'hip', 'knee', 'ankle'), primary == 'knee'),
            ],
          ),
        ],
      ),
    );
  }
}
