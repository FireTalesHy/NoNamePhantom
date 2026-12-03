import Phaser from 'phaser';
import { HubScene } from './scenes/HubScene';
import { createPlayer } from './logic/player';
import { renderHud, showIntro } from './ui/panels';

const state = createPlayer();

const game = new Phaser.Game({
  type: Phaser.AUTO,
  parent: 'game',
  width: 1280,
  height: 720,
  backgroundColor: '#14161a',
  pixelArt: true,
  physics: { default: 'arcade', arcade: { debug: false } },
  scale: { mode: Phaser.Scale.FIT, autoCenter: Phaser.Scale.CENTER_BOTH },
  scene: [new HubScene(state)],
});

renderHud(state);
showIntro();
(window as unknown as { __game: Phaser.Game }).__game = game;
