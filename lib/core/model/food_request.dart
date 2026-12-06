enum FoodRequest {
  apple('りんご'),
  strawberry('いちご'),
  cake('ケーキ');

  const FoodRequest(this.label);
  final String label;

  String get prompt => '$labelが たべたいな！';
}
