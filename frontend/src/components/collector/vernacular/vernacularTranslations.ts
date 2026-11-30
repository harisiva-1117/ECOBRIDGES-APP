import { VernacularLanguage, ScrapCategoryItem, CommodityPrice, MatchedRecycler, SafetyAdviceItem } from './VernacularTypes';

export interface VernacularStrings {
  // Common
  appName: string;
  offlineMode: string;
  onlineMode: string;
  selectLanguage: string;

  // Field view navigation & home
  navHome: string;
  navScan: string;
  navPrice: string;
  navJobs: string;
  navMore: string;
  moreReceiptQR: string;
  moreEarnings: string;
  moreIVR: string;
  moreSafety: string;
  moreProfile: string;
  scanEWaste: string;
  orChooseMaterial: string;
  voiceUnavailable: string;
  essentialsTitle: string;
  essentialsCollections: string;
  essentialsPendingJobs: string;
  essentialsEarnings: string;
  selectedWeightPrefix: string;
  kgUnit: string;

  // Field view chrome
  fieldViewTitle: string;
  fieldViewSubtitle: string;
  standardView: string;

  // Full showcase page chrome
  showcaseTitle: string;
  showcaseSubtitle: string;
  galleryView: string;
  phoneView: string;
  appBadge: string;
  activeScreenLabel: string;

  // Screen 1: Home
  voicePrompt: string;
  voiceListening: string;
  voiceIdentified: string;
  toggleOfflineTitle: string;
  categoryTitle: string;
  categories: {
    battery: string;
    pcb: string;
    cable: string;
    crt: string;
    motor: string;
    mix_plastic: string;
  };
  detectedSpeechBattery: string;
  detectedSpeechPcb: string;
  detectedSpeechCable: string;
  detectedSpeechCrt: string;
  detectedSpeechGeneric: string;

  // Screen 2: Lot Creation
  createLotTitle: string;
  cameraScanHint: string;
  detectedPcb: string;
  detectedCable: string;
  detectedUnknown: string;
  cameraViewfinderTitle: string;
  listenToWeightTitle: string;
  weightSelectTitle: string;
  weightBucket: string;
  weightBasket: string;
  weightSack: string;
  submitLotBtn: string;
  lotCreatedToast: string;

  // Screen 3: Price Board
  priceBoardTitle: string;
  pricePerKgUnit: string;
  priceHistoryLink: string;
  liveMspBadge: string;
  listenToPriceTitle: string;
  priceHistoryModalTitle: string;
  priceChartAvgLabel: string;
  priceChartDay1: string;
  priceChartDay15: string;
  priceChartToday: string;
  priceHistoryDescription: string;
  closeBtn: string;

  // Screen 4: Recycler Match
  recyclerMatchTitle: string;
  acceptBtn: string;
  distanceUnit: string;
  goodRateBadge: string;
  lowRateBadge: string;
  gpsActive: string;
  fieldRadius: string;

  // Screen 5: Handover Receipt
  handoverReceiptTitle: string;
  lotIdLabel: string;
  materialLabel: string;
  weightLabel: string;
  priceLabel: string;
  timeLabel: string;
  locationLabel: string;
  certifiedStamp: string;

  // Screen 6: Earnings
  earningsTitle: string;
  todayEarnings: string;
  thisWeekEarnings: string;
  pendingPayout: string;
  smsPreviewTitle: string;
  autoBankTransfer: string;
  lotsBadge: string;
  byTimeBadge: string;

  // Screen 7: IVR Helpline
  helplineTitle: string;
  helplinePhoneInstruction: string;
  helplineNumber: string;
  dialpadPrompt: string;
  ivrBtnRate: string;
  ivrBtnRecycler: string;
  ivrBtnSafety: string;
  tollFreeBadge: string;
  callBtn: string;
  endBtn: string;

  // Screen 8: Safety
  safetyTitle: string;
  listenSafetyBtn: string;
  safetySpeechText: string;
  cpcbSafeBadge: string;
}

