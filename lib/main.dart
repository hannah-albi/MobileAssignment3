import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});


  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "McDonald's Order Planner",
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFFFC72C),),
        scaffoldBackgroundColor: Colors.white, appBarTheme: const AppBarTheme(backgroundColor: Color(0xFFDA291C),foregroundColor: Colors.white, centerTitle: true,),
      ),
      home: const MyHomePage(),
    );
  }
}

class MyHomePage extends StatelessWidget {
  const MyHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("McDonald's Order Planner"),
        leading: Padding(padding: const EdgeInsets.all(8.0),
          child: Image.asset('assets/mcdcanlogo.png',
            fit: BoxFit.contain,
          ),
        ),
      ),
      body: const Center(child: Text('Start planning your next order!',
        style: TextStyle(fontSize: 24),
        textAlign: TextAlign.center,
      ),
      ),

    );
  }

}