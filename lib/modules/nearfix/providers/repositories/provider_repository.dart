import 'package:flutter/material.dart';

import '../../feedback/models/customer_review.dart';
import '../../quotations/models/service_estimate.dart';
import '../models/provider_model.dart';

/// Repository supplying customer-facing NearFix provider details and sample reviews.
class ProviderRepository {
  ProviderRepository._();

  static final Map<String, NearFixProvider> _providers = {
    'ravi_ac_01': const NearFixProvider(
      id: 'ravi_ac_01',
      name: 'Ravi AC Service',
      category: 'AC Repair',
      avatarAsset: 'assets/images/nearfix/provider_avatar.png',
      rating: 4.8,
      reviewCount: 124,
      distanceKm: 1.2,
      isAvailable: true,
      isVerified: true,
      completedJobs: '500+',
      experienceYears: '4+ Yrs',
      positiveReviewsPercent: '100%',
      about: 'Professional AC servicing and repairs with over four years of experience. Specializing in installation, maintenance and genuine spare parts.',
      services: [
        ProviderServiceItem(
          name: 'AC Repair',
          dotColor: Color(0xFFEF4444), // Coral Red
        ),
        ProviderServiceItem(
          name: 'Dust Cleaning',
          dotColor: Color(0xFF0D9488), // Teal
        ),
        ProviderServiceItem(
          name: 'AC Installation',
          dotColor: Color(0xFF22C55E), // Green
        ),
        ProviderServiceItem(
          name: 'AMC Service',
          dotColor: Color(0xFF8B5CF6), // Purple
        ),
        ProviderServiceItem(
          name: 'AC Uninstallation',
          dotColor: Color(0xFFF59E0B), // Orange
        ),
      ],
      serviceArea: 'Kollupitiya, Bambalapitiya, Cinnamon Gardens and n...',
      serviceAreas: [
        'Kollupitiya',
        'Bambalapitiya',
        'Cinnamon Gardens',
        'Havelock Town',
        'Wellawatte',
        'Colombo 03',
        'Colombo 07',
      ],
      phone: '+94 77 123 4567',
      sampleReviews: [
        CustomerReview(
          id: 'rev_ravi_01',
          providerId: 'ravi_ac_01',
          reviewerName: 'Suresh K.',
          initials: 'SK',
          rating: 5.0,
          date: '2 days ago',
          isVerifiedCustomer: true,
          comment: 'Very professional and fixed my AC quickly. Reasonable price and good service.',
        ),
        CustomerReview(
          id: 'rev_ravi_02',
          providerId: 'ravi_ac_01',
          reviewerName: 'Nuwan P.',
          initials: 'NP',
          rating: 5.0,
          date: '1 week ago',
          isVerifiedCustomer: true,
          comment: 'Arrived right on time in Kollupitiya and solved the gas leaking issue. Highly recommended!',
        ),
        CustomerReview(
          id: 'rev_ravi_03',
          providerId: 'ravi_ac_01',
          reviewerName: 'Dilshan M.',
          initials: 'DM',
          rating: 4.0,
          date: '3 weeks ago',
          isVerifiedCustomer: false,
          comment: 'Good service, cleaned both indoor and outdoor AC units thoroughly.',
        ),
      ],
    ),
    'metro_cool_02': const NearFixProvider(
      id: 'metro_cool_02',
      name: 'Metro Cool Services',
      category: 'AC Repair',
      avatarAsset: 'assets/images/nearfix/metro_cool_02.jpg',
      rating: 4.6,
      reviewCount: 98,
      distanceKm: 2.4,
      isAvailable: true,
      isVerified: true,
      completedJobs: '320+',
      experienceYears: '3+ Yrs',
      positiveReviewsPercent: '97%',
      about: 'Experienced cooling specialists serving Colombo residential and commercial units. Rapid emergency diagnosis and gas recharging.',
      services: [
        ProviderServiceItem(name: 'AC Repair', dotColor: Color(0xFFEF4444)),
        ProviderServiceItem(name: 'Gas Refilling', dotColor: Color(0xFF0D9488)),
        ProviderServiceItem(name: 'Deep Cleaning', dotColor: Color(0xFF22C55E)),
        ProviderServiceItem(name: 'Filter Change', dotColor: Color(0xFF8B5CF6)),
      ],
      serviceArea: 'Bambalapitiya, Wellawatte, Havelock Town and n...',
      serviceAreas: [
        'Bambalapitiya',
        'Wellawatte',
        'Havelock Town',
        'Dehiwala',
        'Mount Lavinia',
      ],
      phone: '+94 71 987 6543',
      sampleReviews: [
        CustomerReview(
          id: 'rev_metro_01',
          providerId: 'metro_cool_02',
          reviewerName: 'Priyantha F.',
          initials: 'PF',
          rating: 5.0,
          date: '4 days ago',
          isVerifiedCustomer: true,
          comment: 'Quick gas refilling service for our office AC. Very polite technician.',
        ),
        CustomerReview(
          id: 'rev_metro_02',
          providerId: 'metro_cool_02',
          reviewerName: 'Amanda S.',
          initials: 'AS',
          rating: 4.0,
          date: '2 weeks ago',
          isVerifiedCustomer: true,
          comment:
              'Helpful diagnostic check, cool airflow restored completely.',
        ),
      ],
    ),
    'smart_ac_03': const NearFixProvider(
      id: 'smart_ac_03',
      name: 'Smart AC Solutions',
      category: 'AC Repair',
      avatarAsset: 'assets/images/nearfix/smart_ac_03.jpg',
      rating: 4.9,
      reviewCount: 156,
      distanceKm: 5.8,
      isAvailable: false,
      isVerified: true,
      completedJobs: '650+',
      experienceYears: '6+ Yrs',
      positiveReviewsPercent: '99%',
      about: 'Certified inverter and VRV AC technicians with state-of-the-art digital inspection gear.',
      services: [
        ProviderServiceItem(name: 'Full Service', dotColor: Color(0xFFEF4444)),
        ProviderServiceItem(
          name: 'Inverter Repair',
          dotColor: Color(0xFF0D9488),
        ),
        ProviderServiceItem(
          name: 'PCB Diagnostics',
          dotColor: Color(0xFF22C55E),
        ),
        ProviderServiceItem(name: 'Chemical Wash', dotColor: Color(0xFFF59E0B)),
      ],
      serviceArea: 'Rajagiriya, Battaramulla, Nawala and n...',
      serviceAreas: [
        'Rajagiriya',
        'Battaramulla',
        'Nawala',
        'Nugegoda',
        'Kotte',
      ],
      phone: '+94 76 555 4321',
      sampleReviews: [
        CustomerReview(
          id: 'rev_smart_01',
          providerId: 'smart_ac_03',
          reviewerName: 'Kaveen T.',
          initials: 'KT',
          rating: 5.0,
          date: '5 days ago',
          isVerifiedCustomer: true,
          comment: 'Best inverter AC repair in Colombo. Replaced the faulty capacitor cleanly.',
        ),
      ],
    ),
    'kamal_plumb_01': const NearFixProvider(
      id: 'kamal_plumb_01',
      name: 'Kamal Plumbing Works',
      category: 'Plumbing',
      avatarAsset: 'assets/images/nearfix/kamal_plumb_01.jpg',
      rating: 4.9,
      reviewCount: 142,
      distanceKm: 1.5,
      isAvailable: true,
      isVerified: true,
      completedJobs: '480+',
      experienceYears: '5+ Yrs',
      positiveReviewsPercent: '98%',
      about: 'Licensed master plumber handling pipe leaks, bathroom fixtures, drainage blockages, and water motor repairs with genuine parts.',
      services: [
        ProviderServiceItem(name: 'Pipe Repair', dotColor: Color(0xFFEF4444)),
        ProviderServiceItem(
          name: 'Leak Detection',
          dotColor: Color(0xFF0D9488),
        ),
        ProviderServiceItem(
          name: 'Drain Cleaning',
          dotColor: Color(0xFF22C55E),
        ),
        ProviderServiceItem(
          name: 'Tap Replacement',
          dotColor: Color(0xFF8B5CF6),
        ),
      ],
      serviceArea: 'Colombo 07, Cinnamon Gardens, Borella and n...',
      serviceAreas: [
        'Colombo 07',
        'Cinnamon Gardens',
        'Borella',
        'Maradana',
        'Dematagoda',
      ],
      phone: '+94 77 444 3322',
      sampleReviews: [
        CustomerReview(
          id: 'rev_kamal_01',
          providerId: 'kamal_plumb_01',
          reviewerName: 'Sanjeewa D.',
          initials: 'SD',
          rating: 5.0,
          date: '3 days ago',
          isVerifiedCustomer: true,
          comment:
              'Fixed our bathroom pipe leak in 30 minutes without any mess.',
        ),
        CustomerReview(
          id: 'rev_kamal_02',
          providerId: 'kamal_plumb_01',
          reviewerName: 'Mahesh R.',
          initials: 'MR',
          rating: 5.0,
          date: '1 week ago',
          isVerifiedCustomer: true,
          comment: 'Excellent water pressure restoration in our kitchen sink.',
        ),
      ],
    ),
    'colombo_pipe_02': const NearFixProvider(
      id: 'colombo_pipe_02',
      name: 'Colombo Pipe Care',
      category: 'Plumbing',
      avatarAsset: 'assets/images/nearfix/colombo_pipe_02.jpg',
      rating: 4.7,
      reviewCount: 86,
      distanceKm: 3.1,
      isAvailable: true,
      isVerified: true,
      completedJobs: '260+',
      experienceYears: '3+ Yrs',
      positiveReviewsPercent: '96%',
      about:
          'Specialist emergency plumbing squad in Colombo metropolitan area.',
      services: [
        ProviderServiceItem(name: 'Pipe Care', dotColor: Color(0xFFEF4444)),
        ProviderServiceItem(name: 'Leak Fix', dotColor: Color(0xFF0D9488)),
      ],
      serviceArea: 'Dehiwala, Mount Lavinia, Wellawatte and n...',
      serviceAreas: [
        'Dehiwala',
        'Mount Lavinia',
        'Wellawatte',
        'Ratmalana',
        'Moratuwa',
      ],
      phone: '+94 72 333 1122',
      sampleReviews: [
        CustomerReview(
          id: 'rev_colombo_pipe_01',
          providerId: 'colombo_pipe_02',
          reviewerName: 'Nadeeka S.',
          initials: 'NS',
          rating: 4.5,
          date: '6 days ago',
          isVerifiedCustomer: true,
          comment: 'Quick and clean replacement of leaky kitchen valves.',
        ),
      ],
    ),
    'lanka_power_01': const NearFixProvider(
      id: 'lanka_power_01',
      name: 'Lanka Power Electricals',
      category: 'Electrical',
      avatarAsset: 'assets/images/nearfix/lanka_power_01.jpg',
      rating: 4.8,
      reviewCount: 110,
      distanceKm: 1.8,
      isAvailable: true,
      isVerified: true,
      completedJobs: '410+',
      experienceYears: '4+ Yrs',
      positiveReviewsPercent: '98%',
      about: 'Registered electrical contractor providing wiring, circuit breaker troubleshooting, tripping repair, and appliance connections.',
      services: [
        ProviderServiceItem(name: 'Wiring Repair', dotColor: Color(0xFFEF4444)),
        ProviderServiceItem(
          name: 'Lighting Setup',
          dotColor: Color(0xFF0D9488),
        ),
        ProviderServiceItem(
          name: 'Circuit Breaker',
          dotColor: Color(0xFF22C55E),
        ),
        ProviderServiceItem(
          name: 'Appliance Setup',
          dotColor: Color(0xFF8B5CF6),
        ),
      ],
      serviceArea: 'Colombo 03, Kollupitiya, Fort, Pettah and n...',
      serviceAreas: [
        'Colombo 03',
        'Kollupitiya',
        'Fort',
        'Pettah',
        'Slave Island',
      ],
      phone: '+94 77 888 9900',
      sampleReviews: [
        CustomerReview(
          id: 'rev_lanka_01',
          providerId: 'lanka_power_01',
          reviewerName: 'Thilina W.',
          initials: 'TW',
          rating: 5.0,
          date: '2 days ago',
          isVerifiedCustomer: true,
          comment: 'Solved circuit breaker tripping issue quickly and safely.',
        ),
      ],
    ),
    'apex_electric_02': const NearFixProvider(
      id: 'apex_electric_02',
      name: 'Apex Electric Works',
      category: 'Electrical',
      avatarAsset: 'assets/images/nearfix/apex_electric_02.jpg',
      rating: 4.6,
      reviewCount: 72,
      distanceKm: 2.9,
      isAvailable: true,
      isVerified: true,
      completedJobs: '210+',
      experienceYears: '3+ Yrs',
      positiveReviewsPercent: '95%',
      about:
          'Domestic power and light installation with high safety compliance.',
      services: [
        ProviderServiceItem(name: 'Lighting', dotColor: Color(0xFFEF4444)),
        ProviderServiceItem(
          name: 'Fan Installation',
          dotColor: Color(0xFF0D9488),
        ),
      ],
      serviceArea: 'Kollupitiya, Bambalapitiya, Havelock Town and n...',
      serviceAreas: [
        'Kollupitiya',
        'Bambalapitiya',
        'Havelock Town',
        'Kirulapone',
      ],
      phone: '+94 75 111 2233',
      sampleReviews: [
        CustomerReview(
          id: 'rev_apex_01',
          providerId: 'apex_electric_02',
          reviewerName: 'Hiran K.',
          initials: 'HK',
          rating: 4.5,
          date: '1 week ago',
          isVerifiedCustomer: true,
          comment: 'Neat fan wiring installation, fair pricing.',
        ),
      ],
    ),
    'voltguard_03': const NearFixProvider(
      id: 'voltguard_03',
      name: 'VoltGuard Solutions',
      category: 'Electrical',
      avatarAsset: 'assets/images/nearfix/voltguard_03.jpg',
      rating: 4.9,
      reviewCount: 130,
      distanceKm: 7.2,
      isAvailable: false,
      isVerified: true,
      completedJobs: '380+',
      experienceYears: '5+ Yrs',
      positiveReviewsPercent: '99%',
      about: 'Heavy-duty industrial and residential electrical power protection, surge prevention, and complete appliance setups.',
      services: [
        ProviderServiceItem(
          name: 'Appliance Setup',
          dotColor: Color(0xFFEF4444),
        ),
        ProviderServiceItem(
          name: 'Circuit Breaker',
          dotColor: Color(0xFF0D9488),
        ),
        ProviderServiceItem(name: 'Wiring Check', dotColor: Color(0xFF22C55E)),
        ProviderServiceItem(name: 'Power Backup', dotColor: Color(0xFF8B5CF6)),
      ],
      serviceArea:
          'Colombo 03, Kollupitiya, Bambalapitiya, Colombo 07 and n...',
      serviceAreas: [
        'Colombo 03',
        'Kollupitiya',
        'Bambalapitiya',
        'Colombo 07',
        'Dehiwala',
      ],
      phone: '+94 77 222 3344',
      sampleReviews: [
        CustomerReview(
          id: 'rev_volt_01',
          providerId: 'voltguard_03',
          reviewerName: 'Rohan P.',
          initials: 'RP',
          rating: 5.0,
          date: '3 days ago',
          isVerifiedCustomer: true,
          comment: 'Installed our commercial surge protector and whole-home power backup flawlessly.',
        ),
        CustomerReview(
          id: 'rev_volt_02',
          providerId: 'voltguard_03',
          reviewerName: 'Anura D.',
          initials: 'AD',
          rating: 5.0,
          date: '1 week ago',
          isVerifiedCustomer: true,
          comment: 'Very knowledgeable electrical engineers, solved frequent breaker trips.',
        ),
      ],
    ),
    'new_tech_09': const NearFixProvider(
      id: 'new_tech_09',
      name: 'QuickFix Electricals',
      category: 'Electrical',
      avatarAsset: '',
      rating: 5.0,
      reviewCount: 0,
      distanceKm: 2.0,
      isAvailable: true,
      isVerified: true,
      completedJobs: '12+',
      experienceYears: '1+ Yrs',
      positiveReviewsPercent: '100%',
      about: 'Newly registered electrical technician for urgent socket and lighting fixes.',
      services: [
        ProviderServiceItem(name: 'Wiring Check', dotColor: Color(0xFFEF4444)),
        ProviderServiceItem(name: 'Socket Repair', dotColor: Color(0xFF0D9488)),
      ],
      serviceArea: 'Service areas not available',
      serviceAreas: [], // Empty list for testing empty areas
      phone: '+94 77 999 0011',
      sampleReviews: [], // Empty list for testing zero reviews
    ),
    'city_drain_03': const NearFixProvider(
      id: 'city_drain_03',
      name: 'City Drainage Solutions',
      category: 'Plumbing',
      avatarAsset: 'assets/images/nearfix/city_drain_03.jpg',
      rating: 4.5,
      reviewCount: 64,
      distanceKm: 6.4,
      isAvailable: false,
      isVerified: true,
      completedJobs: '190+',
      experienceYears: '3+ Yrs',
      positiveReviewsPercent: '94%',
      about: 'Specialist pipeline clearance, stormwater drainage, and commercial pipe inspection.',
      services: [
        ProviderServiceItem(
          name: 'Drain Cleaning',
          dotColor: Color(0xFFEF4444),
        ),
        ProviderServiceItem(
          name: 'Pipe Unclogging',
          dotColor: Color(0xFF0D9488),
        ),
      ],
      serviceArea: 'Colombo 05, Colombo 06, Nugegoda and surrounding areas',
      serviceAreas: ['Colombo 05', 'Colombo 06', 'Nugegoda', 'Kirulapone'],
      phone: '+94 71 444 5566',
      sampleReviews: [
        CustomerReview(
          id: 'rev_city_01',
          providerId: 'city_drain_03',
          reviewerName: 'Suranga M.',
          initials: 'SM',
          rating: 4.5,
          date: '2 weeks ago',
          isVerifiedCustomer: true,
          comment: 'Resolved main line drain blockage thoroughly.',
        ),
      ],
    ),
    'painting_pro_01': const NearFixProvider(
      id: 'painting_pro_01',
      name: 'Colombo Pro Painting',
      category: 'Painting',
      avatarAsset: 'assets/images/nearfix/painting_pro_01.jpg',
      rating: 4.8,
      reviewCount: 104,
      distanceKm: 2.1,
      isAvailable: true,
      isVerified: true,
      completedJobs: '340+',
      experienceYears: '4+ Yrs',
      positiveReviewsPercent: '98%',
      about: 'Professional interior and exterior painting services in Colombo. We deliver flawless wall preparation, smooth finishes, and long-lasting premium paints.',
      services: [
        ProviderServiceItem(
          name: 'Interior Painting',
          dotColor: Color(0xFFEF4444),
        ),
        ProviderServiceItem(
          name: 'Exterior Painting',
          dotColor: Color(0xFF0D9488),
        ),
        ProviderServiceItem(
          name: 'Wall Preparation',
          dotColor: Color(0xFF22C55E),
        ),
        ProviderServiceItem(
          name: 'Ceiling Painting',
          dotColor: Color(0xFF8B5CF6),
        ),
      ],
      serviceArea:
          'Colombo 03, Colombo 07, Kollupitiya, Bambalapitiya and n...',
      serviceAreas: [
        'Colombo 03',
        'Colombo 07',
        'Kollupitiya',
        'Bambalapitiya',
        'Havelock Town',
        'Cinnamon Gardens',
      ],
      phone: '+94 77 333 4455',
      sampleReviews: [
        CustomerReview(
          id: 'rev_paint_pro_01',
          providerId: 'painting_pro_01',
          reviewerName: 'Ruwan H.',
          initials: 'RH',
          rating: 5.0,
          date: '3 days ago',
          isVerifiedCustomer: true,
          comment: 'Outstanding interior painting work! Walls look fresh, smooth and neatly edged.',
        ),
        CustomerReview(
          id: 'rev_paint_pro_02',
          providerId: 'painting_pro_01',
          reviewerName: 'Dilani S.',
          initials: 'DS',
          rating: 4.8,
          date: '1 week ago',
          isVerifiedCustomer: true,
          comment: 'Very neat crew. Cleaned up all drop cloths and finished right on schedule.',
        ),
      ],
    ),
    'painting_master_02': const NearFixProvider(
      id: 'painting_master_02',
      name: 'Master Painting Care',
      category: 'Painting',
      avatarAsset: 'assets/images/nearfix/painting_master_02.jpg',
      rating: 4.7,
      reviewCount: 88,
      distanceKm: 3.5,
      isAvailable: true,
      isVerified: true,
      completedJobs: '280+',
      experienceYears: '5+ Yrs',
      positiveReviewsPercent: '96%',
      about: 'Master painting and waterproofing specialists. High-grade weather-shield coatings and texture finishes for homes and commercial spaces.',
      services: [
        ProviderServiceItem(
          name: 'Interior Painting',
          dotColor: Color(0xFFEF4444),
        ),
        ProviderServiceItem(
          name: 'Waterproof Painting',
          dotColor: Color(0xFF0D9488),
        ),
        ProviderServiceItem(name: 'Texture Paint', dotColor: Color(0xFF22C55E)),
        ProviderServiceItem(name: 'Wood Varnish', dotColor: Color(0xFFF59E0B)),
      ],
      serviceArea: 'Nugegoda, Rajagiriya, Nawala, Kotte and n...',
      serviceAreas: [
        'Nugegoda',
        'Rajagiriya',
        'Nawala',
        'Kotte',
        'Battaramulla',
      ],
      phone: '+94 71 666 7788',
      sampleReviews: [
        CustomerReview(
          id: 'rev_paint_mast_01',
          providerId: 'painting_master_02',
          reviewerName: 'Sunil J.',
          initials: 'SJ',
          rating: 5.0,
          date: '5 days ago',
          isVerifiedCustomer: true,
          comment: 'Excellent waterproofing and exterior wall painting. No more moisture stains!',
        ),
      ],
    ),
    'painting_elite_03': const NearFixProvider(
      id: 'painting_elite_03',
      name: 'Elite Painting Experts',
      category: 'Painting',
      avatarAsset: 'assets/images/nearfix/painting_elite_03.jpg',
      rating: 4.9,
      reviewCount: 120,
      distanceKm: 6.0,
      isAvailable: false,
      isVerified: true,
      completedJobs: '450+',
      experienceYears: '6+ Yrs',
      positiveReviewsPercent: '99%',
      about: 'Premium architectural finishes, color consultation, and designer feature walls by certified master painters.',
      services: [
        ProviderServiceItem(
          name: 'Interior Painting',
          dotColor: Color(0xFFEF4444),
        ),
        ProviderServiceItem(
          name: 'Exterior Painting',
          dotColor: Color(0xFF0D9488),
        ),
        ProviderServiceItem(
          name: 'Decorative Finishes',
          dotColor: Color(0xFF22C55E),
        ),
        ProviderServiceItem(
          name: 'Color Consultation',
          dotColor: Color(0xFF8B5CF6),
        ),
      ],
      serviceArea: 'Colombo 07, Cinnamon Gardens, Mount Lavinia and n...',
      serviceAreas: [
        'Colombo 07',
        'Cinnamon Gardens',
        'Mount Lavinia',
        'Dehiwala',
      ],
      phone: '+94 76 112 2334',
      sampleReviews: [
        CustomerReview(
          id: 'rev_paint_elite_01',
          providerId: 'painting_elite_03',
          reviewerName: 'Melani F.',
          initials: 'MF',
          rating: 5.0,
          date: '4 days ago',
          isVerifiedCustomer: true,
          comment: 'Flawless color matching and luxury feature wall painting. Truly elite quality.',
        ),
      ],
    ),

    // Cleaning Service
    'cleaning_service_pro_01': const NearFixProvider(
      id: 'cleaning_service_pro_01',
      name: 'Colombo Pro Cleaning Service',
      category: 'Cleaning Service',
      avatarAsset: 'assets/images/nearfix/cleaning_pro_01.jpg',
      rating: 4.8,
      reviewCount: 104,
      distanceKm: 2.1,
      isAvailable: true,
      isVerified: true,
      completedJobs: '310+',
      experienceYears: '4+ Yrs',
      positiveReviewsPercent: '98%',
      about: 'Expert residential and commercial cleaning in Colombo. Specializing in deep cleaning, sanitization, and dust clearance.',
      services: [
        ProviderServiceItem(name: 'Deep Cleaning', dotColor: Color(0xFFEF4444)),
        ProviderServiceItem(name: 'Dust Cleaning', dotColor: Color(0xFF0D9488)),
        ProviderServiceItem(name: 'Sanitization', dotColor: Color(0xFF22C55E)),
        ProviderServiceItem(
          name: 'Floor Polishing',
          dotColor: Color(0xFF8B5CF6),
        ),
      ],
      serviceArea: 'Colombo 03, Colombo 07, Kollupitiya and surrounding areas',
      serviceAreas: [
        'Colombo 03',
        'Colombo 07',
        'Kollupitiya',
        'Bambalapitiya',
      ],
      phone: '+94 77 444 3322',
      sampleReviews: [
        CustomerReview(
          id: 'rev_clean_pro_01',
          providerId: 'cleaning_service_pro_01',
          reviewerName: 'Sanduni K.',
          initials: 'SK',
          rating: 5.0,
          date: '3 days ago',
          isVerifiedCustomer: true,
          comment: 'House was spotless after deep cleaning. Excellent professional team.',
        ),
      ],
    ),
    'cleaning_pro_01': const NearFixProvider(
      id: 'cleaning_pro_01',
      name: 'Colombo Pro Cleaning Service',
      category: 'Cleaning Service',
      avatarAsset: 'assets/images/nearfix/cleaning_pro_01.jpg',
      rating: 4.8,
      reviewCount: 104,
      distanceKm: 2.1,
      isAvailable: true,
      isVerified: true,
      completedJobs: '310+',
      experienceYears: '4+ Yrs',
      positiveReviewsPercent: '98%',
      about: 'Expert residential and commercial cleaning in Colombo. Specializing in deep cleaning, sanitization, and dust clearance.',
      services: [
        ProviderServiceItem(name: 'Deep Cleaning', dotColor: Color(0xFFEF4444)),
        ProviderServiceItem(name: 'Dust Cleaning', dotColor: Color(0xFF0D9488)),
        ProviderServiceItem(name: 'Sanitization', dotColor: Color(0xFF22C55E)),
      ],
      serviceArea: 'Colombo 03, Colombo 07, Kollupitiya and surrounding areas',
      serviceAreas: [
        'Colombo 03',
        'Colombo 07',
        'Kollupitiya',
        'Bambalapitiya',
      ],
      phone: '+94 77 444 3322',
      sampleReviews: [],
    ),
    'cleaning_service_master_02': const NearFixProvider(
      id: 'cleaning_service_master_02',
      name: 'Master Cleaning Service Care',
      category: 'Cleaning Service',
      avatarAsset: 'assets/images/nearfix/cleaning_master_02.jpg',
      rating: 4.7,
      reviewCount: 88,
      distanceKm: 3.5,
      isAvailable: true,
      isVerified: true,
      completedJobs: '250+',
      experienceYears: '5+ Yrs',
      positiveReviewsPercent: '97%',
      about: 'Thorough and dependable cleaning maintenance. We bring our own high-grade equipment and eco-safe supplies.',
      services: [
        ProviderServiceItem(name: 'Deep Cleaning', dotColor: Color(0xFFEF4444)),
        ProviderServiceItem(name: 'Emergency Fix', dotColor: Color(0xFF0D9488)),
        ProviderServiceItem(name: 'Sanitization', dotColor: Color(0xFF22C55E)),
      ],
      serviceArea: 'Bambalapitiya, Wellawatte and surrounding areas',
      serviceAreas: ['Bambalapitiya', 'Wellawatte', 'Havelock Town'],
      phone: '+94 71 888 9900',
      sampleReviews: [],
    ),
    'cleaning_master_02': const NearFixProvider(
      id: 'cleaning_master_02',
      name: 'Master Cleaning Service Care',
      category: 'Cleaning Service',
      avatarAsset: 'assets/images/nearfix/cleaning_master_02.jpg',
      rating: 4.7,
      reviewCount: 88,
      distanceKm: 3.5,
      isAvailable: true,
      isVerified: true,
      completedJobs: '250+',
      experienceYears: '5+ Yrs',
      positiveReviewsPercent: '97%',
      about: 'Thorough and dependable cleaning maintenance. We bring our own high-grade equipment and eco-safe supplies.',
      services: [
        ProviderServiceItem(name: 'Deep Cleaning', dotColor: Color(0xFFEF4444)),
        ProviderServiceItem(name: 'Emergency Fix', dotColor: Color(0xFF0D9488)),
      ],
      serviceArea: 'Bambalapitiya, Wellawatte and surrounding areas',
      serviceAreas: ['Bambalapitiya', 'Wellawatte', 'Havelock Town'],
      phone: '+94 71 888 9900',
      sampleReviews: [],
    ),
    'cleaning_service_elite_03': const NearFixProvider(
      id: 'cleaning_service_elite_03',
      name: 'Elite Cleaning Service Experts',
      category: 'Cleaning Service',
      avatarAsset: 'assets/images/nearfix/cleaning_elite_03.jpg',
      rating: 4.9,
      reviewCount: 120,
      distanceKm: 6.0,
      isAvailable: false,
      isVerified: true,
      completedJobs: '420+',
      experienceYears: '6+ Yrs',
      positiveReviewsPercent: '99%',
      about: 'Premium specialized cleaning services for luxury apartments and corporate offices in Greater Colombo.',
      services: [
        ProviderServiceItem(
          name: 'Full Maintenance',
          dotColor: Color(0xFFEF4444),
        ),
        ProviderServiceItem(name: 'Deep Cleaning', dotColor: Color(0xFF0D9488)),
        ProviderServiceItem(
          name: 'Carpet & Upholstery',
          dotColor: Color(0xFF22C55E),
        ),
      ],
      serviceArea: 'Colombo 07, Cinnamon Gardens, Mount Lavinia',
      serviceAreas: ['Colombo 07', 'Cinnamon Gardens', 'Mount Lavinia'],
      phone: '+94 76 555 6677',
      sampleReviews: [],
    ),
    'cleaning_elite_03': const NearFixProvider(
      id: 'cleaning_elite_03',
      name: 'Elite Cleaning Service Experts',
      category: 'Cleaning Service',
      avatarAsset: 'assets/images/nearfix/cleaning_elite_03.jpg',
      rating: 4.9,
      reviewCount: 120,
      distanceKm: 6.0,
      isAvailable: false,
      isVerified: true,
      completedJobs: '420+',
      experienceYears: '6+ Yrs',
      positiveReviewsPercent: '99%',
      about: 'Premium specialized cleaning services for luxury apartments and corporate offices in Greater Colombo.',
      services: [
        ProviderServiceItem(
          name: 'Full Maintenance',
          dotColor: Color(0xFFEF4444),
        ),
        ProviderServiceItem(name: 'Deep Cleaning', dotColor: Color(0xFF0D9488)),
      ],
      serviceArea: 'Colombo 07, Cinnamon Gardens, Mount Lavinia',
      serviceAreas: ['Colombo 07', 'Cinnamon Gardens', 'Mount Lavinia'],
      phone: '+94 76 555 6677',
      sampleReviews: [],
    ),

    // Appliance Repair
    'appliance_repair_pro_01': const NearFixProvider(
      id: 'appliance_repair_pro_01',
      name: 'Colombo Pro Appliance Repair',
      category: 'Appliance Repair',
      avatarAsset: 'assets/images/nearfix/appliance_pro_01.jpg',
      rating: 4.8,
      reviewCount: 104,
      distanceKm: 2.1,
      isAvailable: true,
      isVerified: true,
      completedJobs: '360+',
      experienceYears: '5+ Yrs',
      positiveReviewsPercent: '98%',
      about: 'Comprehensive household appliance repair: washing machines, refrigerators, microwaves, and ovens with genuine parts.',
      services: [
        ProviderServiceItem(
          name: 'Refrigerator Repair',
          dotColor: Color(0xFFEF4444),
        ),
        ProviderServiceItem(
          name: 'Washing Machine',
          dotColor: Color(0xFF0D9488),
        ),
        ProviderServiceItem(name: 'Microwave Fix', dotColor: Color(0xFF22C55E)),
      ],
      serviceArea: 'Colombo 03, Kollupitiya, Dehiwala and surrounding areas',
      serviceAreas: ['Colombo 03', 'Kollupitiya', 'Dehiwala'],
      phone: '+94 77 222 1100',
      sampleReviews: [],
    ),
    'appliance_repair_master_02': const NearFixProvider(
      id: 'appliance_repair_master_02',
      name: 'Master Appliance Repair Care',
      category: 'Appliance Repair',
      avatarAsset: 'assets/images/nearfix/appliance_master_02.jpg',
      rating: 4.7,
      reviewCount: 88,
      distanceKm: 3.5,
      isAvailable: true,
      isVerified: true,
      completedJobs: '290+',
      experienceYears: '4+ Yrs',
      positiveReviewsPercent: '96%',
      about: 'Fast turnaround diagnostic and component replacement for all major domestic appliance brands.',
      services: [
        ProviderServiceItem(
          name: 'Appliance Repair',
          dotColor: Color(0xFFEF4444),
        ),
        ProviderServiceItem(name: 'Emergency Fix', dotColor: Color(0xFF0D9488)),
      ],
      serviceArea: 'Bambalapitiya, Havelock Town, Wellawatte',
      serviceAreas: ['Bambalapitiya', 'Havelock Town', 'Wellawatte'],
      phone: '+94 71 333 8877',
      sampleReviews: [],
    ),
    'appliance_repair_elite_03': const NearFixProvider(
      id: 'appliance_repair_elite_03',
      name: 'Elite Appliance Repair Experts',
      category: 'Appliance Repair',
      avatarAsset: 'assets/images/nearfix/appliance_elite_03.jpg',
      rating: 4.9,
      reviewCount: 120,
      distanceKm: 6.0,
      isAvailable: false,
      isVerified: true,
      completedJobs: '400+',
      experienceYears: '6+ Yrs',
      positiveReviewsPercent: '99%',
      about: 'Specialist diagnostic service for imported and smart kitchen appliances, inverter fridges, and commercial ovens.',
      services: [
        ProviderServiceItem(
          name: 'Full Maintenance',
          dotColor: Color(0xFFEF4444),
        ),
        ProviderServiceItem(
          name: 'Smart Appliance Check',
          dotColor: Color(0xFF0D9488),
        ),
      ],
      serviceArea: 'Colombo 07, Cinnamon Gardens, Mount Lavinia',
      serviceAreas: ['Colombo 07', 'Cinnamon Gardens', 'Mount Lavinia'],
      phone: '+94 76 444 9911',
      sampleReviews: [],
    ),

    // Vehicle Service
    'vehicle_service_pro_01': const NearFixProvider(
      id: 'vehicle_service_pro_01',
      name: 'Colombo Pro Vehicle Service',
      category: 'Vehicle Service',
      avatarAsset: 'assets/images/nearfix/vehicle_pro_01.jpg',
      rating: 4.8,
      reviewCount: 104,
      distanceKm: 2.1,
      isAvailable: true,
      isVerified: true,
      completedJobs: '380+',
      experienceYears: '5+ Yrs',
      positiveReviewsPercent: '98%',
      about: 'On-site vehicle diagnostic, battery jumpstart, brake service, and routine mechanical maintenance.',
      services: [
        ProviderServiceItem(
          name: 'Engine Tune-up',
          dotColor: Color(0xFFEF4444),
        ),
        ProviderServiceItem(name: 'Battery Check', dotColor: Color(0xFF0D9488)),
        ProviderServiceItem(
          name: 'Brake Inspection',
          dotColor: Color(0xFF22C55E),
        ),
      ],
      serviceArea: 'Colombo Central, Western Province',
      serviceAreas: ['Colombo Central', 'Greater Colombo Area'],
      phone: '+94 77 666 5544',
      sampleReviews: [],
    ),
    'vehicle_service_master_02': const NearFixProvider(
      id: 'vehicle_service_master_02',
      name: 'Master Vehicle Service Care',
      category: 'Vehicle Service',
      avatarAsset: 'assets/images/nearfix/vehicle_master_02.jpg',
      rating: 4.7,
      reviewCount: 88,
      distanceKm: 3.5,
      isAvailable: true,
      isVerified: true,
      completedJobs: '270+',
      experienceYears: '4+ Yrs',
      positiveReviewsPercent: '96%',
      about: 'Expert mobile auto mechanical repairs, fluid replenishment, and emergency roadside assistance.',
      services: [
        ProviderServiceItem(
          name: 'Standard Service',
          dotColor: Color(0xFFEF4444),
        ),
        ProviderServiceItem(name: 'Emergency Fix', dotColor: Color(0xFF0D9488)),
      ],
      serviceArea: 'Bambalapitiya, Colombo South',
      serviceAreas: ['Bambalapitiya', 'Wellawatte', 'Dehiwala'],
      phone: '+94 71 555 7788',
      sampleReviews: [],
    ),
    'vehicle_service_elite_03': const NearFixProvider(
      id: 'vehicle_service_elite_03',
      name: 'Elite Vehicle Service Experts',
      category: 'Vehicle Service',
      avatarAsset: 'assets/images/nearfix/vehicle_elite_03.jpg',
      rating: 4.9,
      reviewCount: 120,
      distanceKm: 6.0,
      isAvailable: false,
      isVerified: true,
      completedJobs: '510+',
      experienceYears: '7+ Yrs',
      positiveReviewsPercent: '99%',
      about: 'High-precision computerized diagnostics, hybrid/EV inspections, and comprehensive vehicle checkups.',
      services: [
        ProviderServiceItem(
          name: 'Full Maintenance',
          dotColor: Color(0xFFEF4444),
        ),
        ProviderServiceItem(
          name: 'OBD Scan & Diagnostics',
          dotColor: Color(0xFF0D9488),
        ),
      ],
      serviceArea: 'Colombo 07, Mount Lavinia, Greater Colombo',
      serviceAreas: ['Colombo 07', 'Mount Lavinia', 'Nugegoda'],
      phone: '+94 76 777 8899',
      sampleReviews: [],
    ),

    // Pest Control
    'pest_control_pro_01': const NearFixProvider(
      id: 'pest_control_pro_01',
      name: 'Colombo Pro Pest Control',
      category: 'Pest Control',
      avatarAsset: 'assets/images/nearfix/pest_pro_01.jpg',
      rating: 4.8,
      reviewCount: 104,
      distanceKm: 2.1,
      isAvailable: true,
      isVerified: true,
      completedJobs: '290+',
      experienceYears: '4+ Yrs',
      positiveReviewsPercent: '98%',
      about: 'Licensed pest control for termites, bedbugs, roaches, and rodents using eco-friendly and pet-safe treatments.',
      services: [
        ProviderServiceItem(
          name: 'Termite Treatment',
          dotColor: Color(0xFFEF4444),
        ),
        ProviderServiceItem(
          name: 'General Pest Spray',
          dotColor: Color(0xFF0D9488),
        ),
        ProviderServiceItem(
          name: 'Rodent Control',
          dotColor: Color(0xFF22C55E),
        ),
      ],
      serviceArea: 'Colombo 03, Kollupitiya, Colombo 07',
      serviceAreas: ['Colombo 03', 'Kollupitiya', 'Colombo 07'],
      phone: '+94 77 111 4455',
      sampleReviews: [],
    ),
    'pest_control_master_02': const NearFixProvider(
      id: 'pest_control_master_02',
      name: 'Master Pest Control Care',
      category: 'Pest Control',
      avatarAsset: 'assets/images/nearfix/pest_master_02.jpg',
      rating: 4.7,
      reviewCount: 88,
      distanceKm: 3.5,
      isAvailable: true,
      isVerified: true,
      completedJobs: '230+',
      experienceYears: '4+ Yrs',
      positiveReviewsPercent: '97%',
      about: 'Effective pest eradication and preventive barrier sprays for residential houses and restaurants.',
      services: [
        ProviderServiceItem(
          name: 'Standard Service',
          dotColor: Color(0xFFEF4444),
        ),
        ProviderServiceItem(name: 'Emergency Fix', dotColor: Color(0xFF0D9488)),
      ],
      serviceArea: 'Bambalapitiya, Havelock Town, Wellawatte',
      serviceAreas: ['Bambalapitiya', 'Havelock Town', 'Wellawatte'],
      phone: '+94 71 222 3344',
      sampleReviews: [],
    ),
    'pest_control_elite_03': const NearFixProvider(
      id: 'pest_control_elite_03',
      name: 'Elite Pest Control Experts',
      category: 'Pest Control',
      avatarAsset: 'assets/images/nearfix/pest_elite_03.jpg',
      rating: 4.9,
      reviewCount: 120,
      distanceKm: 6.0,
      isAvailable: false,
      isVerified: true,
      completedJobs: '380+',
      experienceYears: '6+ Yrs',
      positiveReviewsPercent: '99%',
      about: 'Commercial-grade pest management, deep structural termite prevention, and post-construction soil treatments.',
      services: [
        ProviderServiceItem(
          name: 'Full Maintenance',
          dotColor: Color(0xFFEF4444),
        ),
        ProviderServiceItem(
          name: 'Pre-construction Shield',
          dotColor: Color(0xFF0D9488),
        ),
      ],
      serviceArea: 'Colombo 07, Cinnamon Gardens, Mount Lavinia',
      serviceAreas: ['Colombo 07', 'Cinnamon Gardens', 'Mount Lavinia'],
      phone: '+94 76 999 1122',
      sampleReviews: [],
    ),
  };

