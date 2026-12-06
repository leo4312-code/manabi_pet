import '../model/app_state.dart';
import '../model/room_furniture.dart';
import '../../services/pet_catalog.dart';

/// Pure inventory rules; only AppController commits and saves their results.
class InventoryUpdates {
  static bool owned(AppState s, String id) => switch (id) {
        'ball' => s.hasBall,
        'teddy' => s.hasTeddy,
        'plant' => s.hasPlant,
        'rug' => s.hasRug,
        'lamp' => s.hasLamp,
        _ => s.ownedExpansion.contains(id),
      };

  static AppState? purchase(AppState s, PetItem item) {
    if (s.coins < item.price || (item.permanent && owned(s, item.id))) {
      return null;
    }
    final next = s.copyWith(coins: s.coins - item.price);
    if (item.fullOnly) {
      return next.copyWith(ownedExpansion: {...s.ownedExpansion, item.id});
    }
    return switch (item.id) {
      'apple' => next.copyWith(apples: s.apples + 1),
      'strawberry' => next.copyWith(strawberries: s.strawberries + 1),
      'cake' => next.copyWith(cakes: s.cakes + 1),
      'ball' => next.copyWith(hasBall: true),
      'teddy' => next.copyWith(hasTeddy: true),
      'plant' => next.copyWith(hasPlant: true, plantPlaced: true),
      'rug' => next.copyWith(hasRug: true, rugPlaced: true),
      'lamp' => next.copyWith(hasLamp: true, lampPlaced: true),
      _ => null,
    };
  }

  static AppState? feed(AppState s, String id, {int friendshipBonus = 0}) {
    final next = switch (id) {
      'apple' when s.apples > 0 => s.copyWith(apples: s.apples - 1),
      'strawberry' when s.strawberries > 0 =>
        s.copyWith(strawberries: s.strawberries - 1),
      'cake' when s.cakes > 0 => s.copyWith(cakes: s.cakes - 1),
      _ => null,
    };
    return next?.copyWith(
        friendship: (s.friendship + (id == 'cake' ? 6 : 4) + friendshipBonus)
            .clamp(0, 100)
            .toInt());
  }

  static AppState? playToy(AppState s, String id) {
    if (!['ball', 'teddy'].contains(id) || !owned(s, id)) return null;
    return s.copyWith(
        friendship:
            (s.friendship + (id == 'teddy' ? 3 : 2)).clamp(0, 100).toInt());
  }

  static AppState? place(AppState s, RoomFurniture item, RoomSpot? spot) {
    if (!s.ownsFurniture(item) ||
        s.roomSpot(item) == spot ||
        (spot == RoomSpot.alternate && !item.hasAlternate)) {
      return null;
    }
    final alternate = {
      ...s.alternateFurniture.where((value) => value != item),
      if (spot == RoomSpot.alternate) item,
    };
    final placed = spot != null;
    return switch (item) {
      RoomFurniture.plant =>
        s.copyWith(plantPlaced: placed, alternateFurniture: alternate),
      RoomFurniture.rug =>
        s.copyWith(rugPlaced: placed, alternateFurniture: alternate),
      RoomFurniture.lamp =>
        s.copyWith(lampPlaced: placed, alternateFurniture: alternate),
      _ => s.copyWith(
          alternateFurniture: alternate,
          placedExpansion: {
            ...s.placedExpansion.where((value) => value != item),
            if (placed) item,
          },
        ),
    };
  }
}
