import 'package:equatable/equatable.dart';

/// One square of the category grid. A sold out tile still opens.
sealed class MenuTile extends Equatable {
  const MenuTile();
}

/// «الوجبات»
final class MealsTile extends MenuTile {
  const MealsTile({required this.soldOut, this.imageUrl});

  final String? imageUrl;
  final bool soldOut;

  @override
  List<Object?> get props => [imageUrl, soldOut];
}

final class CategoryTile extends MenuTile {
  const CategoryTile({
    required this.categoryId,
    required this.name,
    required this.soldOut,
    this.imageUrl,
  });

  final String categoryId;
  final String name;
  final String? imageUrl;
  final bool soldOut;

  @override
  List<Object?> get props => [categoryId, name, imageUrl, soldOut];
}

/// «كل القائمة»
final class AllMenuTile extends MenuTile {
  const AllMenuTile();

  @override
  List<Object> get props => [];
}
