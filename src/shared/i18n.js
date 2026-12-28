// Languages for both the farmer site and the ERP. Each app keeps its own screen text
// (src/farmer/i18n.js, src/erp/i18n.js); this file holds what they share: the language list, dates,
// common data values (categories, units, places, standard machine names) and backend messages.
//
// The database always keeps the original text. Values are translated only when shown, and anything
// not listed here, such as a machine name typed by staff, is shown exactly as it was typed.
export const LANGS = [['en', 'English'], ['hi', 'हिंदी'], ['pa', 'ਪੰਜਾਬੀ']];
const isLang = (l) => LANGS.some(([k]) => k === l);

/** The saved choice, else the phone or browser language, else English. */
export function pickLang(saved) {
  if (isLang(saved)) return saved;
  const list = typeof navigator === 'undefined' ? [] : navigator.languages || [];
  return list.map((l) => l.slice(0, 2).toLowerCase()).find(isLang) || 'en';
}

export const fill = (s, vars = {}) => s.replace(/\{(\w+)\}/g, (m, k) => vars[k] ?? m);

/** Turn rows of [English, Hindi, Punjabi] into { English: { hi, pa } }. */
export const table = (rows) => Object.fromEntries(rows.map(([en, hi, pa]) => [en, { hi, pa }]));

// ---------------- Dates ----------------
// Written out here because Chrome and many phones ship without Punjabi date names.
export const MONTHS = {
  en: ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sept', 'Oct', 'Nov', 'Dec'],
  hi: ['जन.', 'फ़र.', 'मार्च', 'अप्रैल', 'मई', 'जून', 'जुलाई', 'अग.', 'सित.', 'अक्टू.', 'नव.', 'दिस.'],
  pa: ['ਜਨ.', 'ਫ਼ਰ.', 'ਮਾਰਚ', 'ਅਪ੍ਰੈਲ', 'ਮਈ', 'ਜੂਨ', 'ਜੁਲਾਈ', 'ਅਗ.', 'ਸਤੰ.', 'ਅਕਤੂ.', 'ਨਵੰ.', 'ਦਸੰ.'],
};
export const WEEKDAYS = {
  en: ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'],
  hi: ['रवि', 'सोम', 'मंगल', 'बुध', 'गुरु', 'शुक्र', 'शनि'],
  pa: ['ਐਤ', 'ਸੋਮ', 'ਮੰਗਲ', 'ਬੁੱਧ', 'ਵੀਰ', 'ਸ਼ੁੱਕਰ', 'ਸ਼ਨੀ'],
};
const WEEKDAYS_NARROW = {
  en: ['S', 'M', 'T', 'W', 'T', 'F', 'S'],
  hi: ['र', 'सो', 'मं', 'बु', 'गु', 'शु', 'श'],
  pa: ['ਐ', 'ਸੋ', 'ਮੰ', 'ਬੁੱ', 'ਵੀ', 'ਸ਼ੁੱ', 'ਸ਼'],
};
const local = (d) => new Date(d.slice(0, 10) + 'T00:00:00');
export const dateText = (d, lang) => `${local(d).getDate()} ${MONTHS[lang][local(d).getMonth()]}`;
export const weekday = (d, lang, narrow) => (narrow ? WEEKDAYS_NARROW : WEEKDAYS)[lang][local(d).getDay()];

// ---------------- Common data values ----------------
export const PLACES = table([
  // States and union territories
  ['Andhra Pradesh', 'आंध्र प्रदेश', 'ਆਂਧਰਾ ਪ੍ਰਦੇਸ਼'], ['Arunachal Pradesh', 'अरुणाचल प्रदेश', 'ਅਰੁਣਾਚਲ ਪ੍ਰਦੇਸ਼'],
  ['Assam', 'असम', 'ਅਸਾਮ'], ['Bihar', 'बिहार', 'ਬਿਹਾਰ'], ['Chhattisgarh', 'छत्तीसगढ़', 'ਛੱਤੀਸਗੜ੍ਹ'], ['Goa', 'गोवा', 'ਗੋਆ'],
  ['Gujarat', 'गुजरात', 'ਗੁਜਰਾਤ'], ['Haryana', 'हरियाणा', 'ਹਰਿਆਣਾ'], ['Himachal Pradesh', 'हिमाचल प्रदेश', 'ਹਿਮਾਚਲ ਪ੍ਰਦੇਸ਼'],
  ['Jharkhand', 'झारखंड', 'ਝਾਰਖੰਡ'], ['Karnataka', 'कर्नाटक', 'ਕਰਨਾਟਕ'], ['Kerala', 'केरल', 'ਕੇਰਲ'],
  ['Madhya Pradesh', 'मध्य प्रदेश', 'ਮੱਧ ਪ੍ਰਦੇਸ਼'], ['Maharashtra', 'महाराष्ट्र', 'ਮਹਾਰਾਸ਼ਟਰ'], ['Manipur', 'मणिपुर', 'ਮਣੀਪੁਰ'],
  ['Meghalaya', 'मेघालय', 'ਮੇਘਾਲਿਆ'], ['Mizoram', 'मिज़ोरम', 'ਮਿਜ਼ੋਰਮ'], ['Nagaland', 'नागालैंड', 'ਨਾਗਾਲੈਂਡ'], ['Odisha', 'ओडिशा', 'ਓਡੀਸ਼ਾ'],
  ['Punjab', 'पंजाब', 'ਪੰਜਾਬ'], ['Rajasthan', 'राजस्थान', 'ਰਾਜਸਥਾਨ'], ['Sikkim', 'सिक्किम', 'ਸਿੱਕਮ'], ['Tamil Nadu', 'तमिलनाडु', 'ਤਾਮਿਲਨਾਡੂ'],
  ['Telangana', 'तेलंगाना', 'ਤੇਲੰਗਾਨਾ'], ['Tripura', 'त्रिपुरा', 'ਤ੍ਰਿਪੁਰਾ'], ['Uttar Pradesh', 'उत्तर प्रदेश', 'ਉੱਤਰ ਪ੍ਰਦੇਸ਼'],
  ['Uttarakhand', 'उत्तराखंड', 'ਉੱਤਰਾਖੰਡ'], ['West Bengal', 'पश्चिम बंगाल', 'ਪੱਛਮੀ ਬੰਗਾਲ'],
  ['Andaman and Nicobar Islands', 'अंडमान और निकोबार द्वीपसमूह', 'ਅੰਡੇਮਾਨ ਅਤੇ ਨਿਕੋਬਾਰ ਟਾਪੂ'], ['Chandigarh', 'चंडीगढ़', 'ਚੰਡੀਗੜ੍ਹ'],
  ['Dadra and Nagar Haveli and Daman and Diu', 'दादरा और नगर हवेली और दमन और दीव', 'ਦਾਦਰਾ ਅਤੇ ਨਗਰ ਹਵੇਲੀ ਅਤੇ ਦਮਨ ਅਤੇ ਦੀਵ'],
  ['Delhi', 'दिल्ली', 'ਦਿੱਲੀ'], ['Jammu and Kashmir', 'जम्मू और कश्मीर', 'ਜੰਮੂ ਅਤੇ ਕਸ਼ਮੀਰ'], ['Ladakh', 'लद्दाख', 'ਲੱਦਾਖ'],
  ['Lakshadweep', 'लक्षद्वीप', 'ਲਕਸ਼ਦੀਪ'], ['Puducherry', 'पुडुचेरी', 'ਪੁਡੂਚੇਰੀ'],
  // Punjab districts
  ['Ludhiana', 'लुधियाना', 'ਲੁਧਿਆਣਾ'], ['Amritsar', 'अमृतसर', 'ਅੰਮ੍ਰਿਤਸਰ'], ['Barnala', 'बरनाला', 'ਬਰਨਾਲਾ'], ['Bathinda', 'बठिंडा', 'ਬਠਿੰਡਾ'],
  ['Faridkot', 'फरीदकोट', 'ਫ਼ਰੀਦਕੋਟ'], ['Fatehgarh Sahib', 'फतेहगढ़ साहिब', 'ਫ਼ਤਹਿਗੜ੍ਹ ਸਾਹਿਬ'], ['Fazilka', 'फाजिल्का', 'ਫ਼ਾਜ਼ਿਲਕਾ'],
  ['Ferozepur', 'फिरोज़पुर', 'ਫ਼ਿਰੋਜ਼ਪੁਰ'], ['Gurdaspur', 'गुरदासपुर', 'ਗੁਰਦਾਸਪੁਰ'], ['Hoshiarpur', 'होशियारपुर', 'ਹੁਸ਼ਿਆਰਪੁਰ'],
  ['Jalandhar', 'जालंधर', 'ਜਲੰਧਰ'], ['Kapurthala', 'कपूरथला', 'ਕਪੂਰਥਲਾ'], ['Malerkotla', 'मलेरकोटला', 'ਮਲੇਰਕੋਟਲਾ'], ['Mansa', 'मानसा', 'ਮਾਨਸਾ'],
  ['Moga', 'मोगा', 'ਮੋਗਾ'], ['Mohali', 'मोहाली', 'ਮੋਹਾਲੀ'], ['Sahibzada Ajit Singh Nagar', 'साहिबज़ादा अजीत सिंह नगर', 'ਸਾਹਿਬਜ਼ਾਦਾ ਅਜੀਤ ਸਿੰਘ ਨਗਰ'],
  ['Sri Muktsar Sahib', 'श्री मुक्तसर साहिब', 'ਸ੍ਰੀ ਮੁਕਤਸਰ ਸਾਹਿਬ'], ['Muktsar', 'मुक्तसर', 'ਮੁਕਤਸਰ'], ['Pathankot', 'पठानकोट', 'ਪਠਾਨਕੋਟ'],
  ['Patiala', 'पटियाला', 'ਪਟਿਆਲਾ'], ['Rupnagar', 'रूपनगर', 'ਰੂਪਨਗਰ'], ['Ropar', 'रोपड़', 'ਰੋਪੜ'], ['Sangrur', 'संगरूर', 'ਸੰਗਰੂਰ'],
  ['Shaheed Bhagat Singh Nagar', 'शहीद भगत सिंह नगर', 'ਸ਼ਹੀਦ ਭਗਤ ਸਿੰਘ ਨਗਰ'], ['Tarn Taran', 'तरनतारन', 'ਤਰਨ ਤਾਰਨ'],
  // Other KVKs loaded so far
  ['Karnal', 'करनाल', 'ਕਰਨਾਲ'], ['Hisar', 'हिसार', 'ਹਿਸਾਰ'], ['Meerut', 'मेरठ', 'ਮੇਰਠ'], ['Varanasi', 'वाराणसी', 'ਵਾਰਾਣਸੀ'], ['Pune', 'पुणे', 'ਪੁਣੇ'],
  ['Baramati', 'बारामती', 'ਬਾਰਾਮਤੀ'], ['Nashik', 'नासिक', 'ਨਾਸਿਕ'], ['Bengaluru Rural', 'बेंगलुरु ग्रामीण', 'ਬੈਂਗਲੁਰੂ ਦਿਹਾਤੀ'], ['Coimbatore', 'कोयंबटूर', 'ਕੋਇੰਬਟੂਰ'],
]);

