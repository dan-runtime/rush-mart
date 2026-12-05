import React, { useEffect, useRef, useState } from 'react';
import { Flame, PackagePlus, ScanBarcode, Sparkles } from 'lucide-react';
import { playBarcodeBeep, playRestockPop } from '../utils/soundFx';

interface StoreCanvasProps {
  scannerLevel: number;
  steamerLevel: number;
  slurpeeLevel: number;
  cashierLevel: number;
  restockerLevel: number;
  neonLevel: number;
  feverActive: boolean;
  powerUrgent: boolean;
  soundEnabled: boolean;
  onServeCustomer: (coinsEarned: number, xpEarned: number) => void;
}

type StationKey = 'drinks' | 'snacks' | 'hotfood';

interface Station {
  key: StationKey;
  label: string;
  x: number;
  y: number;
  w: number;
  h: number;
  stock: number;
  maxStock: number;
  emoji: string;
  accent: string;
  standX: number;
  standY: number;
}

interface Customer {
  id: number;
  x: number;
  y: number;
  targetX: number;
  targetY: number;
  state: 'walking_to_shelf' | 'browsing' | 'walking_to_checkout' | 'queuing' | 'leaving';
  want: StationKey;
  emoji: string;
  shirtColor: string;
  hairColor: string;
  isVip: boolean;
  timer: number;
  walkPhase: number;
}

interface FloatPop {
  x: number;
  y: number;
  text: string;
  color: string;
  life: number;
}

interface CoinSpark {
  x: number;
  y: number;
  vx: number;
  vy: number;
  color: string;
  life: number;
  size: number;
}

const SHIRT_COLORS = ['#38BDF8', '#FF4D6D', '#A78BFA', '#00E5A3', '#FB923C', '#F472B6'];
const HAIR_COLORS = ['#1E293B', '#451A03', '#78350F', '#312E81', '#0F172A'];