export const VERNACULAR_TRANSLATIONS: Record<VernacularLanguage, VernacularStrings> = {
  hi: {
    appName: 'ECOBRIDGES',
    offlineMode: 'ऑफलाइन मोड',
    onlineMode: 'ऑनलाइन मोड',
    selectLanguage: 'भाषा चुनें',

    // Field view navigation & home
    navHome: 'होम',
    navScan: 'स्कैन',
    navPrice: 'भाव',
    navJobs: 'काम',
    navMore: 'अधिक',
    moreReceiptQR: 'रसीद (QR)',
    moreEarnings: 'कमाई',
    moreIVR: 'हेल्पलाइन',
    moreSafety: 'सुरक्षा सलाह',
    moreProfile: 'प्रोफ़ाइल',
    scanEWaste: 'ई-कचरा स्कैन करें',
    orChooseMaterial: 'या फिर सामग्री चुनें',
    voiceUnavailable:
      'इस डिवाइस पर आवाज़ उपलब्ध नहीं है। कृपया नीचे सामग्री चुनें या कैमरे से स्कैन करें।',
    essentialsTitle: 'आज',
    essentialsCollections: 'कलेक्शन',
    essentialsPendingJobs: 'बाकी काम',
    essentialsEarnings: 'कमाई',
    selectedWeightPrefix: 'चुना गया वजन',
    kgUnit: 'किलोग्राम',

    // Field view chrome
    fieldViewTitle: 'कलेक्टर साथी',
    fieldViewSubtitle: 'अनौपचारिक कलेक्टरों के लिए सरल आवाज़ व कैमरा सहायता',
    standardView: 'स्टैंडर्ड व्यू',

    // Full showcase page chrome
    showcaseTitle: 'अनौपचारिक कबाड़ी संग्राहक अनुभव (8 वर्नाक्युलर स्क्रीन)',
    showcaseSubtitle:
      'वॉइस-निर्देशित इंटेक से डिजिटल हैंडओवर और प्रमाणित रसीद तक पूर्ण वर्कफ़्लो। किसी भी सुविधा पर क्लिक करके परीक्षण करें!',
    galleryView: 'गैलरी (8 स्क्रीन)',
    phoneView: 'इंटरैक्टिव फोन',
    appBadge: 'फ़ील्ड व्यू',
    activeScreenLabel: 'सक्रिय',

    // Screen 1: Home
    voicePrompt: 'बोलकर बताएं - क्या इकट्ठा किया?',
    voiceListening: 'सुन रहे हैं... बोलिए',
    voiceIdentified: 'सामग्री पहचानी गई: ',
    toggleOfflineTitle: 'ऑनलाइन/ऑफलाइन बदलने के लिए क्लिक करें',
    categoryTitle: 'कबाड़ प्रकार चुनें',
    categories: {
      battery: 'बैटरी',
      pcb: 'PCB',
      cable: 'केबल',
      crt: 'CRT',
      motor: 'मोटर',
      mix_plastic: 'मिश्र प्लास्टिक',
    },
    detectedSpeechBattery: 'बैटरी पहचानी गई',
    detectedSpeechPcb: 'पीसीबी पहचानी गई',
    detectedSpeechCable: 'केबल पहचानी गई',
    detectedSpeechCrt: 'सीआरटी पहचानी गई',
    detectedSpeechGeneric: 'सामग्री पहचानी गई',

    // Screen 2: Lot Creation
    createLotTitle: 'लॉट बनाएं',
    cameraScanHint: 'कैमरे के सामने सामग्री रखें',
    detectedPcb: 'PCB ✓',
    detectedCable: 'केबल ✓',
    detectedUnknown: 'अज्ञात ✗',
    cameraViewfinderTitle: 'कैमरा व्यूफ़ाइंडर',
    listenToWeightTitle: 'वज़न सुनें',
    weightSelectTitle: 'वज़न चुनें',
    weightBucket: 'बाल्टी (हल्का)',
    weightBasket: 'थैला (मध्यम)',
    weightSack: 'बोरी (भारी)',
    submitLotBtn: 'लॉट बनाएं',
    lotCreatedToast: 'लॉट सफलतापूर्वक बनाया गया!',

    // Screen 3: Price Board
    priceBoardTitle: 'आज के भाव',
    pricePerKgUnit: '₹/किग्रा',
    priceHistoryLink: 'भाव इतिहास देखने के लिए यहाँ क्लिक करें!',
    liveMspBadge: 'लाइव भाव',
    listenToPriceTitle: 'भाव सुनें',
    priceHistoryModalTitle: '30 दिन का कबाड़ भाव रुझान',
    priceChartAvgLabel: 'PCB औसत भाव',
    priceChartDay1: 'दिन 1',
    priceChartDay15: 'दिन 15',
    priceChartToday: 'आज',
    priceHistoryDescription: 'CPCB सत्यापित बाजार आंकड़े सुनिश्चित करते हैं कि आपको हमेशा न्यूनतम फ्लोर भाव से अधिक मिले।',
    closeBtn: 'बंद करें',

    // Screen 4: Recycler Match
    recyclerMatchTitle: 'नज़दीकी रीसाइक्लर',
    acceptBtn: 'स्वीकार करें',
    distanceUnit: 'किमी',
    goodRateBadge: 'अच्छा भाव',
    lowRateBadge: 'औसत से कम',
    gpsActive: 'GPS सक्रिय',
    fieldRadius: '3 किमी फील्ड दायरा',

    // Screen 5: Handover Receipt
    handoverReceiptTitle: 'हस्तांतरण रसीद',
    lotIdLabel: 'Lot ID',
    materialLabel: 'Material',
    weightLabel: 'Weight',
    priceLabel: 'Price',
    timeLabel: 'Time',
    locationLabel: 'Location',
    certifiedStamp: '✓ हस्तांतरण पूर्ण - प्रमाणित',

    // Screen 6: Earnings
    earningsTitle: 'मेरी कमाई',
    todayEarnings: 'आज की कमाई',
    thisWeekEarnings: 'इस हफ्ते',
    pendingPayout: 'बाकी भुगतान',
    smsPreviewTitle: 'SMS - 1800-XXX-XXXX',
    autoBankTransfer: 'ऑटो बैंक ट्रांसफर',
    lotsBadge: '42 लॉट्स',
    byTimeBadge: 'रात 8:00 बजे तक',

    // Screen 7: IVR Helpline
    helplineTitle: 'हेल्पलाइन',
    helplinePhoneInstruction: 'किसी भी फोन से भाव जानें:',
    helplineNumber: '1800-XXX-XXXX',
    dialpadPrompt: 'कॉल कनेक्टेड... नंबर दबाएं',
    ivrBtnRate: 'भाव',
    ivrBtnRecycler: 'रीसाइक्लर',
    ivrBtnSafety: 'सुरक्षा',
    tollFreeBadge: '24x7 टोल फ्री',
    callBtn: 'कॉल',
    endBtn: 'बंद',

    // Screen 8: Safety
    safetyTitle: 'सुरक्षा सलाह',
    listenSafetyBtn: 'सुरक्षा सलाह सुनें',
    cpcbSafeBadge: 'CPCB सुरक्षित',
    safetySpeechText:
      'सुरक्षा सलाह ध्यान से सुनें। पहली सलाह: बैटरी को कभी भी आग में न जलाएं, इससे जहरीली गैसें निकलती हैं और विस्फोट का खतरा होता है। दूसरी सलाह: पुराने CRT मॉनिटर को तोड़ने से बचें, इसके कांच और फास्फोरस से फेफड़ों को भारी नुकसान पहुंचता है। दस्ताने और मास्क का प्रयोग करें।',
  },

  mr: {
    appName: 'ECOBRIDGES',
    offlineMode: 'ऑफलाइन मोड',
    onlineMode: 'ऑनलाइन मोड',
    selectLanguage: 'भाषा निवडा',

    // Field view navigation & home
    navHome: 'मुख्य',
    navScan: 'स्कॅन',
    navPrice: 'भाव',
    navJobs: 'काम',
    navMore: 'अधिक',
    moreReceiptQR: 'पावती (QR)',
    moreEarnings: 'कमाई',
    moreIVR: 'हेल्पलाइन',
    moreSafety: 'सुरक्षा सल्ला',
    moreProfile: 'प्रोफाइल',
    scanEWaste: 'ई-कचरा स्कॅन करा',
    orChooseMaterial: 'किंवा भंगार सामग्री निवडा',
    voiceUnavailable:
      'या डिव्हाइसवर आवाज उपलब्ध नाही. कृपया खाली सामग्री निवडा किंवा कॅमेऱ्याने स्कॅन करा.',
    essentialsTitle: 'आज',
    essentialsCollections: 'संकलन',
    essentialsPendingJobs: 'प्रलंबित काम',
    essentialsEarnings: 'कमाई',
    selectedWeightPrefix: 'निवडलेले वजन',
    kgUnit: 'किलोग्रॅम',

    // Field view chrome
    fieldViewTitle: 'कलेक्टर साथी',
    fieldViewSubtitle: 'अनौपचारिक कलेक्टरांसाठी साधी आवाज व कॅमेरा मदत',
    standardView: 'साधारण दृश्य',

    // Full showcase page chrome
    showcaseTitle: 'अनौपचारिक कबाडी संकलक अनुभव (8 स्क्रीन)',
    showcaseSubtitle:
      'व्हॉइस-निर्देशित इंटेकपासून डिजिटल हस्तांतरण आणि प्रमाणित पावतीपर्यंत संपूर्ण वर्कफ्लो. कोणत्याही सुविधेवर क्लिक करून तपासा!',
    galleryView: 'गॅलरी (8 स्क्रीन)',
    phoneView: 'इंटरॅक्टिव्ह फोन',
    appBadge: 'फील्ड दृश्य',
    activeScreenLabel: 'सक्रिय',

    // Screen 1: Home
    voicePrompt: 'बोलून सांगा - काय गोळा केले?',
    voiceListening: 'ऐकत आहे... बोला',
    voiceIdentified: 'साहित्य ओळखले: ',
    toggleOfflineTitle: 'ऑनलाइन/ऑफलाइन बदलण्यासाठी क्लिक करा',
    categoryTitle: 'भंगार प्रकार निवडा',
    categories: {
      battery: 'बॅटरी',
      pcb: 'PCB',
      cable: 'केबल',
      crt: 'CRT',
      motor: 'मोटर',
      mix_plastic: 'मिश्र प्लास्टिक',
    },
    detectedSpeechBattery: 'बॅटरी ओळखली',
    detectedSpeechPcb: 'पीसीबी ओळखले',
    detectedSpeechCable: 'केबल ओळखले',
    detectedSpeechCrt: 'सीआरटी ओळखले',
    detectedSpeechGeneric: 'साहित्य ओळखले',

    // Screen 2: Lot Creation
    createLotTitle: 'लॉट तयार करा',
    cameraScanHint: 'कॅमेऱ्यासमोर भंगार धरा',
    detectedPcb: 'PCB ✓',
    detectedCable: 'केबल ✓',
    detectedUnknown: 'अज्ञात ✗',
    cameraViewfinderTitle: 'कॅमेरा व्यूफाइंडर',
    listenToWeightTitle: 'वजन ऐका',
    weightSelectTitle: 'वजन निवडा',
    weightBucket: 'बादली (हलके)',
    weightBasket: 'पिशवी (मध्यम)',
    weightSack: 'गोणी (जड)',
    submitLotBtn: 'लॉट तयार करा',
    lotCreatedToast: 'लॉट यशस्वीरीत्या तयार झाला!',

    // Screen 3: Price Board
    priceBoardTitle: 'आजचे भाव',
    pricePerKgUnit: '₹/किग्रॅ',
    priceHistoryLink: 'भावांचा इतिहास पाहण्यासाठी येथे क्लिक करा !',
    liveMspBadge: 'लाइव्ह भाव',
    listenToPriceTitle: 'भाव ऐका',
    priceHistoryModalTitle: '३० दिवसांचा भंगार भाव कल',
    priceChartAvgLabel: 'PCB सरासरी भाव',
    priceChartDay1: 'दिवस १',
    priceChartDay15: 'दिवस १५',
    priceChartToday: 'आज',
    priceHistoryDescription: 'CPCB-प्रमाणित बाजार आकडेवारीमुळे तुम्हाला नेहमी किमान किमतीपेक्षा जास्त मिळते.',
    closeBtn: 'बंद करा',

    // Screen 4: Recycler Match
    recyclerMatchTitle: 'जवळचे रीसायकलर',
    acceptBtn: 'स्वीकार करा',
    distanceUnit: 'किमी',
    goodRateBadge: 'चांगला भाव',
    lowRateBadge: 'सरासरीपेक्षा कमी',
    gpsActive: 'GPS सक्रिय',
    fieldRadius: '३ किमी फील्ड दायरा',

    // Screen 5: Handover Receipt
    handoverReceiptTitle: 'हस्तांतरण पावती',
    lotIdLabel: 'Lot ID',
    materialLabel: 'Material',
    weightLabel: 'Weight',
    priceLabel: 'Price',
    timeLabel: 'Time',
    locationLabel: 'Location',
    certifiedStamp: '✓ हस्तांतरण पूर्ण - प्रमाणित',

    // Screen 6: Earnings
    earningsTitle: 'माझी कमाई',
    todayEarnings: 'आजची कमाई',
    thisWeekEarnings: 'या आठवड्यात',
    pendingPayout: 'शिल्लक रक्कम',
    smsPreviewTitle: 'SMS - 1800-XXX-XXXX',
    autoBankTransfer: 'ऑटो बँक ट्रान्सफर',
    lotsBadge: '४२ लॉट्स',
    byTimeBadge: 'रात्री ८:०० पर्यंत',

    // Screen 7: IVR Helpline
    helplineTitle: 'हेल्पलाइन',
    helplinePhoneInstruction: 'कोणत्याही फोनवरून भाव जाणून घ्या:',
    helplineNumber: '1800-XXX-XXXX',
    dialpadPrompt: 'कॉल सुरू आहे... क्रमांक दाबा',
    ivrBtnRate: 'भाव',
    ivrBtnRecycler: 'रीसायकलर',
    ivrBtnSafety: 'सुरक्षा',
    tollFreeBadge: '24x7 टोल फ्री',
    callBtn: 'कॉल',
    endBtn: 'कट',

    // Screen 8: Safety
    safetyTitle: 'सुरक्षा सल्ला',
    listenSafetyBtn: 'सुरक्षा सल्ला ऐका',
    cpcbSafeBadge: 'CPCB सुरक्षित',
    safetySpeechText:
      'सुरक्षा सल्ला काळजीपूर्वक ऐका. पहिला सल्ला: बॅटरी कधीही आगीत जाळू नका, यामुळे विषारी धूर आणि स्फोट होऊ शकतो. दुसरा सल्ला: जुने CRT टीव्ही किंवा मॉनिटर फोडू नका, त्यातील काच आणि विषारी पावडरमुळे आरोग्याला गंभीर धोका होतो. नेहमी हातमोजे वापरा.',
  },

  en: {
    appName: 'ECOBRIDGES',
    offlineMode: 'Offline Mode',
    onlineMode: 'Online Mode',
    selectLanguage: 'Language',

    // Field view navigation & home
    navHome: 'Home',
    navScan: 'Scan',
    navPrice: 'Price',
    navJobs: 'Jobs',
    navMore: 'More',
    moreReceiptQR: 'Receipt (QR)',
    moreEarnings: 'Earnings',
    moreIVR: 'IVR Helpline',
    moreSafety: 'Safety Advice',
    moreProfile: 'Profile',
    scanEWaste: 'SCAN E-WASTE',
    orChooseMaterial: 'OR CHOOSE MATERIAL',
    voiceUnavailable:
      'Voice is not available on this device. Please choose a material below or scan with the camera.',
    essentialsTitle: 'Today',
    essentialsCollections: 'Collections',
    essentialsPendingJobs: 'Pending Jobs',
    essentialsEarnings: 'Earnings',
    selectedWeightPrefix: 'Selected weight',
    kgUnit: 'kilograms',

    // Field view chrome
    fieldViewTitle: 'Collector Sathi',
    fieldViewSubtitle: 'Low-literacy voice & camera assistance for informal collectors',
    standardView: 'Standard View',

    // Full showcase page chrome
    showcaseTitle: 'Informal Waste Collector Experience (8 Vernacular Screens)',
    showcaseSubtitle:
      'Complete workflow from voice-directed intake to digital handover & certified receipt. Click any feature or button to test interactively!',
    galleryView: 'Gallery (8 Screens)',
    phoneView: 'Interactive Phone',
    appBadge: 'Field View',
    activeScreenLabel: 'Active',

    // Screen 1: Home
    voicePrompt: 'Tell by speaking - What did you collect?',
    voiceListening: 'Listening... speak clearly',
    voiceIdentified: 'Material recognized: ',
    toggleOfflineTitle: 'Click to toggle Offline/Online simulation',
    categoryTitle: 'Select Scrap Category',
    categories: {
      battery: 'Battery',
      pcb: 'PCB',
      cable: 'Cable',
      crt: 'CRT',
      motor: 'Motor',
      mix_plastic: 'Mix Plastic',
    },
    detectedSpeechBattery: 'Battery identified',
    detectedSpeechPcb: 'PCB identified',
    detectedSpeechCable: 'Cable identified',
    detectedSpeechCrt: 'CRT identified',
    detectedSpeechGeneric: 'Material identified',

    // Screen 2: Lot Creation
    createLotTitle: 'Create Lot',
    cameraScanHint: 'Hold item in front of camera',
    detectedPcb: 'PCB ✓',
    detectedCable: 'Cable ✓',
    detectedUnknown: 'Unknown ✗',
    cameraViewfinderTitle: 'Camera Viewfinder',
    listenToWeightTitle: 'Listen to Weight',
    weightSelectTitle: 'Select Weight',
    weightBucket: 'Bucket (Light)',
    weightBasket: 'Basket (Medium)',
    weightSack: 'Sack (Heavy)',
    submitLotBtn: 'Create Lot',
    lotCreatedToast: 'Lot created successfully!',

    // Screen 3: Price Board
    priceBoardTitle: "Today's Rates",
    pricePerKgUnit: '₹/kg',
    priceHistoryLink: 'Click here to view price history trends !',
    liveMspBadge: 'Live MSP',
    listenToPriceTitle: 'Listen to price rate',
    priceHistoryModalTitle: '30-Day Scrap Price Trend',
    priceChartAvgLabel: 'PCB Avg Rate',
    priceChartDay1: 'Day 1',
    priceChartDay15: 'Day 15',
    priceChartToday: 'Today',
    priceHistoryDescription:
      'CPCB verified market intelligence ensures you always get above the minimum statutory floor price.',
    closeBtn: 'Close',

    // Screen 4: Recycler Match
    recyclerMatchTitle: 'Nearest Recycler',
    acceptBtn: 'Accept & Book',
    distanceUnit: 'km',
    goodRateBadge: 'Best Rate',
    lowRateBadge: 'Below Avg',
    gpsActive: 'GPS Active',
    fieldRadius: '3 km Field Radius',

    // Screen 5: Handover Receipt
    handoverReceiptTitle: 'Handover Receipt',
    lotIdLabel: 'Lot ID',
    materialLabel: 'Material',
    weightLabel: 'Weight',
    priceLabel: 'Price',
    timeLabel: 'Time',
    locationLabel: 'Location',
    certifiedStamp: '✓ Handover Complete - Certified',

    // Screen 6: Earnings
    earningsTitle: 'My Earnings',
    todayEarnings: "Today's Earning",
    thisWeekEarnings: 'This Week',
    pendingPayout: 'Pending Payout',
    smsPreviewTitle: 'SMS - 1800-XXX-XXXX',
    autoBankTransfer: 'Auto Bank Transfer',
    lotsBadge: '42 Lots',
    byTimeBadge: 'By 8:00 PM',

    // Screen 7: IVR Helpline
    helplineTitle: 'IVR Helpline',
    helplinePhoneInstruction: 'Check rates from any basic phone:',
    helplineNumber: '1800-XXX-XXXX',
    dialpadPrompt: 'Call connected... press digit',
    ivrBtnRate: 'Rates',
    ivrBtnRecycler: 'Recycler',
    ivrBtnSafety: 'Safety',
    tollFreeBadge: '24x7 Toll Free',
    callBtn: 'CALL',
    endBtn: 'END',

    // Screen 8: Safety
    safetyTitle: 'Safety Advice',
    listenSafetyBtn: 'Listen to Safety Advice',
    cpcbSafeBadge: 'CPCB Safe',
    safetySpeechText:
      'Listen carefully to safety guidelines. First: Never burn batteries in open fire; this emits lethal toxic fumes and risks explosion. Second: Avoid smashing CRT monitors or TVs; glass implosion and toxic phosphor dust cause severe lung damage. Always wear protective gear.',
  },
};

