import 'package:manabi_pet/core/model/outfit.dart';
import 'package:manabi_pet/services/growth_reaction.dart';
import 'package:material_ui/material_ui.dart';
import 'package:manabi_pet/widgets/fuwamaru.dart';
import 'package:manabi_pet/features/care/petting/pet_interaction.dart';
import '../../../../core/care/care_coordinator.dart';
import '../../room_layout.dart';
import 'free_roaming_pet.dart';

/// Room rendering. Gesture and character State objects stay in stable positions.
class HomeRoom extends StatelessWidget {
  const HomeRoom({
    super.key,
    required this.maxSceneHeight,
    required this.friendship,
    required this.friendshipLabel,
    required this.furniture,
    required this.alternateFurniture,
    this.decorating = false,
    required this.jumping,
    this.growthMotion,
    this.careCoordinator,
    this.roamingEnabled = false,
    required this.mood,
    required this.effect,
    required this.heldItem,
    this.outfit = const {},
    required this.message,
    required this.pettingEnabled,
    required this.onTap,
    required this.onPet,
  });
  final double maxSceneHeight;
  final int friendship;
  final String friendshipLabel;
  final Set<RoomFurniture> furniture;
  final Set<RoomFurniture> alternateFurniture;
  final bool decorating;
  final bool jumping;
  final (int, GrowthReaction)? growthMotion;
  final CareCoordinator? careCoordinator;
  final bool roamingEnabled;
  final String mood;
  final String effect;
  final String heldItem;
  final Map<OutfitSlot, Accessory> outfit;
  final String message;
  final bool pettingEnabled;
  final VoidCallback onTap;
  final VoidCallback onPet;

  static const _artAspectRatio = 2.0; // 1440 × 720 source image.
  static const _sidePadding = 16.0;

  @override
  Widget build(BuildContext context) => Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: maxSceneHeight * _artAspectRatio + 2 * _sidePadding,
          ),
          child: Container(
            width: double.infinity,
            padding:
                const EdgeInsets.fromLTRB(_sidePadding, 12, _sidePadding, 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF7EFE3),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: const Color(0xFFC7E2E8), width: 3),
            ),
            child: Column(children: [
              const Text('ふわまるの おへや',
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF668A89))),
              Text('⭐ $friendshipLabel',
                  style:
                      const TextStyle(fontSize: 15, color: Color(0xFF668A89))),
              const SizedBox(height: 8),
              AspectRatio(
                key: const ValueKey('home-room-art'),
                aspectRatio: _artAspectRatio,
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF4DF),
                    image: const DecorationImage(
                      image: AssetImage('assets/backgrounds/home_room.jpg'),
                      fit: BoxFit.contain,
                      opacity: .85,
                    ),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: LayoutBuilder(
                    builder: (_, constraints) => _scene(constraints.biggest),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(message,
                  textAlign: TextAlign.center,
                  style:
                      const TextStyle(fontSize: 17, color: Color(0xFF6A6563))),
            ]),
          ),
        ),
      );

  Widget _scene(Size size) {
    final layout = RoomLayout(size,
        furniture: furniture, alternateFurniture: alternateFurniture);
    // The normal sprite's feet sit at about 86% of its widget height.
    const footAnchor = Alignment(0, .72);
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        for (final item in [
          RoomFurniture.rug,
          RoomFurniture.lamp,
          RoomFurniture.plant
        ])
          if (furniture.contains(item))
            Positioned.fromRect(
              rect: layout.furnitureBounds(item),
              child: Image.asset(
                switch (item) {
                  RoomFurniture.lamp => 'assets/furniture/lamp_lit.png',
                  RoomFurniture.plant => 'assets/furniture/plant.png',
                  RoomFurniture.rug => 'assets/furniture/rug.png',
                },
                key: ValueKey('home-room-${item.name}'),
                semanticLabel: switch (item) {
                  RoomFurniture.lamp => 'ランプ',
                  RoomFurniture.plant => 'おはな',
                  RoomFurniture.rug => 'ラグ',
                },
                fit: BoxFit.contain,
                alignment: Alignment.bottomCenter,
              ),
            ),
        FreeRoamingPet(
          layout: layout,
          coordinator: careCoordinator,
          enabled: roamingEnabled,
          centered: decorating,
          friendship: friendship,
          builder: (idleMotion, grounded) => PetInteraction(
            onTap: onTap,
            onPet: onPet,
            pettingEnabled: pettingEnabled,
            child: FittedBox(
              // Scale the art without changing the gesture coordinate space.
              fit: BoxFit.contain,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutBack,
                transform: Matrix4.translationValues(0, jumping ? -20 : 0, 0),
                child: Transform.scale(
                  scale: layout.petArtScale,
                  alignment: footAnchor,
                  child: Fuwamaru(
                    mood: mood,
                    effect: effect,
                    friendship: friendship,
                    heldItem: heldItem,
                    growthMotion: growthMotion ?? idleMotion,
                    grounded: grounded,
                    outfit: outfit,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
