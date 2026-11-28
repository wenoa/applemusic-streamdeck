import type { ShuffleKey } from "../../keys/shuffle-key";

export abstract class Shuffle {
  static fromBridge(aValue: unknown): Shuffle {
    return aValue === true ? new ShuffleOn() : new ShuffleOff();
  }

  abstract renderOn(aKey: ShuffleKey): Promise<void>;
}

export class ShuffleOn extends Shuffle {
  async renderOn(aKey: ShuffleKey) {
    await aKey.showShuffleOn();
  }
}

export class ShuffleOff extends Shuffle {
  async renderOn(aKey: ShuffleKey) {
    await aKey.showShuffleOff();
  }
}