export const SCRAP_CATEGORIES: ScrapCategoryItem[] = [
  {
    key: 'battery',
    label: { hi: 'बैटरी', mr: 'बॅटरी', en: 'Battery' },
    icon: 'battery',
    defaultRate: 50,
    color: '#16a34a',
    bgLight: '#f0fdf4',
  },
  {
    key: 'pcb',
    label: { hi: 'PCB', mr: 'PCB', en: 'PCB' },
    icon: 'pcb',
    defaultRate: 100,
    color: '#0284c7',
    bgLight: '#f0f9ff',
  },
  {
    key: 'cable',
    label: { hi: 'केबल', mr: 'केबल', en: 'Cable' },
    icon: 'cable',
    defaultRate: 180,
    color: '#059669',
    bgLight: '#ecfdf5',
  },
  {
    key: 'crt',
    label: { hi: 'CRT', mr: 'CRT', en: 'CRT' },
    icon: 'crt',
    defaultRate: 25,
    color: '#4f46e5',
    bgLight: '#eef2ff',
  },
  {
    key: 'motor',
    label: { hi: 'मोटर', mr: 'मोटर', en: 'Motor' },
    icon: 'motor',
    defaultRate: 75,
    color: '#7c3aed',
    bgLight: '#f5f3ff',
  },
  {
    key: 'mix_plastic',
    label: { hi: 'मिश्र प्लास्टिक', mr: 'मिश्र प्लास्टिक', en: 'Mix Plastic' },
    icon: 'mix_plastic',
    defaultRate: 20,
    color: '#0d9488',
    bgLight: '#f0fdfa',
  },
];