export const StoreCanvas: React.FC<StoreCanvasProps> = ({
  scannerLevel,
  steamerLevel,
  slurpeeLevel,
  cashierLevel,
  restockerLevel,
  neonLevel,
  feverActive,
  powerUrgent,
  soundEnabled,
  onServeCustomer,
}) => {
  const canvasRef = useRef<HTMLCanvasElement | null>(null);
  const [queueCount, setQueueCount] = useState(0);
  const [lowStockCount, setLowStockCount] = useState(0);
  const [combo, setCombo] = useState(0);

  const propsRef = useRef({
    scannerLevel,
    steamerLevel,
    slurpeeLevel,
    cashierLevel,
    restockerLevel,
    neonLevel,
    feverActive,
    powerUrgent,
    soundEnabled,
    onServeCustomer,
  });
  propsRef.current = {
    scannerLevel,
    steamerLevel,
    slurpeeLevel,
    cashierLevel,
    restockerLevel,
    neonLevel,
    feverActive,
    powerUrgent,
    soundEnabled,
    onServeCustomer,
  };

  const simRef = useRef({
    stations: [
      {
        key: 'drinks',
        label: 'COOLER',
        x: 22,
        y: 52,
        w: 112,
        h: 48,
        stock: 6,
        maxStock: 6,
        emoji: '🧃',
        accent: '#38BDF8',
        standX: 78,
        standY: 116,
      },
      {
        key: 'hotfood',
        label: 'HOT BAR',
        x: 152,
        y: 52,
        w: 116,
        h: 48,
        stock: 6,
        maxStock: 6,
        emoji: '☕',
        accent: '#FB923C',
        standX: 210,
        standY: 116,
      },
      {
        key: 'snacks',
        label: 'SNACKS',
        x: 22,
        y: 146,
        w: 112,
        h: 46,
        stock: 6,
        maxStock: 6,
        emoji: '🍜',
        accent: '#00E5A3',
        standX: 78,
        standY: 208,
      },
    ] as Station[],
    customers: [] as Customer[],
    floats: [] as FloatPop[],
    sparks: [] as CoinSpark[],
    nextId: 1,
    spawnTick: 0,
    autoScanTick: 0,
    autoRestockTick: 0,
    managerBounce: 0,
    combo: 0,
    comboDecay: 0,
    time: 0,
  });

  const scanNextCustomer = (isAuto = false) => {
    const sim = simRef.current;
    const p = propsRef.current;

    const queuing = sim.customers.filter((c) => c.state === 'queuing');
    if (queuing.length === 0) return false;

    const customer = queuing[0];
    customer.state = 'leaving';
    customer.targetX = 58;
    customer.targetY = 278;

    sim.combo = Math.min(25, sim.combo + 1);
    sim.comboDecay = 220;
    setCombo(sim.combo);
    sim.managerBounce = 8;

    let basePay = 25 + p.scannerLevel * 15;
    if (customer.want === 'hotfood') basePay += p.steamerLevel * 20;
    if (customer.want === 'drinks') basePay += p.slurpeeLevel * 18;
    const comboMult = 1 + Math.min(1.5, sim.combo * 0.08);
    const feverMult = p.feverActive ? 2 : 1;
    const vipMult = customer.isVip ? 2 : 1;
    const earned = Math.round(basePay * comboMult * feverMult * vipMult);

    playBarcodeBeep(p.soundEnabled, sim.combo);
    p.onServeCustomer(earned, customer.isVip ? 25 : 12);

    sim.floats.push({
      x: 312,
      y: 158,
      text: `+${earned} C${customer.isVip ? ' ★' : ''}`,
      color: customer.isVip || p.feverActive ? '#FFB800' : '#00E5A3',
      life: 1,
    });

    for (let i = 0; i < (isAuto ? 5 : 10); i++) {
      const ang = Math.random() * Math.PI * 2;
      const spd = 1.2 + Math.random() * 3;
      sim.sparks.push({
        x: 312,
        y: 178,
        vx: Math.cos(ang) * spd,
        vy: Math.sin(ang) * spd - 1,
        color: i % 2 === 0 ? '#FFB800' : '#00E5A3',
        life: 0.9,
        size: 3,
      });
    }

    return true;
  };

  const restockAllLow = (specificKey?: StationKey) => {
    const sim = simRef.current;
    const p = propsRef.current;
    let didRestock = false;

    sim.stations.forEach((st) => {
      if (specificKey && st.key !== specificKey) return;
      if (st.stock < st.maxStock) {
        st.stock = st.maxStock;
        didRestock = true;
        sim.floats.push({
          x: st.x + st.w / 2,
          y: st.y + 8,
          text: '+STOCK!',
          color: '#38BDF8',
          life: 1,
        });
        for (let i = 0; i < 6; i++) {
          sim.sparks.push({
            x: st.x + st.w / 2,
            y: st.y + st.h / 2,
            vx: (Math.random() - 0.5) * 3.5,
            vy: -1 - Math.random() * 2,
            color: st.accent,
            life: 0.8,
            size: 2.5,
          });
        }
      }
    });

    if (didRestock) {
      playRestockPop(p.soundEnabled);
    }
  };

  const handleCanvasTap = (e: React.PointerEvent<HTMLCanvasElement>) => {
    const rect = e.currentTarget.getBoundingClientRect();
    const x = ((e.clientX - rect.left) / rect.width) * 400;
    const y = ((e.clientY - rect.top) / rect.height) * 268;
    const sim = simRef.current;

    // 1. Check if tapped any shelf to restock
    for (const st of sim.stations) {
      if (
        x >= st.x - 6 &&
        x <= st.x + st.w + 6 &&
        y >= st.y - 6 &&
        y <= st.y + st.h + 10
      ) {
        restockAllLow(st.key);
        return;
      }
    }

    // 2. Otherwise try scanning at checkout!
    if (!scanNextCustomer(false)) {
      // If nobody is at checkout yet, restock any low shelf as helpful tap
      restockAllLow();
    }
  };

  useEffect(() => {
    const canvas = canvasRef.current;
    if (!canvas) return;
    const ctx = canvas.getContext('2d');
    if (!ctx) return;

    const W = 400;
    const H = 268;
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    canvas.width = W * dpr;
    canvas.height = H * dpr;

    const spawnCustomer = () => {
      const sim = simRef.current;
      const p = propsRef.current;
      const station =
        sim.stations[Math.floor(Math.random() * sim.stations.length)];
      const isVip = p.feverActive || Math.random() < 0.14;
      const emoji =
        station.key === 'hotfood' && p.steamerLevel >= 2
          ? '🌭'
          : station.key === 'drinks' && p.slurpeeLevel >= 1
          ? '🍧'
          : station.emoji;

      sim.customers.push({
        id: sim.nextId++,
        x: 56 + (Math.random() - 0.5) * 16,
        y: 266,
        targetX: station.standX + (Math.random() - 0.5) * 24,
        targetY: station.standY,
        state: 'walking_to_shelf',
        want: station.key,
        emoji,
        shirtColor: isVip
          ? '#FFB800'
          : SHIRT_COLORS[Math.floor(Math.random() * SHIRT_COLORS.length)],
        hairColor: HAIR_COLORS[Math.floor(Math.random() * HAIR_COLORS.length)],
        isVip,
        timer: 0,
        walkPhase: Math.random() * Math.PI * 2,
      });
    };

    // Seed 2 customers immediately so store feels alive on load
    if (simRef.current.customers.length === 0) {
      spawnCustomer();
      simRef.current.customers[0].x = 276;
      simRef.current.customers[0].y = 196;
      simRef.current.customers[0].state = 'queuing';
      spawnCustomer();
      simRef.current.customers[1].x = 80;
      simRef.current.customers[1].y = 185;
    }

    let animId = 0;

    const loop = () => {
      const sim = simRef.current;
      const p = propsRef.current;

      sim.time += 0.04;
      sim.managerBounce = Math.max(0, sim.managerBounce - 0.7);

      if (sim.comboDecay > 0) {
        sim.comboDecay -= 1;
        if (sim.comboDecay === 0) {
          sim.combo = 0;
          setCombo(0);
        }
      }

      // Customer spawning (faster with Neon Sign & Fever!)
      const spawnInterval = p.feverActive
        ? 45
        : Math.max(55, 130 - p.neonLevel * 14);
      sim.spawnTick += 1;
      if (sim.spawnTick >= spawnInterval && sim.customers.length < 7) {
        sim.spawnTick = 0;
        spawnCustomer();
      }

      // Auto-Cashier Helper
      if (p.cashierLevel > 0) {
        sim.autoScanTick += 1;
        const autoDelay = Math.max(55, 155 - p.cashierLevel * 26);
        if (sim.autoScanTick >= autoDelay) {
          sim.autoScanTick = 0;
          scanNextCustomer(true);
        }
      }

      // Auto-Restock Cart
      if (p.restockerLevel > 0) {
        sim.autoRestockTick += 1;
        const restockDelay = Math.max(120, 260 - p.restockerLevel * 50);
        if (sim.autoRestockTick >= restockDelay) {
          sim.autoRestockTick = 0;
          restockAllLow();
        }
      }

      // Update Customers
      let qIndex = 0;
      for (let i = sim.customers.length - 1; i >= 0; i--) {
        const c = sim.customers[i];
        c.walkPhase += 0.18;

        if (c.state === 'queuing') {
          const row = Math.floor(qIndex / 4);
          const col = qIndex % 4;
          c.targetX = 274 - col * 24;
          c.targetY = 194 + row * 28;
          qIndex += 1;
        }

        const dx = c.targetX - c.x;
        const dy = c.targetY - c.y;
        const dist = Math.hypot(dx, dy);
        const spd = p.feverActive ? 2.1 : 1.45;

        if (dist > 2.2) {
          c.x += (dx / dist) * spd;
          c.y += (dy / dist) * spd;
        } else {
          if (c.state === 'walking_to_shelf') {
            c.state = 'browsing';
            c.timer = 28;
          } else if (c.state === 'browsing') {
            const st = sim.stations.find((s) => s.key === c.want);
            if (st && st.stock > 0) {
              c.timer -= 1;
              if (c.timer <= 0) {
                st.stock -= 1;
                c.state = 'walking_to_checkout';
                c.targetX = 274;
                c.targetY = 198;
              }
            }
          } else if (c.state === 'walking_to_checkout') {
            c.state = 'queuing';
          } else if (c.state === 'leaving') {
            sim.customers.splice(i, 1);
            continue;
          }
        }
      }

      const qCount = sim.customers.filter((c) => c.state === 'queuing').length;
      const lowCount = sim.stations.filter((s) => s.stock <= 2).length;
      if (qCount !== queueCount) setQueueCount(qCount);
      if (lowCount !== lowStockCount) setLowStockCount(lowCount);

      // Update particles & floating labels
      for (let i = sim.sparks.length - 1; i >= 0; i--) {
        const sp = sim.sparks[i];
        sp.x += sp.vx;
        sp.y += sp.vy;
        sp.vy += 0.08;
        sp.life -= 0.035;
        if (sp.life <= 0) sim.sparks.splice(i, 1);
      }
      for (let i = sim.floats.length - 1; i >= 0; i--) {
        const fl = sim.floats[i];
        fl.y -= 0.7;
        fl.life -= 0.025;
        if (fl.life <= 0) sim.floats.splice(i, 1);
      }

      // ================= RENDER 2D CONVENIENCE STORE =================
      ctx.save();
      ctx.scale(dpr, dpr);

      // 1. Checkered Convenience Store Tile Floor
      const tile = 22;
      for (let ty = 36; ty < H; ty += tile) {
        for (let tx = 0; tx < W; tx += tile) {
          const even = ((tx / tile + ty / tile) | 0) % 2 === 0;
          ctx.fillStyle = even ? '#1B2434' : '#161E2C';
          ctx.fillRect(tx, ty, tile, tile);
        }
      }

      // Subtle Rush Hour Fever golden glow overlay
      if (p.feverActive) {
        const pulse = 0.08 + Math.sin(sim.time * 4) * 0.04;
        ctx.fillStyle = `rgba(255, 184, 0, ${pulse})`;
        ctx.fillRect(0, 36, W, H - 36);
      }

      // 2. Top Store Wall + Signature 7-Eleven / 24-7 Tri-Color Neon Stripe
      ctx.fillStyle = '#0E1420';
      ctx.fillRect(0, 0, W, 40);
      ctx.fillStyle = '#00E5A3';
      ctx.fillRect(0, 32, W, 3);
      ctx.fillStyle = '#FF7A00';
      ctx.fillRect(0, 35, W, 2.5);
      ctx.fillStyle = '#FF4D6D';
      ctx.fillRect(0, 37.5, W, 2.5);

      // Neon 24/7 Sign on wall (hidden when Fever pill occupies header)
      if (!p.feverActive) {
        const signFlicker = p.powerUrgent && Math.sin(sim.time * 14) > 0.65;
        ctx.font = '700 11px "Space Grotesk", sans-serif';
        ctx.textAlign = 'center';
        ctx.fillStyle = signFlicker ? '#475569' : '#00E5A3';
        ctx.shadowColor = signFlicker ? 'transparent' : '#00E5A3';
        ctx.shadowBlur = 10;
        ctx.fillText('★  RUSH MART 24/7  ★', W / 2, 21);
        ctx.shadowBlur = 0;
      }

      // Entrance Sliding Glass Doors (bottom-left)
      ctx.fillStyle = '#0B111C';
      ctx.fillRect(28, H - 10, 60, 8);
      ctx.fillStyle = 'rgba(56, 189, 248, 0.55)';
      ctx.fillRect(32, H - 7, 52, 3);

      // 3. Draw Interactive Stations (Cooler, Hot Bar, Snacks)
      sim.stations.forEach((st) => {
        const isLow = st.stock <= 2;
        const isEmpty = st.stock === 0;

        // Shadow
        ctx.fillStyle = 'rgba(0,0,0,0.35)';
        ctx.fillRect(st.x + 3, st.y + 5, st.w, st.h);

        // Cabinet body
        ctx.fillStyle = '#243044';
        ctx.strokeStyle = isEmpty
          ? '#FF4D6D'
          : isLow
          ? '#FFB800'
          : st.accent;
        ctx.lineWidth = isLow ? 2.2 : 1.5;
        ctx.beginPath();
        ctx.roundRect(st.x, st.y, st.w, st.h, 8);
        ctx.fill();
        ctx.stroke();

        // Product slots inside shelf
        const slotW = (st.w - 16) / st.maxStock;
        for (let k = 0; k < st.maxStock; k++) {
          const filled = k < st.stock;
          ctx.fillStyle = filled ? st.accent : '#111722';
          ctx.globalAlpha = filled ? 0.85 : 0.5;
          ctx.fillRect(st.x + 8 + k * slotW + 1, st.y + 18, slotW - 3, 18);
        }
        ctx.globalAlpha = 1;

        // Station Header Label
        ctx.font = '700 9px "JetBrains Mono", monospace';
        ctx.textAlign = 'left';
        ctx.fillStyle = '#E6EDF3';
        ctx.fillText(`${st.emoji} ${st.label}`, st.x + 7, st.y + 13);

        // Stock counter badge
        ctx.textAlign = 'right';
        ctx.fillStyle = isEmpty ? '#FF4D6D' : isLow ? '#FFB800' : '#00E5A3';
        ctx.fillText(`${st.stock}/${st.maxStock}`, st.x + st.w - 7, st.y + 13);

        // Tap-to-restock pulsing alert pill when low
        if (isLow) {
          ctx.fillStyle = isEmpty ? '#FF4D6D' : '#FFB800';
          ctx.font = '700 8px "JetBrains Mono", monospace';
          ctx.textAlign = 'center';
          ctx.fillText(
            isEmpty ? 'TAP RESTOCK!' : 'LOW STOCK',
            st.x + st.w / 2,
            st.y + st.h - 3
          );
        }
      });

      // Slurpee Machine visual badge if unlocked
      if (p.slurpeeLevel > 0) {
        ctx.fillStyle = '#EC4899';
        ctx.fillRect(284, 54, 24, 34);
        ctx.fillStyle = '#38BDF8';
        ctx.fillRect(288, 58, 7, 16);
        ctx.fillStyle = '#F472B6';
        ctx.fillRect(297, 58, 7, 16);
      }

      // 4. Checkout Counter + Manager + Optional Helper Sprite
      // Counter Desk
      ctx.fillStyle = 'rgba(0,0,0,0.35)';
      ctx.fillRect(298, 134, 82, 92);
      ctx.fillStyle = '#263347';
      ctx.strokeStyle = '#00E5A3';
      ctx.lineWidth = 2;
      ctx.beginPath();
      ctx.roundRect(294, 130, 82, 92, 10);
      ctx.fill();
      ctx.stroke();

      // POS Register Screen
      ctx.fillStyle = '#0B111C';
      ctx.fillRect(302, 168, 22, 16);
      ctx.fillStyle = '#00E5A3';
      ctx.fillRect(305, 171, 16, 10);

      // Manager Avatar behind checkout
      const my = 176 - sim.managerBounce;
      ctx.fillStyle = '#00E5A3'; // Store vest
      ctx.beginPath();
      ctx.arc(348, my + 8, 10, 0, Math.PI * 2);
      ctx.fill();
      ctx.fillStyle = '#FDE68A'; // Face
      ctx.beginPath();
      ctx.arc(348, my - 4, 8, 0, Math.PI * 2);
      ctx.fill();
      ctx.fillStyle = '#00E5A3'; // Cap
      ctx.fillRect(340, my - 12, 16, 5);

      // Part-time Cashier Helper Sprite if hired!
      if (p.cashierLevel > 0) {
        ctx.fillStyle = '#38BDF8';
        ctx.beginPath();
        ctx.arc(348, 148, 8, 0, Math.PI * 2);
        ctx.fill();
        ctx.fillStyle = '#FDE68A';
        ctx.beginPath();
        ctx.arc(348, 138, 6.5, 0, Math.PI * 2);
        ctx.fill();
      }

      ctx.font = '700 9px "JetBrains Mono", monospace';
      ctx.textAlign = 'center';
      ctx.fillStyle = '#00E5A3';
      ctx.fillText('CHECKOUT', 335, 215);

      // 5. Render Cute 2D Customers
      sim.customers.forEach((c) => {
        const bob =
          c.state === 'walking_to_shelf' ||
          c.state === 'walking_to_checkout' ||
          c.state === 'leaving'
            ? Math.sin(c.walkPhase) * 2.5
            : 0;

        // Floor shadow
        ctx.fillStyle = 'rgba(0,0,0,0.35)';
        ctx.beginPath();
        ctx.ellipse(c.x, c.y + 11, 9, 4, 0, 0, Math.PI * 2);
        ctx.fill();

        // VIP Halo
        if (c.isVip) {
          ctx.strokeStyle = '#FFB800';
          ctx.lineWidth = 1.5;
          ctx.beginPath();
          ctx.arc(c.x, c.y + bob, 14, 0, Math.PI * 2);
          ctx.stroke();
        }

        // Body
        ctx.fillStyle = c.shirtColor;
        ctx.beginPath();
        ctx.arc(c.x, c.y + 3 + bob, 9, 0, Math.PI * 2);
        ctx.fill();

        // Head
        ctx.fillStyle = '#FDE68A';
        ctx.beginPath();
        ctx.arc(c.x, c.y - 7 + bob, 7.5, 0, Math.PI * 2);
        ctx.fill();

        // Hair
        ctx.fillStyle = c.hairColor;
        ctx.beginPath();
        ctx.arc(c.x, c.y - 10 + bob, 7, Math.PI, Math.PI * 2);
        ctx.fill();

        // Order / Waiting Speech Bubble
        if (c.state !== 'leaving') {
          const st = sim.stations.find((s) => s.key === c.want);
          const waitingStock = c.state === 'browsing' && st && st.stock === 0;
          ctx.fillStyle = waitingStock ? '#FF4D6D' : '#FFFFFF';
          ctx.beginPath();
          ctx.roundRect(c.x - 10, c.y - 31 + bob, 20, 15, 5);
          ctx.fill();
          ctx.font = '10px sans-serif';
          ctx.textAlign = 'center';
          ctx.fillText(
            waitingStock ? '❗' : c.state === 'queuing' ? '💳' : c.emoji,
            c.x,
            c.y - 20 + bob
          );
        }
      });

      // 6. Coin Sparks
      sim.sparks.forEach((sp) => {
        ctx.globalAlpha = Math.max(0, sp.life);
        ctx.fillStyle = sp.color;
        ctx.fillRect(sp.x, sp.y, sp.size, sp.size);
      });
      ctx.globalAlpha = 1;

      // 7. Floating Coins / Restock Popups
      ctx.font = '700 11px "JetBrains Mono", monospace';
      ctx.textAlign = 'center';
      sim.floats.forEach((fl) => {
        ctx.globalAlpha = Math.max(0, fl.life);
        ctx.fillStyle = fl.color;
        ctx.fillText(fl.text, fl.x, fl.y);
      });
      ctx.globalAlpha = 1;

      ctx.restore();
      animId = requestAnimationFrame(loop);
    };

    animId = requestAnimationFrame(loop);
    return () => cancelAnimationFrame(animId);
  }, []);

  return (
    <div className="relative w-full bg-[#0E1420] border-b border-white/10 select-none">
      {/* Fever / Combo Floating Pill */}
      <div className="pointer-events-none absolute top-2 left-3 right-3 z-10 flex items-center justify-between text-[10px] font-mono-num font-bold">
        {feverActive ? (
          <span className="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full bg-[#FFB800] text-[#080B10] shadow-[0_0_16px_rgba(255,184,0,0.65)] animate-pulse">
            <Sparkles className="w-3 h-3" />
            RUSH HOUR FEVER (2x COINS!)
          </span>
        ) : (
          <span className="px-2 py-0.5 rounded-md bg-black/55 border border-white/10 text-[#C9D1D9]">
            QUEUE: {queueCount}
          </span>
        )}

        {combo > 1 && (
          <span className="inline-flex items-center gap-1 px-2 py-0.5 rounded-md bg-[#FFB800]/20 border border-[#FFB800]/50 text-[#FFB800]">
            <Flame className="w-3 h-3 fill-[#FFB800]" />
            RUSH x{combo}
          </span>
        )}
      </div>

      {/* Live 2D Store Canvas */}
      <canvas
        ref={canvasRef}
        onPointerDown={handleCanvasTap}
        className="w-full h-[256px] block cursor-pointer touch-none"
      />

      {/* Tactile Action Bar Directly Under the 2D Store */}
      <div className="grid grid-cols-2 gap-2 px-3 py-2 bg-[#0B101A] border-t border-white/[0.06]">
        <button
          type="button"
          onClick={() => scanNextCustomer(false)}
          className={`py-2.5 px-3 rounded-xl font-display font-bold text-xs flex items-center justify-center gap-1.5 transition-all active:scale-95 cursor-pointer ${
            queueCount > 0
              ? 'bg-gradient-to-r from-[#00E5A3] to-[#00C48C] text-[#080B10] shadow-[0_0_18px_rgba(0,229,163,0.35)]'
              : 'bg-white/[0.06] text-[#8B949E] border border-white/10'
          }`}
        >
          <ScanBarcode className="w-4 h-4" />
          <span>SCAN ({queueCount})</span>
        </button>

        <button
          type="button"
          onClick={() => restockAllLow()}
          className={`py-2.5 px-3 rounded-xl font-display font-bold text-xs flex items-center justify-center gap-1.5 transition-all active:scale-95 cursor-pointer ${
            lowStockCount > 0
              ? 'bg-gradient-to-r from-[#FFB800] to-[#FF8A00] text-[#080B10] shadow-[0_0_18px_rgba(255,184,0,0.35)]'
              : 'bg-white/[0.06] text-[#C9D1D9] border border-white/10 hover:bg-white/10'
          }`}
        >
          <PackagePlus className="w-4 h-4" />
          <span>
            {lowStockCount > 0 ? `RESTOCK (${lowStockCount} LOW)` : 'RESTOCK ALL'}
          </span>
        </button>
      </div>
    </div>
  );
};
