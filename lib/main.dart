import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:photo_view/photo_view.dart';

void main() {
  runApp(DailyLedgerApp());
}

class DailyLedgerApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Daily Ledger',
      theme: ThemeData(primarySwatch: Colors.teal),
      home: TourSelectionScreen(),
    );
  }
}

class TourSelectionScreen extends StatefulWidget {
  @override
  _TourSelectionScreenState createState() => _TourSelectionScreenState();
}

class _TourSelectionScreenState extends State<TourSelectionScreen> {
  Map<String, List<Map<String, dynamic>>> tours = {};
  Map<String, List<Map<String, dynamic>>> tourAdvances = {};
  Map<String, List<Map<String, dynamic>>> tourTransportations = {};
  Map<String, List<Map<String, dynamic>>> tourHotels = {};
  Map<String, List<Map<String, dynamic>>> tourFoods = {};
  Map<String, List<Map<String, dynamic>>> tourLocalConveyances = {};
  Map<String, List<Map<String, dynamic>>> tourMiscellaneous = {};

  @override
  void initState() {
    super.initState();
    _loadTours();
  }

  Future<void> _loadTours() async {
    final dir = await getApplicationDocumentsDirectory();
    final files = dir.listSync();

    for (var file in files) {
      if (file is File && file.path.endsWith('.json')) {
        try {
          final content = await file.readAsString();
          final data = json.decode(content);

          setState(() {
            final tourName = file.uri.pathSegments.last.replaceAll('.json', '');
            tours[tourName] = [];
            tourAdvances[tourName] =
                List<Map<String, dynamic>>.from(data['advances'] ?? []);
            tourTransportations[tourName] =
                List<Map<String, dynamic>>.from(data['transportations'] ?? []);
            tourHotels[tourName] =
                List<Map<String, dynamic>>.from(data['hotels'] ?? []);
            tourFoods[tourName] =
                List<Map<String, dynamic>>.from(data['foods'] ?? []);
            tourLocalConveyances[tourName] =
                List<Map<String, dynamic>>.from(data['localConveyances'] ?? []);
            tourMiscellaneous[tourName] =
                List<Map<String, dynamic>>.from(data['miscellaneous'] ?? []);
          });
        } catch (e) {
          print('Error loading tour file ${file.path}: $e');
        }
      }
    }
  }

  Future<void> _saveTours() async {
    for (final tour in tours.keys) {
      await _saveTour(tour);
    }
  }

  Future<void> _saveTour(String name) async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/$name.json');

    final data = {
      'advances': tourAdvances[name] ?? [],
      'transportations': tourTransportations[name] ?? [],
      'hotels': tourHotels[name] ?? [],
      'foods': tourFoods[name] ?? [],
      'localConveyances': tourLocalConveyances[name] ?? [],
      'miscellaneous': tourMiscellaneous[name] ?? [],
    };

