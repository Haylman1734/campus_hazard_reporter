import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'data.dart';
import 'models.dart';
import 'database_helper.dart';

// This screen is used for BOTH creating and editing.
// If a hazard is given, we are editing. If not, we are creating a new one.
class HazardFormScreen extends StatefulWidget {
  final Hazard? hazard;

  HazardFormScreen({this.hazard});

  @override
  State<HazardFormScreen> createState() => _HazardFormScreenState();
}

class _HazardFormScreenState extends State<HazardFormScreen> {
  final formKey = GlobalKey<FormState>();
  DatabaseHelper dbHelper = DatabaseHelper();

  TextEditingController titleController = TextEditingController();
  TextEditingController locationController = TextEditingController();
  TextEditingController descriptionController = TextEditingController();

  List<Category> categories = []; // loaded from the database
  int? selectedCategoryId;
  String selectedSeverity = 'Medium';
  String selectedStatus = 'Open';

  bool isEditing = false;
  bool loadingLocation = false;

  @override
  void initState() {
    super.initState();
    // If we received a hazard, fill the form with its details
    if (widget.hazard != null) {
      isEditing = true;
      titleController.text = widget.hazard!.title;
      locationController.text = widget.hazard!.location;
      descriptionController.text = widget.hazard!.description;
      selectedCategoryId = widget.hazard!.categoryId;
      selectedSeverity = widget.hazard!.severity;
      selectedStatus = widget.hazard!.status;
    }
    loadCategories();
  }

  // Gets the category list from the database for the dropdown
  Future<void> loadCategories() async {
    List<Category> list = await dbHelper.getCategories();
    setState(() {
      categories = list;
      if (selectedCategoryId == null && list.isNotEmpty) {
        selectedCategoryId = list[0].id;
      }
    });
  }

  void showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  // DEVICE FEATURE: fills the location box using the phone's GPS
  Future<void> getCurrentLocation() async {
    // 1. Is location (GPS) switched on in the phone?
    bool serviceOn = await Geolocator.isLocationServiceEnabled();
    if (!serviceOn) {
      showMessage('Location is turned off. Please turn on GPS or type the location.');
      return;
    }

    // 2. Do we have permission? If not, ask the user
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    // 3. The user said no: the app still works, they type the location
    if (permission == LocationPermission.denied) {
      showMessage('Location permission refused. You can type the location instead.');
      return;
    }

    // 4. The user said "don't ask again": only the phone settings can change it
    if (permission == LocationPermission.deniedForever) {
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Location permission needed'),
          content: Text('Location is blocked for this app. Open settings to allow it, or type the location instead.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Geolocator.openAppSettings();
                Navigator.pop(context);
              },
              child: Text('Open Settings'),
            ),
          ],
        ),
      );
      return;
    }

    // 5. Permission granted: get the position
    setState(() {
      loadingLocation = true;
    });
    try {
      Position position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      locationController.text =
          '${position.latitude.toStringAsFixed(5)}, ${position.longitude.toStringAsFixed(5)}';
    } catch (e) {
      showMessage('Could not get your location. Please type it instead.');
    }
    if (!mounted) return;
    setState(() {
      loadingLocation = false;
    });
  }

  // CREATE
  Future<void> createHazard() async {
    try {
      Hazard newHazard = Hazard(
        title: titleController.text,
        location: locationController.text,
        description: descriptionController.text,
        severity: selectedSeverity,
        status: 'Open',
        categoryId: selectedCategoryId!,
      );
      await dbHelper.insertHazard(newHazard);
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      showMessage('Could not save the report. Please try again.');
    }
  }

  // UPDATE
  Future<void> updateHazard() async {
    try {
      Hazard updated = Hazard(
        id: widget.hazard!.id,
        title: titleController.text,
        location: locationController.text,
        description: descriptionController.text,
        severity: selectedSeverity,
        status: selectedStatus,
        categoryId: selectedCategoryId!,
      );
      await dbHelper.updateHazard(updated);
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      showMessage('Could not update the report. Please try again.');
    }
  }

  // DELETE
  Future<void> deleteHazard() async {
    try {
      await dbHelper.deleteHazard(widget.hazard!.id!);
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      showMessage('Could not delete the report. Please try again.');
    }
  }

  void saveHazard() {
    if (formKey.currentState!.validate()) {
      if (isEditing) {
        updateHazard();
      } else {
        createHazard();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Report' : 'Report a Hazard'),
        actions: [
          if (isEditing)
            IconButton(
              icon: Icon(Icons.delete),
              onPressed: deleteHazard,
            ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 600),
            child: Form(
              key: formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: titleController,
                    decoration: InputDecoration(
                      labelText: 'Hazard Title',
                      prefixIcon: Icon(Icons.title),
                    ),
                    validator: (value) {
                      if (value == null || value.length < 5) {
                        return 'Title must be at least 5 characters';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: 15),
                  TextFormField(
                    controller: locationController,
                    decoration: InputDecoration(
                      labelText: 'Location (e.g. Block A, Level 2)',
                      prefixIcon: Icon(Icons.place),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter the location';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: 15),

                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: loadingLocation ? null : getCurrentLocation,
                      icon: loadingLocation
                          ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(Icons.my_location),
                      label: Text(loadingLocation ? 'Getting location...' : 'Use my current location'),
                    ),
                  ),
                  SizedBox(height: 15),

                  // Show a loading circle until the categories are loaded
                  if (categories.isEmpty)
                    CircularProgressIndicator()
                  else
                    DropdownButtonFormField<int>(
                      value: selectedCategoryId,
                      decoration: InputDecoration(
                        labelText: 'Category',
                        prefixIcon: Icon(Icons.category),
                      ),
                      items: categories.map((item) {
                        return DropdownMenuItem(value: item.id, child: Text(item.name));
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          selectedCategoryId = value;
                        });
                      },
                    ),
                  SizedBox(height: 15),
                  DropdownButtonFormField<String>(
                    value: selectedSeverity,
                    decoration: InputDecoration(
                      labelText: 'Severity',
                      prefixIcon: Icon(Icons.priority_high),
                    ),
                    items: severities.map((item) {
                      return DropdownMenuItem(value: item, child: Text(item));
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        selectedSeverity = value!;
                      });
                    },
                  ),
                  SizedBox(height: 15),
                  TextFormField(
                    controller: descriptionController,
                    maxLines: 4,
                    decoration: InputDecoration(
                      labelText: 'Description',
                      alignLabelWithHint: true,
                    ),
                    validator: (value) {
                      if (value == null || value.length < 10) {
                        return 'Please describe the hazard (at least 10 characters)';
                      }
                      return null;
                    },
                  ),

                  // Status can only be changed when editing
                  if (isEditing) ...[
                    SizedBox(height: 15),
                    DropdownButtonFormField<String>(
                      value: selectedStatus,
                      decoration: InputDecoration(
                        labelText: 'Status',
                        prefixIcon: Icon(Icons.flag),
                      ),
                      items: statuses.map((item) {
                        return DropdownMenuItem(value: item, child: Text(item));
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          selectedStatus = value!;
                        });
                      },
                    ),
                  ],

                  SizedBox(height: 25),
                  ElevatedButton(
                    onPressed: saveHazard,
                    child: Text(isEditing ? 'Save Changes' : 'Submit Report'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
