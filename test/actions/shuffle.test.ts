import { describe, expect, it } from "vitest";
import { ShuffleAction } from "../../src/actions/shuffle";
import { AppleMusic } from "../../src/music/apple-music";
import { ManualTimer } from "../core/manual-timer";
import { FakeMusicBridge } from "../music/fake-music-bridge";
import { FakeKey } from "../stream-deck/fake-key";
import { images } from "./music-actions";

describe("ShuffleAction", () => {
  it("shows that shuffle is on while nothing is playing", async () => {
    const bridge = new FakeMusicBridge();
    const key = FakeKey.withoutSettings();
    await ShuffleAction.connectedTo(AppleMusic.connectedThrough(bridge, new ManualTimer()), images).onWillAppear(key.appeared());

    await bridge.report({
      type: "stopped",
      shuffle: true,
      repeat: "off",
    });

    expect(key.lastImage()).toBe(images.shuffleOn().dataUri());
  });

  it("shows that shuffle is off while nothing is playing", async () => {
    const bridge = new FakeMusicBridge();
    const key = FakeKey.withoutSettings();
    await ShuffleAction.connectedTo(AppleMusic.connectedThrough(bridge, new ManualTimer()), images).onWillAppear(key.appeared());

    await bridge.report({
      type: "stopped",
      shuffle: false,
      repeat: "off",
    });

    expect(key.lastImage()).toBe(images.shuffleOff().dataUri());
  });

  it("shows that shuffle is off when Music reports an invalid shuffle value", async () => {
    const bridge = new FakeMusicBridge();
    const key = FakeKey.withoutSettings();
    await ShuffleAction.connectedTo(AppleMusic.connectedThrough(bridge, new ManualTimer()), images).onWillAppear(key.appeared());

    await bridge.report({
      type: "stopped",
      shuffle: "true",
      repeat: "off",
    });

    expect(key.lastImage()).toBe(images.shuffleOff().dataUri());
  });

  it("shows that shuffle is on while a track is paused", async () => {
    const bridge = new FakeMusicBridge();
    const key = FakeKey.withoutSettings();
    await ShuffleAction.connectedTo(AppleMusic.connectedThrough(bridge, new ManualTimer()), images).onWillAppear(key.appeared());

    await bridge.report({
      type: "paused",
      shuffle: true,
      repeat: "off",
    });

    expect(key.lastImage()).toBe(images.shuffleOn().dataUri());
  });

  it("shows that shuffle is on while a track is playing", async () => {
    const bridge = new FakeMusicBridge();
    const key = FakeKey.withoutSettings();
    await ShuffleAction.connectedTo(AppleMusic.connectedThrough(bridge, new ManualTimer()), images).onWillAppear(key.appeared());

    await bridge.report({
      type: "playing",
      shuffle: true,
      repeat: "off",
    });

    expect(key.lastImage()).toBe(images.shuffleOn().dataUri());
  });

  it("asks Music to toggle shuffle when pressed, even while nothing is playing", async () => {
    const bridge = new FakeMusicBridge();
    const action = ShuffleAction.connectedTo(AppleMusic.connectedThrough(bridge, new ManualTimer()), images);
    await bridge.report({
      type: "stopped",
      shuffle: false,
      repeat: "off",
    });

    await action.onKeyDown(FakeKey.withoutSettings().pressed());

    expect(bridge.lastCommand()).toEqual({ command: "toggleShuffle" });
  });

  it("shows shuffle on once Music applies it, which takes a moment", async () => {
    const bridge = new FakeMusicBridge();
    const situationFollowUp = new ManualTimer();
    const key = FakeKey.withoutSettings();
    const action = ShuffleAction.connectedTo(AppleMusic.connectedThrough(bridge, situationFollowUp), images);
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
      shuffle: true,
      repeat: "off",
    });
    await situationFollowUp.elapse();
    await bridge.settle();

    expect(key.lastImage()).toBe(images.shuffleOn().dataUri());
  });
});
