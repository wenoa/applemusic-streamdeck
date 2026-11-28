import type { FavoriteKey } from "../../keys/favorite-key";
import type { AppleMusic } from "../apple-music";
import type { Track } from "../tracks/track";
import { Player } from "./player";
import type { Repeat } from "./repeat";
import type { Shuffle } from "./shuffle";

export abstract class PlayerWithTrack extends Player {
  constructor(
    aShuffle: Shuffle,
    aRepeat: Repeat,
    protected readonly track: Track,
  ) {
    super(aShuffle, aRepeat);
  }

  async renderFavoriteOn(aKey: FavoriteKey) {
    await this.track.renderFavoriteOn(aKey);
  }

  async toggleFavoriteFrom(_aKey: FavoriteKey, anAppleMusic: AppleMusic) {
    anAppleMusic.toggleFavoriteOfCurrentTrack();
  }
}