    await file.writeAsString(json.encode(data));
  }

  void _addTour() {
    final controller = TextEditingController();
    final amountController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New Tour'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller,
              decoration: const InputDecoration(labelText: 'Tour Name'),
            ),
            TextField(
              controller: amountController,
              decoration: const InputDecoration(labelText: 'Initial Advance Amount'),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              final name = controller.text.trim();
              final amount = double.tryParse(amountController.text.trim()) ?? 0.0;
              if (name.isNotEmpty) {
                final now = DateTime.now();
                setState(() {
                  tours[name] = [];
                  // Initialize advances with one entry
                  tourAdvances[name] = [
                    {'amount': amount, 'date': DateFormat('yyyy-MM-dd').format(now)}
                  ];
                  tourTransportations[name] = [];
                  tourHotels[name] = [];
                  tourFoods[name] = [];
                  tourLocalConveyances[name] = [];
                  tourMiscellaneous[name] = [];
                });
                _saveTour(name);
                Navigator.pop(context);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _editTour(String oldName) async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/$oldName.json');
    List<Map<String, dynamic>> advances = [];
    if (await file.exists()) {
      try {
        final content = jsonDecode(await file.readAsString());
        if (content['advances'] != null && (content['advances'] as List).isNotEmpty) {
          advances = List<Map<String, dynamic>>.from(content['advances']);
        }
      } catch (e) {
        print('Error reading advances for tour $oldName: $e');
      }
    }

    final nameController = TextEditingController(text: oldName);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Edit Tour"),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(labelText: 'Tour Name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final newName = nameController.text.trim();
              if (newName.isNotEmpty) {
                final removed = {
                  'tour': tours.remove(oldName),
                  'advances': tourAdvances.remove(oldName),
                  'transportations': tourTransportations.remove(oldName),
                  'hotels': tourHotels.remove(oldName),
                  'foods': tourFoods.remove(oldName),
                  'localConveyances': tourLocalConveyances.remove(oldName),
                  'miscellaneous': tourMiscellaneous.remove(oldName),
                };
                tours[newName] = removed['tour'] ?? [];
                tourAdvances[newName] = removed['advances'] ?? advances;
                tourTransportations[newName] = removed['transportations'] ?? [];
                tourHotels[newName] = removed['hotels'] ?? [];
                tourFoods[newName] = removed['foods'] ?? [];
                tourLocalConveyances[newName] = removed['localConveyances'] ?? [];
                tourMiscellaneous[newName] = removed['miscellaneous'] ?? [];
                _saveTour(newName);
                _deleteTour(oldName);
                Navigator.pop(context);
              }
            },
            child: const Text('Save'),
          )
        ],
      ),
    );
  }

  void _deleteTour(String name) async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/$name.json');
    if (await file.exists()) await file.delete();
    setState(() {
      tours.remove(name);
      tourAdvances.remove(name);
      tourTransportations.remove(name);
      tourHotels.remove(name);
      tourFoods.remove(name);
      tourLocalConveyances.remove(name);
      tourMiscellaneous.remove(name);
    });
  }

  Future<void> _exportCSVWithImages(String tourName) async {
    Directory? downloadsDir;
    if (Platform.isAndroid) {
      downloadsDir = Directory('/storage/emulated/0/Download');
    } else {
      downloadsDir = await getDownloadsDirectory();
    }
    if (downloadsDir == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Cannot access Downloads')));
      }
      return;
    }

    final tourFolder = Directory('${downloadsDir.path}/$tourName');
    if (!(await tourFolder.exists())) {
      await tourFolder.create(recursive: true);
    }

    final file = File('${tourFolder.path}/$tourName.csv');
    final advances = tourAdvances[tourName] ?? [];

    final categoriesMap = {
      'Transportations': tourTransportations[tourName] ?? [],
      'Hotels': tourHotels[tourName] ?? [],
      'Foods': tourFoods[tourName] ?? [],
      'Local Conveyances': tourLocalConveyances[tourName] ?? [],
      'Miscellaneous': tourMiscellaneous[tourName] ?? [],
    };

    // Copy images into folder
    for (var categoryEntry in categoriesMap.entries) {
      final categoryName = categoryEntry.key;
      final transactions = categoryEntry.value;
      for (int i = 0; i < transactions.length; i++) {
        List<String> imagePaths = List<String>.from(transactions[i]['imagePaths'] ?? []);
        for (int j = 0; j < imagePaths.length; j++) {
          final srcPath = imagePaths[j];
          final srcFile = File(srcPath);
          if (await srcFile.exists()) {
            final ext = srcFile.path.split('.').last;
            final newName = '${categoryName}_$i\_$j.$ext';
            final newFile = File('${tourFolder.path}/$newName');
            try {
              await srcFile.copy(newFile.path);
              imagePaths[j] = newFile.path;
            } catch (e) {
              print('Copy failed: $e');
            }
          }
        }
        transactions[i]['imagePaths'] = imagePaths;
      }
    }

    final buffer = StringBuffer();
    buffer.writeln('Tour:,$tourName');
    buffer.writeln('Date,Advance Amount');
    for (var adv in advances) {
      buffer.writeln('${adv['date']},${adv['amount']}');
    }
    buffer.writeln('');

    for (var categoryEntry in categoriesMap.entries) {
      buffer.writeln('${categoryEntry.key}:');
      buffer.writeln('No.,Date,Time,Amount,Reason,Image Paths');
      final list = categoryEntry.value;
      for (int i = 0; i < list.length; i++) {
        final item = list[i];
        final imgPaths = (item['imagePaths'] as List<dynamic>? ?? []).join(';');
        buffer.writeln('${i + 1},${item['date'] ?? ''},${item['time'] ?? ''},${item['amount'] ?? ''},${item['reason'] ?? ''},$imgPaths');
      }
      buffer.writeln('');
    }

    final totalAdvance = advances.fold<double>(0,
        (sum, adv) => sum + (adv['amount'] is num ? (adv['amount'] as num).toDouble() : 0.0));
    final totalSpent = categoriesMap.values
        .expand((txns) => txns)
        .fold<double>(
          0,
          (sum, tx) =>
              sum + (tx['amount'] is num ? (tx['amount'] as num).toDouble() : 0.0),
        );
    final balance = totalAdvance - totalSpent;

    buffer.writeln('Total Advance:,${totalAdvance.toStringAsFixed(2)}');
    buffer.writeln('Total Expenses:,${totalSpent.toStringAsFixed(2)}');
    buffer.writeln('Remaining Balance:,${balance.toStringAsFixed(2)}');

    await file.writeAsString(buffer.toString());

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Exported CSV and images to ${tourFolder.path}')),
      );
    }
  }

  String _spentText(String text) => text; // helper

  String _spentTextForCategory(Map<String, List<Map<String, dynamic>>> categoryMap, String tour) {
    final list = categoryMap[tour];
    if (list == null || list.isEmpty) return "Spent: ₹0.00";
    final total = list.fold<double>(0, (a, b) => a + (b['amount'] ?? 0));
    return "Spent: ₹${total.toStringAsFixed(2)}";
  }

  String _totalAdvanceText(String tour) {
    final advances = tourAdvances[tour];
    if (advances == null || advances.isEmpty) return "Total Advance: ₹0.00";
    final total = advances.fold<double>(0, (a, b) => a + (b['amount'] ?? 0));
    return "Total Advance: ₹${total.toStringAsFixed(2)}";
  }

  void _openAdvancesScreen(String tour) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AdvancesScreen(
          advances: List<Map<String, dynamic>>.from(tourAdvances[tour] ?? []),
          onAddAdvance: (amount, date) {
            setState(() {
              tourAdvances[tour] ??= [];
              tourAdvances[tour]!.add({
                'amount': amount,
                'date': DateFormat('yyyy-MM-dd').format(date),
              });
            });
            _saveTour(tour);
          },
          onEditAdvance: (index, amount, date) {
            setState(() {
              if (tourAdvances[tour] != null && index < tourAdvances[tour]!.length) {
                tourAdvances[tour]![index] = {
                  'amount': amount,
                  'date': DateFormat('yyyy-MM-dd').format(date),
                };
              }
            });
            _saveTour(tour);
          },
          onDeleteAdvance: (index) {
            setState(() {
              if (tourAdvances[tour] != null && index < tourAdvances[tour]!.length) {
                tourAdvances[tour]!.removeAt(index);
              }
            });
            _saveTour(tour);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Select Tour')),
      body: ListView(
        padding: const EdgeInsets.all(8),
        children: tours.keys.map((tour) {
          final totalAdvance =
              tourAdvances[tour]?.fold<double>(0, (a, b) => a + (b['amount'] ?? 0)) ?? 0;
          double totalSpent = 0;
          totalSpent += tourTransportations[tour]
                  ?.fold<double>(0, (a, b) => a + (b['amount'] ?? 0)) ??
              0;
          totalSpent += tourHotels[tour]?.fold<double>(0, (a, b) => a + (b['amount'] ?? 0)) ?? 0;
          totalSpent += tourFoods[tour]?.fold<double>(0, (a, b) => a + (b['amount'] ?? 0)) ?? 0;
          totalSpent += tourLocalConveyances[tour]?.fold<double>(0, (a, b) => a + (b['amount'] ?? 0)) ?? 0;
          totalSpent += tourMiscellaneous[tour]?.fold<double>(0, (a, b) => a + (b['amount'] ?? 0)) ?? 0;

          final balance = totalAdvance - totalSpent;

          return Card(
            margin: const EdgeInsets.symmetric(vertical: 10),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      tour,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
                    ),
                    subtitle: Text(
                      'Balance: ₹${balance.toStringAsFixed(2)}',
                      style: const TextStyle(fontSize: 14),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          onPressed: () => _exportCSVWithImages(tour),
                          icon: const Icon(Icons.download),
                        ),
                        IconButton(
                          onPressed: () => _editTour(tour),
                          icon: const Icon(Icons.edit),
                        ),
                        IconButton(
                          onPressed: () => _deleteTour(tour),
                          icon: const Icon(Icons.delete),
                        ),
                      ],
                    ),
                  ),

                  _buildCategoryButton(
                    icon: Icons.monetization_on,
                    label: 'Advances',
                    spentText: _totalAdvanceText(tour),
                    onPressed: () => _openAdvancesScreen(tour),
                    color: Colors.teal.shade300,
                  ),

                  _buildCategoryButton(
                    icon: Icons.directions_bus,
                    label: 'Transportation',
                    spentText: _spentTextForCategory(tourTransportations, tour),
                    onPressed: () => _openCategoryScreen(tour, tourTransportations, 'Transportation'),
                  ),
                  _buildCategoryButton(
                    icon: Icons.hotel,
                    label: 'Hotel',
                    spentText: _spentTextForCategory(tourHotels, tour),
                    onPressed: () => _openCategoryScreen(tour, tourHotels, 'Hotel'),
                    color: Colors.deepPurple.shade700,
                  ),
                  _buildCategoryButton(
                    icon: Icons.restaurant,
                    label: 'Food',
                    spentText: _spentTextForCategory(tourFoods, tour),
                    onPressed: () => _openCategoryScreen(tour, tourFoods, 'Food'),
                    color: Colors.orange.shade700,
                  ),
                  _buildCategoryButton(
                    icon: Icons.local_taxi,
                    label: 'Local Conveyance',
                    spentText: _spentTextForCategory(tourLocalConveyances, tour),
                    onPressed: () => _openCategoryScreen(tour, tourLocalConveyances, 'Local Conveyance'),
                    color: Colors.green.shade700,
                  ),
                  _buildCategoryButton(
                    icon: Icons.more_horiz,
                    label: 'Miscellaneous',
                    spentText: _spentTextForCategory(tourMiscellaneous, tour),
                    onPressed: () => _openCategoryScreen(tour, tourMiscellaneous, 'Miscellaneous'),
                    color: Colors.blueGrey.shade700,
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addTour,
        icon: const Icon(Icons.add),
        label: const Text('Add Tour'),
      ),
    );
  }

  Widget _buildCategoryButton({
    required IconData icon,
    required String label,
    required String spentText,
    Color? color,
    required VoidCallback onPressed,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: ElevatedButton.icon(
        icon: Icon(icon, color: Colors.black),
        label: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w600, fontSize: 16),
            ),
            Text(
              spentText,
              style: const TextStyle(color: Colors.black54, fontSize: 12),
            ),
          ],
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: color ?? Colors.teal.shade100,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
          minimumSize: const Size(double.infinity, 60),
          alignment: Alignment.centerLeft,
          elevation: 0,
        ),
        onPressed: onPressed,
      ),
    );
  }

  void _openCategoryScreen(String tour, Map<String, List<Map<String, dynamic>>> categoryMap, String categoryName) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ExpenseScreen(
          title: categoryName,
          expenses: categoryMap[tour] ?? [],
          onAddTransaction: (amount, date, reason) {
            setState(() {
              categoryMap[tour]?.add({
                'amount': amount,
                'reason': reason,
                'date': DateFormat('yyyy-MM-dd').format(date),
                'time': DateFormat('HH:mm:ss').format(date),
                'imagePaths': <String>[],
              });
            });
            _saveTour(tour);
          },
          onEditTransaction: (index) {
            _editExpense(categoryMap[tour]!, index, categoryName);
          },
          onDeleteTransaction: (index) {
            _deleteExpense(categoryMap[tour]!, index);
          },
          onUpload: (index) async {
            await _pickImages(categoryMap[tour]!, index);
          },
          buildImagePreview: (int transIndex, int imgIndex, String path) =>
              _imagePreview(categoryMap[tour]!, transIndex, imgIndex, path),
        ),
      ),
    );
  }

  void _editExpense(List<Map<String, dynamic>> categoryList, int index, String categoryName) {
    final controllerAmt = TextEditingController(text: categoryList[index]['amount']?.toString() ?? '');
    final controllerReason = TextEditingController(text: categoryList[index]['reason'] ?? '');
    DateTime selectedDate = DateTime.tryParse(categoryList[index]['date'] ?? '') ?? DateTime.now();

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: Text('Edit $categoryName Transaction'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: controllerAmt,
                    decoration: const InputDecoration(labelText: 'Amount'),
                    keyboardType: TextInputType.number,
                  ),
                  TextField(
                    controller: controllerReason,
                    decoration: const InputDecoration(labelText: 'Reason'),
                  ),
                  Row(
                    children: [
                      Text('Date: ${DateFormat('yyyy-MM-dd').format(selectedDate)}'),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.calendar_today),
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: selectedDate,
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                          );
                          if (picked != null) {
                            setDialogState(() {
                              selectedDate = picked;
                            });
                          }
                        },
                      ),
                    ],
                  )
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                ElevatedButton(
                  onPressed: () {
                    final amt = double.tryParse(controllerAmt.text.trim()) ?? 0;
                    final rsn = controllerReason.text.trim();
                    if (amt > 0 && rsn.isNotEmpty) {
                      setState(() {
                        categoryList[index]['amount'] = amt;
                        categoryList[index]['reason'] = rsn;
                        categoryList[index]['date'] = DateFormat('yyyy-MM-dd').format(selectedDate);
                        categoryList[index]['time'] = DateFormat('HH:mm:ss').format(selectedDate);
                      });
                      _saveTours();
                      Navigator.pop(ctx);
                    }
                  },
                  child: const Text('Save'),
                )
              ],
            );
          },
        );
      },
    );
  }

  void _deleteExpense(List<Map<String, dynamic>> categoryList, int index) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Delete Transaction'),
          content: const Text('Are you sure you want to delete this transaction?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  categoryList.removeAt(index);
                });
                _saveTours();
                Navigator.pop(ctx);
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _pickImages(List<Map<String, dynamic>> categoryList, int index) async {
    try {
      final picker = ImagePicker();
      final pickedFiles = await picker.pickMultiImage(
        maxWidth: 1000,
        maxHeight: 1000,
        imageQuality: 85,
      );
      if (pickedFiles != null && pickedFiles.isNotEmpty) {
        setState(() {
          final images = List<String>.from(categoryList[index]['imagePaths'] ?? []);
          images.addAll(pickedFiles.map((p) => p.path));
          categoryList[index]['imagePaths'] = images;
        });
        _saveTours();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Picking images failed: $e')),
        );
      }
    }
  }

  Future<void> _replaceImage(List<Map<String, dynamic>> categoryList, int transIdx, int imgIdx) async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1000,
        maxHeight: 1000,
        imageQuality: 85,
      );
      if (pickedFile != null) {
        setState(() {
          final images = List<String>.from(categoryList[transIdx]['imagePaths'] ?? []);
          if (imgIdx >= 0 && imgIdx < images.length) {
            images[imgIdx] = pickedFile.path;
            categoryList[transIdx]['imagePaths'] = images;
          }
        });
        _saveTours();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Replacing image failed: $e')),
        );
      }
    }
  }

  void _removeImage(List<Map<String, dynamic>> categoryList, int transIdx, int imgIdx) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Remove Image'),
          content: const Text('Are you sure to remove this image?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  final images = List<String>.from(categoryList[transIdx]['imagePaths'] ?? []);
                  if (imgIdx >= 0 && imgIdx < images.length) {
                    images.removeAt(imgIdx);
                    categoryList[transIdx]['imagePaths'] = images;
                  }
                });
                _saveTours();
                Navigator.pop(ctx);
              },
              child: const Text('Remove'),
            )
          ],
        );
      },
    );
  }

  Widget _imagePreview(List<Map<String, dynamic>> categoryList, int transIdx, int imgIdx, String path) {
    final file = File(path);
    if (!file.existsSync()) return const SizedBox.shrink();

    return Stack(
      children: [
        GestureDetector(
          onTap: () => _openImageFullScreen(path),
          onLongPress: () => _replaceImage(categoryList, transIdx, imgIdx),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Image.file(file, width: 70, height: 70, fit: BoxFit.cover),
          ),
        ),
        Positioned(
          right: 0,
          top: 0,
          child: InkWell(
            onTap: () => _removeImage(categoryList, transIdx, imgIdx),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, color: Colors.white, size: 18),
            ),
          ),
        ),
      ],
    );
  }

  void _openImageFullScreen(String path) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => FullscreenImageViewer(imagePath: path)),
    );
  }
}

