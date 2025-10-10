import 'package:flutter/material.dart';
import 'package:date_picker_timeline/date_picker_timeline.dart' as timeline;
import 'package:nutrition_calender/components/select_items.dart';
import 'package:nutrition_calender/components/data_dummy.dart';
import 'package:date_picker_plus/date_picker_plus.dart' as plus;
import 'package:nutrition_calender/constants/dbhelper.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

Future<Map<String, dynamic>?> getUserData() async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return null;

  final snapshot =
      await FirebaseFirestore.instance.collection('users').doc(user.uid).get();

  return snapshot.data();
}

class NutrientTotals {
  double calories;
  double carbs;
  double proteins;
  double fat;
  double vitaminA;
  double salt;

  NutrientTotals({
    this.calories = 0,
    this.carbs = 0,
    this.proteins = 0,
    this.fat = 0,
    this.vitaminA = 0,
    this.salt = 0,
  });
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String userGoal = 'Stay Healthy';
  double userBMI = 0.0;

  double targetCarbs = 300;
  double targetProteins = 150;
  double targetFat = 80;
  double targetVitamins = 1000;
  double targetSalt = 2300;
  double targetCalories = 2000;

  var selectedDate = DateTime.now();
  var startDate = DateTime.now();

  double caloriesSlider = 0;
  double carbSlider = 0;
  double proteinSlider = 0;
  double fatSlider = 0;
  double vitaminSlider = 0;
  double saltSlider = 0;

  Map<String, NutrientTotals> nutrientTotals = {};

  @override
  void initState() {
    super.initState();
    _initializeData();
    loadUserGoals();
  }

  Future<void> _initializeData() async {
    await _ensureSignedIn();
    _loadNutrientsForDate(selectedDate);
  }

  Future<void> _ensureSignedIn() async {
    final auth = FirebaseAuth.instance;
    if (auth.currentUser == null) {
      await auth.signInAnonymously();
    }
  }
  
  Future<void> loadUserGoals() async {
    final data = await getUserData();
    if (data == null) return;

    final goal = data['Goal'] ?? 'Stay Healthy';
    final height = double.tryParse(data['Height']?.toString() ?? '') ?? 0;
    final weight = double.tryParse(data['Weight']?.toString() ?? '') ?? 0;

    double bmi = 0;
    if (height > 0) {
      bmi = weight / ((height / 100) * (height / 100));
    }

    setState(() {
      userGoal = goal;
      userBMI = bmi;
    });

    _updateTargetNutrients();
  }

  void _updateTargetNutrients() {
    double baseCarbs = 300;
    double baseProteins = 150;
    double baseFat = 80;
    double baseVitamins = 1000;
    double baseSalt = 2300;

    if (userGoal == "Weight Loss") {
      targetCarbs = baseCarbs * 0.8;
      targetProteins = baseProteins * 1.1;
      targetFat = baseFat * 0.8;
      targetCalories = 1800;
    } else if (userGoal == "Weight Gain") {
      targetCarbs = baseCarbs * 1.2;
      targetProteins = baseProteins * 1.2;
      targetFat = baseFat * 1.1;
      targetCalories = 2500;
    } else {
      targetCarbs = baseCarbs;
      targetProteins = baseProteins;
      targetFat = baseFat;
      targetCalories = 2000;
    }

    targetVitamins = baseVitamins;
    targetSalt = baseSalt;

    setState(() {});
  }

  void _loadNutrientsForDate(DateTime date) {
    String cleandate = date.toString().split(' ').first;

    final totals = nutrientTotals[cleandate] ?? NutrientTotals();

    setState(() {
      caloriesSlider = totals.calories;
      carbSlider = totals.carbs;
      proteinSlider = totals.proteins;
      fatSlider = totals.fat;
      vitaminSlider = totals.vitaminA;
      saltSlider = totals.salt;
    });
  }
  Future<void> _updateNutrients(String date) async {
  double calories = 0,
      carbs = 0,
      proteins = 0,
      fat = 0,
      vitaminA = 0,
      salt = 0;

  final et = check[date];
  if (et != null) {
    List<Item> allItems = [
      ...et.breakfast,
      ...et.lunch,
      ...et.dinner,
      ...et.other,
    ];

    for (var item in allItems) {
      if (!item.state) continue;

      final nutrition = await DatabaseHelper().getNutrition(item.name);
      final cleanNutrition = nutrition.map(
        (key, value) => MapEntry(key.trim(), value),
      );

      double factor = (item.amount > 0) ? (item.amount / 100) : 1.0;

      // --- Robust parsing for calories ---
      String? kcalStr = cleanNutrition['Energy (kcal) kJ']?.toString();
      double kcal = 0.0;
      if (kcalStr != null) {
        // Extract kcal from parentheses
        final match = RegExp(r'\((\d+)\)').firstMatch(kcalStr);
        if (match != null) {
          kcal = double.tryParse(match.group(1)!) ?? 0.0;
        } else {
          // fallback: take first number
          kcal = double.tryParse(RegExp(r'\d+').firstMatch(kcalStr)?.group(0) ?? '0') ?? 0.0;
        }
      }

      calories += kcal * factor;
      carbs += (cleanNutrition['Carbohydrate available (g)'] ?? 0).toDouble() * factor;
      proteins += (cleanNutrition['Protein (g)'] ?? 0).toDouble() * factor;
      fat += (cleanNutrition['Fat (g)'] ?? 0).toDouble() * factor;
      vitaminA += (cleanNutrition['Vitamin A (mcg)'] ?? 0).toDouble() * factor;
      salt += (cleanNutrition['Na (mg)'] ?? 0).toDouble() * factor;
    }
  }

  nutrientTotals[date] = NutrientTotals(
    calories: calories,
    carbs: carbs,
    proteins: proteins,
    fat: fat,
    vitaminA: vitaminA,
    salt: salt,
  );

  setState(() {
    caloriesSlider = calories;  
    carbSlider = carbs;
    proteinSlider = proteins;
    fatSlider = fat;
    vitaminSlider = vitaminA;
    saltSlider = salt;
  });
}
  