  /// Read-only view of the existing local demo provider catalog.
  static List<NearFixProvider> get allProviders =>
      List<NearFixProvider>.unmodifiable(_providers.values);

  /// Returns the provider for the specified [id].
  /// If not found in static table, builds a dynamic provider model for that ID
  /// to ensure consistent data and avoid showing Ravi's reviews for other providers.
  static final Map<String, NearFixProvider> _liveProviders = {};

  /// Remembers a provider loaded from the backend so later screens
  /// (booking confirmation) show the real name and services.
  static void cacheLiveProvider(NearFixProvider provider) {
    _liveProviders[provider.id] = provider;
  }

  static NearFixProvider getProviderById(String id) {
    final live = _liveProviders[id];
    if (live != null) return live;
    if (_providers.containsKey(id)) {
      return _providers[id]!;
    }

    final cleanId = id.toLowerCase().trim().replaceAll(' ', '_');
    if (_providers.containsKey(cleanId)) {
      return _providers[cleanId]!;
    }

    // Dynamic fallback for any other provider ID
    String name = 'Professional $cleanId';
    String category = 'Home Service';
    double rating = 4.7;
    int reviewCount = 45;
    double distanceKm = 2.5;
    bool isAvailable = true;

    // Detect standard demo naming pattern: <category>_pro_01, <category>_master_02, <category>_elite_03
    if (cleanId.endsWith('_pro_01')) {
      final catPart = cleanId.replaceAll('_pro_01', '').replaceAll('_', ' ');
      final titleCaseCat = catPart
          .split(' ')
          .map(
            (w) => w.isNotEmpty ? '${w[0].toUpperCase()}${w.substring(1)}' : '',
          )
          .join(' ');
      category = titleCaseCat;
      name = 'Colombo Pro $titleCaseCat';
      rating = 4.8;
      reviewCount = 104;
      distanceKm = 2.1;
      isAvailable = true;
    } else if (cleanId.endsWith('_master_02')) {
      final catPart = cleanId.replaceAll('_master_02', '').replaceAll('_', ' ');
      final titleCaseCat = catPart
          .split(' ')
          .map(
            (w) => w.isNotEmpty ? '${w[0].toUpperCase()}${w.substring(1)}' : '',
          )
          .join(' ');
      category = titleCaseCat;
      name = 'Master $titleCaseCat Care';
      rating = 4.7;
      reviewCount = 88;
      distanceKm = 3.5;
      isAvailable = true;
    } else if (cleanId.endsWith('_elite_03')) {
      final catPart = cleanId.replaceAll('_elite_03', '').replaceAll('_', ' ');
      final titleCaseCat = catPart
          .split(' ')
          .map(
            (w) => w.isNotEmpty ? '${w[0].toUpperCase()}${w.substring(1)}' : '',
          )
          .join(' ');
      category = titleCaseCat;
      name = 'Elite $titleCaseCat Experts';
      rating = 4.9;
      reviewCount = 120;
      distanceKm = 6.0;
      isAvailable = false;
    }

    return NearFixProvider(
      id: id,
      name: name,
      category: category,
      avatarAsset: getAvatarAsset(id),
      rating: rating,
      reviewCount: reviewCount,
      distanceKm: distanceKm,
      isAvailable: isAvailable,
      isVerified: true,
      completedJobs: '150+',
      experienceYears: '3+ Yrs',
      positiveReviewsPercent: '96%',
      about: 'Experienced service professional providing quality maintenance and repairs in your area.',
      services: const [
        ProviderServiceItem(
          name: 'Standard Repair',
          dotColor: Color(0xFFEF4444),
        ),
        ProviderServiceItem(name: 'Inspection', dotColor: Color(0xFF0D9488)),
        ProviderServiceItem(name: 'Maintenance', dotColor: Color(0xFF22C55E)),
      ],
      serviceArea: 'Colombo, Western Province and surrounding areas',
      serviceAreas: const [
        'Colombo Central',
        'Greater Colombo Area',
        'Western Province',
      ],
      phone: '+94 77 000 1122',
      sampleReviews: [
        CustomerReview(
          id: 'rev_${id}_01',
          providerId: id,
          reviewerName: 'Charith B.',
          initials: 'CB',
          rating: 4.8,
          date: '1 week ago',
          isVerifiedCustomer: true,
          comment: 'Very dependable and prompt response for the service work.',
        ),
      ],
    );
  }

