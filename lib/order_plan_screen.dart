import 'package:flutter/material.dart';
import 'database_helper.dart';

class OrderPlanScreen extends StatefulWidget{
  const OrderPlanScreen({super.key});

  @override
  State<OrderPlanScreen> createState() => _OrderPlanScreenState();
}

class _OrderPlanScreenState extends State<OrderPlanScreen>{
  final DatabaseHelper dbHelper = DatabaseHelper();
  final TextEditingController budgetController = TextEditingController();
  DateTime? selectedDate;
  List<Map<String, dynamic>> menuItems = [];
  bool isLoading = true;
  Set<int> selectedItems = {};

  @override
  void initState() {
    super.initState();
    loadMenu();
  }

  //getting the menu items from the SQLite database
  Future<void> loadMenu() async {
    try{
      final items = await dbHelper.getMenuItems();
      if (!mounted) return;
      setState(() {
        menuItems = items;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to load menu items')
        ),
      );
    }
  }

  //getting user budget
  double getOrderBudget(){
    final budget = double.tryParse(budgetController.text);
    if(budget == null || !budget.isFinite || budget < 0){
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

  @override
  void dispose() {
    budgetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Start Order Plan'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
