/// Represents a state, province, or region within a country.
class RegionState {
  final String name;
  final String? gstCode; // 2-digit GST state code (for India)
  final List<String> cities;

  const RegionState({
    required this.name,
    this.gstCode,
    this.cities = const [],
  });
}

/// Catalog providing states, provinces, and major cities for supported countries,
/// including GST state codes for India and fallback for custom inputs.
class CountryRegionsCatalog {
  /// All 36 States and Union Territories of India with official 2-digit GST codes.
  static const List<RegionState> indiaStates = [
    RegionState(
      name: 'Andhra Pradesh',
      gstCode: '37',
      cities: [
        'Visakhapatnam',
        'Vijayawada',
        'Guntur',
        'Nellore',
        'Kurnool',
        'Rajahmundry',
        'Tirupati',
        'Kakinada',
        'Anantapur',
      ],
    ),
    RegionState(
      name: 'Arunachal Pradesh',
      gstCode: '12',
      cities: ['Itanagar', 'Naharlagun', 'Pasighat', 'Tawang', 'Ziro'],
    ),
    RegionState(
      name: 'Assam',
      gstCode: '18',
      cities: [
        'Guwahati',
        'Silchar',
        'Dibrugarh',
        'Jorhat',
        'Nagaon',
        'Tinsukia',
        'Tezpur',
      ],
    ),
    RegionState(
      name: 'Bihar',
      gstCode: '10',
      cities: [
        'Patna',
        'Gaya',
        'Bhagalpur',
        'Muzaffarpur',
        'Purnia',
        'Darbhanga',
        'Bihar Sharif',
      ],
    ),
    RegionState(
      name: 'Chandigarh',
      gstCode: '04',
      cities: ['Chandigarh'],
    ),
    RegionState(
      name: 'Chhattisgarh',
      gstCode: '22',
      cities: [
        'Raipur',
        'Bhilai',
        'Bilaspur',
        'Korba',
        'Rajnandgaon',
        'Durg',
        'Jagdalpur',
      ],
    ),
    RegionState(
      name: 'Dadra and Nagar Haveli and Daman and Diu',
      gstCode: '26',
      cities: ['Daman', 'Diu', 'Silvassa'],
    ),
    RegionState(
      name: 'Delhi',
      gstCode: '07',
      cities: [
        'New Delhi',
        'Central Delhi',
        'North Delhi',
        'South Delhi',
        'East Delhi',
        'West Delhi',
        'Dwarka',
        'Rohini',
      ],
    ),
    RegionState(
      name: 'Goa',
      gstCode: '30',
      cities: ['Panaji', 'Margao', 'Vasco da Gama', 'Mapusa', 'Ponda'],
    ),
    RegionState(
      name: 'Gujarat',
      gstCode: '24',
      cities: [
        'Ahmedabad',
        'Surat',
        'Vadodara',
        'Rajkot',
        'Bhavnagar',
        'Jamnagar',
        'Junagadh',
        'Gandhinagar',
        'Anand',
      ],
    ),
    RegionState(
      name: 'Haryana',
      gstCode: '06',
      cities: [
        'Gurugram',
        'Faridabad',
        'Panipat',
        'Ambala',
        'Yamunanagar',
        'Rohtak',
        'Hisar',
        'Karnal',
      ],
    ),
    RegionState(
      name: 'Himachal Pradesh',
      gstCode: '02',
      cities: ['Shimla', 'Dharamshala', 'Solan', 'Mandi', 'Kullu', 'Manali', 'Baddi'],
    ),
    RegionState(
      name: 'Jammu and Kashmir',
      gstCode: '01',
      cities: ['Srinagar', 'Jammu', 'Anantnag', 'Baramulla', 'Udhampur'],
    ),
    RegionState(
      name: 'Jharkhand',
      gstCode: '20',
      cities: [
        'Ranchi',
        'Jamshedpur',
        'Dhanbad',
        'Bokaro',
        'Deoghar',
        'Hazaribagh',
      ],
    ),
    RegionState(
      name: 'Karnataka',
      gstCode: '29',
      cities: [
        'Bengaluru',
        'Mysuru',
        'Hubballi-Dharwad',
        'Mangaluru',
        'Belagavi',
        'Kalaburagi',
        'Davanagere',
        'Ballari',
        'Udupi',
      ],
    ),
    RegionState(
      name: 'Kerala',
      gstCode: '32',
      cities: [
        'Kochi',
        'Thiruvananthapuram',
        'Kozhikode',
        'Thrissur',
        'Kollam',
        'Palakkad',
        'Alappuzha',
        'Kannur',
        'Kottayam',
        'Malappuram',
        'Irinjalakuda',
      ],
    ),
    RegionState(
      name: 'Ladakh',
      gstCode: '38',
      cities: ['Leh', 'Kargil'],
    ),
    RegionState(
      name: 'Lakshadweep',
      gstCode: '31',
      cities: ['Kavaratti', 'Agatti', 'Andrott'],
    ),
    RegionState(
      name: 'Madhya Pradesh',
      gstCode: '23',
      cities: [
        'Indore',
        'Bhopal',
        'Jabalpur',
        'Gwalior',
        'Ujjain',
        'Sagar',
        'Dewas',
        'Satna',
      ],
    ),
    RegionState(
      name: 'Maharashtra',
      gstCode: '27',
      cities: [
        'Mumbai',
        'Pune',
        'Nagpur',
        'Thane',
        'Nashik',
        'Kalyan-Dombivli',
        'Vasai-Virar',
        'Aurangabad',
        'Navi Mumbai',
        'Solapur',
        'Kolhapur',
      ],
    ),
    RegionState(
      name: 'Manipur',
      gstCode: '14',
      cities: ['Imphal', 'Churachandpur', 'Thoubal'],
    ),
    RegionState(
      name: 'Meghalaya',
      gstCode: '17',
      cities: ['Shillong', 'Tura', 'Jowai'],
    ),
    RegionState(
      name: 'Mizoram',
      gstCode: '15',
      cities: ['Aizawl', 'Lunglei', 'Champhai'],
    ),
    RegionState(
      name: 'Nagaland',
      gstCode: '13',
      cities: ['Kohima', 'Dimapur', 'Mokokchung'],
    ),
    RegionState(
      name: 'Odisha',
      gstCode: '21',
      cities: [
        'Bhubaneswar',
        'Cuttack',
        'Rourkela',
        'Berhampur',
        'Sambalpur',
        'Puri',
        'Balasore',
      ],
    ),
    RegionState(
      name: 'Puducherry',
      gstCode: '34',
      cities: ['Puducherry', 'Karaikal', 'Mahe', 'Yanam'],
    ),
    RegionState(
      name: 'Punjab',
      gstCode: '03',
      cities: [
        'Ludhiana',
        'Amritsar',
        'Jalandhar',
        'Patiala',
        'Bathinda',
        'Mohali',
        'Pathankot',
      ],
    ),
    RegionState(
      name: 'Rajasthan',
      gstCode: '08',
      cities: [
        'Jaipur',
        'Jodhpur',
        'Kota',
        'Bikaner',
        'Ajmer',
        'Udaipur',
        'Bhilwara',
        'Alwar',
      ],
    ),
    RegionState(
      name: 'Sikkim',
      gstCode: '11',
      cities: ['Gangtok', 'Namchi', 'Geyzing'],
    ),
    RegionState(
      name: 'Tamil Nadu',
      gstCode: '33',
      cities: [
        'Chennai',
        'Coimbatore',
        'Madurai',
        'Tiruchirappalli',
        'Salem',
        'Tiruppur',
        'Erode',
        'Tirunelveli',
        'Vellore',
      ],
    ),
    RegionState(
      name: 'Telangana',
      gstCode: '36',
      cities: [
        'Hyderabad',
        'Warangal',
        'Nizamabad',
        'Khammam',
        'Karimnagar',
        'Ramagundam',
      ],
    ),
    RegionState(
      name: 'Tripura',
      gstCode: '16',
      cities: ['Agartala', 'Dharmanagar', 'Udaipur'],
    ),
    RegionState(
      name: 'Uttar Pradesh',
      gstCode: '09',
      cities: [
        'Lucknow',
        'Kanpur',
        'Ghaziabad',
        'Agra',
        'Meerut',
        'Varanasi',
        'Prayagraj',
        'Bareilly',
        'Aligarh',
        'Moradabad',
        'Noida',
      ],
    ),
    RegionState(
      name: 'Uttarakhand',
      gstCode: '05',
      cities: [
        'Dehradun',
        'Haridwar',
        'Roorkee',
        'Haldwani',
        'Rudrapur',
        'Rishikesh',
      ],
    ),
    RegionState(
      name: 'West Bengal',
      gstCode: '19',
      cities: [
        'Kolkata',
        'Howrah',
        'Durgapur',
        'Asansol',
        'Siliguri',
        'Bardhaman',
        'Malda',
      ],
    ),
    RegionState(
      name: 'Andaman and Nicobar Islands',
      gstCode: '35',
      cities: ['Port Blair', 'Diglipur', 'Mayabunder'],
    ),
  ];

