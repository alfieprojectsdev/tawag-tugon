/// Bundled contacts for Quezon City (tenant_id 1), baked into the on-device
/// database so the app works on first launch with no network sync. A sync
/// against the API replaces them wholesale.
///
/// QC / Metro Manila hotlines, checked against quezoncity.gov.ph and 2026
/// reporting on 2026-12-02, plus three added 2026-12-06 (see
/// docs/NUMBERS-CHECK-2026-12.md). Landlines carry the (02)
/// area code + NTC 8-digit format so mobile dialing works as-is. A PBX local
/// goes in 'extension', never in 'phone_number' (see dialer.dart).
///
/// Changing this list? Bump _dbVersion in db_helper.dart so installed
/// phones pick it up on update.
library;

const List<Map<String, dynamic>> seedContacts = [
  {
    'name': 'National Emergency Hotline',
    'phone_number': '911',
    'category': 'Emergency',
    'priority': 100,
    'protocol': 'tel',
    'tenant_id': 1,
  },
  {
    'name': 'QC Helpline',
    'phone_number': '122',
    'category': 'Emergency',
    'priority': 95,
    'protocol': 'tel',
    'tenant_id': 1,
  },
  {
    'name': 'Emergency Operations Center (Landline)',
    'phone_number': '(02) 8988-4242',
    'extension': '8038',
    'category': 'Emergency',
    'priority': 94,
    'protocol': 'tel',
    'tenant_id': 1,
  },
  {
    'name': 'Emergency Operations Center (Smart)',
    'phone_number': '0947-885-9929',
    'category': 'Emergency',
    'priority': 93,
    'protocol': 'tel',
    'tenant_id': 1,
  },
  {
    'name': 'Emergency Operations Center (Globe)',
    'phone_number': '0977-031-2892',
    'category': 'Emergency',
    'priority': 92,
    'protocol': 'tel',
    'tenant_id': 1,
  },
  {
    'name': 'QC EMS / Search & Rescue (Smart)',
    'phone_number': '0947-884-7498',
    'category': 'Rescue',
    'priority': 91,
    'protocol': 'tel',
    'tenant_id': 1,
  },
  {
    'name': 'QC EMS / Search & Rescue (Landline)',
    'phone_number': '(02) 8928-4396',
    'category': 'Rescue',
    'priority': 90,
    'protocol': 'tel',
    'tenant_id': 1,
  },
  {
    'name': 'Emergency Operations Center (Landline 2)',
    'phone_number': '(02) 8927-5914',
    'note': 'Try this if the first landline is busy',
    'category': 'Emergency',
    'priority': 89,
    'protocol': 'tel',
    'tenant_id': 1,
  },
  {
    'name': 'Philippine Red Cross',
    'phone_number': '143',
    'category': 'Medical',
    'priority': 88,
    'protocol': 'tel',
    'tenant_id': 1,
  },
  {
    'name': 'QC Police District (QCPD)',
    'phone_number': '(02) 8925-8326',
    'category': 'Police',
    'priority': 85,
    'protocol': 'tel',
    'tenant_id': 1,
  },
  {
    'name': 'QC Fire District',
    'phone_number': '(02) 8330-2344',
    'category': 'Fire',
    'priority': 80,
    'protocol': 'tel',
    'tenant_id': 1,
  },
  {
    'name': 'MMDA (Traffic & Road Emergencies)',
    'phone_number': '136',
    'category': 'Traffic',
    'priority': 60,
    'protocol': 'tel',
    'tenant_id': 1,
  },
  {
    'name': 'Bantay Bata (Child Protection)',
    'phone_number': '163',
    'note': 'Listed hours 7 AM to 7 PM',
    'category': 'Social Welfare',
    'priority': 55,
    'protocol': 'tel',
    'tenant_id': 1,
  },
  {
    'name': 'Barangay San Vicente Hotline (Smart)',
    'phone_number': '0961-955-2092',
    'note': 'Emergencies and complaints',
    'category': 'Barangay',
    'priority': 52,
    'protocol': 'tel',
    'tenant_id': 1,
  },
  {
    'name': 'Barangay San Vicente Hotline (Globe)',
    'phone_number': '0954-477-0593',
    'note': 'Emergencies and complaints',
    'category': 'Barangay',
    'priority': 51,
    'protocol': 'tel',
    'tenant_id': 1,
  },
  {
    'name': 'Barangay San Vicente Hall',
    'phone_number': '(02) 8523-9330',
    'category': 'Barangay',
    'priority': 50,
    'protocol': 'tel',
    'tenant_id': 1,
  },
  {
    'name': 'Meralco (Power Outages)',
    'phone_number': '16211',
    'category': 'Utility',
    'priority': 30,
    'protocol': 'tel',
    'tenant_id': 1,
  },
  {
    'name': 'Manila Water (24/7 Hotline)',
    'phone_number': '1627',
    'category': 'Utility',
    'priority': 25,
    'protocol': 'tel',
    'tenant_id': 1,
  },
  {
    'name': 'PLDT Customer Service',
    'phone_number': '(02) 8888-8171',
    'note': 'Works from any network',
    'category': 'Utility',
    'priority': 20,
    'protocol': 'tel',
    'tenant_id': 1,
  },
];