export const COMMODITY_PRICES: CommodityPrice[] = [
  {
    key: 'pcb',
    name: { hi: 'PCB', mr: 'PCB', en: 'PCB' },
    priceRange: '₹80–120/kg',
    minPrice: 80,
    maxPrice: 120,
    trendPercent: 6,
    trendDirection: 'up',
    audioText: {
      hi: 'पीसीबी का आज का भाव अस्सी से एक सौ बीस रुपये प्रति किलो है, जो कल से छह प्रतिशत अधिक है।',
      mr: 'पीसीबीचा आजचा भाव ऐंशी ते एकशे वीस रुपये प्रति किलो आहे, जो सहा टक्क्यांनी वाढला आहे.',
      en: 'PCB rate today is eighty to one hundred twenty rupees per kilogram, up six percent.',
    },
  },
  {
    key: 'battery',
    name: { hi: 'Battery', mr: 'बॅटरी', en: 'Battery' },
    priceRange: '₹40–60/kg',
    minPrice: 40,
    maxPrice: 60,
    trendPercent: 3,
    trendDirection: 'down',
    audioText: {
      hi: 'बैटरी का आज का भाव चालीस से साठ रुपये प्रति किलो है, जो तीन प्रतिशत कम हुआ है।',
      mr: 'बॅटरीचा आजचा भाव चाळीस ते साठ रुपये प्रति किलो आहे, तीन टक्क्यांनी घसरला आहे.',
      en: 'Battery rate today is forty to sixty rupees per kilogram, down three percent.',
    },
  },
  {
    key: 'cable',
    name: { hi: 'Cable', mr: 'केबल', en: 'Cable' },
    priceRange: '₹150–210/kg',
    minPrice: 150,
    maxPrice: 210,
    trendPercent: 2,
    trendDirection: 'up',
    audioText: {
      hi: 'केबल का आज का भाव एक सौ पचास से दो सौ दस रुपये प्रति किलो है, जो दो प्रतिशत बढ़ा है।',
      mr: 'केबलचा आजचा भाव दीडशे ते दोनशे दहा रुपये प्रति किलो आहे, दोन टक्के वाढला आहे.',
      en: 'Cable rate today is one hundred fifty to two hundred ten rupees per kilogram, up two percent.',
    },
  },
  {
    key: 'mix_plastic',
    name: { hi: 'Mix Plastic', mr: 'मिश्र प्लास्टिक', en: 'Mix Plastic' },
    priceRange: '₹15–25/kg',
    minPrice: 15,
    maxPrice: 25,
    trendPercent: 1,
    trendDirection: 'down',
    audioText: {
      hi: 'मिश्र प्लास्टिक का आज का भाव पंद्रह से पच्चीस रुपये प्रति किलो है, जो एक प्रतिशत गिरा है।',
      mr: 'मिश्र प्लास्टिकचा आजचा भाव पंधरा ते पंचवीस रुपये प्रति किलो आहे, एक टक्क्याने घसरला आहे.',
      en: 'Mix plastic rate today is fifteen to twenty-five rupees per kilogram, down one percent.',
    },
  },
];

