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

  //displaying 'add item' and 'edit item'
  Future<void> menuUpdates({
    Map<String, dynamic>? item,
  })async {
    final bool isEditing = item != null;

    String name = '';
    double? price;

    final formKey = GlobalKey<FormState>();

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext){
        return AlertDialog(
          title: Text(
            isEditing? 'Edit Menu Item' : 'Add Menu Item',
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    initialValue: isEditing? item['name'] as String: '',
                    onSaved: (value){
                      name = value!.trim();
                    },
                    decoration: const InputDecoration(
                      labelText: 'Item name',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value){
                      if(value == null || value.trim().isEmpty) {
                        return 'Please enter item name';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 15),
                  TextFormField(
                    initialValue: isEditing
                    ?(item['price'] as num).toStringAsFixed(2): '',
                    onSaved: (value){
                      price = double.tryParse(value!.trim());
                    },
                    keyboardType: const TextInputType.numberWithOptions(decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Price',
                      prefixText: '\$',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value){
                      final price = double.tryParse(
                        value?.trim() ?? '',
                      );
                      if(price == null || !price.isFinite || price < 0){
                        return 'Please enter a valid price';
                      }
                      if(!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(value!.trim())){
                        return 'Enter a price up to 2 decimals';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                if(formKey.currentState!.validate()) {
                  formKey.currentState!.save();
                  Navigator.pop(dialogContext, true);
                }
              },
              child: Text(
                isEditing ? 'Save Changes' : 'Add Item',
              ),
            ),
          ],
        );
      },
    );

    if(confirmed != true || price == null || !mounted){
      return;
    }

    try{
      if(isEditing){
        await dbHelper.editMenuItem(item['id'] as int, name, price!,
        );
      }else {
        await dbHelper.addMenuItem(name, price!);
      }
      if (!mounted) return;

      await loadMenu();

      if(!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEditing
            ? 'Menu item updated successfully!'
                : 'Menu item added successfully!',
          ),
        ),
      );
    }catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cannot save menu item'),
        ),
      );
    }
  }

  //deleting a selected menu item and user confirmation
  Future<void> deleteMenuItem(Map<String, dynamic> item) async{
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext){
        return AlertDialog(
          title: const Text('Delete Menu Item'),
          content: Text(
          'Please confirm if you wish to delete ${item['name']}?',
        ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text(
                'Delete',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted)return;

    try{
      await dbHelper.deleteMenuItem(item['id'] as int);
      if(!mounted) return;
      await loadMenu();
      if(!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Menu item successfully deleted!'),
        ),
      );
    } catch (e){
      if(!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cannot delete menu item')
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context){
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Menu'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          menuUpdates();
        },
          backgroundColor: const Color(0xFFFFC72C),
          foregroundColor: Colors.black,
          icon: const Icon(Icons.add),
          label: const Text('Add Item'),
      ),
      body: isLoading
        ? const Center(child: CircularProgressIndicator())
          :errorMessage != null
        ? Center(child: Text(errorMessage!))
          :menuItems.isEmpty
        ? const Center(child: Text('No menu items available'))
          :ListView.builder(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 90),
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
                  subtitle: Text(
                    '\$${(item['price'] as num).toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  //buttons for editing and deleting menu items
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        tooltip: 'Edit item',
                        onPressed: () {
                          menuUpdates(item: item);
                        },
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Color(0xFFDA291C),
                        ),
                        tooltip: 'Delete item',
                        onPressed: (){
                          deleteMenuItem(item);
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
    );
  }
}