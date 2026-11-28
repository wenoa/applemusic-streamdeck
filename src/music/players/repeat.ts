import type { RepeatKey } from "../../keys/repeat-key";

export abstract class Repeat {
  static fromBridge(aValue: unknown): Repeat {
    if (aValue === "all") {
      return new RepeatAll();
    }

    if (aValue === "one") {
      return new RepeatOne();
    }

    return new RepeatOff();
  }

  abstract renderOn(aKey: RepeatKey): Promise<void>;
}

export class RepeatOff extends Repeat {
  async renderOn(aKey: RepeatKey) {
    await aKey.showOff();
  }
}

export class RepeatAll extends Repeat {
  async renderOn(aKey: RepeatKey) {
    await aKey.showAll();
  }
}

export class RepeatOne extends Repeat {
  async renderOn(aKey: RepeatKey) {
    await aKey.showOne();
  }
}