  /// Emirates of United Arab Emirates.
  static const List<RegionState> uaeEmirates = [
    RegionState(
      name: 'Abu Dhabi',
      cities: ['Abu Dhabi', 'Al Ain', 'Al Dhafra'],
    ),
    RegionState(
      name: 'Dubai',
      cities: ['Dubai', 'Deira', 'Bur Dubai', 'Jumeirah', 'Business Bay', 'Al Barsha'],
    ),
    RegionState(
      name: 'Sharjah',
      cities: ['Sharjah', 'Khor Fakkan', 'Kalba'],
    ),
    RegionState(
      name: 'Ajman',
      cities: ['Ajman', 'Masfout', 'Manama'],
    ),
    RegionState(
      name: 'Ras Al Khaimah',
      cities: ['Ras Al Khaimah', 'Al Jazirah Al Hamra'],
    ),
    RegionState(
      name: 'Fujairah',
      cities: ['Fujairah', 'Dibba Al-Fujairah'],
    ),
    RegionState(
      name: 'Umm Al Quwain',
      cities: ['Umm Al Quwain'],
    ),
  ];

  /// Provinces of Saudi Arabia.
  static const List<RegionState> saudiProvinces = [
    RegionState(name: 'Riyadh', cities: ['Riyadh', 'Al Kharj', 'Ad Diriyah']),
    RegionState(name: 'Makkah', cities: ['Jeddah', 'Mecca', 'Taif']),
    RegionState(
      name: 'Eastern Province',
      cities: ['Dammam', 'Khobar', 'Jubail', 'Dhahran', 'Al Ahsa'],
    ),
    RegionState(name: 'Madinah', cities: ['Medina', 'Yanbu']),
    RegionState(name: 'Asir', cities: ['Abha', 'Khamis Mushait']),
    RegionState(name: 'Tabuk', cities: ['Tabuk']),
    RegionState(name: 'Al-Qassim', cities: ['Buraidah', 'Unaizah']),
  ];