export const MATCHED_RECYCLERS: MatchedRecycler[] = [
  {
    id: 'rec-01',
    name: {
      hi: 'ग्रीन रीसायकल',
      mr: 'ग्रीन रीसायकल',
      en: 'Green Recycle Pvt Ltd',
    },
    distanceKm: 1.2,
    offeredRatePerKg: 112,
    badge: {
      hi: 'अच्छा भाव',
      mr: 'चांगला भाव',
      en: 'Best Rate',
    },
    badgeType: 'good',
    address: {
      hi: 'सेक्टर 4, औद्योगिक क्षेत्र',
      mr: 'सेक्टर 4, औद्योगिक क्षेत्र',
      en: 'Sector 4, Industrial Area',
    },
    lat: 19.076,
    lng: 72.8777,
  },
  {
    id: 'rec-02',
    name: {
      hi: 'भारत ई-स्क्रेप',
      mr: 'भारत ई-स्क्रॅप',
      en: 'Bharat E-Scrap Solutions',
    },
    distanceKm: 2.8,
    offeredRatePerKg: 95,
    badge: {
      hi: 'औसत से कम',
      mr: 'सरासरीपेक्षा कमी',
      en: 'Below Avg',
    },
    badgeType: 'low',
    address: {
      hi: 'गेट 2, MIDC लॉजिस्टिक्स हब',
      mr: 'गेट 2, MIDC लॉजिस्टिक्स हब',
      en: 'Gate 2, MIDC Logistics Hub',
    },
    lat: 19.088,
    lng: 72.895,
  },
];

