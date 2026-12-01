import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

const sheetUrl = 'PASTE_APPS_SCRIPT_URL_HERE';
const amber = Color(0xFF7A4B00), green = Color(0xFF17603A), blue = Color(0xFF2B3A7A), teal = Color(0xFF0F5C5C);
const tints = {'In repair': Color(0xFFFCE8C3), 'Ready': Color(0xFFD6EFE0), 'Sold': Color(0xFFE1E6F5)};
const strong = {'In repair': amber, 'Ready': green, 'Sold': blue};
typedef M = Map<String, dynamic>;
int n(v) => v is int ? v : int.tryParse('$v'.trim()) ?? 0;
int sum(List l) => l.fold(0, (a, r) => a + n(r['cost']));
int cost(M p) => n(p['buy']) + sum(p['repairs']) + sum(p['issues']);
int profit(M p) => p['status'] == 'Sold' ? n(p['sell']) - cost(p) : 0;
String rs(int v) => '₹ $v';

class S {
  static List<M> phones = [];
  static final tick = ValueNotifier(0);
  static late SharedPreferences sp;
  static Future load() async {
    sp = await SharedPreferences.getInstance();
    phones = (jsonDecode(sp.getString('p') ?? '[]') as List).map((e) => M.from(e)).toList();
  }
  static void persist() { sp.setString('p', jsonEncode(phones)); tick.value++; }
  static void save(M p) {
    p['updated'] = DateTime.now().millisecondsSinceEpoch;
    p['profit'] = profit(p);
    final i = phones.indexWhere((x) => x['id'] == p['id']);
    if (i < 0) { phones.insert(0, p); } else { phones[i] = p; }
    persist();
    push(p);
  }
  static Future push(M p) async {
    try {
      final f = '${p['photo'] ?? ''}';
      final send = f.isNotEmpty && p['ps'] != 1 && File(f).existsSync();
      await http.post(Uri.parse(sheetUrl), body: jsonEncode({'phone': p, 'photo': send ? base64Encode(File(f).readAsBytesSync()) : ''}));
      if (send) p['ps'] = 1;
    } catch (_) {}
  }
  static Future sync() async {
    try {
      for (final p in phones) { await push(p); }
      final l = jsonDecode((await http.get(Uri.parse(sheetUrl))).body) as List;
      for (final e in l) {
        final m = M.from(e);
        final i = phones.indexWhere((x) => x['id'] == m['id']);
        if (i < 0) { phones.add(m); } else if (n(m['updated']) > n(phones[i]['updated'])) { phones[i] = m; }
      }
      persist();
    } catch (_) {}
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await S.load();
  runApp(MaterialApp(title: 'Om Mobile', debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: teal, useMaterial3: true, scaffoldBackgroundColor: const Color(0xFFF6F5F1)),
      home: const Shell()));
  S.sync();
}

Future go(BuildContext c, Widget w) => Navigator.push(c, MaterialPageRoute(builder: (_) => w));
Widget row(String a, String b, {bool big = false}) => Padding(padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Flexible(child: Text(a, style: TextStyle(fontSize: big ? 20 : 16))),
      Text(b, style: TextStyle(fontSize: big ? 22 : 16, fontWeight: FontWeight.bold, color: big ? green : null))]));
Widget btn(String t, VoidCallback f, {Color col = teal}) => Padding(padding: const EdgeInsets.only(top: 10),
    child: SizedBox(height: 56, child: FilledButton(style: FilledButton.styleFrom(backgroundColor: col, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
        onPressed: f, child: Text(t, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)))));
Widget tf(TextEditingController c, String l, {bool num = false}) => Padding(padding: const EdgeInsets.only(bottom: 12),
    child: TextField(controller: c, keyboardType: num ? TextInputType.number : null, style: const TextStyle(fontSize: 17),
        decoration: InputDecoration(labelText: l, filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))));
