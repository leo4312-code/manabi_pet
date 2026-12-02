import 'package:manabi_pet/core/model/outfit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:manabi_pet/widgets/fuwamaru.dart';
import 'package:manabi_pet/features/care/petting/pet_interaction.dart';

/// Room rendering. Gesture and character State objects stay in stable positions.
class HomeRoom extends StatelessWidget {
  const HomeRoom({
    super.key,
    required this.friendship,
    required this.friendshipLabel,
    required this.hasPlant,
    required this.plantPlaced,
    required this.hasRug,
    required this.rugPlaced,
    required this.hasLamp,
    required this.lampPlaced,
    required this.jumping,
    required this.mood,
    required this.effect,
    required this.heldItem,
    this.outfit = const {},
    required this.message,
    required this.pettingEnabled,
    required this.onTap,
    required this.onPet,
  });
  final int friendship;
  final String friendshipLabel;
  final bool hasPlant;
  final bool plantPlaced;
  final bool hasRug;
  final bool rugPlaced;
  final bool hasLamp;
  final bool lampPlaced;
  final bool jumping;
  final String mood;
  final String effect;
  final String heldItem;
  final Map<OutfitSlot, Accessory> outfit;
  final String message;
  final bool pettingEnabled;
  final VoidCallback onTap;
  final VoidCallback onPet;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 320),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFDEF1F7), Color(0xFFF7EFE3)],
          ),
          image: const DecorationImage(
            image: AssetImage('assets/backgrounds/home_room.jpg'),
            fit: BoxFit.cover,
            alignment: Alignment.bottomCenter,
            opacity: .78,
          ),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: const Color(0xFFC7E2E8), width: 3),
        ),
        child: Column(children: [
          const Text('ふわまるの おへや',
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF668A89))),
          const SizedBox(height: 4),
          Text('⭐ $friendshipLabel',
              style: const TextStyle(fontSize: 15, color: Color(0xFF668A89))),
          SizedBox(
            width: double.infinity,
            height: 225,
            child: Stack(alignment: Alignment.bottomCenter, children: [
              // Decorations are independent of the pet; they respect previous
              // ownership and placement flags stored in shared_preferences.
              if (hasLamp && lampPlaced)
                const Positioned(
                    top: 2,
                    left: 16,
                    child: Text('💡', style: TextStyle(fontSize: 43))),
              if (hasPlant && plantPlaced)
                const Positioned(
                    bottom: 22,
                    right: 12,
                    child: Text('🪴', style: TextStyle(fontSize: 47))),
              if (hasRug && rugPlaced)
                Positioned(
                    bottom: 0,
                    child: Container(
                      width: 238,
                      height: 30,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8C7E4),
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(
                            color: const Color(0xFFD5ACD1), width: 2),
                      ),
                    )),
              PetInteraction(
                onTap: onTap,
                onPet: onPet,
                pettingEnabled: pettingEnabled,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutBack,
                  transform: Matrix4.translationValues(0, jumping ? -20 : 0, 0),
                  child: Fuwamaru(
                    mood: mood,
                    effect: effect,
                    friendship: friendship,
                    heldItem: heldItem,
                    outfit: outfit,
                  ),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 8),
          Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 19, color: Color(0xFF6A6563))),
        ]),
      );
}