  /// Major States of United States.
  static const List<RegionState> usStates = [
    RegionState(
      name: 'California',
      cities: ['Los Angeles', 'San Francisco', 'San Diego', 'San Jose', 'Sacramento', 'Fresno'],
    ),
    RegionState(
      name: 'Texas',
      cities: ['Houston', 'Dallas', 'Austin', 'San Antonio', 'Fort Worth', 'El Paso'],
    ),
    RegionState(
      name: 'New York',
      cities: ['New York City', 'Buffalo', 'Rochester', 'Albany', 'Syracuse'],
    ),
    RegionState(
      name: 'Florida',
      cities: ['Miami', 'Orlando', 'Tampa', 'Jacksonville', 'Tallahassee'],
    ),
    RegionState(
      name: 'Illinois',
      cities: ['Chicago', 'Aurora', 'Naperville', 'Rockford', 'Springfield'],
    ),
    RegionState(
      name: 'Washington',
      cities: ['Seattle', 'Spokane', 'Tacoma', 'Vancouver', 'Bellevue'],
    ),
    RegionState(
      name: 'Pennsylvania',
      cities: ['Philadelphia', 'Pittsburgh', 'Allentown', 'Erie'],
    ),
    RegionState(
      name: 'Ohio',
      cities: ['Columbus', 'Cleveland', 'Cincinnati', 'Toledo'],
    ),
    RegionState(
      name: 'Georgia',
      cities: ['Atlanta', 'Augusta', 'Columbus', 'Savannah'],
    ),
    RegionState(
      name: 'North Carolina',
      cities: ['Charlotte', 'Raleigh', 'Greensboro', 'Durham'],
    ),
    RegionState(
      name: 'Michigan',
      cities: ['Detroit', 'Grand Rapids', 'Warren', 'Ann Arbor'],
    ),
    RegionState(
      name: 'New Jersey',
      cities: ['Newark', 'Jersey City', 'Paterson', 'Elizabeth'],
    ),
    RegionState(
      name: 'Virginia',
      cities: ['Virginia Beach', 'Norfolk', 'Chesapeake', 'Richmond'],
    ),
    RegionState(
      name: 'Arizona',
      cities: ['Phoenix', 'Tucson', 'Mesa', 'Chandler', 'Scottsdale'],
    ),
    RegionState(
      name: 'Massachusetts',
      cities: ['Boston', 'Worcester', 'Springfield', 'Cambridge'],
    ),
    RegionState(
      name: 'Colorado',
      cities: ['Denver', 'Colorado Springs', 'Aurora', 'Fort Collins'],
    ),
  ];

