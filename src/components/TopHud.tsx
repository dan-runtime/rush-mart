import React from 'react';
import {
  Coins,
  Eye,
  Flame,
  Shield,
  ShieldAlert,
  Volume2,
  VolumeX,
  Zap,
} from 'lucide-react';
import { StealthMode } from '../types';
import { formatCurrency } from '../utils/payoffEngine';

interface TopHudProps {
  level: number;
  xp: number;
  xpToNext: number;
  streak: number;
  dailyEnergy: number;
  dailyEnergyMax: number;
  bankedAmmo: number;
  stealthMode: StealthMode;
  soundEnabled: boolean;
  onToggleStealth: () => void;
  onToggleSound: () => void;
  onOpenPaydayDrop: () => void;
  onBankEnergy: () => void;
}

export const TopHud: React.FC<TopHudProps> = ({
  level,
  xp,
  xpToNext,
  streak,
  dailyEnergy,
  dailyEnergyMax,
  bankedAmmo,
  stealthMode,
  soundEnabled,
  onToggleStealth,
  onToggleSound,
  onOpenPaydayDrop,
  onBankEnergy,
}) => {
  const xpPct = Math.min(100, Math.round((xp / xpToNext) * 100));
  const energyPct = Math.max(
    0,
    Math.min(100, Math.round((dailyEnergy / dailyEnergyMax) * 100))
  );
  const isLowEnergy = energyPct <= 20;

  return (
    <header className="sticky top-0 z-30 bg-[#0B0F17]/95 backdrop-blur-xl border-b border-white/[0.08] px-3.5 pt-2.5 pb-3">
      {/* Row 1: Brand / Level + Streak + Controls */}
      <div className="flex items-center justify-between gap-2 mb-2.5">
        <div className="flex items-center gap-2 min-w-0">
          <div className="w-9 h-9 rounded-xl bg-gradient-to-br from-[#00E5A3] to-[#00996B] flex items-center justify-center shadow-[0_0_16px_rgba(0,229,163,0.35)] border border-white/25 shrink-0">
            <span className="font-display font-bold text-[#080B10] text-sm">
              L{level}
            </span>
          </div>
          <div className="min-w-0">
            <div className="flex items-center gap-1.5">
              <span className="font-display font-bold text-sm tracking-tight text-white truncate">
                {stealthMode === 'game' ? 'PAYDAY RUSH' : 'DEBT LEDGER'}
              </span>
              <span className="inline-flex items-center gap-0.5 px-1.5 py-0.5 rounded-md bg-[#FFB800]/15 border border-[#FFB800]/35 text-[#FFB800] text-[10px] font-mono-num font-bold shrink-0">
                <Flame className="w-3 h-3 fill-[#FFB800]" />
                {streak}x
              </span>
            </div>
            <div className="flex items-center gap-1.5 mt-0.5">
              <div className="w-16 h-1.5 bg-[#161C28] rounded-full overflow-hidden border border-white/5">
                <div
                  className="h-full bg-gradient-to-r from-[#FFB800] to-[#FFD166] rounded-full transition-all duration-500"
                  style={{ width: `${xpPct}%` }}
                />
              </div>
              <span className="text-[10px] font-mono-num text-[#8B949E]">
                {xp}/{xpToNext}
              </span>
            </div>
          </div>
        </div>

        {/* Right Controls: The Drop + Sound + Mask */}
        <div className="flex items-center gap-1.5 shrink-0">
          <button
            onClick={onOpenPaydayDrop}
            className="flex items-center gap-1 px-2 py-1.5 rounded-xl bg-[#FFB800]/15 hover:bg-[#FFB800]/25 border border-[#FFB800]/40 text-[#FFB800] text-[11px] font-bold active:scale-95 transition-all cursor-pointer whitespace-nowrap"
            title="Launch Payday Drop"
          >
            <Coins className="w-3.5 h-3.5" />
            <span>Drop</span>
          </button>

          <button
            onClick={onToggleSound}
            className="w-8 h-8 rounded-xl bg-white/[0.04] border border-white/10 flex items-center justify-center text-[#8B949E] hover:text-white active:scale-95 transition-all cursor-pointer"
            title={soundEnabled ? 'Mute Arcade SFX' : 'Enable Arcade SFX'}
          >
            {soundEnabled ? (
              <Volume2 className="w-3.5 h-3.5 text-[#00E5A3]" />
            ) : (
              <VolumeX className="w-3.5 h-3.5" />
            )}
          </button>

          <button
            onClick={onToggleStealth}
            className={`flex items-center gap-1 px-2 py-1.5 rounded-xl text-[11px] font-semibold border transition-all cursor-pointer active:scale-95 whitespace-nowrap ${
              stealthMode === 'game'
                ? 'bg-white/[0.04] border-white/10 text-[#00E5A3] hover:border-[#00E5A3]/50'
                : 'bg-[#FFB800]/15 border-[#FFB800]/40 text-[#FFB800]'
            }`}
            title="Switch between Stealth Game Mode and Private Ledger Mode"
          >
            {stealthMode === 'game' ? (
              <>
                <Shield className="w-3.5 h-3.5" />
                <span>Stealth</span>
              </>
            ) : (
              <>
                <Eye className="w-3.5 h-3.5" />
                <span>Ledger</span>
              </>
            )}
          </button>
        </div>
      </div>

      {/* Row 2: Crew Energy Bar + Daily Ammo Banking */}
      <div className="hud-card-subtle rounded-xl px-3 py-2">
        <div className="flex items-center justify-between text-[11px] mb-1.5">
          <span className="flex items-center gap-1 font-semibold text-[#C9D1D9]">
            {isLowEnergy ? (
              <ShieldAlert className="w-3.5 h-3.5 text-[#FF4D6D]" />
            ) : (
              <Zap className="w-3.5 h-3.5 text-[#00E5A3]" />
            )}
            {stealthMode === 'game' ? 'Crew Energy' : 'Safe-to-Spend'}
          </span>

          <div className="flex items-center gap-2">
            {bankedAmmo > 0 && (
              <span className="px-1.5 py-0.5 rounded bg-[#FFB800]/15 border border-[#FFB800]/30 text-[#FFB800] text-[10px] font-mono-num font-bold">
                +{formatCurrency(bankedAmmo, stealthMode)} Ammo
              </span>
            )}
            {dailyEnergy > 0 && (
              <button
                onClick={onBankEnergy}
                className="px-1.5 py-0.5 rounded bg-[#00E5A3]/15 hover:bg-[#00E5A3]/25 border border-[#00E5A3]/35 text-[#00E5A3] text-[10px] font-bold cursor-pointer active:scale-95 transition-all"
                title="End day & bank unspent budget into Crit Ammo"
              >
                Bank Fuel
              </button>
            )}
          </div>
        </div>

        <div className="flex items-center gap-2.5">
          <div className="flex-1 h-2 bg-[#090C12] rounded-full overflow-hidden border border-white/5 p-[1px]">
            <div
              className={`h-full rounded-full transition-all duration-500 ${
                isLowEnergy
                  ? 'bg-gradient-to-r from-[#FF4D6D] to-[#FF758F]'
                  : 'bg-gradient-to-r from-[#00E5A3] to-[#38BDF8]'
              }`}
              style={{ width: `${energyPct}%` }}
            />
          </div>
          <span
            className={`text-[10px] font-mono-num font-bold shrink-0 ${
              isLowEnergy ? 'text-[#FF4D6D]' : 'text-[#00E5A3]'
            }`}
          >
            {formatCurrency(dailyEnergy, stealthMode)} / {formatCurrency(dailyEnergyMax, stealthMode)}
          </span>
        </div>
      </div>
    </header>
  );
};