export const SAFETY_ADVICE_ITEMS: SafetyAdviceItem[] = [
  {
    id: 'safe-01',
    type: 'danger',
    title: {
      hi: 'बैटरी को आग में न जलाएं',
      mr: 'बॅटरी आगीत जाळू नका',
      en: 'Do not burn batteries in fire',
    },
    description: {
      hi: 'लिथियम और लेड बैटरी से जहरीली गैसें और विस्फोट का खतरा होता है। इन्हें अलग सुरक्षित बॉक्स में रखें।',
      mr: 'लिथियम आणि लेड बॅटरीमधून विषारी वायू आणि स्फोटाचा धोका असतो. त्या वेगळ्या सुरक्षित पेटीत ठेवा.',
      en: 'Lithium and lead batteries emit toxic fumes and risk explosions. Store them separately in cool dry crates.',
    },
    icon: 'ban',
  },
  {
    id: 'safe-02',
    type: 'warning',
    title: {
      hi: 'CRT तोड़ने से बचें',
      mr: 'CRT फोडणे टाळा',
      en: 'Avoid breaking CRT screens',
    },
    description: {
      hi: 'सीआरटी ग्लास में उच्च वैक्यूम और जहरीला फॉस्फोरस पाउडर होता है। कांच टूटने पर फेफड़ों को भारी नुकसान हो सकता है।',
      mr: 'सीआरटी काचेमध्ये उच्च व्हॅक्यूम आणि विषारी फॉस्फरस पावडर असते. काच फुटल्यास फुप्फुसांना गंभीर इजा होऊ शकते.',
      en: 'CRT tubes have high vacuum and toxic phosphor powder. Smashing releases hazardous dust damaging the lungs.',
    },
    icon: 'alert',
  },
];
