/// Base type for expected errors surfaced to the UI. [message] is
/// Indonesian, user-facing text.
sealed class Failure implements Exception {
  const Failure(this.message);

  final String message;
}

class StorageFailure extends Failure {
  const StorageFailure([super.message = 'Data tidak dapat disimpan.']);
}

class CameraFailure extends Failure {
  const CameraFailure([super.message = 'Kamera tidak dapat digunakan.']);
}

class DetectionFailure extends Failure {
  const DetectionFailure([super.message = 'Gerakan tidak dapat dikenali.']);
}
