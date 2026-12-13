// Model class for the categories table
class Category {
  int? id;
  String name;

  Category({this.id, required this.name});

  // Turns the object into a Map so it can be saved in the database
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
    };
  }

  // Turns a Map from the database back into an object
  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: map['id'],
      name: map['name'],
    );
  }
}

// Model class for the hazards table
class Hazard {
  int? id;
  String title;
  String location;
  String description;
  String severity;
  String status;
  int categoryId;
  String? categoryName; // only filled when we read from the database

  Hazard({
    this.id,
    required this.title,
    required this.location,
    required this.description,
    required this.severity,
    required this.status,
    required this.categoryId,
    this.categoryName,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'location': location,
      'description': description,
      'severity': severity,
      'status': status,
      'category_id': categoryId,
    };
  }

  factory Hazard.fromMap(Map<String, dynamic> map) {
    return Hazard(
      id: map['id'],
      title: map['title'],
      location: map['location'],
      description: map['description'],
      severity: map['severity'],
      status: map['status'],
      categoryId: map['category_id'],
      categoryName: map['category_name'],
    );
  }
}
