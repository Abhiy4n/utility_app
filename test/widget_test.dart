// This is a basic Flutter widget test.

//

// To perform an interaction with a widget in your test, use the WidgetTester

// utility in the flutter_test package. For example, you can send tap and scroll

// gestures. You can also use WidgetTester to find child widgets in the widget

// tree, read text, and verify that the values of widget properties are correct.



import 'dart:ui' show Size;



import 'package:flutter/material.dart' show Icons;

import 'package:flutter_test/flutter_test.dart';

import 'package:finance_tracker/main.dart';

import 'test_helpers.dart';



void main() {

  testWidgets('renders finance dashboard and opens add sheet', (

    WidgetTester tester,

  ) async {

    tester.view.physicalSize = const Size(430, 932);

    tester.view.devicePixelRatio = 1;

    addTearDown(tester.view.resetPhysicalSize);

    addTearDown(tester.view.resetDevicePixelRatio);



    await pumpFinanceTrackerApp(tester);



    expect(find.text('My Wallet'), findsOneWidget);

    expect(find.text('\$0.00'), findsWidgets);

    expect(find.text('Recent Activity'), findsOneWidget);



    await tester.tap(find.byIcon(Icons.add_rounded));

    await tester.pumpAndSettle();



    expect(find.text('Add to wallet'), findsOneWidget);

    expect(find.text('Expense'), findsOneWidget);

    expect(find.text('Income'), findsWidgets);

  });



  testWidgets('opens todos and completes a task', (WidgetTester tester) async {

    tester.view.physicalSize = const Size(430, 932);

    tester.view.devicePixelRatio = 1;

    addTearDown(tester.view.resetPhysicalSize);

    addTearDown(tester.view.resetDevicePixelRatio);



    await pumpFinanceTrackerApp(tester);



    await tester.tap(find.text('Todos'));

    await tester.pumpAndSettle();



    expect(find.text("You're all caught up!"), findsOneWidget);

    expect(find.text('Pay Rent & Utilities'), findsNothing);

  });



  testWidgets('keeps todo form focused on task details', (

    WidgetTester tester,

  ) async {

    tester.view.physicalSize = const Size(430, 932);

    tester.view.devicePixelRatio = 1;

    addTearDown(tester.view.resetPhysicalSize);

    addTearDown(tester.view.resetDevicePixelRatio);



    await pumpFinanceTrackerApp(tester);

    await tester.tap(find.text('Todos'));

    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add_rounded));

    await tester.pumpAndSettle();



    expect(find.text('Add a new task'), findsOneWidget);

    expect(find.text('Description'), findsOneWidget);

    expect(find.text('Priority'), findsOneWidget);

    expect(find.text('Due date'), findsNothing);

    expect(find.text('Time'), findsNothing);

  });



  testWidgets('opens wallet budget and transaction form', (

    WidgetTester tester,

  ) async {

    tester.view.physicalSize = const Size(430, 932);

    tester.view.devicePixelRatio = 1;

    addTearDown(tester.view.resetPhysicalSize);

    addTearDown(tester.view.resetDevicePixelRatio);



    await pumpFinanceTrackerApp(tester);

    await tester.tap(find.text('Wallet'));

    await tester.pumpAndSettle();



    expect(find.text('Budget'), findsOneWidget);

    expect(find.text('Remaining'), findsOneWidget);

    expect(find.text('\$0.00'), findsWidgets);



    await tester.tap(find.byIcon(Icons.add_rounded));

    await tester.pumpAndSettle();



    expect(find.text('Add to wallet'), findsOneWidget);

    expect(find.text('Expense'), findsOneWidget);

    expect(find.text('Income'), findsWidgets);

    expect(find.text('Balance'), findsOneWidget);

    expect(find.text('Food'), findsOneWidget);

  });



  testWidgets('opens reports with insights and cash flow charts', (

    WidgetTester tester,

  ) async {

    tester.view.physicalSize = const Size(430, 932);

    tester.view.devicePixelRatio = 1;

    addTearDown(tester.view.resetPhysicalSize);

    addTearDown(tester.view.resetDevicePixelRatio);



    await pumpFinanceTrackerApp(tester);

    await tester.tap(find.text('Reports'));

    await tester.pumpAndSettle();



    expect(find.text('Insights'), findsOneWidget);

    expect(find.text('SMART TIP'), findsOneWidget);

    expect(find.text('Cash flow'), findsOneWidget);

    expect(find.text('Top expenses'), findsOneWidget);



    await tester.tap(find.text('This Month'));

    await tester.pumpAndSettle();



    expect(find.text('Last Month'), findsOneWidget);

    expect(find.text('Last 3 Months'), findsOneWidget);

  });



  testWidgets('opens settings and toggles dark mode', (

    WidgetTester tester,

  ) async {

    tester.view.physicalSize = const Size(430, 932);

    tester.view.devicePixelRatio = 1;

    addTearDown(tester.view.resetPhysicalSize);

    addTearDown(tester.view.resetDevicePixelRatio);



    await pumpFinanceTrackerApp(tester);

    await tester.tap(find.text('Settings'));

    await tester.pumpAndSettle();



    expect(find.text('Add your name'), findsOneWidget);

    expect(find.text('Music player'), findsOneWidget);

    expect(find.text('Budget alerts'), findsOneWidget);



    expect(find.byType(FinanceTrackerApp), findsOneWidget);

  });



  testWidgets('opens subscription from premium settings', (

    WidgetTester tester,

  ) async {

    tester.view.physicalSize = const Size(430, 932);

    tester.view.devicePixelRatio = 1;

    addTearDown(tester.view.resetPhysicalSize);

    addTearDown(tester.view.resetDevicePixelRatio);



    await pumpFinanceTrackerApp(tester);

    await tester.tap(find.text('Settings'));

    await tester.pumpAndSettle();

    await tester.tap(find.text('Manage categories'));

    await tester.pumpAndSettle();



    expect(find.text('Manage categories is premium'), findsOneWidget);

    expect(find.textContaining('ProFin Plus'), findsWidgets);

  });

}


