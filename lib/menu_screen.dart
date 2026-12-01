import 'package:flutter/material.dart';
import 'database_helper.dart';

class MenuScreen extends StatefulWidget{
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen>{
  final DatabaseHelper dbHelper = DatabaseHelper();
  List<Map<String, dynamic>> menuItems = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState(){
    super.initState();
    loadMenu();
  }

  //getting the menu items from the SQLite database
  Future<void> loadMenu() async {
    try {
      final items = await dbHelper.getMenuItems();
      if (!mounted) return;
      setState(() {
        menuItems = items;
        isLoading = false;
        errorMessage = null;
      });
    } catch (e){
      if (!mounted) return;
      setState(() {
        isLoading = false;
        errorMessage = 'Unable to load menu items';
      });
    }
  }

  @override
  Widget build(BuildContext context){
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Menu'),
      ),
      body: isLoading
        ? const Center(child: CircularProgressIndicator())
          :errorMessage != null
        ? Center(child: Text(errorMessage!))
          :menuItems.isEmpty
        ? const Center(child: Text('No menu items available'))
          :ListView.builder(
            padding: const EdgeInsets.all(10),
            itemCount: menuItems.length,
            itemBuilder: (context, index){
              final item = menuItems[index];
              return Card(
                color: const Color(0xFFFFECB3),
                margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 4,),
                child: ListTile(
                  title: Text(
                    item['name'],
                    style: const TextStyle(fontSize: 18),
                  ),
                  trailing: Text(
                    '\$${(item['price'] as num).toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              );
            }
      ),
    );
  }
}
