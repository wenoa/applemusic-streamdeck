import type { AppleMusic } from "../music/apple-music";
import type { Player } from "../music/players/player";
import { MusicKey } from "./music-key";

export class ShuffleKey extends MusicKey {
  async renderFor(aPlayer: Player) {
    await aPlayer.renderShuffleOn(this);
  }

  async pressFor(_aPlayer: Player, anAppleMusic: AppleMusic) {
    anAppleMusic.toggleShuffle();
  }

  async showShuffleOn() {
    await this.display.show(this.images.shuffleOn());
  }

  async showShuffleOff() {
    await this.display.show(this.images.shuffleOff());
  }
}
