import 'classic_stories.dart';
import 'discover_models.dart';

class QuoteItem {
  /// Алдартай ном, хүний үг. Гадаад ишлэлийн орчуулга DREAMINK-ийнх.
  const QuoteItem({
    required this.id,
    required this.text,
    required String author,
    String source = '',
  }) : _author = author,
       _source = source,
       storyId = null;

  /// Апп дахь зохиолоос түүсэн ишлэл
  const QuoteItem.story({required this.id, required this.text, required String this.storyId})
    : _author = '',
      _source = '';

  final String id;
  final String text;
  final String? storyId;
  final String _author;
  final String _source;

  StoryItem? get story => switch (storyId) {
    final id? => classicStory(id)?.item,
    null => null,
  };

  String get author => story?.authorName ?? _author;

  /// Ямар зохиолд бичсэн. Мэдэгдэхгүй бол хоосон.
  String get source => story?.title ?? _source;

  String get by => source.isEmpty ? author : '$author · $source';
}

/// Өдөр бүр дараагийнх нь гарч, дуусмагц эхнээсээ эргэнэ.
QuoteItem quoteOf(DateTime day) {
  final number = DateTime.utc(day.year, day.month, day.day).difference(DateTime.utc(2026)).inDays;
  return dailyQuotes[number % dailyQuotes.length];
}