Widget chip(String s) => Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: strong[s], borderRadius: BorderRadius.circular(99)),
    child: Text(s, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)));
Widget photo(M p, double s) {
  final f = '${p['photo'] ?? ''}';
  return Container(width: s, height: s, clipBehavior: Clip.antiAlias, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
      child: f.isNotEmpty && File(f).existsSync() ? Image.file(File(f), fit: BoxFit.cover) : const Icon(Icons.phone_android, color: Colors.grey));
}
Future<List<String>?> ask(BuildContext c, String t, List<String> labels) {
  final cs = labels.map((_) => TextEditingController()).toList();
  return showDialog<List<String>>(context: c, builder: (d) => AlertDialog(title: Text(t),
      content: Column(mainAxisSize: MainAxisSize.min, children: [for (var i = 0; i < labels.length; i++) TextField(controller: cs[i], decoration: InputDecoration(labelText: labels[i]))]),
      actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(d, cs.map((x) => x.text.trim()).toList()), child: const Text('Save'))]));
}

class Shell extends StatefulWidget { const Shell({super.key}); @override State<Shell> createState() => _ShellS(); }
class _ShellS extends State<Shell> {
  int i = 0;
  @override Widget build(BuildContext c) => ValueListenableBuilder(valueListenable: S.tick, builder: (_, __, ___) => Scaffold(
      body: SafeArea(child: [Home(), Stock(), Buyers()][i]),
      floatingActionButton: FloatingActionButton.extended(onPressed: () => go(c, const AddPage()), backgroundColor: const Color(0xFFF2A33A),
          icon: const Icon(Icons.add), label: const Text('Add new phone', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold))),
      bottomNavigationBar: NavigationBar(selectedIndex: i, onDestinationSelected: (v) => setState(() => i = v), destinations: const [
        NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
        NavigationDestination(icon: Icon(Icons.phone_android), label: 'Stock'),
        NavigationDestination(icon: Icon(Icons.people), label: 'Buyers')])));
}

class Tile extends StatelessWidget {
  final M p; const Tile(this.p, {super.key});
  @override Widget build(BuildContext c) {
    final s = p['status'] as String;
    return Card(color: tints[s], margin: const EdgeInsets.only(bottom: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: strong[s]!, width: 2)),
        child: ListTile(contentPadding: const EdgeInsets.all(12), onTap: () => go(c, Detail(p['id'])), leading: photo(p, 56),
            title: Text(p['model'], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            subtitle: Padding(padding: const EdgeInsets.only(top: 6), child: Wrap(children: [chip(s)])),
            trailing: Text(s == 'Sold' ? 'Profit\n${rs(profit(p))}' : 'Cost\n${rs(cost(p))}', textAlign: TextAlign.right, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold))));
  }
}

class Home extends StatelessWidget {
  @override Widget build(BuildContext c) {
    final m = DateTime.now().toString().substring(0, 7);
    final month = S.phones.where((p) => p['status'] == 'Sold' && '${p['sellDate']}'.startsWith(m)).fold(0, (a, p) => a + profit(p));
    int cnt(String s) => S.phones.where((p) => p['status'] == s).length;
    return ListView(children: [
      Container(color: teal, padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [const Text('Om Mobile', style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)), const Spacer(),
          IconButton(onPressed: () => S.sync(), icon: const Icon(Icons.sync, color: Colors.white))]),
        const Text('This month profit', style: TextStyle(color: Colors.white, fontSize: 15)),
        Text(rs(month), style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w800))])),
      Padding(padding: const EdgeInsets.all(16), child: Column(children: [
        Row(children: [for (final s in tints.keys) Expanded(child: Card(color: tints[s], child: Padding(padding: const EdgeInsets.all(12), child: Column(children: [
          Text('${cnt(s)}', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: strong[s])), Text(s, style: const TextStyle(fontWeight: FontWeight.w600))]))))]),
        const SizedBox(height: 8),
        ...S.phones.take(4).map((p) => Tile(p))]))]);
  }
}

