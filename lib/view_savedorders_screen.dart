import 'package:flutter/material.dart';
import 'database_helper.dart';

class ViewSavedOrdersScreen extends StatefulWidget{
  const ViewSavedOrdersScreen({super.key});

  @override
  State<ViewSavedOrdersScreen> createState() => _ViewSavedOrdersScreenState();
}

class _ViewSavedOrdersScreenState extends State<ViewSavedOrdersScreen>{
  final DatabaseHelper dbHelper = DatabaseHelper();

  List<Map<String, dynamic>> savedOrders = [];
  Map<int, List<Map<String, dynamic>>> orderMenuItems = { };

  DateTime? selectedDate;
  bool isLoading = true;
  bool isSearching = false;
  String? errorMessage;

  @override
  void initState(){
    super.initState();
    loadOrders();
  }

  //getting the user's saved orders
  Future<void> loadOrders({String? date}) async {
    setState(() {
      isLoading = true;
      errorMessage = null;
      isSearching = date != null;
    });
    try{
      final orders = date == null
          ?await dbHelper.getOrders()
          :await dbHelper.getOrdersByDate(date);

      //getting the corresponding menu items listed in order
      final Map<int, List<Map<String, dynamic>>> items = {};
      for(final order in orders){
        final int orderID = order['id'] as int;
        items[orderID] = await dbHelper.getOrderMenuItems(orderID);
      }
      if(!mounted) return;

      setState(() {
        savedOrders = orders;
        orderMenuItems = items;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        errorMessage = 'Cannot retrieve saved orders';
      });
    }
  }

  //calculating the cost of the user's order
  double calculateOrderTotal(int orderID){
    final items = orderMenuItems[orderID] ?? [];
    int totalCost = 0;

    for(final item in items){
      totalCost += ((item['itemCost'] as num) * 100).round();
    }

    return totalCost / 100;
  }

  //calculating the remaining budget
  double remainingBudget(int orderID, double targetCost){
    return ((targetCost * 100).round() - (calculateOrderTotal(orderID) * 100).round()) / 100;
  }

  //allowing user to select a date
  Future<void> selectDate() async{
    final DateTime? date = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? DateTime.now(),
      firstDate: DateTime(2026),
      lastDate: DateTime(2099, 12, 31),
    );

    if(date != null && mounted){
      setState(() {
        selectedDate = date;
      });
    }
  }

  //allowing user to select a date to search through saved orders
  Future<void> searchDate() async {
    if(isLoading) return;
    if(selectedDate == null){
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a date to search'),
        ),
      );
      return;
    }
    final String date = selectedDate!.toIso8601String().split('T')[0];
    await loadOrders(date: date);
  }

  //displaying all saved orders
  Future<void> showAllOrders() async {
    if(isLoading) return;
    setState(() {
      selectedDate = null;
    });
    await loadOrders();
  }

  //displaying user's saved info for each order
  Widget assembleOrderPreview(Map<String, dynamic> order){
    final int orderID = order['id'] as int;
    final double targetCost = (order['targetCost'] as num).toDouble();
    final double totalCost = calculateOrderTotal(orderID);
    final double remaining = remainingBudget(orderID, targetCost);
    final items = orderMenuItems[orderID] ?? [];

    final DateTime date = DateTime.parse(order['date']);

    return Card(
      color: const Color(0xFFFFECB3),
      margin: const EdgeInsets.symmetric(vertical: 5),
      child: ExpansionTile(
          key: ValueKey(orderID),
          title: Text(
            'Order #$orderID',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Date: ${date.day}/${date.month}/${date.year}',
            ),
            Text(
              'Target budget: \$${targetCost.toStringAsFixed(2)}',
            ),
            Text(
              'Order total: \$${totalCost.toStringAsFixed(2)}',
            ),
            Text(
              'Remaining budget: \$${remaining.toStringAsFixed(2)}',
              style: TextStyle(
                color: remaining < 0 ? Colors.red : Colors.green,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        children: [
          const Divider(),
          const Text (
            'Selected Menu Items',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          ...items.map((items){
            return ListTile(
              title: Text(items['itemName']),
              trailing: Text(
                '\$${(items['itemCost'] as num).toStringAsFixed(2)}',
              ),
            );
          }),
        ],
      ),
    );
  }


@override
Widget build(BuildContext context) {
  return Scaffold(
    appBar: AppBar(
      title: const Text('View Order Plans'),
    ),
  body: Padding(
    padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Search orders by date',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),

          //allowing the user to select a search date
          Center(
            child: ElevatedButton.icon(
              onPressed: isLoading ? null : selectDate,
              icon: const Icon(Icons.calendar_month_outlined),
              label: Text(
                selectedDate == null
                  ? 'Select Date'
                  : '${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}',
              ),
            ),
          ),
          const SizedBox(height: 15),

          //searching by date or displaying all saved orders
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: isLoading ? null : searchDate,
                  child: const Text('Search'),
                ),
              ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton(
                  onPressed: isLoading ? null : showAllOrders,
                  child: const Text('Show All'),
                ),
              ),
          ],
        ),
        const SizedBox(height: 15),
        const Divider(),
        const SizedBox(height: 10),

        //displaying the appropriate heading
        Text(
          isSearching ? 'Search Results' : 'Saved Order Plans',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),

        //displaying the retrieved orders
        Expanded(
          child: isLoading
            ? const Center(
              child: CircularProgressIndicator(),
            )
            : errorMessage != null
              ? Center(
                child: Text(errorMessage!),
              )
            : savedOrders.isEmpty
              ? Center(
                child: Text(
                  isSearching
                    ? 'No orders found for the selected date'
                    : 'No saved order plans',
                  textAlign: TextAlign.center,
                ),
              )
            : ListView.builder(
              itemCount: savedOrders.length,
              itemBuilder: (context, index) {
                return assembleOrderPreview(savedOrders[index]);
                },
            ),
          ),
        ],
      ),
    ),
  );
}
}