export const TERMS = table([
  // Machine and training categories
  ['Tractor', 'ट्रैक्टर', 'ਟਰੈਕਟਰ'], ['Tillage', 'जुताई', 'ਵਾਹੀ'], ['Sowing', 'बुवाई', 'ਬਿਜਾਈ'], ['Transplanting', 'रोपाई', 'ਲੁਆਈ'],
  ['Land preparation', 'खेत की तैयारी', 'ਖੇਤ ਦੀ ਤਿਆਰੀ'], ['Plant protection', 'पौध संरक्षण', 'ਪੌਦ ਸੁਰੱਖਿਆ'], ['Harvesting', 'कटाई', 'ਵਾਢੀ'],
  ['Livestock', 'पशुपालन', 'ਪਸ਼ੂ ਪਾਲਣ'], ['Irrigation', 'सिंचाई', 'ਸਿੰਚਾਈ'], ['Testing', 'जाँच', 'ਜਾਂਚ'], ['Other', 'अन्य', 'ਹੋਰ'],
  ['Agriculture', 'कृषि', 'ਖੇਤੀਬਾੜੀ'], ['Horticulture', 'बागवानी', 'ਬਾਗ਼ਬਾਨੀ'], ['Soil science', 'मृदा विज्ञान', 'ਮਿੱਟੀ ਵਿਗਿਆਨ'],
  ['Animal husbandry', 'पशुपालन', 'ਪਸ਼ੂ ਪਾਲਣ'], ['Fisheries', 'मछली पालन', 'ਮੱਛੀ ਪਾਲਣ'], ['Home science', 'गृह विज्ञान', 'ਗ੍ਰਹਿ ਵਿਗਿਆਨ'],
  ['Agricultural engineering', 'कृषि इंजीनियरिंग', 'ਖੇਤੀ ਇੰਜੀਨੀਅਰਿੰਗ'], ['Agri-business', 'कृषि व्यवसाय', 'ਖੇਤੀ ਕਾਰੋਬਾਰ'],
  // Units and ID documents
  ['kg', 'किलो', 'ਕਿਲੋ'], ['packet', 'पैकेट', 'ਪੈਕਟ'], ['litre', 'लीटर', 'ਲੀਟਰ'], ['bag', 'बोरी', 'ਬੋਰੀ'], ['quintal', 'क्विंटल', 'ਕੁਇੰਟਲ'],
  ['Aadhaar', 'आधार', 'ਆਧਾਰ'], ['Kisan Credit Card', 'किसान क्रेडिट कार्ड', 'ਕਿਸਾਨ ਕ੍ਰੈਡਿਟ ਕਾਰਡ'], ['Voter ID', 'वोटर आईडी', 'ਵੋਟਰ ਆਈਡੀ'], ['Land record', 'ज़मीन का रिकॉर्ड', 'ਜ਼ਮੀਨ ਦਾ ਰਿਕਾਰਡ'],
  // Who a training is for
  ['Farmers', 'किसान', 'ਕਿਸਾਨ'], ['Farm women', 'महिला किसान', 'ਕਿਸਾਨ ਬੀਬੀਆਂ'], ['Rural youth', 'ग्रामीण युवा', 'ਪੇਂਡੂ ਨੌਜਵਾਨ'],
  ['Farmers and rural youth', 'किसान और ग्रामीण युवा', 'ਕਿਸਾਨ ਅਤੇ ਪੇਂਡੂ ਨੌਜਵਾਨ'], ['Farmers, farm women', 'किसान, महिला किसान', 'ਕਿਸਾਨ, ਕਿਸਾਨ ਬੀਬੀਆਂ'],
  ['Students', 'विद्यार्थी', 'ਵਿਦਿਆਰਥੀ'], ['Students (Class 11 and above)', 'विद्यार्थी (कक्षा 11 और ऊपर)', 'ਵਿਦਿਆਰਥੀ (ਜਮਾਤ 11 ਅਤੇ ਉੱਪਰ)'],
  ['Extension workers', 'प्रसार कार्यकर्ता', 'ਪਸਾਰ ਕਾਮੇ'], ['Anyone interested', 'कोई भी इच्छुक व्यक्ति', 'ਕੋਈ ਵੀ ਚਾਹਵਾਨ ਵਿਅਕਤੀ'],
  ['KVK training hall', 'केवीके प्रशिक्षण हॉल', 'ਕੇਵੀਕੇ ਸਿਖਲਾਈ ਹਾਲ'],
  // Standard machines
  ['Tractor 45 HP', 'ट्रैक्टर 45 एचपी', 'ਟਰੈਕਟਰ 45 ਐਚਪੀ'], ['With driver on request. Diesel by farmer.', 'माँगने पर ड्राइवर के साथ। डीज़ल किसान का।', 'ਮੰਗਣ ਤੇ ਡਰਾਈਵਰ ਸਮੇਤ। ਡੀਜ਼ਲ ਕਿਸਾਨ ਦਾ।'],
  ['Rotavator 6 ft', 'रोटावेटर 6 फुट', 'ਰੋਟਾਵੇਟਰ 6 ਫੁੱਟ'], ['Tractor-mounted rotary tiller', 'ट्रैक्टर से चलने वाला रोटरी टिलर', 'ਟਰੈਕਟਰ ਨਾਲ ਚੱਲਣ ਵਾਲਾ ਰੋਟਰੀ ਟਿਲਰ'],
  ['Zero-till seed drill', 'ज़ीरो-टिल सीड ड्रिल', 'ਜ਼ੀਰੋ-ਟਿੱਲ ਸੀਡ ਡਰਿੱਲ'], ['9-row, for wheat after paddy', '9 कतार, धान के बाद गेहूँ के लिए', '9 ਕਤਾਰਾਂ, ਝੋਨੇ ਤੋਂ ਬਾਅਦ ਕਣਕ ਲਈ'],
  ['Happy Seeder', 'हैप्पी सीडर', 'ਹੈਪੀ ਸੀਡਰ'], ['Sows wheat into paddy stubble without burning', 'पराली जलाए बिना गेहूँ की बुवाई', 'ਪਰਾਲੀ ਸਾੜੇ ਬਿਨਾਂ ਕਣਕ ਦੀ ਬਿਜਾਈ'],
  ['Laser land leveller', 'लेज़र लैंड लेवलर', 'ਲੇਜ਼ਰ ਕਰਾਹਾ'], ['Saves 20-25% irrigation water', 'सिंचाई का 20-25% पानी बचाता है', 'ਸਿੰਚਾਈ ਦਾ 20-25% ਪਾਣੀ ਬਚਾਉਂਦਾ ਹੈ'],
  ['Power sprayer (battery)', 'पावर स्प्रेयर (बैटरी)', 'ਪਾਵਰ ਸਪਰੇਅਰ (ਬੈਟਰੀ)'], ['16 L knapsack, battery operated', '16 लीटर, पीठ पर टाँगने वाला, बैटरी से चलता है', '16 ਲੀਟਰ, ਪਿੱਠ ਤੇ ਟੰਗਣ ਵਾਲਾ, ਬੈਟਰੀ ਨਾਲ ਚੱਲਦਾ ਹੈ'],
  ['Paddy transplanter', 'धान रोपाई मशीन', 'ਝੋਨਾ ਲਾਉਣ ਵਾਲੀ ਮਸ਼ੀਨ'], ['8-row walk-behind', '8 कतार, पीछे चलकर चलाने वाली', '8 ਕਤਾਰਾਂ, ਪਿੱਛੇ ਤੁਰ ਕੇ ਚਲਾਉਣ ਵਾਲੀ'],
  ['Power tiller', 'पावर टिलर', 'ਪਾਵਰ ਟਿਲਰ'], ['12 HP, for small plots and orchards', '12 एचपी, छोटे खेतों और बागों के लिए', '12 ਐਚਪੀ, ਛੋਟੇ ਖੇਤਾਂ ਅਤੇ ਬਾਗ਼ਾਂ ਲਈ'],
  ['Chaff cutter', 'चारा काटने की मशीन', 'ਟੋਕਾ ਮਸ਼ੀਨ'], ['Electric, for green fodder', 'बिजली से चलने वाली, हरे चारे के लिए', 'ਬਿਜਲੀ ਨਾਲ ਚੱਲਣ ਵਾਲੀ, ਹਰੇ ਚਾਰੇ ਲਈ'],
  ['Soil testing kit', 'मिट्टी जाँच किट', 'ਮਿੱਟੀ ਪਰਖ ਕਿੱਟ'], ['Mini lab: pH, EC, N, P, K', 'मिनी लैब: pH, EC, N, P, K', 'ਮਿੰਨੀ ਲੈਬ: pH, EC, N, P, K'],
  // Standard inputs
  ['Cattle feed (KVK certified)', 'पशु आहार (केवीके प्रमाणित)', 'ਪਸ਼ੂ ਫੀਡ (ਕੇਵੀਕੇ ਪ੍ਰਮਾਣਿਤ)'], ['Area-specific mineral mixture', 'क्षेत्र-विशेष खनिज मिश्रण', 'ਇਲਾਕੇ ਅਨੁਸਾਰ ਧਾਤਾਂ ਦਾ ਚੂਰਾ'],
  ['Poultry layer feed', 'अंडे वाली मुर्गियों का दाना', 'ਆਂਡੇ ਵਾਲੀਆਂ ਮੁਰਗੀਆਂ ਦੀ ਫੀਡ'], ['Fish feed (floating)', 'मछली आहार (तैरने वाला)', 'ਮੱਛੀ ਫੀਡ (ਤੈਰਨ ਵਾਲੀ)'],
  ['Vermicompost', 'केंचुआ खाद', 'ਗੰਡੋਆ ਖਾਦ'], ['Biofertilizer: Azotobacter', 'जैव खाद: एज़ोटोबैक्टर', 'ਜੀਵਾਣੂ ਖਾਦ: ਅਜ਼ੋਟੋਬੈਕਟਰ'], ['Biofertilizer: PSB', 'जैव खाद: पीएसबी', 'ਜੀਵਾਣੂ ਖਾਦ: ਪੀਐਸਬੀ'],
  ['Micronutrient mix (Zn, B)', 'सूक्ष्म पोषक मिश्रण (Zn, B)', 'ਸੂਖਮ ਤੱਤ ਮਿਸ਼ਰਣ (Zn, B)'], ['Wheat PBW 826 (certified)', 'गेहूँ PBW 826 (प्रमाणित)', 'ਕਣਕ PBW 826 (ਪ੍ਰਮਾਣਿਤ)'], ['Mustard RH 725', 'सरसों RH 725', 'ਸਰ੍ਹੋਂ RH 725'],
  // Standard trainings
  ['Mushroom cultivation (button and oyster)', 'मशरूम की खेती (बटन और ढींगरी)', 'ਖੁੰਬਾਂ ਦੀ ਕਾਸ਼ਤ (ਬਟਨ ਅਤੇ ਢੀਂਗਰੀ)'],
  ['Hands-on training on compost making, spawning, casing and harvesting of button and oyster mushroom. Includes a visit to a working mushroom unit.', 'बटन और ढींगरी मशरूम के लिए कम्पोस्ट बनाने, बीजाई, केसिंग और तुड़ाई का व्यावहारिक प्रशिक्षण। चालू मशरूम इकाई का दौरा भी शामिल है।', 'ਬਟਨ ਅਤੇ ਢੀਂਗਰੀ ਖੁੰਬਾਂ ਲਈ ਕੰਪੋਸਟ ਬਣਾਉਣ, ਬਿਜਾਈ, ਕੇਸਿੰਗ ਅਤੇ ਤੁੜਾਈ ਦੀ ਹੱਥੀਂ ਸਿਖਲਾਈ। ਚੱਲ ਰਹੇ ਖੁੰਬ ਯੂਨਿਟ ਦਾ ਦੌਰਾ ਵੀ ਸ਼ਾਮਲ ਹੈ।'],
  ['Fruit and vegetable nursery raising', 'फल और सब्ज़ी की नर्सरी तैयार करना', 'ਫਲਾਂ ਅਤੇ ਸਬਜ਼ੀਆਂ ਦੀ ਪਨੀਰੀ ਤਿਆਰ ਕਰਨਾ'],
  ['Seedling production in pro-trays, grafting and budding of fruit plants, and running a small nursery as a business.', 'प्रो-ट्रे में पौध तैयार करना, फलदार पौधों की कलम और बडिंग, और छोटी नर्सरी को व्यवसाय के रूप में चलाना।', 'ਪ੍ਰੋ-ਟਰੇਆਂ ਵਿੱਚ ਪਨੀਰੀ ਤਿਆਰ ਕਰਨਾ, ਫਲਦਾਰ ਬੂਟਿਆਂ ਦੀ ਪਿਉਂਦ, ਅਤੇ ਛੋਟੀ ਨਰਸਰੀ ਨੂੰ ਕਾਰੋਬਾਰ ਵਜੋਂ ਚਲਾਉਣਾ।'],
  ['Integrated pest management in wheat and paddy', 'गेहूँ और धान में समेकित कीट प्रबंधन', 'ਕਣਕ ਅਤੇ ਝੋਨੇ ਵਿੱਚ ਸਰਬਪੱਖੀ ਕੀਟ ਪ੍ਰਬੰਧ'],
  ['Identifying major pests and diseases, safe and correct use of pesticides, bio-agents and pheromone traps.', 'मुख्य कीटों और रोगों की पहचान, कीटनाशकों, जैव कारकों और फेरोमोन ट्रैप का सुरक्षित और सही उपयोग।', 'ਮੁੱਖ ਕੀੜਿਆਂ ਅਤੇ ਬਿਮਾਰੀਆਂ ਦੀ ਪਛਾਣ, ਕੀਟਨਾਸ਼ਕਾਂ, ਮਿੱਤਰ ਜੀਵਾਂ ਅਤੇ ਫੇਰੋਮੋਨ ਟਰੈਪਾਂ ਦੀ ਸੁਰੱਖਿਅਤ ਅਤੇ ਸਹੀ ਵਰਤੋਂ।'],
  ['Scientific dairy farming', 'वैज्ञानिक डेयरी पालन', 'ਵਿਗਿਆਨਕ ਡੇਅਰੀ ਫਾਰਮਿੰਗ'],
  ['Breed selection, balanced feeding, clean milk production, common diseases and vaccination schedule, and dairy loans.', 'नस्ल का चुनाव, संतुलित आहार, स्वच्छ दूध उत्पादन, आम रोग और टीकाकरण का समय, और डेयरी ऋण।', 'ਨਸਲ ਦੀ ਚੋਣ, ਸੰਤੁਲਿਤ ਖੁਰਾਕ, ਸਾਫ਼ ਦੁੱਧ ਉਤਪਾਦਨ, ਆਮ ਬਿਮਾਰੀਆਂ ਅਤੇ ਟੀਕਾਕਰਨ ਦਾ ਸਮਾਂ, ਅਤੇ ਡੇਅਰੀ ਕਰਜ਼ੇ।'],
  ['Student agri-internship: crop production basics', 'विद्यार्थी कृषि इंटर्नशिप: फसल उत्पादन की मूल बातें', 'ਵਿਦਿਆਰਥੀ ਖੇਤੀ ਇੰਟਰਨਸ਼ਿਪ: ਫ਼ਸਲ ਉਤਪਾਦਨ ਦੀਆਂ ਮੁੱਢਲੀਆਂ ਗੱਲਾਂ'],
  ['Field-based programme for students: soil testing, seed treatment, sowing, irrigation scheduling and record keeping on the KVK farm.', 'विद्यार्थियों के लिए खेत पर कार्यक्रम: केवीके फार्म पर मिट्टी जाँच, बीज उपचार, बुवाई, सिंचाई का समय और रिकॉर्ड रखना।', 'ਵਿਦਿਆਰਥੀਆਂ ਲਈ ਖੇਤ ਵਿੱਚ ਪ੍ਰੋਗਰਾਮ: ਕੇਵੀਕੇ ਫਾਰਮ ਤੇ ਮਿੱਟੀ ਪਰਖ, ਬੀਜ ਸੋਧ, ਬਿਜਾਈ, ਸਿੰਚਾਈ ਦਾ ਸਮਾਂ ਅਤੇ ਰਿਕਾਰਡ ਰੱਖਣਾ।'],
  ['Filled application form (download below)', 'भरा हुआ आवेदन फॉर्म (नीचे से डाउनलोड करें)', 'ਭਰਿਆ ਹੋਇਆ ਅਰਜ਼ੀ ਫਾਰਮ (ਹੇਠਾਂ ਤੋਂ ਡਾਊਨਲੋਡ ਕਰੋ)'],
  ['Aadhaar card (original and one photocopy)', 'आधार कार्ड (मूल और एक फोटोकॉपी)', 'ਆਧਾਰ ਕਾਰਡ (ਅਸਲ ਅਤੇ ਇੱਕ ਫੋਟੋਕਾਪੀ)'],
  ['Two passport-size photographs', 'दो पासपोर्ट साइज़ फोटो', 'ਦੋ ਪਾਸਪੋਰਟ ਸਾਈਜ਼ ਫੋਟੋਆਂ'],
  ['Land record / Jamabandi copy, if you are a farmer', 'ज़मीन का रिकॉर्ड / जमाबंदी की कॉपी, यदि आप किसान हैं', 'ਜ਼ਮੀਨ ਦਾ ਰਿਕਾਰਡ / ਜਮ੍ਹਾਂਬੰਦੀ ਦੀ ਕਾਪੀ, ਜੇ ਤੁਸੀਂ ਕਿਸਾਨ ਹੋ'],
  ['School or college ID card, for students', 'स्कूल या कॉलेज का पहचान पत्र, विद्यार्थियों के लिए', 'ਸਕੂਲ ਜਾਂ ਕਾਲਜ ਦਾ ਪਛਾਣ ਪੱਤਰ, ਵਿਦਿਆਰਥੀਆਂ ਲਈ'],
  ['Download the application form below and print it (or collect a printed copy from the KVK office).', 'नीचे से आवेदन फॉर्म डाउनलोड करके प्रिंट करें (या केवीके कार्यालय से छपी कॉपी लें)।', 'ਹੇਠਾਂ ਤੋਂ ਅਰਜ਼ੀ ਫਾਰਮ ਡਾਊਨਲੋਡ ਕਰਕੇ ਪ੍ਰਿੰਟ ਕਰੋ (ਜਾਂ ਕੇਵੀਕੇ ਦਫ਼ਤਰ ਤੋਂ ਛਪੀ ਕਾਪੀ ਲਓ)।'],
  ['Fill in the form in capital letters and paste your photograph.', 'फॉर्म को बड़े अक्षरों में भरें और अपनी फोटो चिपकाएं।', 'ਫਾਰਮ ਵੱਡੇ ਅੱਖਰਾਂ ਵਿੱਚ ਭਰੋ ਅਤੇ ਆਪਣੀ ਫੋਟੋ ਚਿਪਕਾਓ।'],
  ['Visit the KVK office before the last date with the filled form and the documents listed here.', 'अंतिम तिथि से पहले भरा हुआ फॉर्म और यहाँ बताए दस्तावेज़ लेकर केवीके कार्यालय जाएं।', 'ਆਖਰੀ ਤਾਰੀਖ਼ ਤੋਂ ਪਹਿਲਾਂ ਭਰਿਆ ਫਾਰਮ ਅਤੇ ਇੱਥੇ ਦੱਸੇ ਦਸਤਾਵੇਜ਼ ਲੈ ਕੇ ਕੇਵੀਕੇ ਦਫ਼ਤਰ ਜਾਓ।'],
  ['KVK staff check your documents and register you. Seats are given first come, first served.', 'केवीके कर्मचारी दस्तावेज़ जाँचकर आपका पंजीकरण करेंगे। सीटें पहले आओ, पहले पाओ के आधार पर मिलती हैं।', 'ਕੇਵੀਕੇ ਸਟਾਫ਼ ਦਸਤਾਵੇਜ਼ ਜਾਂਚ ਕੇ ਤੁਹਾਡੀ ਰਜਿਸਟ੍ਰੇਸ਼ਨ ਕਰੇਗਾ। ਸੀਟਾਂ ਪਹਿਲਾਂ ਆਓ, ਪਹਿਲਾਂ ਪਾਓ ਦੇ ਆਧਾਰ ਤੇ ਮਿਲਦੀਆਂ ਹਨ।'],
  ['You will get a call or SMS confirming your seat before the training starts.', 'प्रशिक्षण शुरू होने से पहले सीट पक्की होने का कॉल या एसएमएस मिलेगा।', 'ਸਿਖਲਾਈ ਸ਼ੁਰੂ ਹੋਣ ਤੋਂ ਪਹਿਲਾਂ ਸੀਟ ਪੱਕੀ ਹੋਣ ਦਾ ਫ਼ੋਨ ਜਾਂ ਐਸਐਮਐਸ ਆਵੇਗਾ।'],
]);

