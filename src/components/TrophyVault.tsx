import React from 'react';
import { Award, Flame, Plus, Trophy, Unlock } from 'lucide-react';
import { StealthMode, TrophyVaultItem } from '../types';
import { formatCurrency } from '../utils/payoffEngine';

interface TrophyVaultProps {
  trophies: TrophyVaultItem[];
  stealthMode: StealthMode;
  onOpenAddTarget: () => void;
}

export const TrophyVault: React.FC<TrophyVaultProps> = ({
  trophies,
  stealthMode,
  onOpenAddTarget,
}) => {
  const totalHeatAvoided = trophies.reduce((sum, t) => sum + t.heatAvoided, 0);
  const totalClearedHp = trophies.reduce((sum, t) => sum + t.originalHp, 0);

  return (
    <div className="px-4 py-4 space-y-5 pb-28">
      {/* Header */}
      <div className="flex items-center justify-between gap-2">
        <div>
          <h2 className="font-display font-bold text-lg text-white">
            Trophy Vault
          </h2>
          <p className="text-xs text-[#8B949E]">
            {stealthMode === 'game'
              ? 'Cracked Vaults & Heat Avoided'
              : 'Paid-Off Debts & Interest Saved'}
          </p>
        </div>

        <button
          onClick={onOpenAddTarget}
          className="flex items-center gap-1 px-3 py-2 rounded-xl bg-[#161B22] hover:bg-[#1E2631] border border-[#262E3B] text-xs font-semibold text-[#00E5A3] active:scale-95 transition-all cursor-pointer"
        >
          <Plus className="w-3.5 h-3.5" />
          <span>{stealthMode === 'game' ? 'New Target' : 'Add Debt'}</span>
        </button>
      </div>

      {/* Summary Stats */}
      <div className="grid grid-cols-2 gap-3">
        <div className="rounded-2xl bg-[#161B22] border border-[#262E3B] p-3.5">
          <div className="flex items-center gap-1.5 text-[11px] text-[#8B949E] mb-1">
            <Trophy className="w-3.5 h-3.5 text-[#FFB800]" />
            <span>{stealthMode === 'game' ? 'Total Cracked' : 'Total Paid Off'}</span>
          </div>
          <div className="font-mono-num font-extrabold text-xl text-white">
            {formatCurrency(totalClearedHp, stealthMode)}
          </div>
          <div className="text-[11px] text-[#00E5A3] mt-0.5 font-mono-num">
            {trophies.length} Vault{trophies.length === 1 ? '' : 's'}
          </div>
        </div>

        <div className="rounded-2xl bg-[#161B22] border border-[#262E3B] p-3.5">
          <div className="flex items-center gap-1.5 text-[11px] text-[#8B949E] mb-1">
            <Flame className="w-3.5 h-3.5 text-[#FF4D6D]" />
            <span>{stealthMode === 'game' ? 'Heat Avoided' : 'Interest Saved'}</span>
          </div>
          <div className="font-mono-num font-extrabold text-xl text-[#FFB800]">
            {formatCurrency(totalHeatAvoided, stealthMode)}
          </div>
          <div className="text-[11px] text-[#8B949E] mt-0.5">
            Lifetime bonus
          </div>
        </div>
      </div>

      {/* Cracked Vault Cards */}
      <div className="space-y-2.5">
        {trophies.map((item) => (
          <div
            key={item.id}
            className="rounded-2xl bg-gradient-to-r from-[#161B22] to-[#131922] border border-[#FFB800]/30 p-3.5 flex items-center justify-between gap-3"
          >
            <div className="flex items-center gap-3 min-w-0">
              <div className="w-10 h-10 rounded-xl bg-[#FFB800]/15 border border-[#FFB800]/30 flex items-center justify-center text-[#FFB800] shrink-0">
                <Unlock className="w-5 h-5" />
              </div>
              <div className="min-w-0">
                <div className="flex items-center gap-1.5">
                  <h3 className="font-display font-bold text-sm text-white truncate">
                    {stealthMode === 'game' ? item.codename : item.realName}
                  </h3>
                  <Award className="w-3.5 h-3.5 text-[#FFB800] shrink-0" />
                </div>
                <p className="text-[11px] text-[#8B949E] mt-0.5">
                  Cleared {item.clearedDate} • +{item.xpEarned} XP
                </p>
              </div>
            </div>

            <div className="text-right shrink-0">
              <div className="font-mono-num font-bold text-sm text-[#00E5A3]">
                {formatCurrency(item.originalHp, stealthMode)}
              </div>
              <div className="text-[10px] font-mono-num text-[#FFB800]">
                +{formatCurrency(item.heatAvoided, stealthMode)} saved
              </div>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
};