  /// Major Regions of United Kingdom.
  static const List<RegionState> ukRegions = [
    RegionState(
      name: 'Greater London',
      cities: ['London', 'Westminster', 'Croydon', 'Bromley'],
    ),
    RegionState(
      name: 'Greater Manchester',
      cities: ['Manchester', 'Salford', 'Bolton', 'Stockport'],
    ),
    RegionState(
      name: 'West Midlands',
      cities: ['Birmingham', 'Coventry', 'Wolverhampton'],
    ),
    RegionState(
      name: 'West Yorkshire',
      cities: ['Leeds', 'Bradford', 'Wakefield', 'Huddersfield'],
    ),
    RegionState(
      name: 'Scotland',
      cities: ['Edinburgh', 'Glasgow', 'Aberdeen', 'Dundee'],
    ),
    RegionState(
      name: 'Wales',
      cities: ['Cardiff', 'Swansea', 'Newport', 'Wrexham'],
    ),
    RegionState(
      name: 'Northern Ireland',
      cities: ['Belfast', 'Derry', 'Lisburn'],
    ),
    RegionState(
      name: 'Merseyside',
      cities: ['Liverpool', 'Birkenhead', 'St Helens'],
    ),
  ];

  /// Major Provinces of Canada.
  static const List<RegionState> canadaProvinces = [
    RegionState(
      name: 'Ontario',
      cities: ['Toronto', 'Ottawa', 'Mississauga', 'Brampton', 'Hamilton'],
    ),
    RegionState(
      name: 'Quebec',
      cities: ['Montreal', 'Quebec City', 'Laval', 'Gatineau'],
    ),
    RegionState(
      name: 'British Columbia',
      cities: ['Vancouver', 'Victoria', 'Surrey', 'Burnaby', 'Richmond'],
    ),
    RegionState(
      name: 'Alberta',
      cities: ['Calgary', 'Edmonton', 'Red Deer', 'Lethbridge'],
    ),
    RegionState(
      name: 'Manitoba',
      cities: ['Winnipeg', 'Brandon', 'Steinbach'],
    ),
    RegionState(
      name: 'Saskatchewan',
      cities: ['Saskatoon', 'Regina', 'Prince Albert'],
    ),
    RegionState(
      name: 'Nova Scotia',
      cities: ['Halifax', 'Sydney', 'Truro'],
    ),
  ];

  /// Major States of Australia.
  static const List<RegionState> australiaStates = [
    RegionState(
      name: 'New South Wales',
      cities: ['Sydney', 'Newcastle', 'Wollongong', 'Central Coast'],
    ),
    RegionState(
      name: 'Victoria',
      cities: ['Melbourne', 'Geelong', 'Ballarat', 'Bendigo'],
    ),
    RegionState(
      name: 'Queensland',
      cities: ['Brisbane', 'Gold Coast', 'Sunshine Coast', 'Cairns', 'Townsville'],
    ),
    RegionState(
      name: 'Western Australia',
      cities: ['Perth', 'Fremantle', 'Mandurah', 'Bunbury'],
    ),
    RegionState(
      name: 'South Australia',
      cities: ['Adelaide', 'Mount Gambier', 'Whyalla'],
    ),
    RegionState(
      name: 'Tasmania',
      cities: ['Hobart', 'Launceston', 'Devonport'],
    ),
    RegionState(
      name: 'Australian Capital Territory',
      cities: ['Canberra'],
    ),
  ];

  /// Retrieves states for a given country name or ID.
  static List<RegionState> getStatesForCountry(String countryNameOrId) {
    final lower = countryNameOrId.trim().toLowerCase();
    if (lower == 'india' || lower == 'in') {
      return indiaStates;
    } else if (lower == 'united arab emirates' || lower == 'uae' || lower == 'ae') {
      return uaeEmirates;
    } else if (lower == 'saudi arabia' || lower == 'sa') {
      return saudiProvinces;
    } else if (lower == 'united states' || lower == 'usa' || lower == 'us') {
      return usStates;
    } else if (lower == 'united kingdom' || lower == 'uk' || lower == 'gb') {
      return ukRegions;
    } else if (lower == 'canada' || lower == 'ca') {
      return canadaProvinces;
    } else if (lower == 'australia' || lower == 'au') {
      return australiaStates;
    }
    return const [];
  }

  /// Retrieves cities for a given state within a country.
  static List<String> getCitiesForState(String countryNameOrId, String stateName) {
    final states = getStatesForCountry(countryNameOrId);
    final matchedState = states.firstWhere(
      (s) => s.name.toLowerCase() == stateName.trim().toLowerCase(),
      orElse: () => const RegionState(name: '', cities: []),
    );
    return matchedState.cities;
  }

  /// Retrieves GST 2-digit state code for Indian states.
  static String? getGstCodeForState(String stateName) {
    final clean = stateName.trim().toLowerCase();
    for (final state in indiaStates) {
      if (state.name.toLowerCase() == clean) {
        return state.gstCode;
      }
    }
    return null;
  }
}