const KVK = { hi: 'केवीके', pa: 'ਕੇਵੀਕੇ' };

/** Translate a value from the database, or return it unchanged if it is not a known one. */
export function term(text, lang) {
  if (!text || lang === 'en') return text;
  const known = TERMS[text]?.[lang] || PLACES[text]?.[lang];
  if (known) return known;
  const place = /^KVK (.+)$/.exec(text)?.[1]; // "KVK Ludhiana"
  return PLACES[place] ? `${KVK[lang]} ${PLACES[place][lang]}` : text;
}

// ---------------- Messages from the backend and Firebase ----------------
// Keys are the English messages in src/shared/backend.js. {x} matches the changing part.
export const MESSAGES = table([
  ['No internet connection. Please try again.', 'इंटरनेट नहीं है। फिर कोशिश करें।', 'ਇੰਟਰਨੈੱਟ ਨਹੀਂ ਹੈ। ਦੁਬਾਰਾ ਕੋਸ਼ਿਸ਼ ਕਰੋ।'],
  ['Too many attempts. Try again later.', 'बहुत ज़्यादा प्रयास। बाद में कोशिश करें।', 'ਬਹੁਤ ਵਾਰ ਕੋਸ਼ਿਸ਼ ਹੋ ਗਈ। ਬਾਅਦ ਵਿੱਚ ਕੋਸ਼ਿਸ਼ ਕਰੋ।'],
  ['Wrong email or password', 'ईमेल या पासवर्ड गलत है', 'ਈਮੇਲ ਜਾਂ ਪਾਸਵਰਡ ਗਲਤ ਹੈ'],
  ['Enter a valid email address', 'सही ईमेल डालें', 'ਸਹੀ ਈਮੇਲ ਭਰੋ'],
  ['Not found', 'नहीं मिला', 'ਨਹੀਂ ਮਿਲਿਆ'],
  ['Not allowed', 'अनुमति नहीं है', 'ਇਜਾਜ਼ਤ ਨਹੀਂ ਹੈ'],
  ['{field} must be a date like 2026-12-01', '{field}: सही तारीख डालें, जैसे 2026-12-01', '{field}: ਸਹੀ ਤਾਰੀਖ਼ ਭਰੋ, ਜਿਵੇਂ 2026-12-01'],
  ['{field} must be a whole number of at least {min}', '{field}: पूरी संख्या डालें, कम से कम {min}', '{field}: ਪੂਰੀ ਗਿਣਤੀ ਭਰੋ, ਘੱਟੋ-ਘੱਟ {min}'],
  ['{field} must be a number of at least {min}', '{field}: संख्या डालें, कम से कम {min}', '{field}: ਗਿਣਤੀ ਭਰੋ, ਘੱਟੋ-ਘੱਟ {min}'],
  ['You do not have permission to do that', 'आपको यह करने की अनुमति नहीं है', 'ਤੁਹਾਨੂੰ ਇਹ ਕਰਨ ਦੀ ਇਜਾਜ਼ਤ ਨਹੀਂ ਹੈ'],
  ['Please sign in', 'कृपया लॉगिन करें', 'ਕਿਰਪਾ ਕਰਕੇ ਲੌਗਇਨ ਕਰੋ'],
  ['This account is not an active KVK staff account', 'यह खाता सक्रिय केवीके कर्मचारी खाता नहीं है', 'ਇਹ ਖਾਤਾ ਚਾਲੂ ਕੇਵੀਕੇ ਸਟਾਫ਼ ਖਾਤਾ ਨਹੀਂ ਹੈ'],
  ['Only KVK managers can do this', 'यह केवल केवीके प्रबंधक कर सकते हैं', 'ਇਹ ਸਿਰਫ਼ ਕੇਵੀਕੇ ਮੈਨੇਜਰ ਕਰ ਸਕਦੇ ਹਨ'],
  ['Choose a KVK first', 'पहले केवीके चुनें', 'ਪਹਿਲਾਂ ਕੇਵੀਕੇ ਚੁਣੋ'],
  ['That belongs to another KVK', 'यह किसी दूसरे केवीके का है', 'ਇਹ ਕਿਸੇ ਹੋਰ ਕੇਵੀਕੇ ਦਾ ਹੈ'],
  ['Please sign in with your mobile number', 'कृपया अपने मोबाइल नंबर से लॉगिन करें', 'ਕਿਰਪਾ ਕਰਕੇ ਆਪਣੇ ਮੋਬਾਈਲ ਨੰਬਰ ਨਾਲ ਲੌਗਇਨ ਕਰੋ'],
  ['KVK not found', 'केवीके नहीं मिला', 'ਕੇਵੀਕੇ ਨਹੀਂ ਮਿਲਿਆ'],
  ['end must be on or after start', 'अंतिम तारीख शुरू की तारीख के बाद की हो', 'ਆਖਰੀ ਤਾਰੀਖ਼ ਸ਼ੁਰੂ ਦੀ ਤਾਰੀਖ਼ ਤੋਂ ਬਾਅਦ ਦੀ ਹੋਵੇ'],
  ['Pick a range of 62 days or fewer', '62 दिन या उससे कम चुनें', '62 ਦਿਨ ਜਾਂ ਘੱਟ ਚੁਣੋ'],
  ['Pick a range of up to 62 days', '62 दिन या उससे कम चुनें', '62 ਦਿਨ ਜਾਂ ਘੱਟ ਚੁਣੋ'],
  ['Please enter your name', 'कृपया अपना नाम भरें', 'ਕਿਰਪਾ ਕਰਕੇ ਆਪਣਾ ਨਾਂ ਭਰੋ'],
  ['Please enter your village', 'कृपया अपना गाँव भरें', 'ਕਿਰਪਾ ਕਰਕੇ ਆਪਣਾ ਪਿੰਡ ਭਰੋ'],
  ['Please choose your KVK', 'कृपया अपना केवीके चुनें', 'ਕਿਰਪਾ ਕਰਕੇ ਆਪਣਾ ਕੇਵੀਕੇ ਚੁਣੋ'],
  ['That KVK does not exist', 'यह केवीके मौजूद नहीं है', 'ਇਹ ਕੇਵੀਕੇ ਮੌਜੂਦ ਨਹੀਂ ਹੈ'],
  ['ID last 4 digits must be 4 numbers', 'पहचान पत्र के अंतिम 4 अंक डालें', 'ਪਛਾਣ ਪੱਤਰ ਦੇ ਆਖਰੀ 4 ਅੰਕ ਭਰੋ'],
  ['Land must be a number', 'ज़मीन संख्या में भरें', 'ਜ਼ਮੀਨ ਗਿਣਤੀ ਵਿੱਚ ਭਰੋ'],
  ['Your KVK needs to verify your account before you can book', 'बुकिंग से पहले केवीके द्वारा आपके खाते का सत्यापन ज़रूरी है', 'ਬੁਕਿੰਗ ਤੋਂ ਪਹਿਲਾਂ ਕੇਵੀਕੇ ਵੱਲੋਂ ਤੁਹਾਡੇ ਖਾਤੇ ਦੀ ਤਸਦੀਕ ਜ਼ਰੂਰੀ ਹੈ'],
  ['Quantity must be 1 or more', 'संख्या 1 या अधिक हो', 'ਗਿਣਤੀ 1 ਜਾਂ ਵੱਧ ਹੋਵੇ'],
  ['Start date cannot be in the past', 'शुरू की तारीख बीती हुई नहीं हो सकती', 'ਸ਼ੁਰੂ ਦੀ ਤਾਰੀਖ਼ ਲੰਘੀ ਹੋਈ ਨਹੀਂ ਹੋ ਸਕਦੀ'],
  ['End date must be on or after start date', 'अंतिम तारीख शुरू की तारीख के बाद की हो', 'ਆਖਰੀ ਤਾਰੀਖ਼ ਸ਼ੁਰੂ ਦੀ ਤਾਰੀਖ਼ ਤੋਂ ਬਾਅਦ ਦੀ ਹੋਵੇ'],
  ['Bookings open up to 90 days ahead', 'बुकिंग अगले 90 दिनों तक ही हो सकती है', 'ਬੁਕਿੰਗ ਅਗਲੇ 90 ਦਿਨਾਂ ਤੱਕ ਹੀ ਹੋ ਸਕਦੀ ਹੈ'],
  ['Choose a machine', 'यंत्र चुनें', 'ਮਸ਼ੀਨ ਚੁਣੋ'],
  ['You already have a booking for this item on these dates', 'इन तारीखों पर इस यंत्र की आपकी बुकिंग पहले से है', 'ਇਨ੍ਹਾਂ ਤਾਰੀਖ਼ਾਂ ਤੇ ਇਸ ਮਸ਼ੀਨ ਦੀ ਤੁਹਾਡੀ ਬੁਕਿੰਗ ਪਹਿਲਾਂ ਹੀ ਹੈ'],
  ['Equipment not found', 'यंत्र नहीं मिला', 'ਮਸ਼ੀਨ ਨਹੀਂ ਮਿਲੀ'],
  ['You can only book from your own KVK', 'आप केवल अपने केवीके से बुक कर सकते हैं', 'ਤੁਸੀਂ ਸਿਰਫ਼ ਆਪਣੇ ਕੇਵੀਕੇ ਤੋਂ ਬੁੱਕ ਕਰ ਸਕਦੇ ਹੋ'],
  ['{name} can be rented for at most {days} days', '{name} अधिकतम {days} दिन के लिए किराये पर मिल सकता है', '{name} ਵੱਧ ਤੋਂ ਵੱਧ {days} ਦਿਨਾਂ ਲਈ ਕਿਰਾਏ ਤੇ ਮਿਲ ਸਕਦਾ ਹੈ'],
  ['Not available on these dates', 'इन तारीखों पर उपलब्ध नहीं है', 'ਇਨ੍ਹਾਂ ਤਾਰੀਖ਼ਾਂ ਤੇ ਉਪਲਬਧ ਨਹੀਂ ਹੈ'],
  ['Only {n} available on these dates', 'इन तारीखों पर केवल {n} उपलब्ध हैं', 'ਇਨ੍ਹਾਂ ਤਾਰੀਖ਼ਾਂ ਤੇ ਸਿਰਫ਼ {n} ਉਪਲਬਧ ਹਨ'],
  ['Only {n} available on these dates; reject or ask the farmer to pick other dates', 'इन तारीखों पर केवल {n} उपलब्ध हैं; अस्वीकार करें या किसान से दूसरी तारीखें चुनने को कहें', 'ਇਨ੍ਹਾਂ ਤਾਰੀਖ਼ਾਂ ਤੇ ਸਿਰਫ਼ {n} ਉਪਲਬਧ ਹਨ; ਨਾਮਨਜ਼ੂਰ ਕਰੋ ਜਾਂ ਕਿਸਾਨ ਨੂੰ ਹੋਰ ਤਾਰੀਖ਼ਾਂ ਚੁਣਨ ਲਈ ਕਹੋ'],
  ['Booking not found', 'बुकिंग नहीं मिली', 'ਬੁਕਿੰਗ ਨਹੀਂ ਮਿਲੀ'],
  ['Approved bookings can only be cancelled by calling your KVK', 'स्वीकृत बुकिंग केवल केवीके को कॉल करके रद्द हो सकती है', 'ਮਨਜ਼ੂਰ ਬੁਕਿੰਗ ਸਿਰਫ਼ ਕੇਵੀਕੇ ਨੂੰ ਫ਼ੋਨ ਕਰਕੇ ਰੱਦ ਹੋ ਸਕਦੀ ਹੈ'],
  ['Only national admins can do this', 'यह केवल राष्ट्रीय एडमिन कर सकते हैं', 'ਇਹ ਸਿਰਫ਼ ਕੌਮੀ ਐਡਮਿਨ ਕਰ ਸਕਦੇ ਹਨ'],
  ['{field} is required', '{field} ज़रूरी है', '{field} ਜ਼ਰੂਰੀ ਹੈ'],
  ['Code may use letters, numbers and dashes only', 'कोड में केवल अंग्रेज़ी अक्षर, अंक और डैश हो सकते हैं', 'ਕੋਡ ਵਿੱਚ ਸਿਰਫ਼ ਅੰਗਰੇਜ਼ੀ ਅੱਖਰ, ਅੰਕ ਅਤੇ ਡੈਸ਼ ਹੋ ਸਕਦੇ ਹਨ'],
  ['A KVK with this code already exists', 'इस कोड का केवीके पहले से है', 'ਇਸ ਕੋਡ ਦਾ ਕੇਵੀਕੇ ਪਹਿਲਾਂ ਹੀ ਹੈ'],
  ['Nothing to update', 'बदलने के लिए कुछ नहीं है', 'ਬਦਲਣ ਲਈ ਕੁਝ ਨਹੀਂ ਹੈ'],
  ['Name, email and password are required', 'नाम, ईमेल और पासवर्ड ज़रूरी हैं', 'ਨਾਂ, ਈਮੇਲ ਅਤੇ ਪਾਸਵਰਡ ਜ਼ਰੂਰੀ ਹਨ'],
  ['Password must be at least 8 characters', 'पासवर्ड कम से कम 8 अक्षर का हो', 'ਪਾਸਵਰਡ ਘੱਟੋ-ਘੱਟ 8 ਅੱਖਰਾਂ ਦਾ ਹੋਵੇ'],
  ['Role must be admin, manager or staff', 'सही भूमिका चुनें', 'ਸਹੀ ਭੂਮਿਕਾ ਚੁਣੋ'],
  ['Only national admins can create managers or admins', 'प्रबंधक या एडमिन केवल राष्ट्रीय एडमिन बना सकते हैं', 'ਮੈਨੇਜਰ ਜਾਂ ਐਡਮਿਨ ਸਿਰਫ਼ ਕੌਮੀ ਐਡਮਿਨ ਬਣਾ ਸਕਦੇ ਹਨ'],
  ['This email is already in use', 'यह ईमेल पहले से उपयोग में है', 'ਇਹ ਈਮੇਲ ਪਹਿਲਾਂ ਹੀ ਵਰਤੋਂ ਵਿੱਚ ਹੈ'],
  ['You cannot deactivate yourself', 'आप अपना खाता बंद नहीं कर सकते', 'ਤੁਸੀਂ ਆਪਣਾ ਖਾਤਾ ਬੰਦ ਨਹੀਂ ਕਰ ਸਕਦੇ'],
  ['Name and category are required', 'नाम और श्रेणी ज़रूरी हैं', 'ਨਾਂ ਅਤੇ ਸ਼੍ਰੇਣੀ ਜ਼ਰੂਰੀ ਹਨ'],
  ['{n} units are already booked on some upcoming day; quantity cannot go below that', 'आने वाले किसी दिन {n} यूनिट पहले से बुक हैं; संख्या इससे कम नहीं हो सकती', 'ਆਉਣ ਵਾਲੇ ਕਿਸੇ ਦਿਨ {n} ਯੂਨਿਟ ਪਹਿਲਾਂ ਹੀ ਬੁੱਕ ਹਨ; ਗਿਣਤੀ ਇਸ ਤੋਂ ਘੱਟ ਨਹੀਂ ਹੋ ਸਕਦੀ'],
  ['Name and type are required', 'नाम और प्रकार ज़रूरी हैं', 'ਨਾਂ ਅਤੇ ਕਿਸਮ ਜ਼ਰੂਰੀ ਹਨ'],
  ['Type must be feed, fertilizer, seed or other', 'सही प्रकार चुनें', 'ਸਹੀ ਕਿਸਮ ਚੁਣੋ'],
  ['Enter a quantity', 'मात्रा भरें', 'ਮਾਤਰਾ ਭਰੋ'],
  ['Choose a reason', 'कारण चुनें', 'ਕਾਰਨ ਚੁਣੋ'],
  ['Only {n} {unit} in stock', 'स्टॉक में केवल {n} {unit} है', 'ਸਟਾਕ ਵਿੱਚ ਸਿਰਫ਼ {n} {unit} ਹੈ'],
  ['Decision must be verified or rejected', 'सत्यापित या अस्वीकृत चुनें', 'ਤਸਦੀਕ ਜਾਂ ਨਾਮਨਜ਼ੂਰ ਚੁਣੋ'],
  ['Please give a reason so the farmer knows what to fix', 'कृपया कारण लिखें ताकि किसान को पता चले कि क्या ठीक करना है', 'ਕਿਰਪਾ ਕਰਕੇ ਕਾਰਨ ਲਿਖੋ ਤਾਂ ਜੋ ਕਿਸਾਨ ਨੂੰ ਪਤਾ ਲੱਗੇ ਕਿ ਕੀ ਠੀਕ ਕਰਨਾ ਹੈ'],
  ['Booking is {from}; cannot change it to {to}', 'इस बुकिंग की स्थिति बदल चुकी है, इसलिए यह बदलाव नहीं हो सकता। पेज दोबारा खोलें।', 'ਇਸ ਬੁਕਿੰਗ ਦੀ ਸਥਿਤੀ ਬਦਲ ਚੁੱਕੀ ਹੈ, ਇਸ ਲਈ ਇਹ ਬਦਲਾਅ ਨਹੀਂ ਹੋ ਸਕਦਾ। ਪੇਜ ਦੁਬਾਰਾ ਖੋਲ੍ਹੋ।'],
  ['Farmer is not verified', 'किसान सत्यापित नहीं है', 'ਕਿਸਾਨ ਤਸਦੀਕਸ਼ੁਦਾ ਨਹੀਂ ਹੈ'],
  ['Please give a reason for the farmer', 'कृपया किसान के लिए कारण लिखें', 'ਕਿਰਪਾ ਕਰਕੇ ਕਿਸਾਨ ਲਈ ਕਾਰਨ ਲਿਖੋ'],
  ['Condition must be good, minor_damage or damaged', 'सही हालत चुनें', 'ਸਹੀ ਹਾਲਤ ਚੁਣੋ'],
  ['Training not found', 'प्रशिक्षण नहीं मिला', 'ਸਿਖਲਾਈ ਨਹੀਂ ਮਿਲੀ'],
  ['No form uploaded for this training', 'इस प्रशिक्षण का फॉर्म अपलोड नहीं हुआ है', 'ਇਸ ਸਿਖਲਾਈ ਦਾ ਫਾਰਮ ਅੱਪਲੋਡ ਨਹੀਂ ਹੋਇਆ'],
  ['Please enter a training title', 'कृपया प्रशिक्षण का नाम भरें', 'ਕਿਰਪਾ ਕਰਕੇ ਸਿਖਲਾਈ ਦਾ ਨਾਂ ਭਰੋ'],
  ['Choose a category', 'श्रेणी चुनें', 'ਸ਼੍ਰੇਣੀ ਚੁਣੋ'],
  ['End date must be on or after the start date', 'अंतिम तारीख शुरू की तारीख के बाद की हो', 'ਆਖਰੀ ਤਾਰੀਖ਼ ਸ਼ੁਰੂ ਦੀ ਤਾਰੀਖ਼ ਤੋਂ ਬਾਅਦ ਦੀ ਹੋਵੇ'],
  ['Last date to apply must be before the training ends', 'आवेदन की अंतिम तिथि प्रशिक्षण खत्म होने से पहले की हो', 'ਅਰਜ਼ੀ ਦੀ ਆਖਰੀ ਤਾਰੀਖ਼ ਸਿਖਲਾਈ ਖ਼ਤਮ ਹੋਣ ਤੋਂ ਪਹਿਲਾਂ ਦੀ ਹੋਵੇ'],
  ['The form file could not be read', 'फॉर्म की फाइल पढ़ी नहीं जा सकी', 'ਫਾਰਮ ਦੀ ਫਾਈਲ ਪੜ੍ਹੀ ਨਹੀਂ ਜਾ ਸਕੀ'],
  ['Upload the form as PDF, Word (DOC/DOCX) or an image (JPG/PNG)', 'फॉर्म PDF, Word (DOC/DOCX) या फोटो (JPG/PNG) में अपलोड करें', 'ਫਾਰਮ PDF, Word (DOC/DOCX) ਜਾਂ ਫੋਟੋ (JPG/PNG) ਵਿੱਚ ਅੱਪਲੋਡ ਕਰੋ'],
  ['The form must be {max} KB or smaller (this one is {size} KB). Compress the PDF, or paste a link instead.', 'फॉर्म {max} KB या उससे छोटा हो (यह {size} KB का है)। PDF को छोटा करें, या उसकी जगह लिंक डालें।', 'ਫਾਰਮ {max} KB ਜਾਂ ਛੋਟਾ ਹੋਵੇ (ਇਹ {size} KB ਦਾ ਹੈ)। PDF ਨੂੰ ਛੋਟਾ ਕਰੋ, ਜਾਂ ਇਸਦੀ ਥਾਂ ਲਿੰਕ ਪਾਓ।'],
  ['The form link must start with https://', 'फॉर्म का लिंक https:// से शुरू हो', 'ਫਾਰਮ ਦਾ ਲਿੰਕ https:// ਨਾਲ ਸ਼ੁਰੂ ਹੋਵੇ'],
  ['Only a KVK manager can change a published training', 'प्रकाशित प्रशिक्षण केवल केवीके प्रबंधक बदल सकते हैं', 'ਪ੍ਰਕਾਸ਼ਿਤ ਸਿਖਲਾਈ ਸਿਰਫ਼ ਕੇਵੀਕੇ ਮੈਨੇਜਰ ਬਦਲ ਸਕਦੇ ਹਨ'],
  ['Only a KVK manager can delete a published training', 'प्रकाशित प्रशिक्षण केवल केवीके प्रबंधक हटा सकते हैं', 'ਪ੍ਰਕਾਸ਼ਿਤ ਸਿਖਲਾਈ ਸਿਰਫ਼ ਕੇਵੀਕੇ ਮੈਨੇਜਰ ਹਟਾ ਸਕਦੇ ਹਨ'],
  ['This training is already published', 'यह प्रशिक्षण पहले से प्रकाशित है', 'ਇਹ ਸਿਖਲਾਈ ਪਹਿਲਾਂ ਹੀ ਪ੍ਰਕਾਸ਼ਿਤ ਹੈ'],
  ['Only proposals waiting for approval can be sent back', 'केवल स्वीकृति की प्रतीक्षा वाले प्रस्ताव वापस भेजे जा सकते हैं', 'ਸਿਰਫ਼ ਮਨਜ਼ੂਰੀ ਦੀ ਉਡੀਕ ਵਾਲੇ ਪ੍ਰਸਤਾਵ ਵਾਪਸ ਭੇਜੇ ਜਾ ਸਕਦੇ ਹਨ'],
  ['Please say what needs to change, so the staff member can fix it', 'कृपया लिखें कि क्या बदलना है, ताकि कर्मचारी उसे ठीक कर सके', 'ਕਿਰਪਾ ਕਰਕੇ ਲਿਖੋ ਕਿ ਕੀ ਬਦਲਣਾ ਹੈ, ਤਾਂ ਜੋ ਸਟਾਫ਼ ਉਸਨੂੰ ਠੀਕ ਕਰ ਸਕੇ'],
  ['Sign in with email to set up the admin account', 'एडमिन खाता बनाने के लिए ईमेल से लॉगिन करें', 'ਐਡਮਿਨ ਖਾਤਾ ਬਣਾਉਣ ਲਈ ਈਮੇਲ ਨਾਲ ਲੌਗਇਨ ਕਰੋ'],
  ['Setup has already been completed', 'सेटअप पहले ही पूरा हो चुका है', 'ਸੈੱਟਅੱਪ ਪਹਿਲਾਂ ਹੀ ਪੂਰਾ ਹੋ ਚੁੱਕਾ ਹੈ'],
]);

