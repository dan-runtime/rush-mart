import React, { useState } from 'react';
import { Coins, Sparkles, X, Zap } from 'lucide-react';
import { StealthMode, VaultTarget } from '../types';
import { formatCurrency } from '../utils/payoffEngine';

interface PaydayDropModalProps {
  isOpen: boolean;
  primaryTarget: VaultTarget | undefined;
  stealthMode: StealthMode;
  onClose: () => void;
  onLaunchPaydayRush: (energyBoost: number, strikeAmount: number) => void;
}

export const PaydayDropModal: React.FC<PaydayDropModalProps> = ({
  isOpen,
  primaryTarget,
  stealthMode,
  onClose,
  onLaunchPaydayRush,
}) => {
  const [dropAmount, setDropAmount] = useState<string>('500');
  const [strikeRatio, setStrikeRatio] = useState<number>(75); // % of drop going to Strike Ammo

  if (!isOpen) return null;

  const total = Math.max(0, Number(dropAmount) || 0);
  const strikeAmmo = Math.round((total * strikeRatio) / 100);
  const energyBoost = total - strikeAmmo;

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (total <= 0) return;
    onLaunchPaydayRush(energyBoost, strikeAmmo);
    onClose();
  };

  return (
    <div className="absolute inset-0 z-50 flex items-end justify-center bg-black/75 backdrop-blur-sm">
      <div className="w-full bg-gradient-to-b from-[#1A2332] to-[#131820] border-t border-[#FFB800]/40 rounded-t-3xl p-5 pb-7 shadow-[0_-16px_48px_rgba(255,184,0,0.18)] animate-toast-drop">
        <div className="flex items-center justify-between mb-4">
          <div className="flex items-center gap-2">
            <div className="w-9 h-9 rounded-xl bg-[#FFB800]/20 border border-[#FFB800]/40 flex items-center justify-center text-[#FFB800]">
              <Coins className="w-5 h-5" />
            </div>
            <div>
              <h3 className="font-display font-bold text-base text-white">
                {stealthMode === 'game' ? 'THE DROP IS LIVE!' : 'Log Payday Allocation'}
              </h3>
              <p className="text-[11px] text-[#8B949E]">
                {stealthMode === 'game'
                  ? 'Split loot into Crew Energy & Strike Ammo'
                  : 'Allocate paycheck to budget & primary debt'}
              </p>
            </div>
          </div>

          <button
            type="button"
            onClick={onClose}
            className="w-8 h-8 rounded-full bg-[#0D1117] border border-[#262E3B] flex items-center justify-center text-[#8B949E] hover:text-white cursor-pointer"
          >
            <X className="w-4 h-4" />
          </button>
        </div>

        <form onSubmit={handleSubmit} className="space-y-4">
          <div>
            <label className="block text-[11px] font-bold uppercase tracking-wider text-[#8B949E] mb-1.5">
              {stealthMode === 'game' ? 'Loot Drop Amount (CR)' : 'Paycheck Allocation ($)'}
            </label>
            <input
              type="number"
              min={10}
              value={dropAmount}
              onChange={(e) => setDropAmount(e.target.value)}
              className="w-full bg-[#0D1117] border border-[#262E3B] focus:border-[#FFB800] rounded-2xl px-4 py-3 font-mono-num font-extrabold text-2xl text-[#FFB800] outline-none"
            />
          </div>

          <div className="bg-[#0D1117] border border-[#262E3B] rounded-2xl p-3.5 space-y-2.5">
            <div className="flex items-center justify-between text-xs">
              <span className="text-[#8B949E]">Allocation Split</span>
              <span className="font-mono-num font-bold text-[#00E5A3]">
                {strikeRatio}% Strike / {100 - strikeRatio}% Energy
              </span>
            </div>

            <input
              type="range"
              min={20}
              max={100}
              step={5}
              value={strikeRatio}
              onChange={(e) => setStrikeRatio(Number(e.target.value))}
              className="w-full accent-[#FFB800] cursor-pointer"
            />

            <div className="grid grid-cols-2 gap-2 pt-1">
              <div className="rounded-xl bg-[#161B22] border border-[#262E3B] p-2.5">
                <div className="text-[10px] text-[#8B949E]">
                  ⚡ {stealthMode === 'game' ? 'Strike Ammo' : 'Debt Payment'}
                </div>
                <div className="font-mono-num font-bold text-sm text-[#00E5A3] mt-0.5">
                  {formatCurrency(strikeAmmo, stealthMode)}
                </div>
                {primaryTarget && (
                  <div className="text-[10px] text-[#8B949E] truncate mt-0.5">
                    → {stealthMode === 'game' ? primaryTarget.codename : primaryTarget.realName}
                  </div>
                )}
              </div>

              <div className="rounded-xl bg-[#161B22] border border-[#262E3B] p-2.5">
                <div className="text-[10px] text-[#8B949E]">
                  🔋 {stealthMode === 'game' ? 'Crew Energy' : 'Spending Fuel'}
                </div>
                <div className="font-mono-num font-bold text-sm text-[#38BDF8] mt-0.5">
                  +{formatCurrency(energyBoost, stealthMode)}
                </div>
                <div className="text-[10px] text-[#8B949E] mt-0.5">
                  Refills daily bar
                </div>
              </div>
            </div>
          </div>

          <button
            type="submit"
            className="w-full py-3.5 rounded-2xl bg-gradient-to-r from-[#FFB800] to-[#FF8A00] text-[#0D1117] font-display font-bold text-sm flex items-center justify-center gap-2 shadow-[0_0_24px_rgba(255,184,0,0.35)] active:scale-[0.98] transition-all cursor-pointer"
          >
            <Sparkles className="w-4 h-4" />
            <span>LAUNCH PAYDAY RUSH</span>
            <Zap className="w-4 h-4 fill-[#0D1117]" />
          </button>
        </form>
      </div>
    </div>
  );
};
