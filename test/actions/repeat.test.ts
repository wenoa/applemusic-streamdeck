import { describe, expect, it } from "vitest";
import { RepeatAction } from "../../src/actions/repeat";
import { AppleMusic } from "../../src/music/apple-music";
import { ManualTimer } from "../core/manual-timer";
import { FakeMusicBridge } from "../music/fake-music-bridge";
import { FakeKey } from "../stream-deck/fake-key";
import { images } from "./music-actions";

describe("RepeatAction", () => {
  it("shows that repeat is off while nothing is playing", async () => {
    const bridge = new FakeMusicBridge();
    const key = FakeKey.withoutSettings();
    await RepeatAction.connectedTo(AppleMusic.connectedThrough(bridge, new ManualTimer()), images).onWillAppear(key.appeared());

    await bridge.report({
      type: "stopped",
      shuffle: false,
      repeat: "off",
    });

    expect(key.lastImage()).toBe(images.repeatOff().dataUri());
  });

  it("shows that Music repeats all while nothing is playing", async () => {
    const bridge = new FakeMusicBridge();
    const key = FakeKey.withoutSettings();
    await RepeatAction.connectedTo(AppleMusic.connectedThrough(bridge, new ManualTimer()), images).onWillAppear(key.appeared());

    await bridge.report({
      type: "stopped",
      shuffle: false,
      repeat: "all",
    });

    expect(key.lastImage()).toBe(images.repeatAll().dataUri());
  });

  it("shows that Music repeats one track while nothing is playing", async () => {
    const bridge = new FakeMusicBridge();
    const key = FakeKey.withoutSettings();
    await RepeatAction.connectedTo(AppleMusic.connectedThrough(bridge, new ManualTimer()), images).onWillAppear(key.appeared());

    await bridge.report({
      type: "stopped",
      shuffle: false,
      repeat: "one",
    });

    expect(key.lastImage()).toBe(images.repeatOne().dataUri());
  });

  it("shows that Music repeats all while a track is paused", async () => {
    const bridge = new FakeMusicBridge();
    const key = FakeKey.withoutSettings();
    await RepeatAction.connectedTo(AppleMusic.connectedThrough(bridge, new ManualTimer()), images).onWillAppear(key.appeared());

    await bridge.report({
      type: "paused",
      shuffle: false,
      repeat: "all",
    });

    expect(key.lastImage()).toBe(images.repeatAll().dataUri());
  });

  it("shows that Music repeats all while a track is playing", async () => {
    const bridge = new FakeMusicBridge();
    const key = FakeKey.withoutSettings();
    await RepeatAction.connectedTo(AppleMusic.connectedThrough(bridge, new ManualTimer()), images).onWillAppear(key.appeared());

    await bridge.report({
      type: "playing",
      shuffle: false,
      repeat: "all",
    });

    expect(key.lastImage()).toBe(images.repeatAll().dataUri());
  });

  it("asks Music to change the repeat mode when pressed, even while nothing is playing", async () => {
    const bridge = new FakeMusicBridge();
    const action = RepeatAction.connectedTo(AppleMusic.connectedThrough(bridge, new ManualTimer()), images);
    await bridge.report({
      type: "stopped",
      shuffle: false,
      repeat: "off",
    });

    await action.onKeyDown(FakeKey.withoutSettings().pressed());

    expect(bridge.lastCommand()).toEqual({ command: "changeRepeat" });
  });

  it("shows the next repeat mode once Music applies it, which takes a moment", async () => {
    const bridge = new FakeMusicBridge();
    const situationFollowUp = new ManualTimer();
    const key = FakeKey.withoutSettings();
    const action = RepeatAction.connectedTo(AppleMusic.connectedThrough(bridge, situationFollowUp), images);
    await action.onWillAppear(key.appeared());
    await bridge.report({
      type: "stopped",
      shuffle: false,
      repeat: "off",
    });
    // Music has long stopped being checked after it stopped.
    await situationFollowUp.elapseRepeatedly(10);

    await action.onKeyDown(key.pressed());
    bridge.musicChangesWithoutNotice({
      type: "stopped",
      shuffle: false,
      repeat: "all",
    });
    await situationFollowUp.elapse();
    await bridge.settle();

    expect(key.lastImage()).toBe(images.repeatAll().dataUri());
  });
});