// Field names that appear inside the messages above
export const FIELDS = table([
  ['Start date', 'शुरू की तारीख', 'ਸ਼ੁਰੂ ਦੀ ਤਾਰੀਖ਼'], ['End date', 'अंतिम तारीख', 'ਆਖਰੀ ਤਾਰੀਖ਼'], ['start', 'शुरू की तारीख', 'ਸ਼ੁਰੂ ਦੀ ਤਾਰੀਖ਼'], ['end', 'अंतिम तारीख', 'ਆਖਰੀ ਤਾਰੀਖ਼'],
  ['start_date', 'शुरू की तारीख', 'ਸ਼ੁਰੂ ਦੀ ਤਾਰੀਖ਼'], ['end_date', 'अंतिम तारीख', 'ਆਖਰੀ ਤਾਰੀਖ਼'],
  ['Last date to apply', 'आवेदन की अंतिम तिथि', 'ਅਰਜ਼ੀ ਦੀ ਆਖਰੀ ਤਾਰੀਖ਼'], ['Daily rate', 'प्रतिदिन किराया', 'ਰੋਜ਼ਾਨਾ ਕਿਰਾਇਆ'], ['Quantity', 'मात्रा', 'ਮਾਤਰਾ'],
  ['Max days', 'अधिकतम दिन', 'ਵੱਧ ਤੋਂ ਵੱਧ ਦਿਨ'], ['Price', 'दाम', 'ਕੀਮਤ'], ['Reorder level', 'दोबारा मंगाने का स्तर', 'ਦੁਬਾਰਾ ਮੰਗਵਾਉਣ ਦਾ ਪੱਧਰ'],
  ['Seats', 'सीटें', 'ਸੀਟਾਂ'], ['Fee', 'शुल्क', 'ਫੀਸ'], ['code', 'कोड', 'ਕੋਡ'], ['name', 'नाम', 'ਨਾਂ'], ['state', 'राज्य', 'ਰਾਜ'], ['district', 'ज़िला', 'ਜ਼ਿਲ੍ਹਾ'],
]);

