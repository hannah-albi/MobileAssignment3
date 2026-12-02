import 'package:flutter/material.dart';
import 'database_helper.dart';

class OrderPlanScreen extends StatefulWidget {
  final Map<String, dynamic>? existingOrder;
  final List<Map<String, dynamic>> existingOrderItems;

  const OrderPlanScreen({
    super.key,
    this.existingOrder,
    this.existingOrderItems = const [],
  });

  @override
  State<OrderPlanScreen> createState() => _OrderPlanScreenState();
}

class _OrderPlanScreenState extends State<OrderPlanScreen>{
  final DatabaseHelper dbHelper = DatabaseHelper();
  final TextEditingController budgetController = TextEditingController();
  DateTime? selectedDate;
  List<Map<String, dynamic>> menuItems = [];
  bool isLoading = true;
  bool isSaving = false;
  Set<int> selectedItems = {};
  bool get isEditing => widget.existingOrder != null;

  @override
  void initState() {
    super.initState();

    //prepopulating the saved order's budget and date
    if (isEditing) {
      final order = widget.existingOrder!;

      budgetController.text =
          (order['targetCost'] as num).toStringAsFixed(2);

      selectedDate = DateTime.parse(order['date']);
    }

    loadMenu();
  }

  //getting the menu items from the SQLite database
  Future<void> loadMenu() async {
    try {
      final items = await dbHelper.getMenuItems();

      if (!mounted) return;

      //getting the IDs of previously selected menu items
      final savedItemIDs = widget.existingOrderItems
          .map((item) => item['itemID'])
          .whereType<int>()
          .toSet();

      setState(() {
        menuItems = items;

        if (isEditing) {
          selectedItems = items
              .where((item) => savedItemIDs.contains(item['id']))
              .map((item) => item['id'] as int)
              .toSet();
        }

        isLoading = false;
      });

      //informing the user if saved items are no longer available
      if (isEditing &&
          selectedItems.length < widget.existingOrderItems.length) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Some previously selected items are no longer available',
            ),
          ),
        );
      }

    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to load menu items'),
        ),
      );
    }
  }

  //getting user budget
  double getOrderBudget() {
    final String input = budgetController.text.trim();
    final budget = double.tryParse(input);

    if (budget == null || !budget.isFinite || budget < 0) {
      return 0.0;
    }

    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(input)) {
      return 0.0;
    }

    return budget;
  }

  //calculating total of the order
  double calculateOrderTotal(){
    int totalCost = 0;
    for(final item in menuItems){
      if(selectedItems.contains(item['id'])){
        totalCost += ((item['price'] as num) * 100).round();
      }
    }
    return totalCost / 100;
  }

  //calculating the remaining portion of order budget
  double remainingBudget(){
    return ((getOrderBudget() * 100).round() - (calculateOrderTotal() * 100).round()) / 100;
  }

  //enforcing the user's budget when selecting menu items
  void selectMenuItems(int itemID, double price, bool? selected){
    if(selected == true){
      if(getOrderBudget() <= 0){
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter a valid order budget'),
          ),
        );
        return;
      }
      if ((price * 100).round() > (remainingBudget() * 100).round()){
        ScaffoldMessenger.of(context).showSnackBar(
           const SnackBar(
             content: Text('Adding item exceeds order budget'),
           ),
        );
        return;
      }
      setState(() {
        selectedItems.add(itemID);
      });
    }else{
      setState(() {
        selectedItems.remove(itemID);
      });
    }
  }

  //allowing user to enter a specific date for their order plan
  Future<void> selectDate() async {
    final DateTime? date = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? DateTime.now(),
      firstDate: DateTime(2026),
      lastDate: DateTime(2099, 12, 31),
    );

    if (date != null && mounted){
      setState(() {
        selectedDate = date;
      });
    }
  }

  //saving the user's order plan
  Future<void> saveOrder() async {
    if(isSaving) return;
    String? errorMessage;
    if(getOrderBudget() <= 0){
      errorMessage = 'Please enter a valid budget';
    }else if (selectedDate == null){
      errorMessage = 'Please select an order date';
    }else if (selectedItems.isEmpty){
      errorMessage = 'Please select at least one menu item';
    }else if (remainingBudget() < 0){
      errorMessage = 'Order total exceeds your set budget';
    }

    if(errorMessage != null){
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorMessage)),
      );
      return;
    }

    //getting selected menu items
    final selectedMenuItems = menuItems.where((item){
      return selectedItems.contains(item['id']);
    }).toList();

    //fixing the date's formatting for the SQLite database
    final String date = selectedDate!.toIso8601String().split('T')[0];
    setState(() {
      isSaving = true;
    });

    try {
      if (isEditing) {
        //updating an existing order plan
        await dbHelper.updateSavedOrder(
          widget.existingOrder!['id'] as int,
          date,
          getOrderBudget(),
          selectedMenuItems,
        );
      } else {
        //saving a new order plan
        await dbHelper.savedOrder(
          date,
          getOrderBudget(),
          selectedMenuItems,
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEditing
                ? 'Order plan successfully updated!'
                : 'Order plan successfully saved!',
          ),
        ),
      );

      Navigator.pop(context, true);

    } catch (e) {
      if(!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cannot save order plan'),
        ),
      );
    }finally{
      if(mounted){
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  @override
  void dispose() {
    budgetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEditing ? 'Edit Order Plan' : 'Start Order Plan',
        ),
      ),
      //button to save user's order plan to SQLite database
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: ElevatedButton.icon(
            onPressed: (isSaving || isLoading) ? null : saveOrder,
            icon: const Icon(Icons.save_outlined),
            label: Text(
              isSaving
                  ? 'Saving order...'
                  : isEditing
                  ? 'Save Changes'
                  : 'Save Order Plan',
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            //informing the user about changes to menu items
            if (isEditing) ...[
              const Text(
                'Editing this order uses current menu names and prices. '
                    'Unavailable items will be removed when changes are saved.',
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 15),
            ],

            const Text(
              'Enter your order budget',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            //user input for budget
            TextField(
              controller: budgetController,
              onChanged: (value){
                setState(() {

                });
              },
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                prefixText: '\$ ',
                hintText: 'Enter order cost target',
              ),
            ),
            const SizedBox(height: 25),
            const Text(
              'Select order date',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),
            //button opens the date selection
            Center(
              child: ElevatedButton.icon(
                  onPressed: selectDate,
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: Text(
                    selectedDate == null
                        ? 'Select Date'
                        : '${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}',
                  ),
              ),
            ),
            const SizedBox(height: 25),
            //displaying the order total and remaining budget
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: const Color(0xFFFFECB3),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Order total: \$${calculateOrderTotal().toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Remaining budget: \$${remainingBudget().toStringAsFixed(2)}',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: remainingBudget() < 0
                            ? Colors.red
                            : Colors.green
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 25),
            const Text(
              'Select menu items for your order',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            //displaying the menu items
            if(isLoading)
              const Center(child: CircularProgressIndicator())
            else if(menuItems.isEmpty)
              const Center(child: Text('No menu items currently available'))
            else
              ...menuItems.map((item){
                final int itemID = item['id'] as int;
                final double price = (item['price'] as num).toDouble();
                return Card(
                  color: const Color(0xFFFFECB3),
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  child: CheckboxListTile(
                    title: Text(
                      item['name'],
                      style: const TextStyle(fontSize: 18),
                    ),
                    subtitle: Text(
                      '\$${price.toStringAsFixed(2)}',
                    ),
                    value: selectedItems.contains(itemID),
                    activeColor: const Color(0xFFDA291C),
                    onChanged: (bool? selected) {
                      selectMenuItems(itemID, price, selected);
                    },
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
