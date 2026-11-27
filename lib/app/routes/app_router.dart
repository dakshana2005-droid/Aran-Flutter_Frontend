import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../modules/nearfix/bookings/models/booking_model.dart';
import '../../modules/nearfix/bookings/repositories/booking_repository.dart';
import '../../modules/nearfix/bookings/screens/booking_confirmation_screen.dart';
import '../../modules/nearfix/bookings/screens/booking_summary_screen.dart';
import '../../modules/nearfix/bookings/screens/cancellation_details_screen.dart';
import '../../modules/nearfix/bookings/screens/customer_booking_chat_screen.dart';
import '../../modules/nearfix/bookings/screens/my_bookings_screen.dart';
import '../../modules/nearfix/bookings/screens/service_completion_screen.dart';
import '../../modules/nearfix/payments/screens/cash_on_delivery_bill_screen.dart';
import '../../modules/nearfix/payments/screens/online_payment_screen.dart';
import '../../modules/nearfix/feedback/screens/customer_reviews_screen.dart';
import '../../modules/nearfix/home/screens/nearfix_home_screen.dart';
import '../../modules/nearfix/notifications/screens/customer_notifications_screen.dart';
import '../../modules/nearfix/providers/screens/provider_profile_screen.dart';
import '../../modules/nearfix/providers/screens/service_details_screen.dart';
import '../../modules/nearfix/service_discovery/screens/choose_service_screen.dart';
import '../../modules/nearfix/service_discovery/screens/set_location_screen.dart';
import '../../modules/nearfix/service_discovery/screens/top_professionals_screen.dart';

/// Application routing table using GoRouter.
class AppRouter {
  AppRouter._();

  static const String initialRoute = '/nearfix/home';