// Firebase sign-in errors arrive as "Firebase: Error (auth/some-code)."
export const AUTH_CODES = {
  'network-request-failed': 'No internet connection. Please try again.',
  'too-many-requests': 'Too many attempts. Try again later.',
  'invalid-email': 'Enter a valid email address',
  'email-already-in-use': 'This email is already in use',
};

const PATTERNS = Object.keys(MESSAGES).filter((k) => k.includes('{')).map((key) => ({
  key,
  names: [...key.matchAll(/\{(\w+)\}/g)].map((m) => m[1]),
  re: new RegExp(`^${key.replace(/[.*+?^$()|[\]\\]/g, '\\$&').replace(/\{\w+\}/g, '(.+?)')}$`),
}));

/** Show a backend or Firebase error message in the chosen language. */
export function message(text, lang) {
  if (!text) return text;
  if (text === 'offline') text = 'No internet connection. Please try again.';
  text = AUTH_CODES[/\(auth\/([\w-]+)\)/.exec(text)?.[1]] || text;
  if (lang === 'en') return text;
  if (MESSAGES[text]) return MESSAGES[text][lang];
  for (const { key, names, re } of PATTERNS) {
    const m = re.exec(text);
    if (m) return fill(MESSAGES[key][lang], Object.fromEntries(names.map((n, i) => [n, FIELDS[m[i + 1]]?.[lang] || term(m[i + 1], lang)])));
  }
  return text;
}