  /// Centralized mapping of demo provider portraits keyed strictly by provider ID.
  static const Map<String, String> _avatarAssets = {
    // AC Repair
    'ravi_ac_01': 'assets/images/nearfix/provider_avatar.png',
    'metro_cool_02': 'assets/images/nearfix/metro_cool_02.jpg',
    'smart_ac_03': 'assets/images/nearfix/smart_ac_03.jpg',

    // Electrical
    'lanka_power_01': 'assets/images/nearfix/lanka_power_01.jpg',
    'apex_electric_02': 'assets/images/nearfix/apex_electric_02.jpg',
    'voltguard_03': 'assets/images/nearfix/voltguard_03.jpg',

    // Plumbing
    'kamal_plumb_01': 'assets/images/nearfix/kamal_plumb_01.jpg',
    'colombo_pipe_02': 'assets/images/nearfix/colombo_pipe_02.jpg',
    'city_drain_03': 'assets/images/nearfix/city_drain_03.jpg',

    // Painting
    'painting_pro_01': 'assets/images/nearfix/painting_pro_01.jpg',
    'painting_master_02': 'assets/images/nearfix/painting_master_02.jpg',
    'painting_elite_03': 'assets/images/nearfix/painting_elite_03.jpg',

    // Cleaning Service & Cleaning
    'cleaning_service_pro_01': 'assets/images/nearfix/cleaning_pro_01.jpg',
    'cleaning_service_master_02':
        'assets/images/nearfix/cleaning_master_02.jpg',
    'cleaning_service_elite_03': 'assets/images/nearfix/cleaning_elite_03.jpg',
    'cleaning_pro_01': 'assets/images/nearfix/cleaning_pro_01.jpg',
    'cleaning_master_02': 'assets/images/nearfix/cleaning_master_02.jpg',
    'cleaning_elite_03': 'assets/images/nearfix/cleaning_elite_03.jpg',

    // Appliance Repair & Appliance
    'appliance_repair_pro_01': 'assets/images/nearfix/appliance_pro_01.jpg',
    'appliance_repair_master_02':
        'assets/images/nearfix/appliance_master_02.jpg',
    'appliance_repair_elite_03': 'assets/images/nearfix/appliance_elite_03.jpg',
    'appliance_pro_01': 'assets/images/nearfix/appliance_pro_01.jpg',
    'appliance_master_02': 'assets/images/nearfix/appliance_master_02.jpg',
    'appliance_elite_03': 'assets/images/nearfix/appliance_elite_03.jpg',

    // Vehicle Service & Vehicle
    'vehicle_service_pro_01': 'assets/images/nearfix/vehicle_pro_01.jpg',
    'vehicle_service_master_02': 'assets/images/nearfix/vehicle_master_02.jpg',
    'vehicle_service_elite_03': 'assets/images/nearfix/vehicle_elite_03.jpg',
    'vehicle_pro_01': 'assets/images/nearfix/vehicle_pro_01.jpg',
    'vehicle_master_02': 'assets/images/nearfix/vehicle_master_02.jpg',
    'vehicle_elite_03': 'assets/images/nearfix/vehicle_elite_03.jpg',

    // Pest Control & Pest
    'pest_control_pro_01': 'assets/images/nearfix/pest_pro_01.jpg',
    'pest_control_master_02': 'assets/images/nearfix/pest_master_02.jpg',
    'pest_control_elite_03': 'assets/images/nearfix/pest_elite_03.jpg',
    'pest_pro_01': 'assets/images/nearfix/pest_pro_01.jpg',
    'pest_master_02': 'assets/images/nearfix/pest_master_02.jpg',
    'pest_elite_03': 'assets/images/nearfix/pest_elite_03.jpg',
  };

