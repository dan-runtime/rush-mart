import React, { useEffect, useRef, useState } from 'react';
import { Crosshair, Flame, Sparkles, Zap } from 'lucide-react';
import { ArenaOverdriveEvent } from '../types';
import { playStrikeHit, playTapPulse, playVaultCrack } from '../utils/soundFx';

interface CyberArenaCanvasProps {
  totalAtk: number;
  powerCoreUrgent: boolean;
  powerCoreCleared: boolean;
  signalCleared: boolean;
  soundEnabled: boolean;
  overdriveEvent: ArenaOverdriveEvent | null;
  onScoreGain: (xpGain: number, scrapGain: number) => void;
}

interface Enemy {
  id: number;
  x: number;
  y: number;
  baseY: number;
  hp: number;
  maxHp: number;
  speed: number;
  kind: 'drone' | 'runner' | 'mech';
  hitFlash: number;
  phase: number;
}

interface Bolt {
  x: number;
  y: number;
  vx: number;
  vy: number;
  color: string;
  damage: number;
  isCrit: boolean;
}

interface Particle {
  x: number;
  y: number;
  vx: number;
  vy: number;
  life: number;
  maxLife: number;
  color: string;
  size: number;
}

interface FloatText {
  x: number;
  y: number;
  text: string;
  color: string;
  life: number;
}