const dailyQuotes = <QuoteItem>[
  QuoteItem.story(
    id: 'mn-minii-nutag:1',
    storyId: 'mn-minii-nutag',
    text: 'Энэ бол миний төрсөн нутаг\nМонголын сайхан орон',
  ),
  QuoteItem(
    id: 'book:1',
    text: 'Зөвхөн зүрхээрээ л үнэнийг хардаг. Хамгийн чухал нь нүдэнд харагддаггүй.',
    author: 'Антуан де Сент-Экзюпери',
    source: 'Бяцхан ханхүү',
  ),
  QuoteItem(
    id: 'book:2',
    text: 'Хүнийг сөнөөж болно, гэхдээ ялж болохгүй.',
    author: 'Эрнест Хемингуэй',
    source: 'Өвгөн тэнгис хоёр',
  ),
  QuoteItem(
    id: 'book:3',
    text: 'Гар бичмэл шатдаггүй.',
    author: 'Михаил Булгаков',
    source: 'Мастер Маргарита хоёр',
  ),
  QuoteItem(
    id: 'book:4',
    text: 'Маргааш бол ямар ч алдаагүй шинэ өдөр гэж бодоход сайхан биш гэж үү?',
    author: 'Люси Мод Монтгомери',
    source: 'Ногоон дээвэрт байшингийн Энн',
  ),
  QuoteItem(
    id: 'book:5',
    text: 'Хүн оршихуйн нууц зөвхөн амьд явахад биш, юуны төлөө амьдрахад оршдог.',
    author: 'Фёдор Достоевский',
    source: 'Ах дүү Карамазовууд',
  ),
  QuoteItem(
    id: 'secret:1',
    text: 'Нэг нэгээр явбал ганц сум мэт хялбархан хугарна. Хамт, эвтэй байвал багласан сум мэт хэнд ч үл хугарна.',
    author: 'Монголын нууц товчоо',
    source: 'Алун гоогийн сургаал',
  ),
  QuoteItem(
    id: 'book:6',
    text: 'Мянган газрын аян нэг алхмаас эхэлдэг.',
    author: 'Лаоз',
    source: 'Дао дэ цзин',
  ),
  QuoteItem(
    id: 'book:7',
    text: 'Чи ямар нэг юмыг хүсвэл түүнд чинь хүрэхэд бүх орчлон ертөнц тусалдаг.',
    author: 'Пауло Коэльо',
    source: 'Алхимич',
  ),
  QuoteItem(
    id: 'book:8',
    text: 'Бүх жаргалтай гэр бүл адилхан, харин жаргалгүй гэр бүл бүр өөр өөрийнхөөрөө жаргалгүй.',
    author: 'Лев Толстой',
    source: 'Анна Каренина',
  ),
  QuoteItem(
    id: 'book:9',
    text: 'Бидний шийдэх ёстой цорын ганц зүйл бол бидэнд өгөгдсөн цагийг юунд зориулах вэ гэдэг.',
    author: 'Ж. Р. Р. Толкин',
    source: 'Бөгжний эзэн',
  ),
  QuoteItem(
    id: 'book:10',
    text: 'Өвлийн дунд би эцэст нь өөрийн дотор ялагдашгүй зун байдгийг мэдсэн.',
    author: 'Альбер Камю',
    source: 'Зун',
  ),
  QuoteItem.story(
    id: 'mn-yanag:1',
    storyId: 'mn-yanag',
    text: 'Үнэн сэтгэл гэгч\nЭнэхүү ертөнцөд ховор юм',
  ),
  QuoteItem(
    id: 'book:11',
    text: 'Бид бүгд шалбаагт хэвтэж байгаа ч зарим нь од харж байна.',
    author: 'Оскар Уайльд',
    source: 'Леди Уиндермерийн дэвүүр',
  ),
  QuoteItem(
    id: 'book:12',
    text: 'Хүний бүх мэргэн ухаан хоёр үгэнд багтана: хүлээж, найд.',
    author: 'Александр Дюма',
    source: 'Монте Кристо гүн',
  ),
  QuoteItem(
    id: 'book:13',
    text: 'Би шувуу биш, ямар ч тор намайг барьж чадахгүй. Би өөрийн гэсэн хүсэл зоригтой эрх чөлөөт хүн.',
    author: 'Шарлотта Бронте',
    source: 'Жейн Эйр',
  ),
  QuoteItem(
    id: 'book:14',
    text: 'Нарыг алдсандаа уйлбал одсыг ч бас алдана.',
    author: 'Рабиндранат Тагор',
    source: 'Нисэх шувууд',
  ),
  QuoteItem(
    id: 'book:15',
    text: 'Байх уу, эс байх уу, асуудал үүнд л байна.',
    author: 'Уильям Шекспир',
    source: 'Гамлет',
  ),
  QuoteItem.story(
    id: 'mn-ulemjiin-chanar:1',
    storyId: 'mn-ulemjiin-chanar',
    text: 'Хөлгүй жаргалангийн далайд\nХөвж хамт жаргая',
  ),
  QuoteItem(
    id: 'book:16',
    text: 'Бидний жинхэнэ хэн болохыг чадвар маань биш, сонголт маань харуулдаг.',
    author: 'Ж. К. Роулинг',
    source: 'Харри Поттер ба Нууц өрөө',
  ),
  QuoteItem(
    id: 'book:17',
    text: 'Ном бол бидний доторх хөлдүү тэнгисийг цавчих сүх байх ёстой.',
    author: 'Франц Кафка',
    source: 'Оскар Поллакт бичсэн захидал, 1904',
  ),
  QuoteItem(
    id: 'book:18',
    text: 'Энгийн байдал, сайн сайхан, үнэн байхгүй газар агуу зүйл гэж байдаггүй.',
    author: 'Лев Толстой',
    source: 'Дайн ба энх',
  ),
  QuoteItem(
    id: 'book:19',
    text: 'Амьдрах учир шалтгаантай хүн бараг ямар ч байдлыг давж чаддаг.',
    author: 'Фридрих Ницше',
    source: 'Шүтээнүүдийн бүрэнхий',
  ),
  QuoteItem(
    id: 'book:20',
    text:
        'Нөгөө хүнийхээ өнцгөөс юмсыг харж үзэх хүртлээ чи түүнийг хэзээ ч жинхнээс нь ойлгохгүй.',
    author: 'Харпер Ли',
    source: 'Шоологч шувууг алах нь',
  ),
  QuoteItem.story(
    id: 'mn-als-gazar:1',
    storyId: 'mn-als-gazar',
    text: 'Хээрийн галуу нисэн үл хүрэх газраас\nХүний хүү тэгж эрдэнэ өвөртөлж харина.',
  ),
  QuoteItem(
    id: 'book:21',
    text: 'Зориг гэдэг айдасгүй байхыг биш, айдсыг ялан дийлэхийг хэлдэг юм билээ.',
    author: 'Нельсон Мандела',
    source: 'Эрх чөлөөнд хүрэх урт зам',
  ),
  QuoteItem(
    id: 'book:22',
    text: 'Гоо сайхан дэлхийг аварна.',
    author: 'Фёдор Достоевский',
    source: 'Тэнэг',
  ),
  QuoteItem(
    id: 'book:23',
    text: 'Ажил бол нүдэнд харагдах болсон хайр юм.',
    author: 'Халил Жибран',
    source: 'Зөнч',
  ),
  QuoteItem(
    id: 'book:24',
    text: 'Эрх чөлөө бол тэнгэрээс хүнд хайрласан хамгийн үнэт бэлгийн нэг.',
    author: 'Мигель де Сервантес',
    source: 'Дон Кихот',
  ),
  QuoteItem(
    id: 'book:25',
    text: 'Ертөнц хүн бүрийг хугалдаг, дараа нь олон хүн хугарсан газраараа илүү бат болдог.',
    author: 'Эрнест Хемингуэй',
    source: 'Зэвсэг минь, баяртай',
  ),
  QuoteItem(
    id: 'secret:2',
    text: 'Сүүдрээс өөр нөхөргүй, сүүлнээс өөр ташуургүй.',
    author: 'Монголын нууц товчоо',
    source: 'Оэлүн эхийн үг',
  ),
  QuoteItem(
    id: 'book:26',
    text: 'Бусдыг мэдэх нь ухаан, өөрийгөө мэдэх нь гэгээрэл.',
    author: 'Лаоз',
    source: 'Дао дэ цзин',
  ),
  QuoteItem(
    id: 'book:27',
    text: 'Ирээдүйг бүтээхэд мөрөөдөл шиг зүйл үгүй.',
    author: 'Виктор Гюго',
    source: 'Хаягдмал хүмүүс',
  ),
  QuoteItem(
    id: 'book:28',
    text: 'Чи гаршуулсан бүхнийхээ өмнө үүрд хариуцлагатай.',
    author: 'Антуан де Сент-Экзюпери',
    source: 'Бяцхан ханхүү',
  ),
  QuoteItem(
    id: 'book:29',
    text: 'Хүний бүх зүйл сайхан байх ёстой: царай ч, хувцас ч, сэтгэл ч, бодол ч.',
    author: 'Антон Чехов',
    source: 'Ваня авга',
  ),
  QuoteItem(
    id: 'book:30',
    text: 'Бид бодит байдлаасаа илүү төсөөлөлдөө зовдог.',
    author: 'Сенека',
    source: 'Луцилийд бичсэн захидлууд',
  ),
  QuoteItem.story(
    id: 'mn-chiglersen-setgel:1',
    storyId: 'mn-chiglersen-setgel',
    text: 'Эгшиг аялгууг мэдэх нөхөр үед юутай чухаг',
  ),
  QuoteItem(
    id: 'book:31',
    text: 'Би өчигдөр рүү буцах аргагүй, учир нь тэр үед би өөр хүн байсан.',
    author: 'Льюис Кэрролл',
    source: 'Алис гайхамшгийн оронд',
  ),
  QuoteItem(
    id: 'book:32',
    text: 'Юуг ч үл харгалзан хүмүүс угаасаа сайн сэтгэлтэй гэдэгт би итгэсээр байна.',
    author: 'Анна Франк',
    source: 'Өдрийн тэмдэглэл',
  ),
  QuoteItem(
    id: 'book:33',
    text: 'Аливаа онол саарал, харин амьдралын алтан мод мөнх ногоон.',
    author: 'Иоганн Вольфганг Гёте',
    source: 'Фауст',
  ),
  QuoteItem(
    id: 'book:34',
    text: 'Бүх амьтан тэгш эрхтэй. Гэхдээ зарим амьтан бусдаасаа илүү тэгш эрхтэй.',
    author: 'Жорж Оруэлл',
    source: 'Амьтны ферм',
  ),
  QuoteItem(
    id: 'book:35',
    text: 'Зүрхэнд оюун ухааны мэддэггүй өөрийн гэсэн учир шалтгаан бий.',
    author: 'Блез Паскаль',
    source: 'Бодрол',
  ),
  QuoteItem.story(
    id: 'mn-minii-nutag:2',
    storyId: 'mn-minii-nutag',
    text: 'Монгол гэдэг нэг нэр ертөнцийн чихнээ дурсгалтай\nМонголын төлөө гэдэг санаа бидний зүрхэд холбоотой',
  ),
  QuoteItem(
    id: 'book:36',
    text: 'Зөвхөн амьдрах нь хангалтгүй. Нар, эрх чөлөө, бяцхан цэцэг хэрэгтэй.',
    author: 'Х. К. Андерсен',
    source: 'Эрвээхэй',
  ),
  QuoteItem(
    id: 'book:37',
    text: 'Би бусдаас хол харсан бол энэ нь аваргуудын мөрөн дээр зогссоных.',
    author: 'Исаак Ньютон',
    source: 'Роберт Хукт бичсэн захидал',
  ),
  QuoteItem(
    id: 'book:38',
    text: 'Энэ бол хамгийн сайхан цаг байсан, энэ бол хамгийн муухай цаг байсан.',
    author: 'Чарльз Диккенс',
    source: 'Хоёр хотын үлгэр',
  ),
  QuoteItem(
    id: 'book:39',
    text: 'Сэтгэл чинь бодлынхоо өнгөөр буддаг.',
    author: 'Марк Аврелий',
    source: 'Өөртөө бичсэн бодрол',
  ),
  QuoteItem(
    id: 'book:40',
    text:
        'Зүрхэнд чинь шийдэгдээгүй байгаа бүхэнд тэвчээртэй ханд, асуултуудыг нь хайрлахыг хичээ.',
    author: 'Райнер Мария Рильке',
    source: 'Залуу яруу найрагчид бичсэн захидлууд',
  ),
  QuoteItem(
    id: 'secret:3',
    text: 'Эрийн зовлон нэгэн буй.',
    author: 'Монголын нууц товчоо',
    source: 'Боорчийн үг',
  ),
  QuoteItem(
    id: 'book:41',
    text: 'Өөрийн хүсдэггүй зүйлийг бусдад бүү хий.',
    author: 'Күнз',
    source: 'Лүнь юй',
  ),
  QuoteItem(
    id: 'book:42',
    text: 'Би түүний бардам занг амархан уучлах байсан, хэрэв тэр минийхийг гомдоогоогүй бол.',
    author: 'Жейн Остин',
    source: 'Бардам зан ба өрөөсгөл үзэл',
  ),
  QuoteItem(
    id: 'book:43',
    text: 'Өөртөө итгэ: тэр төмөр чавхдаст зүрх бүхэн хариу цохилдог.',
    author: 'Ральф Уолдо Эмерсон',
    source: 'Өөртөө найдах нь',
  ),
  QuoteItem(
    id: 'book:44',
    text: 'Төсөөлөл мэдлэгээс чухал.',
    author: 'Альберт Эйнштейн',
    source: 'The Saturday Evening Post сэтгүүлийн ярилцлага, 1929',
  ),
  QuoteItem(
    id: 'book:45',
    text: 'Бид зүүд бүтдэг тэр л зүйлээр бүтсэн.',
    author: 'Уильям Шекспир',
    source: 'Шуурга',
  ),
  QuoteItem(
    id: 'book:46',
    text: 'Хүн мөрөөдлийнхөө зүг итгэлтэй алхаж, төсөөлсөн амьдралаараа амьдрахыг хичээвэл санаанд оромгүй амжилтад хүрнэ.',
    author: 'Хенри Дэвид Торо',
    source: 'Уолден',
  ),
  QuoteItem(
    id: 'book:47',
    text: 'Шинжлэн бодоогүй амьдрал амьдрах үнэ цэнгүй.',
    author: 'Сократ',
    source: 'Платон, Сократын өмгөөлөл',
  ),
  QuoteItem(
    id: 'book:48',
    text: 'Миний оюун ухааны эрх чөлөөг түгжиж чадах хаалга ч, цоож ч, түгжээ ч үгүй.',
    author: 'Виржиниа Вулф',
    source: 'Өөрийн гэсэн өрөө',
  ),
  QuoteItem(
    id: 'book:49',
    text: 'Хүн бол байгалийн хамгийн сул дорой зэгс, гэхдээ сэтгэдэг зэгс юм.',
    author: 'Блез Паскаль',
    source: 'Бодрол',
  ),
  QuoteItem(
    id: 'book:50',
    text: 'Аль нэг газрын шударга бус явдал хаа сайгүй шударга ёсонд заналхийлдэг.',
    author: 'Мартин Лютер Кинг',
    source: 'Бирмингемийн шоронгоос бичсэн захидал',
  ),
  QuoteItem(
    id: 'book:51',
    text: 'Би сэтгэж байна, тэгэхээр би оршин байна.',
    author: 'Рене Декарт',
    source: 'Аргын тухай үг',
  ),
  QuoteItem(
    id: 'book:52',
    text: 'Нар болон бусад одсыг хөдөлгөдөг хайр.',
    author: 'Данте Алигьери',
    source: 'Тэнгэрлэг инээдэм',
  ),
];
