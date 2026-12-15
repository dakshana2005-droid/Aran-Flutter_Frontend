import 'package:characters/characters.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/errors/app_exception.dart';
import '../models/booking_rating.dart';
import '../services/booking_rating_service.dart';

/// Where the "Rate Your Experience" card is in its flow.
enum BookingRatingStatus {
  /// Looking up the booking's job and any existing review.
  checking,

  /// The review status could not be read; the customer can retry.
  loadFailed,

  /// The server has no completed job of this customer for the booking.
  unavailable,

  /// Waiting for the customer to choose stars and submit.
  ready,

  /// The review is being sent to the server.
  submitting,

  /// The server confirmed the review that was just submitted.
  submitted,

  /// The server already holds this customer's review for the booking.
  alreadyReviewed,

  /// The customer chose "Skip for Now".
  skipped,
}

/// State for one booking's rating card, kept apart from the screen that
/// shows it. A review only counts as saved after the server confirms it.
class BookingRatingController extends ChangeNotifier {
  BookingRatingController({required this.bookingId, required this._service});

  final String bookingId;
  final BookingRatingService _service;

  static const String loadErrorMessage =
      'Could not check the review status. Please try again.';
  static const String submitErrorMessage =
      'Your review could not be submitted. Please try again.';
  static const String reviewTooLongMessage =
      'Your review must be ${BookingRatingScale.maxReviewLength} characters or fewer.';

  BookingRatingStatus _status = BookingRatingStatus.checking;
  int _stars = 0;
  String? _errorMessage;
  String? _jobId;
  SubmittedBookingRating? _savedRating;
  int _loadGeneration = 0;
  bool _disposed = false;

  BookingRatingStatus get status => _status;

  /// Selected stars, 0 when none are selected yet.
  int get stars => _stars;

  String? get errorMessage => _errorMessage;

  /// The server's copy of this customer's review, once known.
  SubmittedBookingRating? get savedRating => _savedRating;

  String? get ratingDescription => BookingRatingScale.describe(_stars);

  bool get canSubmit =>
      _status == BookingRatingStatus.ready &&
      BookingRatingScale.isValid(_stars);

  /// Reads the booking's job and whether the customer already reviewed it.
  Future<void> load() async {
    if (_disposed || _status == BookingRatingStatus.submitting) return;
    final generation = ++_loadGeneration;
    final changed =
        _status != BookingRatingStatus.checking || _errorMessage != null;
    _status = BookingRatingStatus.checking;
    _errorMessage = null;
    if (changed) _emit();
    try {
      final jobId = await _service.findCompletedJobId(bookingId);
      if (_isStale(generation)) return;
      if (jobId == null) {
        _status = BookingRatingStatus.unavailable;
      } else {
        _jobId = jobId;
        final own = await _service.findOwnRating(jobId);
        if (_isStale(generation)) return;
        if (own != null) {
          _savedRating = own;
          _stars = own.stars;
          _status = BookingRatingStatus.alreadyReviewed;
        } else {
          _status = BookingRatingStatus.ready;
        }
      }
    } on AppException catch (error) {
      if (_isStale(generation)) return;
      _status = BookingRatingStatus.loadFailed;
      _errorMessage = error.message;
    } catch (_) {
      if (_isStale(generation)) return;
      _status = BookingRatingStatus.loadFailed;
      _errorMessage = loadErrorMessage;
    }
    _emit();
  }

  void selectStars(int value) {
    if (_status != BookingRatingStatus.ready ||
        !BookingRatingScale.isValid(value) ||
        (value == _stars && _errorMessage == null)) {
      return;
    }
    _stars = value;
    _errorMessage = null;
    _emit();
  }

  /// Sends the review. Returns true only when the server confirmed it.
  Future<bool> submit({String reviewText = ''}) async {
    if (!canSubmit) return false;
    final text = reviewText.trim();
    if (text.characters.length > BookingRatingScale.maxReviewLength) {
      _errorMessage = reviewTooLongMessage;
      _emit();
      return false;
    }
    _status = BookingRatingStatus.submitting;
    _errorMessage = null;
    _emit();

    var jobId = _jobId;
    try {
      jobId ??= await _service.findCompletedJobId(bookingId);
      if (_disposed) return false;
      if (jobId == null) {
        _status = BookingRatingStatus.unavailable;
        _emit();
        return false;
      }
      _jobId = jobId;
      final saved = await _service.submitRating(
        jobId,
        stars: _stars,
        reviewText: text.isEmpty ? null : text,
      );
      if (_disposed) return false;
      _savedRating = saved;
      _status = BookingRatingStatus.submitted;
      _emit();
      return true;
    } on ConflictException catch (error) {
      // 409 also covers "already reviewed"; confirm with the server.
      final existing = jobId == null ? null : await _ownRatingOrNull(jobId);
      if (_disposed) return false;
      if (existing != null) {
        _savedRating = existing;
        _stars = existing.stars;
        _status = BookingRatingStatus.alreadyReviewed;
      } else {
        _status = BookingRatingStatus.ready;
        _errorMessage = error.message;
      }
    } on AppException catch (error) {
      if (_disposed) return false;
      _status = BookingRatingStatus.ready;
      _errorMessage = error.message;
    } catch (_) {
      if (_disposed) return false;
      _status = BookingRatingStatus.ready;
      _errorMessage = submitErrorMessage;
    }
    _emit();
    return false;
  }

  /// "Skip for Now": hides the form without saving anything.
  void skip() {
    if (_status != BookingRatingStatus.ready) return;
    _status = BookingRatingStatus.skipped;
    _errorMessage = null;
    _emit();
  }

  /// Brings the form back after [skip], keeping the chosen stars.
  void resume() {
    if (_status != BookingRatingStatus.skipped) return;
    _status = BookingRatingStatus.ready;
    _emit();
  }

  Future<SubmittedBookingRating?> _ownRatingOrNull(String jobId) async {
    try {
      return await _service.findOwnRating(jobId);
    } catch (_) {
      return null;
    }
  }

  bool _isStale(int generation) => _disposed || generation != _loadGeneration;

  void _emit() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