export const CyberArenaCanvas: React.FC<CyberArenaCanvasProps> = ({
  totalAtk,
  powerCoreUrgent,
  powerCoreCleared,
  signalCleared,
  soundEnabled,
  overdriveEvent,
  onScoreGain,
}) => {
  const canvasRef = useRef<HTMLCanvasElement | null>(null);
  const [combo, setCombo] = useState(0);
  const [wave, setWave] = useState(1);
  const [kills, setKills] = useState(0);
  const [bannerText, setBannerText] = useState<string | null>(null);

  // Mutable simulation refs for smooth 60fps without React re-renders
  const simRef = useRef({
    enemies: [] as Enemy[],
    bolts: [] as Bolt[],
    particles: [] as Particle[],
    floats: [] as FloatText[],
    nextId: 1,
    spawnTimer: 0,
    heroRecoil: 0,
    screenShake: 0,
    overdriveFlash: 0,
    overdriveColor: '#00E5A3',
    combo: 0,
    comboTimer: 0,
    kills: 0,
    wave: 1,
    time: 0,
    rain: Array.from({ length: 24 }, () => ({
      x: Math.random() * 420,
      y: Math.random() * 220,
      len: 8 + Math.random() * 10,
      speed: 3 + Math.random() * 3,
    })),
  });

  const propsRef = useRef({
    totalAtk,
    powerCoreUrgent,
    powerCoreCleared,
    signalCleared,
    soundEnabled,
    onScoreGain,
  });
  propsRef.current = {
    totalAtk,
    powerCoreUrgent,
    powerCoreCleared,
    signalCleared,
    soundEnabled,
    onScoreGain,
  };

  // Trigger Overdrive Beam when a real contract is cleared!
  useEffect(() => {
    if (!overdriveEvent) return;
    const sim = simRef.current;
    sim.overdriveFlash = 1;
    sim.overdriveColor = overdriveEvent.color;
    sim.screenShake = 12;
    playVaultCrack(propsRef.current.soundEnabled);

    // Clear stale floating text & vaporize all enemies on screen
    sim.floats = [];
    sim.enemies.forEach((e) => {
      for (let i = 0; i < 14; i++) {
        const angle = Math.random() * Math.PI * 2;
        const spd = 1.5 + Math.random() * 4.5;
        sim.particles.push({
          x: e.x,
          y: e.y,
          vx: Math.cos(angle) * spd,
          vy: Math.sin(angle) * spd,
          life: 1,
          maxLife: 1,
          color: i % 2 === 0 ? overdriveEvent.color : '#FFB800',
          size: 2.5 + Math.random() * 3,
        });
      }
    });
    sim.enemies = [];
    setBannerText(overdriveEvent.label);
    const t = setTimeout(() => setBannerText(null), 2400);
    return () => clearTimeout(t);
  }, [overdriveEvent]);

  // Fire weapon at tap/click coordinates
  const fireAt = (targetX: number, targetY: number) => {
    const sim = simRef.current;
    const { totalAtk: atk, soundEnabled: sfx } = propsRef.current;

    const heroX = 78;
    const heroY = 148;

    // Auto-aim slight magnet to nearest enemy if user taps generally
    let aimX = targetX;
    let aimY = targetY;
    if (sim.enemies.length > 0) {
      let nearest = sim.enemies[0];
      let bestDist = Infinity;
      for (const e of sim.enemies) {
        const d = Math.hypot(e.x - targetX, e.y - targetY);
        if (d < bestDist) {
          bestDist = d;
          nearest = e;
        }
      }
      if (bestDist < 95 || targetX < 100) {
        aimX = nearest.x;
        aimY = nearest.y;
      }
    }

    const dx = aimX - heroX;
    const dy = aimY - heroY;
    const dist = Math.max(1, Math.hypot(dx, dy));
    const speed = 9.5;

    const isCrit = Math.random() < 0.25;
    const damage = isCrit ? Math.round(atk * 1.8) : atk;

    sim.bolts.push({
      x: heroX + 12,
      y: heroY - 4,
      vx: (dx / dist) * speed,
      vy: (dy / dist) * speed,
      color: isCrit ? '#FFB800' : '#00E5A3',
      damage,
      isCrit,
    });

    // Muzzle spark
    for (let i = 0; i < 4; i++) {
      sim.particles.push({
        x: heroX + 14,
        y: heroY - 4,
        vx: 1.5 + Math.random() * 2.5,
        vy: (Math.random() - 0.5) * 2.5,
        life: 0.6,
        maxLife: 0.6,
        color: isCrit ? '#FFB800' : '#00E5A3',
        size: 2,
      });
    }

    sim.heroRecoil = 6;
    playTapPulse(sfx, Math.min(8, sim.combo));
  };

  const handleCanvasPointerDown = (e: React.PointerEvent<HTMLCanvasElement>) => {
    const rect = e.currentTarget.getBoundingClientRect();
    const x = ((e.clientX - rect.left) / rect.width) * 400;
    const y = ((e.clientY - rect.top) / rect.height) * 210;
    fireAt(x, y);
  };

  useEffect(() => {
    const canvas = canvasRef.current;
    if (!canvas) return;
    const ctx = canvas.getContext('2d');
    if (!ctx) return;

    const W = 400;
    const H = 210;
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    canvas.width = W * dpr;
    canvas.height = H * dpr;

    let animId = 0;

    const spawnEnemy = () => {
      const sim = simRef.current;
      const roll = Math.random();
      const kind: Enemy['kind'] =
        roll > 0.8 ? 'mech' : roll > 0.45 ? 'runner' : 'drone';
      const baseHp =
        kind === 'mech'
          ? 120 + sim.wave * 25
          : kind === 'runner'
          ? 55 + sim.wave * 12
          : 40 + sim.wave * 10;
      const baseY =
        kind === 'drone'
          ? 75 + Math.random() * 50
          : kind === 'mech'
          ? 152
          : 158;

      sim.enemies.push({
        id: sim.nextId++,
        x: W + 24,
        y: baseY,
        baseY,
        hp: baseHp,
        maxHp: baseHp,
        speed: kind === 'runner' ? 0.95 : kind === 'mech' ? 0.42 : 0.68,
        kind,
        hitFlash: 0,
        phase: Math.random() * Math.PI * 2,
      });
    };

    // Spawn 2 initial enemies so the arena is immediately alive
    if (simRef.current.enemies.length === 0) {
      spawnEnemy();
      simRef.current.enemies[0].x = 290;
      spawnEnemy();
      simRef.current.enemies[1].x = 355;
    }

    const loop = () => {
      const sim = simRef.current;
      const {
        powerCoreUrgent: urgent,
        powerCoreCleared: powerOk,
        signalCleared: signalOk,
        soundEnabled: sfx,
        onScoreGain: addScore,
      } = propsRef.current;

      sim.time += 0.03;
      sim.heroRecoil = Math.max(0, sim.heroRecoil - 0.6);
      sim.screenShake = Math.max(0, sim.screenShake - 0.8);
      sim.overdriveFlash = Math.max(0, sim.overdriveFlash - 0.045);

      if (sim.comboTimer > 0) {
        sim.comboTimer -= 1;
        if (sim.comboTimer === 0) {
          sim.combo = 0;
          setCombo(0);
        }
      }

      // Spawn enemies periodically (max 5 on screen)
      sim.spawnTimer += 1;
      if (sim.spawnTimer > 95 && sim.enemies.length < 5) {
        sim.spawnTimer = 0;
        spawnEnemy();
      }

      // Update bolts
      for (let i = sim.bolts.length - 1; i >= 0; i--) {
        const b = sim.bolts[i];
        b.x += b.vx;
        b.y += b.vy;

        // Check collision with enemies
        let hit = false;
        for (let j = sim.enemies.length - 1; j >= 0; j--) {
          const e = sim.enemies[j];
          const hitR = e.kind === 'mech' ? 22 : 16;
          if (Math.hypot(b.x - e.x, b.y - e.y) < hitR) {
            e.hp -= b.damage;
            e.hitFlash = 6;
            hit = true;

            sim.floats.push({
              x: e.x + (Math.random() - 0.5) * 14,
              y: e.y - 16,
              text: b.isCrit ? `CRIT -${b.damage}` : `-${b.damage}`,
              color: b.isCrit ? '#FFB800' : '#E6EDF3',
              life: 1,
            });

            for (let p = 0; p < (b.isCrit ? 8 : 5); p++) {
              const ang = Math.random() * Math.PI * 2;
              const spd = 1 + Math.random() * 3;
              sim.particles.push({
                x: b.x,
                y: b.y,
                vx: Math.cos(ang) * spd,
                vy: Math.sin(ang) * spd,
                life: 0.8,
                maxLife: 0.8,
                color: b.color,
                size: 2.2,
              });
            }

            if (e.hp <= 0) {
              // Enemy destroyed!
              playStrikeHit(sfx, b.isCrit || e.kind === 'mech');
              sim.screenShake = e.kind === 'mech' ? 6 : 3;
              for (let p = 0; p < 12; p++) {
                const ang = Math.random() * Math.PI * 2;
                const spd = 1.2 + Math.random() * 4;
                sim.particles.push({
                  x: e.x,
                  y: e.y,
                  vx: Math.cos(ang) * spd,
                  vy: Math.sin(ang) * spd,
                  life: 1,
                  maxLife: 1,
                  color: p % 2 === 0 ? '#FF4D6D' : '#FFB800',
                  size: 3,
                });
              }
              sim.enemies.splice(j, 1);
              sim.combo += 1;
              sim.comboTimer = 180;
              sim.kills += 1;
              const nextWave = 1 + Math.floor(sim.kills / 8);
              if (nextWave !== sim.wave) {
                sim.wave = nextWave;
                setWave(nextWave);
              }
              setCombo(sim.combo);
              setKills(sim.kills);
              addScore(e.kind === 'mech' ? 25 : 10, e.kind === 'mech' ? 15 : 5);
            }
            break;
          }
        }

        if (hit || b.x > W + 20 || b.x < -20 || b.y < -20 || b.y > H + 20) {
          sim.bolts.splice(i, 1);
        }
      }

      // Update enemies
      for (let i = sim.enemies.length - 1; i >= 0; i--) {
        const e = sim.enemies[i];
        e.x -= e.speed;
        if (e.kind === 'drone') {
          e.y = e.baseY + Math.sin(sim.time * 2.2 + e.phase) * 7;
        }
        e.hitFlash = Math.max(0, e.hitFlash - 1);

        // Bounce back slightly if reaching base shield
        if (e.x < 112) {
          e.x = 148 + Math.random() * 18;
          sim.screenShake = 3;
          if (!sim.floats.some((f) => f.text === 'SHIELD!')) {
            sim.floats.push({
              x: 108,
              y: 120,
              text: 'SHIELD!',
              color: '#38BDF8',
              life: 0.75,
            });
          }
        }
      }

      // Update particles & floating text
      for (let i = sim.particles.length - 1; i >= 0; i--) {
        const p = sim.particles[i];
        p.x += p.vx;
        p.y += p.vy;
        p.vy += 0.06;
        p.life -= 0.035;
        if (p.life <= 0) sim.particles.splice(i, 1);
      }
      for (let i = sim.floats.length - 1; i >= 0; i--) {
        const f = sim.floats[i];
        f.y -= 0.7;
        f.life -= 0.025;
        if (f.life <= 0) sim.floats.splice(i, 1);
      }

      // --- RENDER ---
      ctx.save();
      ctx.scale(dpr, dpr);

      if (sim.screenShake > 0.2) {
        ctx.translate(
          (Math.random() - 0.5) * sim.screenShake,
          (Math.random() - 0.5) * sim.screenShake
        );
      }

      // 1. Sky gradient
      const sky = ctx.createLinearGradient(0, 0, 0, H);
      sky.addColorStop(0, '#070B14');
      sky.addColorStop(0.65, '#101829');
      sky.addColorStop(1, '#161F33');
      ctx.fillStyle = sky;
      ctx.fillRect(0, 0, W, H);

      // 2. Parallax Cyber Skyline
      ctx.fillStyle = '#0D1322';
      const buildings = [
        [20, 72, 34, 100],
        [62, 54, 28, 118],
        [110, 82, 42, 90],
        [165, 48, 36, 124],
        [215, 68, 44, 104],
        [272, 52, 32, 120],
        [318, 76, 48, 96],
        [372, 60, 30, 112],
      ];
      buildings.forEach(([bx, by, bw, bh], idx) => {
        ctx.fillStyle = '#0C1220';
        ctx.fillRect(bx, by, bw, bh);
        // Lit pixel windows
        ctx.fillStyle =
          idx % 3 === 0 ? 'rgba(0,229,163,0.18)' : 'rgba(56,189,248,0.16)';
        for (let wy = by + 8; wy < 156; wy += 12) {
          for (let wx = bx + 5; wx < bx + bw - 6; wx += 9) {
            if ((wx + wy + idx) % 3 !== 0) {
              ctx.fillRect(wx, wy, 4, 5);
            }
          }
        }
      });

      // 3. Subtle Neon Rain
      ctx.strokeStyle = 'rgba(56, 189, 248, 0.14)';
      ctx.lineWidth = 1;
      sim.rain.forEach((r) => {
        r.y += r.speed;
        r.x -= 0.7;
        if (r.y > H) {
          r.y = -10;
          r.x = Math.random() * (W + 40);
        }
        ctx.beginPath();
        ctx.moveTo(r.x, r.y);
        ctx.lineTo(r.x - 2, r.y + r.len);
        ctx.stroke();
      });

      // 4. Neon Grid Ground
      ctx.fillStyle = '#0A0E17';
      ctx.fillRect(0, 172, W, H - 172);
      ctx.strokeStyle = 'rgba(0, 229, 163, 0.28)';
      ctx.lineWidth = 1.5;
      ctx.beginPath();
      ctx.moveTo(0, 172);
      ctx.lineTo(W, 172);
      ctx.stroke();

      ctx.strokeStyle = 'rgba(0, 229, 163, 0.08)';
      ctx.lineWidth = 1;
      for (let gx = -((sim.time * 25) % 28); gx < W; gx += 28) {
        ctx.beginPath();
        ctx.moveTo(gx, 172);
        ctx.lineTo(gx - 18, H);
        ctx.stroke();
      }

      // 5. Base Outpost (Safehouse + Power Core + Signal Tower)
      // Safehouse Bunker
      ctx.fillStyle = '#182235';
      ctx.fillRect(6, 106, 48, 66);
      ctx.strokeStyle = '#38BDF8';
      ctx.lineWidth = 1.5;
      ctx.strokeRect(6, 106, 48, 66);

      // Signal Tower on roof
      ctx.strokeStyle = signalOk ? '#00E5A3' : '#38BDF8';
      ctx.lineWidth = 2;
      ctx.beginPath();
      ctx.moveTo(22, 106);
      ctx.lineTo(22, 74);
      ctx.stroke();
      const radarPulse = (Math.sin(sim.time * 3) + 1) / 2;
      ctx.fillStyle = signalOk ? '#00E5A3' : '#38BDF8';
      ctx.beginPath();
      ctx.arc(22, 72, 3.5, 0, Math.PI * 2);
      ctx.fill();
      ctx.strokeStyle = signalOk
        ? `rgba(0,229,163,${0.45 * (1 - radarPulse)})`
        : `rgba(56,189,248,${0.45 * (1 - radarPulse)})`;
      ctx.beginPath();
      ctx.arc(22, 72, 6 + radarPulse * 16, 0, Math.PI * 2);
      ctx.stroke();

      // Power Core Orb (flickers orange/red if urgent!)
      const coreFlicker = urgent && !powerOk && Math.sin(sim.time * 12) > 0.2;
      const coreColor = powerOk
        ? '#00E5A3'
        : coreFlicker
        ? '#FF4D6D'
        : '#FFB800';
      ctx.fillStyle = coreColor;
      ctx.shadowColor = coreColor;
      ctx.shadowBlur = 12;
      ctx.fillRect(16, 124, 24, 20);
      ctx.shadowBlur = 0;

      // Energy Shield Gate
      ctx.strokeStyle = 'rgba(56, 189, 248, 0.35)';
      ctx.lineWidth = 2;
      ctx.beginPath();
      ctx.moveTo(100, 108);
      ctx.lineTo(100, 172);
      ctx.stroke();

      // 6. Cyber-Hero (Pixel/Arcade Character)
      const hx = 74 - sim.heroRecoil;
      const hy = 152 + Math.sin(sim.time * 3.5) * 1.5;

      // Flowing neon scarf
      ctx.strokeStyle = '#FF4D6D';
      ctx.lineWidth = 3;
      ctx.beginPath();
      ctx.moveTo(hx - 2, hy - 10);
      ctx.quadraticCurveTo(
        hx - 14,
        hy - 12 + Math.sin(sim.time * 6) * 4,
        hx - 20,
        hy - 4 + Math.cos(sim.time * 6) * 3
      );
      ctx.stroke();

      // Legs
      ctx.fillStyle = '#0F172A';
      ctx.fillRect(hx - 5, hy + 2, 4, 16);
      ctx.fillRect(hx + 2, hy + 2, 4, 16);
      // Torso armor
      ctx.fillStyle = '#1E293B';
      ctx.fillRect(hx - 7, hy - 12, 15, 16);
      ctx.fillStyle = '#00E5A3';
      ctx.fillRect(hx - 4, hy - 9, 9, 3);
      // Head + Cyber Visor
      ctx.fillStyle = '#334155';
      ctx.fillRect(hx - 6, hy - 24, 13, 11);
      ctx.fillStyle = '#00E5A3';
      ctx.shadowColor = '#00E5A3';
      ctx.shadowBlur = 8;
      ctx.fillRect(hx + 1, hy - 21, 7, 4);
      ctx.shadowBlur = 0;
      // Rented Plasma Rifle
      ctx.fillStyle = '#E2E8F0';
      ctx.fillRect(hx + 4, hy - 8, 16, 4);
      ctx.fillStyle = '#FFB800';
      ctx.fillRect(hx + 16, hy - 8, 4, 4);

      // 7. Render Enemies
      sim.enemies.forEach((e) => {
        ctx.save();
        ctx.translate(e.x, e.y);

        const bodyColor =
          e.hitFlash > 0
            ? '#FFFFFF'
            : e.kind === 'mech'
            ? '#FF4D6D'
            : e.kind === 'runner'
            ? '#FFB800'
            : '#A78BFA';

        if (e.kind === 'drone') {
          ctx.fillStyle = '#1E293B';
          ctx.strokeStyle = bodyColor;
          ctx.lineWidth = 2;
          ctx.beginPath();
          ctx.arc(0, 0, 10, 0, Math.PI * 2);
          ctx.fill();
          ctx.stroke();
          ctx.fillStyle = bodyColor;
          ctx.fillRect(-5, -2, 6, 4);
        } else if (e.kind === 'runner') {
          ctx.fillStyle = '#1E293B';
          ctx.fillRect(-8, -12, 16, 22);
          ctx.strokeStyle = bodyColor;
          ctx.lineWidth = 1.8;
          ctx.strokeRect(-8, -12, 16, 22);
          ctx.fillStyle = bodyColor;
          ctx.fillRect(-6, -8, 6, 4);
        } else {
          // Heavy Mech
          ctx.fillStyle = '#1B1622';
          ctx.fillRect(-14, -20, 28, 34);
          ctx.strokeStyle = bodyColor;
          ctx.lineWidth = 2.2;
          ctx.strokeRect(-14, -20, 28, 34);
          ctx.fillStyle = bodyColor;
          ctx.fillRect(-10, -14, 12, 5);
        }

        // Mini HP bar above enemy
        const bw = e.kind === 'mech' ? 28 : 20;
        const by = e.kind === 'mech' ? -28 : -19;
        ctx.fillStyle = '#090C12';
        ctx.fillRect(-bw / 2, by, bw, 3.5);
        ctx.fillStyle = bodyColor;
        ctx.fillRect(-bw / 2, by, bw * Math.max(0, e.hp / e.maxHp), 3.5);

        ctx.restore();
      });

      // 8. Plasma Bolts
      sim.bolts.forEach((b) => {
        ctx.strokeStyle = b.color;
        ctx.shadowColor = b.color;
        ctx.shadowBlur = 10;
        ctx.lineWidth = b.isCrit ? 3.5 : 2.5;
        ctx.beginPath();
        ctx.moveTo(b.x, b.y);
        ctx.lineTo(b.x - b.vx * 1.4, b.y - b.vy * 1.4);
        ctx.stroke();
        ctx.shadowBlur = 0;
      });

      // 9. Overdrive Laser Beam
      if (sim.overdriveFlash > 0.05) {
        ctx.fillStyle = sim.overdriveColor;
        ctx.globalAlpha = sim.overdriveFlash * 0.7;
        ctx.fillRect(88, 122, W - 88, 44 * sim.overdriveFlash);
        ctx.fillStyle = '#FFFFFF';
        ctx.globalAlpha = sim.overdriveFlash * 0.9;
        ctx.fillRect(88, 138, W - 88, 12 * sim.overdriveFlash);
        ctx.globalAlpha = 1;
      }

      // 10. Particles
      sim.particles.forEach((p) => {
        ctx.globalAlpha = Math.max(0, p.life / p.maxLife);
        ctx.fillStyle = p.color;
        ctx.fillRect(p.x, p.y, p.size, p.size);
      });
      ctx.globalAlpha = 1;

      // 11. Floating Damage Numbers
      ctx.font = '700 11px "JetBrains Mono", monospace';
      ctx.textAlign = 'center';
      sim.floats.forEach((f) => {
        ctx.globalAlpha = Math.max(0, f.life);
        ctx.fillStyle = f.color;
        ctx.fillText(f.text, f.x, f.y);
      });
      ctx.globalAlpha = 1;

      ctx.restore();
      animId = requestAnimationFrame(loop);
    };

    animId = requestAnimationFrame(loop);
    return () => cancelAnimationFrame(animId);
  }, []);

  return (
    <div className="relative w-full bg-[#070B14] border-b border-white/10 select-none">
      {/* Compact Arcade Telemetry Overlay */}
      <div className="pointer-events-none absolute top-2 left-3 right-3 z-10 flex items-center justify-between text-[10px] font-mono-num font-bold">
        <div className="flex items-center gap-1.5">
          <span className="px-2 py-0.5 rounded-md bg-black/65 border border-white/10 text-[#00E5A3]">
            WAVE {wave}
          </span>
          <span className="px-2 py-0.5 rounded-md bg-black/65 border border-white/10 text-[#38BDF8]">
            ATK {totalAtk}
          </span>
          <span className="px-2 py-0.5 rounded-md bg-black/65 border border-white/10 text-[#8B949E]">
            KILLS {kills}
          </span>
        </div>

        {combo > 1 && (
          <span className="inline-flex items-center gap-1 px-2 py-0.5 rounded-md bg-[#FFB800]/20 border border-[#FFB800]/50 text-[#FFB800] animate-pulse">
            <Flame className="w-3 h-3 fill-[#FFB800]" />
            COMBO x{combo}
          </span>
        )}
      </div>

      {/* Overdrive Banner */}
      {bannerText && (
        <div className="pointer-events-none absolute inset-x-0 top-10 z-20 flex justify-center animate-toast-drop">
          <div className="inline-flex items-center gap-1.5 px-3.5 py-1 rounded-full bg-[#FFB800] text-[#080B10] font-display font-bold text-xs shadow-[0_0_24px_rgba(255,184,0,0.75)]">
            <Sparkles className="w-3.5 h-3.5" />
            <span>{bannerText}</span>
          </div>
        </div>
      )}

      {/* Interactive 2D Canvas */}
      <canvas
        ref={canvasRef}
        onPointerDown={handleCanvasPointerDown}
        className="w-full h-[210px] block cursor-crosshair touch-none"
      />

      {/* Tap-to-Play Hint Strip */}
      <div className="pointer-events-none absolute bottom-1.5 left-3 right-3 flex items-center justify-between text-[10px] font-mono-num text-white/60">
        <span className="flex items-center gap-1">
          <Crosshair className="w-3 h-3 text-[#00E5A3]" />
          TAP ARENA TO FIRE
        </span>
        {powerCoreUrgent && !powerCoreCleared && (
          <span className="flex items-center gap-1 text-[#FFB800] font-bold animate-pulse">
            <Zap className="w-3 h-3" />
            POWER CORE LOW (DEC 7)
          </span>
        )}
      </div>
    </div>
  );
};