class Stock extends StatefulWidget { @override State<Stock> createState() => _StockS(); }
class _StockS extends State<Stock> {
  String f = 'All', q = '';
  @override Widget build(BuildContext c) {
    final l = S.phones.where((p) => (f == 'All' || p['status'] == f) && ('${p['model']} ${p['imei']}').toLowerCase().contains(q.toLowerCase()));
    return ListView(padding: const EdgeInsets.all(16), children: [
      TextField(onChanged: (v) => setState(() => q = v), decoration: InputDecoration(hintText: 'Search by model or IMEI', filled: true, fillColor: Colors.white, prefixIcon: const Icon(Icons.search), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
      const SizedBox(height: 10),
      Wrap(spacing: 8, children: [for (final s in ['All', ...tints.keys]) ChoiceChip(label: Text(s, style: const TextStyle(fontSize: 15)), selected: f == s, onSelected: (_) => setState(() => f = s))]),
      const SizedBox(height: 10), ...l.map((p) => Tile(p))]);
  }
}

class Detail extends StatelessWidget {
  final String id; const Detail(this.id, {super.key});
  @override Widget build(BuildContext c) => ValueListenableBuilder(valueListenable: S.tick, builder: (_, __, ___) {
    final p = S.phones.firstWhere((x) => x['id'] == id);
    final sold = p['status'] == 'Sold';
    final iss = p['issues'] as List;
    return Scaffold(appBar: AppBar(title: Text(p['model'])), body: ListView(padding: const EdgeInsets.all(16), children: [
      Center(child: photo(p, 160)), const SizedBox(height: 12),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
        row('Bought from market', rs(n(p['buy']))),
        for (final r in p['repairs']) row('${r['name']}', rs(n(r['cost']))),
        for (final r in iss) row('After-sale: ${r['text']}', rs(n(r['cost']))),
        if (sold) row('Sold for', rs(n(p['sell']))),
        const Divider(), row('Total cost', rs(cost(p))), if (sold) row('Profit', rs(profit(p)), big: true)]))),
      if (!sold) btn('Add repair cost', () async {
        final r = await ask(c, 'Repair cost', ['What was repaired', 'Cost (₹)']);
        if (r != null && r[0].isNotEmpty) { (p['repairs'] as List).add({'name': r[0], 'cost': n(r[1])}); S.save(p); }
      }),
      if (p['status'] == 'In repair') btn('Mark ready to sell', () { p['status'] = 'Ready'; S.save(p); }, col: green),
      if (!sold) btn('Sell this phone', () => go(c, SellPage(id)), col: blue),
      if (sold) Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Sold to', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        Text('${p['buyer']}', style: const TextStyle(fontSize: 18)), Text('${p['buyerPhone']} · ${p['town']} · ${p['sellDate']} · ${p['payment']}'),
        btn('Call buyer', () => launchUrl(Uri.parse('tel:${p['buyerPhone']}')))]))),
      if (sold) ...[
        for (var i = 0; i < iss.length; i++) CheckboxListTile(value: iss[i]['fixed'] == true, title: Text('${iss[i]['text']} · ${iss[i]['action']}'), subtitle: const Text('Tick when fixed'),
            onChanged: (v) { iss[i]['fixed'] = v; S.save(p); }),
        btn('Report buyer problem', () async {
          final r = await ask(c, 'After-sale problem', ['Problem', 'What will you do (repair / replace / refund / advice)', 'Extra money spent (₹)']);
          if (r != null && r[0].isNotEmpty) { iss.add({'text': r[0], 'action': r[1], 'cost': n(r[2]), 'fixed': false}); S.save(p); }
        }, col: amber)]]));
  });
}

