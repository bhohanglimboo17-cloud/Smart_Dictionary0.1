import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_tts/flutter_tts.dart';

void main() => runApp(const SmartDictionaryApp());

class Word {
  final Map<String, dynamic> data;
  Word(this.data);
  String get id => '${data['id'] ?? ''}';
  String get en => '${data['english_word'] ?? ''}';
  String get ne => '${data['nepali_word'] ?? ''}';
  String get lif => '${data['limbu_word'] ?? ''}';
  String get sirijanga => '${data['limbu_sirijanga'] ?? ''}';
  String get roman => '${data['limbu_roman'] ?? lif}';
  String get category => '${data['category'] ?? 'General'}';
  String meaning(String lang) => '${data[lang == 'ne' ? 'nepali_meaning' : lang == 'lif' ? 'limbu_meaning' : 'english_meaning'] ?? ''}';
  String term(String lang) => lang == 'ne' ? ne : lang == 'lif' ? lif : en;
}

class SmartDictionaryApp extends StatefulWidget {
  const SmartDictionaryApp({super.key});
  @override
  State<SmartDictionaryApp> createState() => _SmartDictionaryAppState();
}

class _SmartDictionaryAppState extends State<SmartDictionaryApp> {
  ThemeMode mode = ThemeMode.light;
  bool largeText = false;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Smart Dictionary',
    debugShowCheckedModeBanner: false,
    themeMode: mode,
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff2456a6)), useMaterial3: true, scaffoldBackgroundColor: const Color(0xfff6f8fc)),
    darkTheme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff83aaff), brightness: Brightness.dark), useMaterial3: true),
    builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(largeText ? 1.12 : 1.0)), child: child!),
    home: DictionaryShell(onTheme: (v) => setState(() => mode = v ? ThemeMode.dark : ThemeMode.light), dark: mode == ThemeMode.dark, onFont: (v) => setState(() => largeText = v), large: largeText),
  );
}

class DictionaryShell extends StatefulWidget {
  final ValueChanged<bool> onTheme, onFont;
  final bool dark, large;
  const DictionaryShell({super.key, required this.onTheme, required this.dark, required this.onFont, required this.large});
  @override
  State<DictionaryShell> createState() => _DictionaryShellState();
}

