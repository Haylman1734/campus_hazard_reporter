import 'package:flutter/material.dart';
import 'data.dart';
import 'models.dart';
import 'database_helper.dart';
import 'hazard_form_screen.dart';

class HazardListScreen extends StatefulWidget {
  @override
  State<HazardListScreen> createState() => _HazardListScreenState();
}

class _HazardListScreenState extends State<HazardListScreen> {
  String selectedFilter = 'All';
  DatabaseHelper dbHelper = DatabaseHelper();

  @override
  Widget build(BuildContext context) {
    List<String> filterOptions = ['All', 'Open', 'In Progress', 'Resolved'];

    return Column(
      children: [
        // Filter buttons
        SizedBox(
          height: 55,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.all(10),
            children: [
              for (var option in filterOptions)
                Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(option),
                    selected: selectedFilter == option,
                    onSelected: (value) {
                      setState(() {
                        selectedFilter = option;
                      });
                    },
                  ),
                ),
            ],
          ),
        ),

        // The list is loaded from the database using a FutureBuilder
        Expanded(
          child: FutureBuilder<List<Hazard>>(
            future: dbHelper.getHazards(selectedFilter),
            builder: (context, snapshot) {
              // 1. Loading
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(child: CircularProgressIndicator());
              }

              // 2. Error
              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.error, color: Colors.red, size: 50),
                      SizedBox(height: 10),
                      Text('Something went wrong: ${snapshot.error}'),
                      TextButton(
                        onPressed: () {
                          setState(() {}); // try loading again
                        },
                        child: Text('Try again'),
                      ),
                    ],
                  ),
                );
              }

              List<Hazard> list = snapshot.data ?? [];

              // 3. Empty
              if (list.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.inbox, size: 60, color: Colors.grey),
                      SizedBox(height: 10),
                      Text('No reports found'),
                    ],
                  ),
                );
              }

              // 4. Data
              return ListView.builder(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 90),
                itemCount: list.length,
                itemBuilder: (context, index) {
                  Hazard hazard = list[index];
                  Color severityColor = getSeverityColor(hazard.severity);

                  return Container(
                    margin: EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border(left: BorderSide(color: severityColor, width: 6)),
                      boxShadow: [
                        BoxShadow(color: Colors.black12, blurRadius: 5, offset: Offset(0, 3)),
                      ],
                    ),
                    child: InkWell(
                      onTap: () async {
                        // open the edit screen and reload when we come back
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => HazardFormScreen(hazard: hazard),
                          ),
                        );
                        setState(() {});
                      },
                      child: Padding(
                        padding: EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Icon(Icons.warning, color: severityColor, size: 30),
                            SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    hazard.title,
                                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    '${hazard.location}  |  ${hazard.categoryName}',
                                    style: TextStyle(color: Colors.grey[700]),
                                  ),
                                  SizedBox(height: 6),
                                  Text(
                                    '${hazard.severity} severity  |  ${hazard.status}',
                                    style: TextStyle(
                                      color: severityColor,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_right),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
