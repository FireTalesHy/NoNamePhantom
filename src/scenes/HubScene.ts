import Phaser from 'phaser';
import { computeStats, type PlayerState } from '../logic/player';
import { openPanel, isPanelOpen, type PanelKind } from '../ui/panels';

const WORLD_W = 1800;
const WORLD_H = 1250;
const PLAYER_SCALE = 0.3;
const BASE_SPEED = 230;

interface Station { kind: PanelKind; label: string; x: number; y: number; radius: number }

const ASSETS = ['player_rifle', 'player_sniper', 'player_pistol', 'player_knife', 'hangar', 'workshop',
  'armory', 'medbay', 'parking', 'tent', 'tank', 'lockers', 'vending', 'opsdesk', 'lamp'];

export class HubScene extends Phaser.Scene {
  private player!: Phaser.Physics.Arcade.Sprite;
  private walls!: Phaser.Physics.Arcade.StaticGroup;
  private keys!: Record<string, Phaser.Input.Keyboard.Key>;
  private stations: Station[] = [];
  private active: Station | null = null;
  private promptEl = document.getElementById('prompt')!;

  constructor(private state: PlayerState) { super('hub'); }

  preload(): void {
    for (const a of ASSETS) this.load.image(a, `assets/${a}.png`);
  }

  create(): void {
    this.physics.world.setBounds(0, 0, WORLD_W, WORLD_H);
    this.drawGround();
    this.walls = this.physics.add.staticGroup();

    // Bâtiments : x, y = centre bas (pied du bâtiment). solidH = hauteur de la partie infranchissable depuis le haut.
    this.building('hangar', 900, 560, 1.6, 0.8);
    this.building('workshop', 330, 700, 1.6, 0.75);
    this.building('armory', 1470, 700, 1.6, 0.75);
    this.building('medbay', 300, 1120, 1.4, 0.7);
    // Le parking est un sol : on marche dessus. Seuls la voiture et la caisse bloquent.
    this.add.image(1000, 1215, 'parking').setOrigin(0.5, 1).setScale(1.5).setDepth(-5);
    this.walls.add(this.add.rectangle(950, 1050, 70, 125));
    this.walls.add(this.add.rectangle(1108, 1040, 70, 70));
    this.prop('tank', 1340, 410, 1.6);
    this.prop('lockers', 1650, 420, 1.6);
    this.prop('vending', 120, 430, 1.5);
    this.prop('tent', 560, 960, 1.5);
    this.prop('opsdesk', 1500, 1000, 1.6);
    this.prop('lamp', 700, 1080, 1.4);
    this.prop('lamp', 1640, 1180, 1.4);

    this.stations = [
      { kind: 'workbench', label: 'Établi — améliorations', x: 330, y: 735, radius: 110 },
      { kind: 'armory', label: 'Armurerie', x: 1470, y: 735, radius: 110 },
      { kind: 'car', label: 'Voiture — choisir une mission', x: 860, y: 1040, radius: 110 },
    ];
    const names: Record<PanelKind, string> = { armory: 'ARMURERIE', workbench: 'ÉTABLI', car: 'VOITURE' };
    const marks = this.add.graphics().setDepth(-8);
    for (const s of this.stations) {
      if (s.kind !== 'car') marks.lineStyle(3, 0xc9a227, 0.7).strokeRect(s.x - 90, s.y - 34, 180, 68);
      const dot = this.add.circle(s.x, s.y, 16, 0x4ea1ff, 0.25).setStrokeStyle(2, 0x4ea1ff, 0.8).setDepth(1);
      this.tweens.add({ targets: dot, scale: 1.5, alpha: 0.4, duration: 900, yoyo: true, repeat: -1 });
      this.add.text(s.x, s.y + 44, names[s.kind], { fontFamily: 'Segoe UI, sans-serif', fontSize: '14px',
        fontStyle: 'bold', color: '#c9a227' }).setOrigin(0.5).setDepth(2).setLetterSpacing(3);
    }

    this.player = this.physics.add.sprite(900, 820, this.playerTexture()).setScale(PLAYER_SCALE);
    this.player.setCollideWorldBounds(true);
    const body = this.player.body as Phaser.Physics.Arcade.Body;
    // Petit corps aux pieds (en coordonnées de texture, avant mise à l'échelle).
    body.setCircle(70, this.player.width / 2 - 70, this.player.height - 150);
    this.physics.add.collider(this.player, this.walls);

    this.cameras.main.setBounds(0, 0, WORLD_W, WORLD_H).startFollow(this.player, true, 0.12, 0.12);

    const kb = this.input.keyboard!;
    this.keys = kb.addKeys('Z,Q,S,D,W,A,UP,DOWN,LEFT,RIGHT,E,SHIFT') as Record<string, Phaser.Input.Keyboard.Key>;
    kb.on('keydown-E', () => {
      if (this.active && !isPanelOpen()) {
        this.player.setVelocity(0, 0);
        openPanel(this.active.kind, this.state, () => this.player.setTexture(this.playerTexture()));
      }
    });
  }

