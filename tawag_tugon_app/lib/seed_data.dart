/// Bundled contacts for Quezon City (tenant_id 1), baked into the on-device
/// database so the app works on first launch with no network sync. A sync
/// against the API replaces them wholesale.
///
/// Verified QC / Metro Manila hotlines as of 2026. Landlines carry the (02)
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
    'name': 'QC Emergency Hotline (Helpline 122)',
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
    'name': 'Emergency Operations Center (Mobile 1)',
    'phone_number': '0947-885-9929',
    'category': 'Emergency',
    'priority': 93,
    'protocol': 'tel',
    'tenant_id': 1,
  },
  {
    'name': 'Emergency Operations Center (Mobile 2)',
    'phone_number': '0947-884-7498',
    'category': 'Emergency',
    'priority': 92,
    'protocol': 'tel',
    'tenant_id': 1,
  },
  {
    'name': 'Philippine Red Cross',
    'phone_number': '143',
    'category': 'Medical',
    'priority': 90,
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
    'name': 'QC DPOS Rescue',
    'phone_number': '(02) 8928-4396',
    'category': 'Rescue',
    'priority': 75,
    'protocol': 'tel',
    'tenant_id': 1,
  },
  {
    'name': 'Red Cross - QC Chapter',
    'phone_number': '(02) 8403-1063',
    'category': 'Medical',
    'priority': 70,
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
    'category': 'Social Welfare',
    'priority': 55,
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
    'phone_number': '171',
    'category': 'Utility',
    'priority': 20,
    'protocol': 'tel',
    'tenant_id': 1,
  },
];
