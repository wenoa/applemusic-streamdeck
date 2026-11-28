import type { AppleMusic } from "../music/apple-music";
import type { Player } from "../music/players/player";
import { MusicKey } from "./music-key";

export class RepeatKey extends MusicKey {
  async renderFor(aPlayer: Player) {
    await aPlayer.renderRepeatOn(this);
  }

  async pressFor(_aPlayer: Player, anAppleMusic: AppleMusic) {
    anAppleMusic.changeRepeat();
  }

  async showOff() {
    await this.display.show(this.images.repeatOff());
  }

  async showAll() {
    await this.display.show(this.images.repeatAll());
  }

  async showOne() {
    await this.display.show(this.images.repeatOne());
  }
}