  static final GoRouter router = GoRouter(
    initialLocation: initialRoute,
    routes: [
      GoRoute(
        path: '/',
        redirect: (context, state) => initialRoute,
      ),
      GoRoute(
        path: '/nearfix/home',
        builder: (context, state) => const NearfixHomeScreen(),
      ),
      GoRoute(
        path: '/nearfix/notifications',
        builder: (context, state) => const CustomerNotificationsScreen(),
      ),
      GoRoute(
        path: '/nearfix/services/choose',
        builder: (context, state) {
          final category =
              state.extra as String? ?? state.uri.queryParameters['category'];
          return ChooseServiceScreen(initialCategory: category);
        },
      ),
      GoRoute(
        path: '/nearfix/location/set',
        builder: (context, state) {
          String category = 'Electrical';
          String? initialLocation;
          bool isPicker = false;

          if (state.extra is Map<String, dynamic>) {
            final map = state.extra as Map<String, dynamic>;
            category = map['category'] as String? ?? category;
            initialLocation = map['location'] as String? ??
                map['initialLocation'] as String?;
            isPicker = map['isPicker'] as bool? ?? isPicker;
          } else if (state.extra is String) {
            category = state.extra as String;
          }

          category = state.uri.queryParameters['category'] ?? category;
          initialLocation =
              state.uri.queryParameters['location'] ?? initialLocation;
          if (state.uri.queryParameters['isPicker'] == 'true') {
            isPicker = true;
          }

          return SetLocationScreen(
            selectedCategory: category,
            initialLocation: initialLocation,
            isPicker: isPicker,
          );
        },
      ),
      GoRoute(
        path: '/nearfix/providers/top',
        builder: (context, state) {
          String category = 'AC Repair';
          String location = 'Colombo 03, Colombo';
          bool isPicker = false;

          if (state.extra is Map<String, dynamic>) {
            final map = state.extra as Map<String, dynamic>;
            category = map['category'] as String? ?? category;
            location = map['location'] as String? ?? location;
            isPicker = map['isPicker'] as bool? ?? isPicker;
          } else if (state.extra is String) {
            category = state.extra as String;
          }

          category = state.uri.queryParameters['category'] ?? category;
          location = state.uri.queryParameters['location'] ?? location;
          if (state.uri.queryParameters['isPicker'] == 'true') {
            isPicker = true;
          }

          return TopProfessionalsScreen(
            selectedCategory: category,
            confirmedLocation: location,
            isPicker: isPicker,
          );
        },
      ),
      GoRoute(
        path: '/nearfix/providers/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? 'ravi_ac_01';
          String? location = state.uri.queryParameters['location'];
          String? category = state.uri.queryParameters['category'];
          List<String>? initialServices;
          String? otherDescription;

          if (state.extra is Map<String, dynamic>) {
            final map = state.extra as Map<String, dynamic>;
            location = map['location'] as String? ?? location;
            category = map['category'] as String? ?? category;
            if (map['services'] is List) {
              initialServices = (map['services'] as List)
                  .map((e) => e.toString())
                  .toList();
            } else if (map['selectedServices'] is List) {
              initialServices = (map['selectedServices'] as List)
                  .map((e) => e.toString())
                  .toList();
            }
            otherDescription = map['otherServiceDescription'] as String? ??
                map['other'] as String?;
          }

          final queryOther = state.uri.queryParameters['other'] ??
              state.uri.queryParameters['otherServiceDescription'];
          if (queryOther != null && queryOther.isNotEmpty) {
            otherDescription = queryOther;
          }

          return ProviderProfileScreen(
            providerId: id,
            initialLocation: location,
            initialCategory: category,
            initialServices: initialServices,
            initialOtherServiceDescription: otherDescription,
          );
        },
      ),
      GoRoute(
        path: '/nearfix/providers/:id/reviews',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? 'ravi_ac_01';
          return CustomerReviewsScreen(providerId: id);
        },
      ),
      GoRoute(
        path: '/nearfix/services/details',
        builder: (context, state) {
          String providerId = 'ravi_ac_01';
          List<String> serviceNames = [];
          String location = 'Colombo 03, Colombo';
          bool isReadOnly = false;
          bool openedFromBookingSummary = false;
          String? bookingId;
          num? approvedTotal;
          String? otherServiceDescription;

          if (state.extra is Map<String, dynamic>) {
            final map = state.extra as Map<String, dynamic>;
            providerId = map['providerId'] as String? ?? providerId;
            if (map['services'] is List) {
              serviceNames = (map['services'] as List)
                  .map((e) => e.toString())
                  .where((e) => e.isNotEmpty)
                  .toList();
            } else if (map['serviceNames'] is List) {
              serviceNames = (map['serviceNames'] as List)
                  .map((e) => e.toString())
                  .where((e) => e.isNotEmpty)
                  .toList();
            } else if (map['serviceName'] is String) {
              serviceNames = [map['serviceName'] as String];
            } else if (map['service'] is String) {
              serviceNames = [map['service'] as String];
            }
            location = map['location'] as String? ?? location;
            isReadOnly = map['isReadOnly'] as bool? ?? isReadOnly;
            openedFromBookingSummary =
                map['openedFromBookingSummary'] as bool? ??
                    openedFromBookingSummary;
            bookingId = map['bookingId'] as String?;
            approvedTotal = map['approvedTotal'] as num?;
            otherServiceDescription =
                map['otherServiceDescription'] as String? ??
                    map['other'] as String?;
          }

          providerId = state.uri.queryParameters['providerId'] ?? providerId;
          final queryServices = state.uri.queryParameters['services'];
          if (queryServices != null && queryServices.trim().isNotEmpty) {
            serviceNames = queryServices
                .split(',')
                .map((s) => s.trim())
                .where((s) => s.isNotEmpty)
                .toList();
          } else {
            final single = state.uri.queryParameters['service'] ??
                state.uri.queryParameters['serviceName'];
            if (single != null && single.isNotEmpty && serviceNames.isEmpty) {
              serviceNames = [single];
            }
          }

          otherServiceDescription = state.uri.queryParameters['other'] ??
              state.uri.queryParameters['otherServiceDescription'] ??
              otherServiceDescription;

          if (serviceNames.isEmpty &&
              (otherServiceDescription == null ||
                  otherServiceDescription.trim().isEmpty)) {
            serviceNames = ['AC Repair'];
          }

          location = state.uri.queryParameters['location'] ?? location;
          if (state.uri.queryParameters['isReadOnly'] == 'true') {
            isReadOnly = true;
          }
          if (state.uri.queryParameters['openedFromBookingSummary'] == 'true') {
            openedFromBookingSummary = true;
          }
          bookingId = state.uri.queryParameters['bookingId'] ?? bookingId;

          return ServiceDetailsScreen(
            providerId: providerId,
            serviceNames: serviceNames,
            serviceName: serviceNames.isNotEmpty
                ? serviceNames.first
                : 'Other service request',
            location: location,
            isReadOnly: isReadOnly,
            openedFromBookingSummary: openedFromBookingSummary,
            bookingId: bookingId,
            approvedTotal: approvedTotal,
            otherServiceDescription: otherServiceDescription,
          );
        },
      ),
      GoRoute(
        path: '/nearfix/bookings/confirmation',
        builder: (context, state) {
          String providerId = 'ravi_ac_01';
          List<String> serviceNames = [];
          String location = 'Colombo 03, Colombo';
          String? otherServiceDescription;

          num? estimatedTotal;
          if (state.extra is Map<String, dynamic>) {
            final map = state.extra as Map<String, dynamic>;
            providerId = map['providerId'] as String? ?? providerId;
            if (map['services'] is List) {
              serviceNames = (map['services'] as List)
                  .map((e) => e.toString())
                  .where((e) => e.isNotEmpty)
                  .toList();
            } else if (map['serviceNames'] is List) {
              serviceNames = (map['serviceNames'] as List)
                  .map((e) => e.toString())
                  .where((e) => e.isNotEmpty)
                  .toList();
            }
            location = map['location'] as String? ?? location;
            otherServiceDescription =
                map['otherServiceDescription'] as String? ??
                    map['other'] as String?;
            if (map['estimatedTotal'] is num) {
              estimatedTotal = map['estimatedTotal'] as num;
            }
          }

          providerId = state.uri.queryParameters['providerId'] ?? providerId;
          final queryServices = state.uri.queryParameters['services'];
          if (queryServices != null && queryServices.trim().isNotEmpty) {
            serviceNames = queryServices
                .split(',')
                .map((s) => s.trim())
                .where((s) => s.isNotEmpty)
                .toList();
          }

          location = state.uri.queryParameters['location'] ?? location;
          otherServiceDescription = state.uri.queryParameters['other'] ??
              state.uri.queryParameters['otherServiceDescription'] ??
              otherServiceDescription;
          final queryEst = state.uri.queryParameters['estimatedTotal'];
          if (queryEst != null && estimatedTotal == null) {
            estimatedTotal = num.tryParse(queryEst);
          }

          if (serviceNames.isEmpty &&
              (otherServiceDescription == null ||
                  otherServiceDescription.trim().isEmpty)) {
            serviceNames = ['AC Repair'];
          }

          return BookingConfirmationScreen(
            initialProviderId: providerId,
            initialServices: serviceNames,
            initialLocation: location,
            initialOtherServiceDescription: otherServiceDescription,
            initialEstimatedTotal: estimatedTotal,
          );
        },
      ),
      GoRoute(
        path: '/nearfix/bookings/summary',
        builder: (context, state) {
          BookingModel? booking;
          String? bookingId;

          if (state.extra is BookingModel) {
            booking = state.extra as BookingModel;
            bookingId = booking.id;
          } else if (state.extra is Map<String, dynamic>) {
            final map = state.extra as Map<String, dynamic>;
            bookingId = map['id'] as String? ?? map['bookingId'] as String?;
            if (bookingId != null) {
              booking = BookingRepository.getBookingById(bookingId);
            }
          }

          bookingId ??= state.uri.queryParameters['id'] ??
              state.uri.queryParameters['bookingId'];
          if (booking == null && bookingId != null) {
            booking = BookingRepository.getBookingById(bookingId);
          }

          return BookingSummaryScreen(
            booking: booking,
            bookingId: bookingId,
          );
        },
      ),
      GoRoute(
        path: '/nearfix/bookings/chat',
        builder: (context, state) {
          BookingModel? booking;
          String? bookingId;

          if (state.extra is BookingModel) {
            booking = state.extra as BookingModel;
            bookingId = booking.id;
          } else if (state.extra is Map<String, dynamic>) {
            final map = state.extra as Map<String, dynamic>;
            bookingId = map['id'] as String? ?? map['bookingId'] as String?;
            if (bookingId != null) {
              booking = BookingRepository.getBookingById(bookingId);
            }
          }

          bookingId ??= state.uri.queryParameters['id'] ??
              state.uri.queryParameters['bookingId'];
          if (booking == null && bookingId != null) {
            booking = BookingRepository.getBookingById(bookingId);
          }

          return CustomerBookingChatScreen(
            booking: booking,
            bookingId: bookingId,
          );
        },
      ),
      GoRoute(
        path: '/nearfix/payments/online',
        builder: (context, state) {
          BookingModel? booking;
          String? bookingId;

          if (state.extra is BookingModel) {
            booking = state.extra as BookingModel;
            bookingId = booking.id;
          } else if (state.extra is Map<String, dynamic>) {
            final map = state.extra as Map<String, dynamic>;
            bookingId = map['id'] as String? ?? map['bookingId'] as String?;
            if (bookingId != null) {
              booking = BookingRepository.getBookingById(bookingId);
            }
          }

          bookingId ??= state.uri.queryParameters['id'] ??
              state.uri.queryParameters['bookingId'];
          if (booking == null && bookingId != null) {
            booking = BookingRepository.getBookingById(bookingId);
          }

          return OnlinePaymentScreen(
            booking: booking,
            bookingId: bookingId,
          );
        },
      ),
      GoRoute(
        path: '/nearfix/bookings/completion',
        builder: (context, state) {
          BookingModel? booking;
          String? bookingId;

          if (state.extra is BookingModel) {
            booking = state.extra as BookingModel;
            bookingId = booking.id;
          } else if (state.extra is Map<String, dynamic>) {
            final map = state.extra as Map<String, dynamic>;
            bookingId = map['id'] as String? ?? map['bookingId'] as String?;
            if (bookingId != null) {
              booking = BookingRepository.getBookingById(bookingId);
            }
          }

          bookingId ??= state.uri.queryParameters['id'] ??
              state.uri.queryParameters['bookingId'];
          if (booking == null && bookingId != null) {
            booking = BookingRepository.getBookingById(bookingId);
          }

          return ServiceCompletionScreen(
            booking: booking,
            bookingId: bookingId,
          );
        },
      ),
      GoRoute(
        path: '/nearfix/bookings/bill',
        builder: (context, state) {
          BookingModel? booking;
          String? bookingId;

          if (state.extra is BookingModel) {
            booking = state.extra as BookingModel;
            bookingId = booking.id;
          } else if (state.extra is Map<String, dynamic>) {
            final map = state.extra as Map<String, dynamic>;
            bookingId = map['id'] as String? ?? map['bookingId'] as String?;
            if (bookingId != null) {
              booking = BookingRepository.getBookingById(bookingId);
            }
          }

          bookingId ??= state.uri.queryParameters['id'] ??
              state.uri.queryParameters['bookingId'];
          if (booking == null && bookingId != null) {
            booking = BookingRepository.getBookingById(bookingId);
          }

          return CashOnDeliveryBillScreen(
            booking: booking,
            bookingId: bookingId,
          );
        },
      ),
      GoRoute(
        path: '/nearfix/bookings/cancellation-details',
        builder: (context, state) {
          BookingModel? booking;
          String? bookingId;

          if (state.extra is BookingModel) {
            booking = state.extra as BookingModel;
            bookingId = booking.id;
          } else if (state.extra is Map<String, dynamic>) {
            final map = state.extra as Map<String, dynamic>;
            bookingId = map['id'] as String? ?? map['bookingId'] as String?;
            if (bookingId != null) {
              booking = BookingRepository.getBookingById(bookingId);
            }
          }

          bookingId ??= state.uri.queryParameters['id'] ??
              state.uri.queryParameters['bookingId'];
          if (booking == null && bookingId != null) {
            booking = BookingRepository.getBookingById(bookingId);
          }

          return CancellationDetailsScreen(
            booking: booking,
            bookingId: bookingId,
          );
        },
      ),
      GoRoute(
        path: '/nearfix/bookings',
        builder: (context, state) {
          final tabStr = state.uri.queryParameters['tab'];
          BookingFilterTab tab = BookingFilterTab.active;
          if (tabStr == 'pending') tab = BookingFilterTab.pending;
          if (tabStr == 'completed') tab = BookingFilterTab.completed;
          if (tabStr == 'cancelled') tab = BookingFilterTab.cancelled;
          return MyBookingsScreen(initialTab: tab);
        },
      ),
      GoRoute(
        path: '/nearfix/my-bookings',
        redirect: (context, state) => '/nearfix/bookings',
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Text('Route not found: ${state.uri.toString()}'),
      ),
    ),
  );
}