class _DictionaryShellState extends State<DictionaryShell> {
  List<Word> words = [];
  Set<String> favourites = {};
  int tab = 0;
  bool loading = true;
  String query = '';
  String source = 'en', target = 'ne';
  final search = TextEditingController();
  final tts = FlutterTts();
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final raw = await rootBundle.loadString('assets/data/dictionary.json');
    final list = (jsonDecode(raw) as List).cast<Map<String,dynamic>>();
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() { words = list.map(Word.new).toList(); favourites = (prefs.getStringList('favourites') ?? []).toSet(); loading = false; });
  }
  Future<void> _toggleFav(Word w) async {
    setState(() { favourites.contains(w.id) ? favourites.remove(w.id) : favourites.add(w.id); });
    final p = await SharedPreferences.getInstance(); await p.setStringList('favourites', favourites.toList());
  }
  Future<void> _speak(String text, String lang) async {
    try { await tts.setLanguage(lang == 'ne' ? 'ne-NP' : 'en-US'); await tts.speak(text); } catch (_) { _snack('Speech is not supported on this device.'); }
  }
  void _snack(String s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  List<Word> get filtered {
    final q = query.trim().toLowerCase();
    final list = words.where((w) {
      final fields = [w.en,w.ne,w.lif,w.sirijanga,w.roman,w.category].join(' ').toLowerCase();
      return q.isEmpty || fields.contains(q);
    }).toList();
    return list;
  }
  void _open(Word w) => Navigator.push(context, MaterialPageRoute(builder: (_) => WordDetail(word:w, favourite:favourites.contains(w.id), onFavourite:()=>_toggleFav(w), onSpeak:_speak)));
  @override
  void dispose(){ search.dispose(); tts.stop(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    if (loading) return const Scaffold(body: Center(child:CircularProgressIndicator()));
    final titles = ['Smart Dictionary','Dictionary','Favourites','Daily Vocabulary','Settings'];
    return Scaffold(
      appBar: AppBar(title: Text(titles[tab],style: const TextStyle(fontWeight:FontWeight.bold)), centerTitle:false, actions:[if(tab==0) IconButton(onPressed:()=>setState(()=>tab=1),icon:const Icon(Icons.search))]),
      body: IndexedStack(index:tab, children:[
        _home(), _dictionary(), _favourites(), _daily(), _settings()
      ]),
      bottomNavigationBar: NavigationBar(selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v), destinations: const [
        NavigationDestination(icon:Icon(Icons.home_outlined),selectedIcon:Icon(Icons.home),label:'Home'),
        NavigationDestination(icon:Icon(Icons.menu_book_outlined),selectedIcon:Icon(Icons.menu_book),label:'Search'),
        NavigationDestination(icon:Icon(Icons.bookmark_border),selectedIcon:Icon(Icons.bookmark),label:'Saved'),
        NavigationDestination(icon:Icon(Icons.today_outlined),selectedIcon:Icon(Icons.today),label:'Daily'),
        NavigationDestination(icon:Icon(Icons.settings_outlined),selectedIcon:Icon(Icons.settings),label:'Settings'),
      ]),
    );
  }
  Widget _home() => ListView(padding:const EdgeInsets.all(18),children:[
    Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(borderRadius:BorderRadius.circular(24),gradient:const LinearGradient(colors:[Color(0xff173b76),Color(0xff3978c9)])),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      ClipRRect(borderRadius:BorderRadius.circular(16),child:Image.asset('assets/images/limbu_heritage_banner_1795171043038.jpg',height:125,width:double.infinity,fit:BoxFit.cover)),
      const SizedBox(height:16),const Text('Words connect worlds.',style:TextStyle(color:Colors.white,fontSize:25,fontWeight:FontWeight.bold)),
      const SizedBox(height:6),const Text('Explore English, Nepali and Limbu languages.',style:TextStyle(color:Colors.white70)),
      const SizedBox(height:16),FilledButton.icon(onPressed:()=>setState(()=>tab=1),icon:const Icon(Icons.search),label:const Text('Explore dictionary'),style:FilledButton.styleFrom(backgroundColor:Colors.white,foregroundColor:const Color(0xff173b76))),
    ])),
    const SizedBox(height:20),Row(children:[Expanded(child:_stat('WORDS','${words.length}',Icons.auto_stories)),const SizedBox(width:10),Expanded(child:_stat('SAVED','${favourites.length}',Icons.bookmark))]),
    const SizedBox(height:22),const Text('Learn languages',style:TextStyle(fontSize:19,fontWeight:FontWeight.bold)),
    const SizedBox(height:12),_feature(Icons.translate,'English ↔ Nepali','Search meanings and translations',()=>setState(()=>tab=1)),
    _feature(Icons.language,'Limbu language','Sirijanga script and Roman form',()=>setState(()=>tab=1)),
    _feature(Icons.today,'Daily vocabulary','Build a small learning habit',()=>setState(()=>tab=3)),
    _feature(Icons.quiz_outlined,'Quick quiz','Test what you remember',_startQuiz),
    const SizedBox(height:20),const Text('About this dictionary',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
    const Text('An offline-first learning dictionary featuring English, Nepali and Limbu vocabulary, example sentences and cultural notes.',style:TextStyle(height:1.5)),
  ]);
  Widget _stat(String label,String value,IconData icon)=>Card(child:Padding(padding:const EdgeInsets.all(16),child:Row(children:[Icon(icon,color:Theme.of(context).colorScheme.primary),const SizedBox(width:10),Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(value,style:const TextStyle(fontSize:21,fontWeight:FontWeight.bold)),Text(label,style:const TextStyle(fontSize:11,letterSpacing:1))])])));
  Widget _feature(IconData i,String title,String sub,VoidCallback tap)=>Card(child:ListTile(onTap:tap,leading:CircleAvatar(child:Icon(i)),title:Text(title,style:const TextStyle(fontWeight:FontWeight.w600)),subtitle:Text(sub),trailing:const Icon(Icons.chevron_right)));
  Widget _dictionary()=>Column(children:[
    Padding(padding:const EdgeInsets.fromLTRB(16,12,16,6),child:TextField(controller:search,onChanged:(v)=>setState(()=>query=v),decoration:InputDecoration(hintText:'Search English, Nepali or Limbu...',prefixIcon:const Icon(Icons.search),suffixIcon:IconButton(onPressed:(){search.clear();setState(()=>query='');},icon:const Icon(Icons.close)),filled:true,border:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:BorderSide.none)))),
    Padding(padding:const EdgeInsets.symmetric(horizontal:16,vertical:6),child:Row(children:[Expanded(child:_langDrop(source,(v)=>setState(()=>source=v))),const Padding(padding:EdgeInsets.symmetric(horizontal:8),child:Icon(Icons.swap_horiz)),Expanded(child:_langDrop(target,(v)=>setState(()=>target=v)))])),
    Expanded(child:filtered.isEmpty?const Center(child:Text('No matching words found.')):ListView.builder(padding:const EdgeInsets.fromLTRB(12,4,12,12),itemCount:filtered.length,itemBuilder:(c,i)=>_wordTile(filtered[i]))),
  ]);
  Widget _langDrop(String value,ValueChanged<String> change)=>DropdownButtonFormField<String>(value:value,decoration:const InputDecoration(contentPadding:EdgeInsets.symmetric(horizontal:12,vertical:8),border:OutlineInputBorder()),items:const [DropdownMenuItem(value:'en',child:Text('English')),DropdownMenuItem(value:'ne',child:Text('नेपाली')),DropdownMenuItem(value:'lif',child:Text('Limbu'))],onChanged:(v){if(v!=null)change(v);});
  Widget _wordTile(Word w)=>Card(child:ListTile(onTap:()=>_open(w),title:Text(w.en,style:const TextStyle(fontWeight:FontWeight.bold)),subtitle:Text('${w.ne}   •   ${w.lif}  ${w.sirijanga}',maxLines:2),trailing:IconButton(icon:Icon(favourites.contains(w.id)?Icons.bookmark:Icons.bookmark_border),onPressed:()=>_toggleFav(w))));
  Widget _favourites()=>favourites.isEmpty?const Center(child:Text('No saved words yet.\nTap the bookmark on any word.',textAlign:TextAlign.center)):ListView(padding:const EdgeInsets.all(12),children:words.where((w)=>favourites.contains(w.id)).map(_wordTile).toList());
  Widget _daily(){final day=DateTime.now().difference(DateTime(2026,1,1)).inDays;final w=words[day.abs()%words.length];return ListView(padding:const EdgeInsets.all(18),children:[const Text('WORD OF THE DAY',style:TextStyle(letterSpacing:2,fontWeight:FontWeight.bold,color:Colors.blue)),const SizedBox(height:14),Card(child:Padding(padding:const EdgeInsets.all(22),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(w.en,style:const TextStyle(fontSize:30,fontWeight:FontWeight.bold)),Text('${w.ne}  •  ${w.lif} ${w.sirijanga}',style:const TextStyle(fontSize:20)),const Divider(height:28),Text(w.meaning('en')),const SizedBox(height:14),Text(w.meaning('ne')),const SizedBox(height:14),Text(w.meaning('lif')),const SizedBox(height:14),Text('Category: ${w.category}',style:const TextStyle(fontWeight:FontWeight.bold)),const SizedBox(height:16),FilledButton.icon(onPressed:()=>_open(w),icon:const Icon(Icons.menu_book),label:const Text('View word details'))]))),const SizedBox(height:20),_speakingPhrases(),const SizedBox(height:14),const Text('A little learning every day adds up to a lot of knowledge.',style:TextStyle(fontStyle:FontStyle.italic))]);}

  Widget _speakingPhrases() {
    final phrases = <Map<String, String>>[
      {'en':'What is your name?','ne':'तपाईंको नाम के हो?','lif':'ᤂᤧᤏᤧ ᤁᤧᤔᤡᤱ ᤌᤣ?','roman':'Khaney k ming thay bey?'},
      {'en':'My name is ___.','ne':'मेरो नाम ___ हो।','lif':'ᤀᤡᤱᤃᤠ ᤀᤠᤔᤡᤱ___ᤖᤥ','roman':'Ingga aa ming ____ ro'},
      {'en':'How are you?','ne':'तपाईंलाई कस्तो छ?','lif':'ᤂᤧᤏᤧ ᤁᤧᤏᤢ ᤀᤠᤱ ᤁᤧᤘᤠᤒᤡ?','roman':'Khaney k nu ang k wa bey?'},
      {'en':'I am fine.','ne':'मलाई ठीक छ।','lif':'ᤀᤡᤱᤃᤠ ᤏᤢᤀᤠ ᤖᤥ','roman':'Ingga nu aa ro'},
      {'en':'Where are you from?','ne':'तपाईं कहाँबाट हुनुहुन्छ?','lif':'ᤂᤧᤏᤧ ᤀᤠᤋᤡ ᤏᤢ ᤒᤠ','roman':'Khaney aati nu ba?'},
      {'en':'I am from ___.','ne':'म सिक्किमबाट हुँ।','lif':'ᤀᤡᤱᤃᤠ -- ᤏᤢ ᤖᤥ','roman':'Ingga ____ nu ro'},
      {'en':'How old are you?','ne':'तपाईंको उमेर कति भयो?','lif':'ᤀᤠᤂᤧᤴ ᤋᤱᤒᤣ ᤁᤣᤕᤥ','roman':'Aakhen tongbey k yo?'},
      {'en':'I am __ years old.','ne':'म __वर्षको भएँ।','lif':'ᤀᤠᤱᤃᤠ ---- ᤋᤱᤒᤣ ᤕᤥᤕᤠ','roman':'Ingga ___ tongbey yoya'},
      {'en':'What are you doing?','ne':'तपाईं के गर्दै हुनुहुन्छ?','lif':'ᤌᤣ ᤆᤥᤁ᤻ ᤏᤢ ᤁᤣᤘᤠ?','roman':'Thay chok nu k wa'},
      {'en':'I am ___.','ne':'म ___ छु।','lif':'ᤀᤡᤱᤃᤠ ---- ᤆᤥᤁ᤻ᤏᤢ ᤘᤠᤀᤠ','roman':'Ingga ___ chok nu wa aa'},
      {'en':'Where are you going?','ne':'तपाईं कहाँ जाँदै हुनुहुन्छ?','lif':'ᤀᤠᤋᤡ ᤁᤣᤒᤣ ᤒᤠ?','roman':'Aati k bay ba'},
      {'en':'I am going ___.','ne':'म ___ जाँदछु।','lif':'ᤀᤡᤱᤃᤠ --- ᤐᤣᤃᤠᤱ ᤒᤠ','roman':'Ingga ____ paygang ba'},
      {'en':'Have you eaten?','ne':'तपाईंले खाना खानुभयो?','lif':'ᤋᤁ᤻ ᤁᤧᤈᤥ?','roman':'Tok k jo'},
      {'en':'Yes, I have eaten.','ne':'हो, मैले खाना खाएँ।','lif':'ᤋᤁ᤻ ᤆᤠᤱ ᤖᤥ','roman':'Ingga tok chang lo'},
      {'en':'See you tomorrow.','ne':'भोलि भेटौँला।','lif':'ᤋᤠᤏ᤻ᤍᤡᤰ ᤋᤢᤶᤛᤡ','roman':'Tandik tumsi'},
      {'en':'Good morning','ne':'','lif':'ᤏᤢᤋᤠᤏᤠᤶ','roman':'Nu tanam'},
      {'en':'Good night','ne':'','lif':'ᤏᤢᤛᤧᤴ ᤖᤥ','roman':'Nu senro'},
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
      const Text('DAILY SPEAKING · ENGLISH • NEPALI • LIMBU',style:TextStyle(fontWeight:FontWeight.bold,letterSpacing:1.1)),
      const SizedBox(height:10),
      ...phrases.asMap().entries.map((entry) {
        final p=entry.value;
        return Card(margin:const EdgeInsets.only(bottom:9),child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('${entry.key+1}. ${p['en']}',style:const TextStyle(fontWeight:FontWeight.bold,fontSize:16)),
          if(p['ne']!.isNotEmpty) Padding(padding:const EdgeInsets.only(top:5),child:Text(p['ne']!,style:const TextStyle(fontSize:15))),
          Padding(padding:const EdgeInsets.only(top:7),child:Text(p['lif']!,style:const TextStyle(fontSize:21))),
          Padding(padding:const EdgeInsets.only(top:4),child:Text('(${p['roman']})',style:TextStyle(color:Theme.of(context).colorScheme.secondary,fontStyle:FontStyle.italic))),
        ])));
      }),
    ]);
  }
  Widget _settings()=>ListView(padding:const EdgeInsets.all(16),children:[
    const ListTile(leading:Icon(Icons.storage),title:Text('Offline dictionary'),subtitle:Text('Your included 55-word starter dictionary is available without internet.')),
    SwitchListTile(title:const Text('Dark mode'),value:widget.dark,onChanged:widget.onTheme),
    SwitchListTile(title:const Text('Larger text'),value:widget.large,onChanged:widget.onFont),
    const ListTile(leading:Icon(Icons.translate),title:Text('Languages'),subtitle:Text('English • Nepali • Limbu (Sirijanga and Roman)')),
    const ListTile(leading:Icon(Icons.info_outline),title:Text('About'),subtitle:Text('Smart Dictionary · First app created by Bho Hang Subba')),
    const ListTile(leading:Icon(Icons.verified_outlined),title:Text('Limbu vocabulary note'),subtitle:Text('Community language entries should be reviewed by fluent speakers before formal publication.')),
    OutlinedButton.icon(onPressed:()async{final p=await SharedPreferences.getInstance();await p.remove('favourites');setState(()=>favourites.clear());},icon:const Icon(Icons.delete_outline),label:const Text('Clear saved words')),
  ]);
  void _startQuiz(){if(words.length<4)return;Navigator.push(context,MaterialPageRoute(builder:(_)=>QuizPage(words:words,onSpeak:_speak)));}
}