class AdvancesScreen extends StatefulWidget {
  final List<Map<String, dynamic>> advances;
  final Function(double amount, DateTime date) onAddAdvance;
  final Function(int index, double amount, DateTime date) onEditAdvance;
  final Function(int index) onDeleteAdvance;

  const AdvancesScreen({
    Key? key,
    required this.advances,
    required this.onAddAdvance,
    required this.onEditAdvance,
    required this.onDeleteAdvance,
  }) : super(key: key);

  @override
  _AdvancesScreenState createState() => _AdvancesScreenState();
}

class _AdvancesScreenState extends State<AdvancesScreen> {
  void _showAddAdvanceDialog() {
    final amountController = TextEditingController();
    DateTime selectedDate = DateTime.now();

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(builder: (ctx, setDialogState) {
          return AlertDialog(
            title: const Text('Add Advance'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: amountController,
                  decoration: const InputDecoration(labelText: 'Amount'),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text('Date: ${DateFormat('yyyy-MM-dd').format(selectedDate)}'),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.calendar_today),
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: selectedDate,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) {
                          setDialogState(() {
                            selectedDate = picked;
                          });
                        }
                      },
                    )
                  ],
                )
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () {
                  final amount = double.tryParse(amountController.text.trim()) ?? 0;
                  if (amount > 0) {
                    widget.onAddAdvance(amount, selectedDate);
                    Navigator.pop(ctx);
                  }
                },
                child: const Text('Add'),
              )
            ],
          );
        });
      },
    );
  }

  void _showEditAdvanceDialog(int index) {
    if (index < 0 || index >= widget.advances.length) return;

    final amountController = TextEditingController(text: widget.advances[index]['amount']?.toString() ?? '');
    DateTime selectedDate = DateTime.tryParse(widget.advances[index]['date'] ?? '') ?? DateTime.now();

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(builder: (ctx, setDialogState) {
          return AlertDialog(
            title: const Text('Edit Advance'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: amountController,
                  decoration: const InputDecoration(labelText: 'Amount'),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text('Date: ${DateFormat('yyyy-MM-dd').format(selectedDate)}'),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.calendar_today),
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: selectedDate,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) {
                          setDialogState(() {
                            selectedDate = picked;
                          });
                        }
                      },
                    )
                  ],
                )
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () {
                  final amount = double.tryParse(amountController.text.trim()) ?? 0;
                  if (amount > 0) {
                    widget.onEditAdvance(index, amount, selectedDate);
                    Navigator.pop(ctx);
                  }
                },
                child: const Text('Save'),
              )
            ],
          );
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final advances = widget.advances;

    return Scaffold(
      appBar: AppBar(title: const Text('Advances')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddAdvanceDialog,
        icon: const Icon(Icons.add),
        label: const Text('Add Advance'),
      ),
      body: advances.isEmpty
          ? const Center(child: Text('No advances added'))
          : ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: advances.length,
              itemBuilder: (context, index) {
                final adv = advances[index];
                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  child: ListTile(
                    title: Text('₹${adv['amount']}'),
                    subtitle: Text('${adv['date']}'),
                    trailing: Wrap(
                      spacing: 8,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit),
                          onPressed: () => _showEditAdvanceDialog(index),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete),
                          onPressed: () => widget.onDeleteAdvance(index),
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

class ExpenseScreen extends StatefulWidget {
  final String title;
  final List<Map<String, dynamic>> expenses;
  final Function(double amount, DateTime date, String reason) onAddTransaction;
  final Function(int) onEditTransaction;
  final Function(int) onDeleteTransaction;
  final Future<void> Function(int) onUpload;
  final Widget Function(int, int, String) buildImagePreview;

  const ExpenseScreen({
    Key? key,
    required this.title,
    required this.expenses,
    required this.onAddTransaction,
    required this.onEditTransaction,
    required this.onDeleteTransaction,
    required this.onUpload,
    required this.buildImagePreview,
  }) : super(key: key);

  @override
  _ExpenseScreenState createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends State<ExpenseScreen> {
  void _showAddExpenseDialog() {
    final amountController = TextEditingController();
    final reasonController = TextEditingController();
    DateTime selectedDate = DateTime.now();

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(builder: (ctx, setDialogState) {
          return AlertDialog(
            title: Text('Add ${widget.title} Transaction'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: amountController,
                  decoration: const InputDecoration(labelText: 'Amount'),
                  keyboardType: TextInputType.number,
                ),
                TextField(
                  controller: reasonController,
                  decoration: const InputDecoration(labelText: 'Reason'),
                ),
                Row(
                  children: [
                    Text('Date: ${DateFormat('yyyy-MM-dd').format(selectedDate)}'),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.calendar_today),
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: selectedDate,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) {
                          setDialogState(() {
                            selectedDate = picked;
                          });
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () {
                  final amount = double.tryParse(amountController.text.trim()) ?? 0;
                  final reason = reasonController.text.trim();
                  if (amount > 0 && reason.isNotEmpty) {
                    widget.onAddTransaction(amount, selectedDate, reason);
                    Navigator.pop(ctx);
                  }
                },
                child: const Text('Add'),
              ),
            ],
          );
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final expenses = widget.expenses;

    if (expenses.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _showAddExpenseDialog,
          icon: const Icon(Icons.add),
          label: const Text('Add Transaction'),
        ),
        body: Center(
          child: Text(
            'No transactions yet.\nTap + to add.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddExpenseDialog,
        icon: const Icon(Icons.add),
        label: const Text('Add Transaction'),
      ),
      body: ListView.builder(
        itemCount: expenses.length,
        itemBuilder: (ctx, idx) {
          final txn = expenses[idx];
          final images = List<String>.from(txn['imagePaths'] ?? []);
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: ListTile(
              title: Text('₹${txn['amount']} - ${txn['reason']}'),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${txn['date']} ${txn['time']}'),
                  if (images.isNotEmpty)
                    SizedBox(
                      height: 80,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: images.length,
                        itemBuilder: (_, i) => widget.buildImagePreview(idx, i, images[i]),
                      ),
                    ),
                ],
              ),
              trailing: Wrap(
                spacing: 8,
                children: [
                  IconButton(
                    icon: const Icon(Icons.photo_library),
                    tooltip: 'Add Images',
                    onPressed: () async {
                      await widget.onUpload(idx);
                      setState(() {});
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit),
                    onPressed: () => widget.onEditTransaction(idx),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete),
                    onPressed: () => widget.onDeleteTransaction(idx),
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

class FullscreenImageViewer extends StatelessWidget {
  final String imagePath;

  const FullscreenImageViewer({Key? key, required this.imagePath}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final file = File(imagePath);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Image Preview'),
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      backgroundColor: Colors.black,
      body: Center(
        child: file.existsSync()
            ? PhotoView(
                imageProvider: FileImage(file),
                backgroundDecoration: const BoxDecoration(color: Colors.black),
                minScale: PhotoViewComputedScale.contained * 1,
                maxScale: PhotoViewComputedScale.covered * 3,
              )
            : const Text(
                'Image not found',
                style: TextStyle(color: Colors.white),
              ),
      ),
    );
  }
}