  /// Returns the avatar asset for [providerId], or empty string if no local portrait exists.
  /// Resolves by exact ID and sanitized ID to ensure consistent portraits everywhere.
  static String getAvatarAsset(String providerId) {
    final cleanId = providerId.toLowerCase().trim().replaceAll(' ', '_');
    if (_avatarAssets.containsKey(cleanId) &&
        _avatarAssets[cleanId]!.isNotEmpty) {
      return _avatarAssets[cleanId]!;
    }
    if (_avatarAssets.containsKey(providerId) &&
        _avatarAssets[providerId]!.isNotEmpty) {
      return _avatarAssets[providerId]!;
    }
    if (_providers.containsKey(providerId) &&
        _providers[providerId]!.avatarAsset.isNotEmpty) {
      return _providers[providerId]!.avatarAsset;
    }
    if (_providers.containsKey(cleanId) &&
        _providers[cleanId]!.avatarAsset.isNotEmpty) {
      return _providers[cleanId]!.avatarAsset;
    }

    // Pattern-based fallback by category and index
    if (cleanId.contains('cleaning') || cleanId.contains('clean')) {
      if (cleanId.contains('01') || cleanId.contains('pro')) {
        return 'assets/images/nearfix/cleaning_pro_01.jpg';
      }
      if (cleanId.contains('02') || cleanId.contains('master')) {
        return 'assets/images/nearfix/cleaning_master_02.jpg';
      }
      if (cleanId.contains('03') || cleanId.contains('elite')) {
        return 'assets/images/nearfix/cleaning_elite_03.jpg';
      }
    } else if (cleanId.contains('appliance')) {
      if (cleanId.contains('01') || cleanId.contains('pro')) {
        return 'assets/images/nearfix/appliance_pro_01.jpg';
      }
      if (cleanId.contains('02') || cleanId.contains('master')) {
        return 'assets/images/nearfix/appliance_master_02.jpg';
      }
      if (cleanId.contains('03') || cleanId.contains('elite')) {
        return 'assets/images/nearfix/appliance_elite_03.jpg';
      }
    } else if (cleanId.contains('vehicle')) {
      if (cleanId.contains('01') || cleanId.contains('pro')) {
        return 'assets/images/nearfix/vehicle_pro_01.jpg';
      }
      if (cleanId.contains('02') || cleanId.contains('master')) {
        return 'assets/images/nearfix/vehicle_master_02.jpg';
      }
      if (cleanId.contains('03') || cleanId.contains('elite')) {
        return 'assets/images/nearfix/vehicle_elite_03.jpg';
      }
    } else if (cleanId.contains('pest')) {
      if (cleanId.contains('01') || cleanId.contains('pro')) {
        return 'assets/images/nearfix/pest_pro_01.jpg';
      }
      if (cleanId.contains('02') || cleanId.contains('master')) {
        return 'assets/images/nearfix/pest_master_02.jpg';
      }
      if (cleanId.contains('03') || cleanId.contains('elite')) {
        return 'assets/images/nearfix/pest_elite_03.jpg';
      }
    } else if (cleanId.contains('paint')) {
      if (cleanId.contains('01') || cleanId.contains('pro')) {
        return 'assets/images/nearfix/painting_pro_01.jpg';
      }
      if (cleanId.contains('02') || cleanId.contains('master')) {
        return 'assets/images/nearfix/painting_master_02.jpg';
      }
      if (cleanId.contains('03') || cleanId.contains('elite')) {
        return 'assets/images/nearfix/painting_elite_03.jpg';
      }
    } else if (cleanId.contains('plumb')) {
      if (cleanId.contains('01') || cleanId.contains('kamal')) {
        return 'assets/images/nearfix/kamal_plumb_01.jpg';
      }
      if (cleanId.contains('02') || cleanId.contains('pipe')) {
        return 'assets/images/nearfix/colombo_pipe_02.jpg';
      }
      if (cleanId.contains('03') || cleanId.contains('drain')) {
        return 'assets/images/nearfix/city_drain_03.jpg';
      }
    } else if (cleanId.contains('electr')) {
      if (cleanId.contains('01') || cleanId.contains('lanka')) {
        return 'assets/images/nearfix/lanka_power_01.jpg';
      }
      if (cleanId.contains('02') || cleanId.contains('apex')) {
        return 'assets/images/nearfix/apex_electric_02.jpg';
      }
      if (cleanId.contains('03') || cleanId.contains('voltguard')) {
        return 'assets/images/nearfix/voltguard_03.jpg';
      }
    } else if (cleanId.contains('ac')) {
      if (cleanId.contains('01') || cleanId.contains('ravi')) {
        return 'assets/images/nearfix/provider_avatar.png';
      }
      if (cleanId.contains('02') || cleanId.contains('metro')) {
        return 'assets/images/nearfix/metro_cool_02.jpg';
      }
      if (cleanId.contains('03') || cleanId.contains('smart')) {
        return 'assets/images/nearfix/smart_ac_03.jpg';
      }
    }

    return '';
  }

