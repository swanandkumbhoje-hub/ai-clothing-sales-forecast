import 'dart:math';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as path;
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:file_picker/file_picker.dart';
import 'package:csv/csv.dart';
import 'package:excel/excel.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

final fmt=NumberFormat.currency(locale:'en_IN',symbol:'₹',decimalDigits:0);
final df=DateFormat('dd MMM yyyy');
void main() async { WidgetsFlutterBinding.ensureInitialized(); await DB.i.init(); runApp(const App()); }

class Product {
 final int? id; final String name,category; final double price; final int stock;
 Product({this.id,required this.name,required this.category,required this.price,required this.stock});
 Map<String,Object?> map()=>{'id':id,'name':name,'category':category,'price':price,'stock':stock};
 factory Product.from(Map<String,Object?> m)=>Product(id:m['id'] as int?,name:m['name'] as String,category:m['category'] as String,price:(m['price'] as num).toDouble(),stock:m['stock'] as int);
}
class Sale {
 final int? id; final String product,category; final int qty; final double price; final DateTime date;
 Sale({this.id,required this.product,required this.category,required this.qty,required this.price,required this.date});
 double get total=>qty*price;
 Map<String,Object?> map()=>{'id':id,'product':product,'category':category,'qty':qty,'price':price,'date':date.toIso8601String()};
 factory Sale.from(Map<String,Object?> m)=>Sale(id:m['id'] as int?,product:m['product'] as String,category:m['category'] as String,qty:m['qty'] as int,price:(m['price'] as num).toDouble(),date:DateTime.parse(m['date'] as String));
}
class DB {
 DB._(); static final i=DB._(); Database? db;
 Future<void> init() async { final d=await getDatabasesPath(); db=await openDatabase(path.join(d,'clothing_sales.db'),version:1,onCreate:(x,v)async{
 await x.execute('CREATE TABLE products(id INTEGER PRIMARY KEY AUTOINCREMENT,name TEXT,category TEXT,price REAL,stock INTEGER)');
 await x.execute('CREATE TABLE sales(id INTEGER PRIMARY KEY AUTOINCREMENT,product TEXT,category TEXT,qty INTEGER,price REAL,date TEXT)');
 }); }
 Future<List<Product>> products() async=>(await db!.query('products',orderBy:'name')).map(Product.from).toList();
 Future<List<Sale>> sales() async=>(await db!.query('sales',orderBy:'date DESC')).map(Sale.from).toList();
 Future<void> addProduct(Product p) async=>db!.insert('products',p.map());
 Future<void> deleteProduct(int id) async=>db!.delete('products',where:'id=?',whereArgs:[id]);
 Future<void> addSale(Sale s) async=>db!.insert('sales',s.map());
 Future<void> importSales(List<Sale> s) async {final b=db!.batch();for(final x in s){b.insert('sales',x.map());}await b.commit(noResult:true);}
}
double forecast(List<Sale> sales) {
 final m=<String,double>{}; for(final s in sales){final k='${s.date.year}-${s.date.month}';m[k]=(m[k]??0)+s.total;}
 final y=m.values.toList(); if(y.isEmpty)return 0; if(y.length<2)return y.last;
 final n=y.length.toDouble(), xs=List.generate(y.length,(i)=>i.toDouble());
 final mx=xs.reduce((a,b)=>a+b)/n,my=y.reduce((a,b)=>a+b)/n;
 final den=xs.fold<double>(0,(a,x)=>a+pow(x-mx,2));
 final slope=den==0?0:xs.asMap().entries.fold<double>(0,(a,e)=>a+(e.value-mx)*(y[e.key]-my))/den;
 return max(0,my-slope*mx+slope*y.length);
}
class App extends StatelessWidget {const App({super.key}); @override Widget build(BuildContext c)=>MaterialApp(title:'AI Clothing Sales',debugShowCheckedModeBanner:false,theme:ThemeData(colorScheme:ColorScheme.fromSeed(seedColor:const Color(0xff3157a4)),useMaterial3:true),home:const MainPage());}
class MainPage extends StatefulWidget {const MainPage({super.key});@override State<MainPage> createState()=>_MainPageState();}
class _MainPageState extends State<MainPage>{
 int tab=0; List<Product> products=[];List<Sale> sales=[];bool busy=true;
 Future<void> load() async {products=await DB.i.products();sales=await DB.i.sales();if(mounted)setState(()=>busy=false);}
 @override void initState(){super.initState();load();}
 @override Widget build(BuildContext c){
 final pages=[dashboard(),productPage(),salesPage(),insightsPage()];
 return Scaffold(appBar:AppBar(title:const Text('AI Clothing Sales'),actions:[IconButton(onPressed:importData,icon:const Icon(Icons.upload_file),tooltip:'Import CSV/Excel'),IconButton(onPressed:pdfReport,icon:const Icon(Icons.picture_as_pdf),tooltip:'PDF report')]),
 body:busy?const Center(child:CircularProgressIndicator()):pages[tab],
 floatingActionButton:tab==2?FloatingActionButton.extended(onPressed:addSale,icon:const Icon(Icons.add),label:const Text('Add sale')):null,
 bottomNavigationBar:NavigationBar(selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),destinations:const [NavigationDestination(icon:Icon(Icons.dashboard),label:'Dashboard'),NavigationDestination(icon:Icon(Icons.inventory),label:'Products'),NavigationDestination(icon:Icon(Icons.point_of_sale),label:'Sales'),NavigationDestination(icon:Icon(Icons.auto_awesome),label:'AI Insights')]));
 }
 Widget dashboard(){
 final revenue=sales.fold<double>(0,(a,s)=>a+s.total),units=sales.fold<int>(0,(a,s)=>a+s.qty);
 final months=<String,double>{};for(final s in sales){final k=DateFormat('MMM yy').format(s.date);months[k]=(months[k]??0)+s.total;}
 final es=months.entries.toList().reversed.take(6).toList().reversed.toList();
 return ListView(padding:const EdgeInsets.all(16),children:[
 Text('Business overview',style:Theme.of(context).textTheme.headlineSmall),
 Wrap(spacing:8,runSpacing:8,children:[metric('Total revenue',fmt.format(revenue)),metric('Units sold','$units'),metric('Products','${products.length}'),metric('Next month estimate',fmt.format(forecast(sales)))]),
 const SizedBox(height:18),Text('Monthly sales trend',style:Theme.of(context).textTheme.titleLarge),const SizedBox(height:12),
 SizedBox(height:220,child:es.length<2?const Center(child:Text('Add sales across multiple months to view a trend.')):LineChart(LineChartData(lineBarsData:[LineChartBarData(isCurved:true,spots:es.asMap().entries.map((e)=>FlSpot(e.key.toDouble(),e.value.value)).toList())]))),
 Card(child:ListTile(leading:const Icon(Icons.auto_graph),title:const Text('Forecast'),subtitle:Text('Estimated next-month revenue: ${fmt.format(forecast(sales))}')))]);
 }
 Widget metric(String t,String v)=>SizedBox(width:160,child:Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(t),Text(v,style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold))]))));
 Widget productPage()=>ListView(padding:const EdgeInsets.all(16),children:[
 Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[Text('Products & inventory',style:Theme.of(context).textTheme.titleLarge),FilledButton.icon(onPressed:addProduct,icon:const Icon(Icons.add),label:const Text('Add'))]),
 ...products.map((p)=>Card(child:ListTile(leading:const Icon(Icons.checkroom),title:Text(p.name),subtitle:Text('${p.category} • ${fmt.format(p.price)}'),trailing:Row(mainAxisSize:MainAxisSize.min,children:[Text('${p.stock} stock'),PopupMenuButton(onSelected:(v)async{if(p.id!=null){await DB.i.deleteProduct(p.id!);load();}},itemBuilder:(_)=>[const PopupMenuItem(value:'delete',child:Text('Delete'))])]))))]);
 Widget salesPage()=>ListView(padding:const EdgeInsets.all(16),children:[Text('Sales records',style:Theme.of(context).textTheme.titleLarge),...sales.map((s)=>Card(child:ListTile(title:Text(s.product),subtitle:Text('${df.format(s.date)} • ${s.qty} × ${fmt.format(s.price)}'),trailing:Text(fmt.format(s.total)))))]); 
 Widget insightsPage(){
 final by=<String,int>{};for(final s in sales){by[s.product]=(by[s.product]??0)+s.qty;}
 final sorted=by.entries.toList()..sort((a,b)=>b.value.compareTo(a.value));
 final low=products.where((p)=>p.stock<10).toList();
 final recent=sales.where((s)=>s.date.isAfter(DateTime.now().subtract(const Duration(days:30)))).fold<int>(0,(a,s)=>a+s.qty);
 return ListView(padding:const EdgeInsets.all(16),children:[
 Text('AI business insights',style:Theme.of(context).textTheme.titleLarge),
 insight('Next month revenue estimate',fmt.format(forecast(sales)),Icons.auto_graph),
 insight('Best-selling product',sorted.isEmpty?'No sales data':'${sorted.first.key} (${sorted.first.value} units)',Icons.local_fire_department),
 insight('Inventory benchmark','Recent 30-day sales: $recent units. Review product-wise demand before reordering.',Icons.inventory),
 insight('Low-stock products',low.isEmpty?'No products below 10 units':low.map((p)=>'${p.name}: ${p.stock}').join(', '),Icons.warning_amber),
 const Padding(padding:EdgeInsets.all(12),child:Text('Forecast is a baseline linear trend from historical monthly revenue, not a guaranteed result. Use several months of accurate data. Inventory guidance is indicative; check demand and supplier lead times.',style:TextStyle(color:Colors.grey)))]);
 }
 Widget insight(String t,String s,IconData i)=>Card(child:ListTile(leading:Icon(i),title:Text(t),subtitle:Text(s)));
 Future<void> addProduct() async {
 final n=TextEditingController(),cat=TextEditingController(text:'Clothing'),price=TextEditingController(),stock=TextEditingController();
 await showDialog(context:context,builder:(d)=>AlertDialog(title:const Text('Add clothing product'),content:Column(mainAxisSize:MainAxisSize.min,children:[
 TextField(controller:n,decoration:const InputDecoration(labelText:'Product name')),TextField(controller:cat,decoration:const InputDecoration(labelText:'Category')),TextField(controller:price,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Selling price')),TextField(controller:stock,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Opening stock'))]),
 actions:[TextButton(onPressed:()=>Navigator.pop(d),child:const Text('Cancel')),FilledButton(onPressed:()async{final pr=double.tryParse(price.text),st=int.tryParse(stock.text);if(n.text.trim().isEmpty||pr==null||st==null)return;await DB.i.addProduct(Product(name:n.text.trim(),category:cat.text.trim(),price:pr,stock:st));if(d.mounted)Navigator.pop(d);load();},child:const Text('Save'))]));
 }
 Future<void> addSale() async {
 if(products.isEmpty){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Add a product first.')));return;}
 Product selected=products.first;final q=TextEditingController(text:'1');DateTime date=DateTime.now();
 await showDialog(context:context,builder:(d)=>StatefulBuilder(builder:(d,setD)=>AlertDialog(title:const Text('Record sale'),content:Column(mainAxisSize:MainAxisSize.min,children:[
 DropdownButtonFormField<Product>(value:selected,items:products.map((p)=>DropdownMenuItem(value:p,child:Text(p.name))).toList(),onChanged:(v){if(v!=null)setD(()=>selected=v);},decoration:const InputDecoration(labelText:'Product')),
 TextField(controller:q,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Quantity sold')),
 TextButton(onPressed:()async{final x=await showDatePicker(context:d,firstDate:DateTime(2020),lastDate:DateTime.now(),initialDate:date);if(x!=null)setD(()=>date=x);},child:Text(df.format(date)))]),
 actions:[TextButton(onPressed:()=>Navigator.pop(d),child:const Text('Cancel')),FilledButton(onPressed:()async{final qty=int.tryParse(q.text);if(qty==null||qty<1)return;await DB.i.addSale(Sale(product:selected.name,category:selected.category,qty:qty,price:selected.price,date:date));if(d.mounted)Navigator.pop(d);load();},child:const Text('Save'))])));
 }
 Future<void> importData() async {
 final f=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:['csv','xlsx'],withData:true);if(f==null||f.files.single.bytes==null)return;
 try{
 List<List<dynamic>> rows;
 if(f.files.single.extension=='csv'){rows=const CsvToListConverter().convert(String.fromCharCodes(f.files.single.bytes!));}
 else{final book=Excel.decodeBytes(f.files.single.bytes!);rows=book.tables.values.first.rows.map((r)=>r.map((c)=>c?.value??'').toList()).toList();}
 final h=rows.first.map((e)=>e.toString().toLowerCase().trim()).toList();
 int ix(String s)=>h.indexOf(s);
 for(final s in ['product','category','quantity','unitprice','date']){if(ix(s)<0)throw Exception('Missing column: $s');}
 final list=<Sale>[];for(final r in rows.skip(1)){list.add(Sale(product:r[ix('product')].toString(),category:r[ix('category')].toString(),qty:int.parse(r[ix('quantity')].toString()),price:double.parse(r[ix('unitprice')].toString()),date:DateTime.parse(r[ix('date')].toString())));}
 await DB.i.importSales(list);await load();if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Imported ${list.length} rows.')));
 }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Import error: $e')));}
 }
 Future<void> pdfReport() async {
 final doc=pw.Document();final total=sales.fold<double>(0,(a,s)=>a+s.total);
 doc.addPage(pw.MultiPage(build:(c)=>[pw.Header(level:0,child:pw.Text('Clothing Shop Sales Report')),pw.Text('Generated: ${df.format(DateTime.now())}'),pw.Text('Total revenue: ${fmt.format(total)}'),pw.Text('Sales records: ${sales.length}'),pw.SizedBox(height:15),pw.TableHelper.fromTextArray(headers:['Date','Product','Qty','Price','Total'],data:sales.map((s)=>[df.format(s.date),s.product,'${s.qty}',fmt.format(s.price),fmt.format(s.total)]).toList())]));
 await Printing.layoutPdf(onLayout:(format)=>doc.save());
 }
}