class AddPage extends StatefulWidget { const AddPage({super.key}); @override State<AddPage> createState() => _AddS(); }
class _AddS extends State<AddPage> {
  final m = TextEditingController(), im = TextEditingController(), fr = TextEditingController(), bp = TextEditingController(), pr = TextEditingController();
  String ph = '';
  Future pick(ImageSource s) async {
    final x = await ImagePicker().pickImage(source: s, imageQuality: 60, maxWidth: 1024);
    if (x != null) setState(() => ph = x.path);
  }
  @override Widget build(BuildContext c) => Scaffold(appBar: AppBar(title: const Text('Add new phone')), body: ListView(padding: const EdgeInsets.all(16), children: [
    Center(child: photo({'photo': ph}, 120)), const SizedBox(height: 8),
    Row(children: [Expanded(child: OutlinedButton(onPressed: () => pick(ImageSource.camera), child: const Text('Take photo'))), const SizedBox(width: 8),
      Expanded(child: OutlinedButton(onPressed: () => pick(ImageSource.gallery), child: const Text('Choose photo')))]),
    const SizedBox(height: 12), tf(m, 'Phone model'), tf(im, 'IMEI number'), tf(fr, 'Bought from'), tf(bp, 'Buying price (₹)', num: true), tf(pr, 'What is broken?'),
    btn('Save phone', () {
      if (m.text.trim().isEmpty) return;
      S.save({'id': DateTime.now().millisecondsSinceEpoch.toString(), 'model': m.text.trim(), 'imei': im.text, 'from': fr.text, 'buy': n(bp.text), 'problem': pr.text,
        'photo': ph, 'status': 'In repair', 'repairs': [], 'issues': []});
      Navigator.pop(c);
    })]));
}

class SellPage extends StatefulWidget { final String id; const SellPage(this.id, {super.key}); @override State<SellPage> createState() => _SellS(); }
class _SellS extends State<SellPage> {
  final pr = TextEditingController(), b = TextEditingController(), mo = TextEditingController(), t = TextEditingController();
  String pay = 'Cash';
  @override Widget build(BuildContext c) => Scaffold(appBar: AppBar(title: const Text('Record a sale')), body: ListView(padding: const EdgeInsets.all(16), children: [
    tf(pr, 'Selling price (₹)', num: true), tf(b, 'Buyer name'), tf(mo, 'Buyer mobile number', num: true), tf(t, 'Buyer town / address'),
    Wrap(spacing: 8, children: [for (final s in ['Cash', 'UPI', 'Pending']) ChoiceChip(label: Text(s, style: const TextStyle(fontSize: 16)), selected: pay == s, onSelected: (_) => setState(() => pay = s))]),
    btn('Save sale', () {
      final p = S.phones.firstWhere((x) => x['id'] == widget.id);
      p.addAll({'status': 'Sold', 'sell': n(pr.text), 'buyer': b.text, 'buyerPhone': mo.text, 'town': t.text, 'payment': pay, 'sellDate': DateTime.now().toString().substring(0, 10)});
      S.save(p);
      Navigator.pop(c);
    }, col: blue)]));
}

class Buyers extends StatelessWidget {
  @override Widget build(BuildContext c) {
    final g = <String, List<M>>{};
    for (final p in S.phones.where((p) => p['status'] == 'Sold')) { g.putIfAbsent('${p['buyer']}', () => []).add(p); }
    return ListView(padding: const EdgeInsets.all(16), children: [
      for (final e in g.entries) Card(child: ListTile(contentPadding: const EdgeInsets.all(12),
          leading: CircleAvatar(backgroundColor: tints['In repair'], child: Text(e.key.isEmpty ? '?' : e.key[0], style: const TextStyle(color: amber, fontWeight: FontWeight.bold))),
          title: Text(e.key, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          subtitle: Text('${e.value.length} phone(s) · profit ${rs(e.value.fold(0, (a, p) => a + profit(p)))}'),
          trailing: IconButton(icon: const Icon(Icons.call, color: green), onPressed: () => launchUrl(Uri.parse('tel:${e.value.first['buyerPhone']}')))))]);
  }
}