  static final Map<String, Map<String, ServiceEstimate>> _estimates = {
    'ravi_ac_01': {
      'ac repair': const ServiceEstimate(
        serviceName: 'AC Repair',
        labourCharge: 3000,
        transportFee: 180,
        distanceKm: 1.2,
        ratePerKm: 150,
      ),
      'dust cleaning': const ServiceEstimate(
        serviceName: 'Dust Cleaning',
        labourCharge: 2200,
        transportFee: 180,
        distanceKm: 1.2,
        ratePerKm: 150,
      ),
      'ac installation': const ServiceEstimate(
        serviceName: 'AC Installation',
        labourCharge: 4500,
        transportFee: 180,
        distanceKm: 1.2,
        ratePerKm: 150,
      ),
      'amc service': const ServiceEstimate(
        serviceName: 'AMC Service',
        labourCharge: 6000,
        transportFee: 180,
        distanceKm: 1.2,
        ratePerKm: 150,
      ),
      'ac uninstallation': const ServiceEstimate(
        serviceName: 'AC Uninstallation',
        labourCharge: 2500,
        transportFee: 180,
        distanceKm: 1.2,
        ratePerKm: 150,
      ),
    },
    'metro_cool_02': {
      'ac repair': const ServiceEstimate(
        serviceName: 'AC Repair',
        labourCharge: 2800,
        transportFee: 360,
        distanceKm: 2.4,
        ratePerKm: 150,
      ),
      'gas refilling': const ServiceEstimate(
        serviceName: 'Gas Refilling',
        labourCharge: 3500,
        transportFee: 360,
        distanceKm: 2.4,
        ratePerKm: 150,
      ),
      'deep cleaning': const ServiceEstimate(
        serviceName: 'Deep Cleaning',
        labourCharge: 2400,
        transportFee: 360,
        distanceKm: 2.4,
        ratePerKm: 150,
      ),
      'filter change': const ServiceEstimate(
        serviceName: 'Filter Change',
        labourCharge: 1800,
        transportFee: 360,
        distanceKm: 2.4,
        ratePerKm: 150,
      ),
    },
    'smart_ac_03': {
      'full service': const ServiceEstimate(
        serviceName: 'Full Service',
        labourCharge: 3200,
        transportFee: 870,
        distanceKm: 5.8,
        ratePerKm: 150,
      ),
      'inverter repair': const ServiceEstimate(
        serviceName: 'Inverter Repair',
        labourCharge: 4000,
        transportFee: 870,
        distanceKm: 5.8,
        ratePerKm: 150,
      ),
      'pcb diagnostics': const ServiceEstimate(
        serviceName: 'PCB Diagnostics',
        labourCharge: 3500,
        transportFee: 870,
        distanceKm: 5.8,
        ratePerKm: 150,
      ),
      'chemical wash': const ServiceEstimate(
        serviceName: 'Chemical Wash',
        labourCharge: 3800,
        transportFee: 870,
        distanceKm: 5.8,
        ratePerKm: 150,
      ),
    },
    'kamal_plumb_01': {
      'plumbing': const ServiceEstimate(
        serviceName: 'Plumbing',
        labourCharge: 2500,
        transportFee: 225,
        distanceKm: 1.5,
        ratePerKm: 150,
      ),
      'pipe repair': const ServiceEstimate(
        serviceName: 'Pipe Repair',
        labourCharge: 2500,
        transportFee: 225,
        distanceKm: 1.5,
        ratePerKm: 150,
      ),
      'leak detection': const ServiceEstimate(
        serviceName: 'Leak Detection',
        labourCharge: 2000,
        transportFee: 225,
        distanceKm: 1.5,
        ratePerKm: 150,
      ),
      'drain cleaning': const ServiceEstimate(
        serviceName: 'Drain Cleaning',
        labourCharge: 2800,
        transportFee: 225,
        distanceKm: 1.5,
        ratePerKm: 150,
      ),
      'tap replacement': const ServiceEstimate(
        serviceName: 'Tap Replacement',
        labourCharge: 1800,
        transportFee: 225,
        distanceKm: 1.5,
        ratePerKm: 150,
      ),
    },
    'colombo_pipe_02': {
      'pipe care': const ServiceEstimate(
        serviceName: 'Pipe Care',
        labourCharge: 2600,
        transportFee: 465,
        distanceKm: 3.1,
        ratePerKm: 150,
      ),
      'leak fix': const ServiceEstimate(
        serviceName: 'Leak Fix',
        labourCharge: 2200,
        transportFee: 465,
        distanceKm: 3.1,
        ratePerKm: 150,
      ),
    },
    'lanka_power_01': {
      'electrical': const ServiceEstimate(
        serviceName: 'Electrical',
        labourCharge: 2800,
        transportFee: 270,
        distanceKm: 1.8,
        ratePerKm: 150,
      ),
      'wiring repair': const ServiceEstimate(
        serviceName: 'Wiring Repair',
        labourCharge: 2800,
        transportFee: 270,
        distanceKm: 1.8,
        ratePerKm: 150,
      ),
      'lighting setup': const ServiceEstimate(
        serviceName: 'Lighting Setup',
        labourCharge: 2400,
        transportFee: 270,
        distanceKm: 1.8,
        ratePerKm: 150,
      ),
      'circuit breaker': const ServiceEstimate(
        serviceName: 'Circuit Breaker',
        labourCharge: 3200,
        transportFee: 270,
        distanceKm: 1.8,
        ratePerKm: 150,
      ),
      'appliance setup': const ServiceEstimate(
        serviceName: 'Appliance Setup',
        labourCharge: 2600,
        transportFee: 270,
        distanceKm: 1.8,
        ratePerKm: 150,
      ),
    },
    'apex_electric_02': {
      'rewiring': const ServiceEstimate(
        serviceName: 'Rewiring',
        labourCharge: 3500,
        transportFee: 435,
        distanceKm: 2.9,
        ratePerKm: 150,
      ),
      'switchboard fix': const ServiceEstimate(
        serviceName: 'Switchboard Fix',
        labourCharge: 2500,
        transportFee: 435,
        distanceKm: 2.9,
        ratePerKm: 150,
      ),
      'inverter hookup': const ServiceEstimate(
        serviceName: 'Inverter Hookup',
        labourCharge: 3000,
        transportFee: 435,
        distanceKm: 2.9,
        ratePerKm: 150,
      ),
    },
    'voltguard_03': {
      'electrical': const ServiceEstimate(
        serviceName: 'Electrical',
        labourCharge: 3200,
        transportFee: 1080,
        distanceKm: 7.2,
        ratePerKm: 150,
      ),
      'appliance setup': const ServiceEstimate(
        serviceName: 'Appliance Setup',
        labourCharge: 2800,
        transportFee: 1080,
        distanceKm: 7.2,
        ratePerKm: 150,
      ),
      'circuit breaker': const ServiceEstimate(
        serviceName: 'Circuit Breaker',
        labourCharge: 3400,
        transportFee: 1080,
        distanceKm: 7.2,
        ratePerKm: 150,
      ),
      'wiring check': const ServiceEstimate(
        serviceName: 'Wiring Check',
        labourCharge: 2500,
        transportFee: 1080,
        distanceKm: 7.2,
        ratePerKm: 150,
      ),
      'power backup': const ServiceEstimate(
        serviceName: 'Power Backup',
        labourCharge: 4000,
        transportFee: 1080,
        distanceKm: 7.2,
        ratePerKm: 150,
      ),
    },
  };