  private playerTexture(): string {
    const p = this.state.equipped.primary;
    return p === 'sniper' ? 'player_sniper' : 'player_rifle';
  }

  private drawGround(): void {
    const size = 64;
    const tex = this.textures.createCanvas('ground', size, size)!;
    const ctx = tex.getContext();
    ctx.fillStyle = '#3a3c3f';
    ctx.fillRect(0, 0, size, size);
    for (let i = 0; i < 260; i++) {
      const v = 50 + Math.floor(Math.random() * 25);
      ctx.fillStyle = `rgb(${v},${v + 1},${v + 3})`;
      ctx.fillRect(Math.floor(Math.random() * size), Math.floor(Math.random() * size), 2, 2);
    }
    ctx.fillStyle = 'rgba(0,0,0,0.25)';
    ctx.fillRect(0, 0, size, 1); ctx.fillRect(0, 0, 1, size);
    tex.refresh();
    this.add.tileSprite(0, 0, WORLD_W, WORLD_H, 'ground').setOrigin(0).setDepth(-10);

    const g = this.add.graphics().setDepth(-9);
    // Marquages au sol jaunes : allée centrale et zones des postes.
    g.lineStyle(4, 0xc9a227, 0.45);
    g.strokeRect(800, 600, 200, 360);
    // Clôture d'enceinte.
    g.lineStyle(6, 0x23262b, 1);
    g.strokeRect(8, 8, WORLD_W - 16, WORLD_H - 16);
  }

  private building(key: string, x: number, footY: number, scale: number, solidFrac: number): void {
    const img = this.add.image(x, footY, key).setOrigin(0.5, 1).setScale(scale).setDepth(footY);
    const w = img.displayWidth, h = img.displayHeight;
    const solidH = h * solidFrac;
    const top = footY - h;
    // Le toit (partie haute) est infranchissable ; le bas (parvis) reste praticable.
    const wall = this.add.rectangle(x, top + solidH / 2 + h * 0.08, w * 0.94, solidH - h * 0.08);
    this.walls.add(wall);
  }

  private prop(key: string, x: number, footY: number, scale: number): void {
    const img = this.add.image(x, footY, key).setOrigin(0.5, 1).setScale(scale).setDepth(footY);
    const w = img.displayWidth;
    const wall = this.add.rectangle(x, footY - 14, w * 0.8, 28);
    this.walls.add(wall);
  }

  update(): void {
    const k = this.keys;
    if (isPanelOpen()) { this.player.setVelocity(0, 0); return; }
    let vx = 0, vy = 0;
    if (k.Q.isDown || k.A.isDown || k.LEFT.isDown) vx -= 1;
    if (k.D.isDown || k.RIGHT.isDown) vx += 1;
    if (k.Z.isDown || k.W.isDown || k.UP.isDown) vy -= 1;
    if (k.S.isDown || k.DOWN.isDown) vy += 1;
    const len = Math.hypot(vx, vy) || 1;
    // La vitesse dépend du chargement (stat 0..100 → 60 %..130 %).
    const speedStat = computeStats(this.state).speed;
    const sneak = k.SHIFT.isDown ? 0.45 : 1;
    const speed = BASE_SPEED * (0.6 + speedStat / 100 * 0.7) * sneak;
    this.player.setVelocity(vx / len * speed, vy / len * speed);

    const ptr = this.input.activePointer;
    const wp = ptr.positionToCamera(this.cameras.main) as Phaser.Math.Vector2;
    this.player.setRotation(Math.atan2(wp.y - this.player.y, wp.x - this.player.x) - Math.PI / 2);
    this.player.setDepth(this.player.y + 30);

    this.active = this.stations.find(s => Phaser.Math.Distance.Between(s.x, s.y, this.player.x, this.player.y) < s.radius) ?? null;
    if (this.active) {
      this.promptEl.textContent = `[E] ${this.active.label}`;
      this.promptEl.classList.remove('hidden');
    } else {
      this.promptEl.classList.add('hidden');
    }
  }
}
