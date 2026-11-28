import type { FavoriteKey } from "../../keys/favorite-key";
import type { NowPlayingKey } from "../../keys/now-playing-key";
import type { RepeatKey } from "../../keys/repeat-key";
import type { ShuffleKey } from "../../keys/shuffle-key";
import type { AppleMusic } from "../apple-music";
import type { Repeat } from "./repeat";
import type { Shuffle } from "./shuffle";

export abstract class Player {
  constructor(
    private readonly shuffle: Shuffle,
    private readonly repeat: Repeat,
  ) {
  }

  abstract renderNowPlayingOn(aKey: NowPlayingKey): Promise<void>;

  abstract renderFavoriteOn(aKey: FavoriteKey): Promise<void>;

  abstract toggleFavoriteFrom(aKey: FavoriteKey, anAppleMusic: AppleMusic): Promise<void>;

  async renderShuffleOn(aKey: ShuffleKey) {
    await this.shuffle.renderOn(aKey);
  }

  async renderRepeatOn(aKey: RepeatKey) {
    await this.repeat.renderOn(aKey);
  }
}