  @override
  Widget build(BuildContext context) {
    var cleandate = selectedDate.toString().split(' ').first;
    getdate = cleandate;

    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          backgroundColor: Colors.white,
          elevation: 3,
          shadowColor: Colors.black26,
          titleSpacing: 0,
          title: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: timeline.DatePicker(
                      startDate,
                      initialSelectedDate: selectedDate,
                      selectionColor: Colors.blueAccent,
                      selectedTextColor: Colors.white,
                      daysCount: 100,
                      dateTextStyle: const TextStyle(
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      ),
                      dayTextStyle: const TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                      ),
                      monthTextStyle: const TextStyle(
                        color: Colors.black45,
                        fontSize: 12,
                      ),
                      onDateChange: (date) {
                        setState(() {
                          selectedDate = date;
                        });
                        _loadNutrientsForDate(date);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: Colors.blue.shade100,
                    child: IconButton(
                      icon: const Icon(
                        Icons.calendar_today,
                        color: Colors.blueAccent,
                      ),
                      onPressed: () async {
                        final picked = await showDialog<DateTime>(
                          context: context,
                          builder: (context) {
                            return Dialog(
                              insetPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth:
                                      MediaQuery.of(context).size.width * 0.9,
                                  maxHeight:
                                      MediaQuery.of(context).size.height * 0.7,
                                ),
                                child: plus.DatePicker(
                                  minDate: DateTime(2020, 1, 1),
                                  maxDate: DateTime(2030, 12, 31),
                                  initialDate: selectedDate,
                                  onDateSelected: (date) {
                                    Navigator.of(context).pop(date);
                                  },
                                ),
                              ),
                            );
                          },
                        );

                        if (picked != null) {
                          setState(() {
                            startDate = picked;
                            selectedDate = picked;
                          });
                          _loadNutrientsForDate(picked);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                "Goal: $userGoal • BMI: ${userBMI.toStringAsFixed(1)}",
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              margin: const EdgeInsets.only(bottom: 20),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    buildProgressRow(
                      Icons.local_fire_department,
                      'Calories',
                      caloriesSlider,
                      targetCalories,
                      Colors.deepOrange,
                      'kcal',
                    ),
                    buildProgressRow(
                      Icons.local_pizza,
                      'Carbs',
                      carbSlider,
                      targetCarbs,
                      Colors.orange,
                      'g',
                    ),
                    buildProgressRow(
                      Icons.fitness_center,
                      'Proteins',
                      proteinSlider,
                      targetProteins,
                      Colors.blue,
                      'g',
                    ),
                    buildProgressRow(
                      Icons.fastfood,
                      'Fat',
                      fatSlider,
                      targetFat,
                      Colors.red,
                      'g',
                    ),
                    buildProgressRow(
                      Icons.local_hospital,
                      'Vitamin A',
                      vitaminSlider,
                      targetVitamins,
                      Colors.green,
                      'mcg',
                    ),
                    buildProgressRow(
                      Icons.spa,
                      'Salt',
                      saltSlider,
                      targetSalt,
                      Colors.purple,
                      'mg',
                    ),
                  ],
                ),
              ),
            ),
            const Text(
              "Meals",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            buildMealTile("Breakfast", Icons.free_breakfast, cleandate, 0),
            buildMealTile("Lunch", Icons.lunch_dining, cleandate, 1),
            buildMealTile("Dinner", Icons.dinner_dining, cleandate, 2),
            buildMealTile("Other", Icons.restaurant, cleandate, 3),
          ],
        ),
      ),
    );
  }

  Widget buildProgressRow(
    IconData icon,
    String label,
    double value,
    double target,
    Color color,
    String unit,
  ) {
    double maxCapacity = target * 2.5;

    double greenFactor;
    switch (label) {
      case 'Calories':
        greenFactor = 0.45;
        break;
      case 'Carbs':
        greenFactor = 0.45;
        break;
      case 'Proteins':
        greenFactor = 0.25;
        break;
      case 'Fat':
        greenFactor = 0.20;
        break;
      case 'Vitamin A':
        greenFactor = 0.10;
        break;
      case 'Salt':
        greenFactor = 0.10;
        break;
      default:
        greenFactor = 0.2;
    }

    double optimalProgress = greenFactor;
    double actualProgress = (value / maxCapacity).clamp(0, 1);

    return Column(
      children: [
        Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Text(
              "${value.toStringAsFixed(1)} / ${target.toStringAsFixed(0)} $unit",
              style: const TextStyle(fontSize: 16),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Stack(
          children: [
            Container(
              height: 12,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            FractionallySizedBox(
              widthFactor: optimalProgress,
              child: Container(
                height: 12,
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.6),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
            FractionallySizedBox(
              widthFactor: actualProgress,
              child: Container(
                height: 12,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget buildMealTile(String title, IconData icon, String date, int time) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: ListTile(
        leading: Icon(icon, color: Colors.orangeAccent),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 16),
        ),
        trailing: IconButton(
          icon: const Icon(Icons.edit, color: Colors.green),
          onPressed: () {
            showDialog(
              context: context,
              builder: (context) {
                return Dialog(
                  insetPadding: const EdgeInsets.all(16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    height: MediaQuery.of(context).size.height * 0.7,
                    child: SelectItems(
                      date: date,
                      time: time,
                      onUpdate: () => _updateNutrients(date),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