class WordDetail extends StatelessWidget {
  final Word word; final bool favourite; final VoidCallback onFavourite; final Future<void> Function(String,String) onSpeak;
  const WordDetail({super.key,required this.word,required this.favourite,required this.onFavourite,required this.onSpeak});
  @override
  Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Word details'),actions:[IconButton(onPressed:onFavourite,icon:Icon(favourite?Icons.bookmark:Icons.bookmark_border))]),body:ListView(padding:const EdgeInsets.all(18),children:[
    Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(color:Theme.of(context).colorScheme.primaryContainer,borderRadius:BorderRadius.circular(20)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(word.en,style:const TextStyle(fontSize:30,fontWeight:FontWeight.bold)),Text('${word.ne}  •  ${word.lif}',style:const TextStyle(fontSize:21)),Text(word.sirijanga,style:const TextStyle(fontSize:26)),Text(word.roman,style:const TextStyle(fontSize:17)),Text(word.category)])),
    const SizedBox(height:16),_section(context,'Pronunciation', '${word.data['pronunciation']??''}',()=>onSpeak(word.en,'en')),
    _section(context,'English meaning',word.meaning('en'),()=>onSpeak(word.en,'en')),
    _section(context,'नेपाली अर्थ',word.meaning('ne'),()=>onSpeak(word.ne,'ne')),
    _section(context,'Limbu meaning',word.meaning('lif'),()=>onSpeak(word.lif,'lif')),
    _section(context,'Examples', 'English: ${word.data['example_english']??''}\n\nनेपाली: ${word.data['example_nepali']??''}\n\nLimbu: ${word.data['example_limbu']??''}',null),
    if('${word.data['cultural_note']??''}'.isNotEmpty)_section(context,'Cultural note','${word.data['cultural_note']}',null),
    _section(context,'Synonyms',_list(word.data['synonyms']),null),
    _section(context,'Antonyms',_list(word.data['antonyms']),null),
    _section(context,'Related words',_list(word.data['related_words']),null),
    const SizedBox(height:12),OutlinedButton.icon(onPressed:onFavourite,icon:Icon(favourite?Icons.bookmark_remove:Icons.bookmark_add),label:Text(favourite?'Remove from saved':'Save this word')),
  ]));
  String _list(dynamic v)=>v is List?v.join(', '):'';
  Widget _section(BuildContext c,String title,String body,VoidCallback? speak)=>Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[Expanded(child:Text(title,style:const TextStyle(fontWeight:FontWeight.bold,fontSize:16))),if(speak!=null)IconButton(onPressed:speak,icon:const Icon(Icons.volume_up))]),Text(body,style:const TextStyle(height:1.5))])));
}

