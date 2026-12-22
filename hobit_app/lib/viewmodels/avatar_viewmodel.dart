import 'package:flutter/foundation.dart';

import '../data/repositories/avatar_repository.dart';
import '../models/avatar.dart';

/// The part of the avatar that is being chosen.
enum AvatarPart {
  skin('Skin'),
  hair('Hair'),
  shade('Hair color'),
  eyes('Eyes'),
  mouth('Mouth'),
  beard('Beard'),
  hat('Hat'),
  glasses('Glasses'),
  extra('Extra'),
  color('Color');

  const AvatarPart(this.label);
  final String label;
}

/// Draft of the avatar; nothing changes elsewhere until [save].
class AvatarViewModel extends ChangeNotifier {
  AvatarViewModel(this._repo) : _draft = _repo.avatar ?? Avatar.random();

  final AvatarRepository _repo;
  Avatar _draft;
  AvatarPart _part = AvatarPart.hair;

  int _changes = 0;

  Avatar get draft => _draft;

  /// Goes up with every new look.
  int get changes => _changes;
  AvatarPart get part => _part;

  /// The draft with every possible choice for the current part.
  List<({String label, Avatar avatar})> get options => switch (_part) {
        AvatarPart.skin => [
            for (final v in AvatarSkin.values) (label: v.name, avatar: _draft.copyWith(skin: v)),
          ],
        AvatarPart.hair => [
            for (final v in AvatarHair.values) (label: v.name, avatar: _draft.copyWith(hair: v)),
          ],
        AvatarPart.shade => [
            for (final v in AvatarShade.values) (label: v.name, avatar: _draft.copyWith(shade: v)),
          ],
        AvatarPart.eyes => [
            for (final v in AvatarEyes.values) (label: v.name, avatar: _draft.copyWith(eyes: v)),
          ],
        AvatarPart.mouth => [
            for (final v in AvatarMouth.values) (label: v.name, avatar: _draft.copyWith(mouth: v)),
          ],
        AvatarPart.beard => [
            for (final v in AvatarBeard.values) (label: v.name, avatar: _draft.copyWith(beard: v)),
          ],
        AvatarPart.hat => [
            for (final v in AvatarHat.values) (label: v.name, avatar: _draft.copyWith(hat: v)),
          ],
        AvatarPart.glasses => [
            for (final v in AvatarGlasses.values) (label: v.name, avatar: _draft.copyWith(glasses: v)),
          ],
        AvatarPart.extra => [
            for (final v in AvatarExtra.values) (label: v.name, avatar: _draft.copyWith(extra: v)),
          ],
        AvatarPart.color => [
            for (final v in AvatarColor.values) (label: v.name, avatar: _draft.copyWith(color: v)),
          ],
      };

  void showPart(AvatarPart part) {
    _part = part;
    notifyListeners();
  }

  void choose(Avatar avatar) {
    if (avatar == _draft) return;
    _draft = avatar;
    _changes++;
    notifyListeners();
  }

  void surprise() {
    var next = Avatar.random();
    while (next == _draft) {
      next = Avatar.random();
    }
    choose(next);
  }

  Future<void> save() => _repo.save(_draft);
}