  /// Returns the sample estimate for a given provider and service.
  /// Generates a consistent, category-appropriate estimate so "Estimate not available" never appears.
  static ServiceEstimate getEstimate(String providerId, String serviceName) {
    final key = serviceName.toLowerCase().trim();
    final providerEstimates = _estimates[providerId];
    if (providerEstimates != null) {
      if (providerEstimates.containsKey(key)) {
        return providerEstimates[key]!;
      }

      for (final entry in providerEstimates.entries) {
        if (key.contains(entry.key) || entry.key.contains(key)) {
          return entry.value;
        }
      }
    }

    // Dynamic consistent fallback based on provider distance & category
    final provider = getProviderById(providerId);
    final distance = provider.distanceKm;
    final transport = (distance * 150).roundToDouble();

    double labour = 2800;
    if (key.contains('install') ||
        key.contains('inverter') ||
        key.contains('amc')) {
      labour = 4000;
    } else if (key.contains('clean') ||
        key.contains('tap') ||
        key.contains('filter')) {
      labour = 2000;
    } else if (key.contains('breaker') ||
        key.contains('wire') ||
        key.contains('switch')) {
      labour = 3000;
    } else if (key.contains('lighting') ||
        key.contains('leak') ||
        key.contains('setup')) {
      labour = 2500;
    }

    return ServiceEstimate(
      serviceName: serviceName,
      labourCharge: labour,
      transportFee: transport,
      distanceKm: distance,
      ratePerKm: 150,
    );
  }
}