class QuizPage extends StatefulWidget {
 final List<Word> words; final Future<void> Function(String,String) onSpeak;
 const QuizPage({super.key,required this.words,required this.onSpeak});
 @override State<QuizPage> createState()=>_QuizPageState();
}
class _QuizPageState extends State<QuizPage>{
 late List<Word> questions; int index=0,score=0; bool answered=false; String? choice;
 @override void initState(){super.initState();final a=[...widget.words]..shuffle(Random());questions=a.take(min(10,a.length)).toList();}
 @override Widget build(BuildContext context){
  final w=questions[index];final options=<String>{w.ne,...widget.words.where((x)=>x.id!=w.id).take(3).map((x)=>x.ne)}.toList()..shuffle(Random(index+score));
  return Scaffold(appBar:AppBar(title:const Text('Quick quiz')),body:Padding(padding:const EdgeInsets.all(20),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
   LinearProgressIndicator(value:(index+1)/questions.length),const SizedBox(height:24),Text('QUESTION ${index+1} OF ${questions.length}',style:const TextStyle(letterSpacing:1,fontWeight:FontWeight.bold)),const SizedBox(height:16),Text('What is the Nepali meaning of:',style:Theme.of(context).textTheme.titleMedium),Text(w.en,style:const TextStyle(fontSize:32,fontWeight:FontWeight.bold)),const SizedBox(height:20),
   ...options.map((o)=>Padding(padding:const EdgeInsets.only(bottom:10),child:OutlinedButton(onPressed:answered?null:(){setState((){choice=o;answered=true;if(o==w.ne)score++;});},style:OutlinedButton.styleFrom(padding:const EdgeInsets.all(16),side:BorderSide(color:answered&&o==w.ne?Colors.green:choice==o?Colors.red:Theme.of(context).colorScheme.outline)),child:Text(o,style:const TextStyle(fontSize:18))))),
   if(answered)Text(choice==w.ne?'Correct!':'Correct answer: ${w.ne}',style:TextStyle(color:choice==w.ne?Colors.green:Colors.red,fontWeight:FontWeight.bold)),
   const Spacer(),FilledButton(onPressed:answered?(){if(index+1==questions.length){showDialog(context:context,builder:(_)=>AlertDialog(title:const Text('Quiz complete'),content:Text('Your score: $score / ${questions.length}'),actions:[TextButton(onPressed:(){Navigator.pop(context);Navigator.pop(context);},child:const Text('Done'))]));}else{setState((){index++;answered=false;choice=null;});}}:null,child:Text(index+1==questions.length?'Finish quiz':'Next question')),
  ])));
 }
}
