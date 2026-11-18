import React, { useState } from 'react';
import { Calendar, Flag, SlidersHorizontal, Sparkles } from 'lucide-react';
import { StealthMode, StrategyMode, VaultTarget } from '../types';
import { formatCurrency, simulatePayoff } from '../utils/payoffEngine';

interface ExtractionMapProps {
  targets: VaultTarget[];
  strategy: StrategyMode;
  stealthMode: StealthMode;
  onSwitchStrategy: (strategy: StrategyMode) => void;
}

export const ExtractionMap: React.FC<ExtractionMapProps> = ({
  targets,
  strategy,
  stealthMode,
  onSwitchStrategy,
}) => {
  const [monthlyExtra, setMonthlyExtra] = useState(250);

  const activeSim = simulatePayoff(targets, strategy, monthlyExtra);
  const altStrategy: StrategyMode =
    strategy === 'quick-clear' ? 'heat-sweep' : 'quick-clear';
  const altSim = simulatePayoff(targets, altStrategy, monthlyExtra);

  const totalMinDue = targets.reduce((sum, t) => sum + t.minDue, 0);

  return (
    <div className="px-4 py-4 space-y-5 pb-28">
      {/* Header */}
      <div>
        <h2 className="font-display font-bold text-lg text-white">
          {stealthMode === 'game' ? 'Extraction Map' : 'Debt-Free Timeline'}
        </h2>
        <p className="text-xs text-[#8B949E]">
          Compare <strong className="text-[#00E5A3]">Quick Clear</strong> (Snowball) vs.{' '}
          <strong className="text-[#FF4D6D]">Heat Sweep</strong> (Avalanche) live
        </p>
      </div>

      {/* Strategy Switcher */}
      <div className="grid grid-cols-2 gap-2">
        <button
          onClick={() => onSwitchStrategy('quick-clear')}
          className={`p-3 rounded-2xl border text-left transition-all cursor-pointer ${
            strategy === 'quick-clear'
              ? 'bg-[#00E5A3]/12 border-[#00E5A3] shadow-[0_0_20px_rgba(0,229,163,0.15)]'
              : 'bg-[#161B22] border-[#262E3B] opacity-75 hover:opacity-100'
          }`}
        >
          <div className="text-xs font-display font-bold text-white">
            ⚡ Quick Clear
          </div>
          <div className="text-[11px] text-[#8B949E] mt-0.5">
            {stealthMode === 'game' ? 'Lowest HP first' : 'Snowball (lowest balance)'}
          </div>
        </button>

        <button
          onClick={() => onSwitchStrategy('heat-sweep')}
          className={`p-3 rounded-2xl border text-left transition-all cursor-pointer ${
            strategy === 'heat-sweep'
              ? 'bg-[#FF4D6D]/12 border-[#FF4D6D] shadow-[0_0_20px_rgba(255,77,109,0.15)]'
              : 'bg-[#161B22] border-[#262E3B] opacity-75 hover:opacity-100'
          }`}
        >
          <div className="text-xs font-display font-bold text-white">
            🔥 Heat Sweep
          </div>
          <div className="text-[11px] text-[#8B949E] mt-0.5">
            {stealthMode === 'game' ? 'Highest Heat first' : 'Avalanche (highest APR)'}
          </div>
        </button>
      </div>

      {/* Final Extraction Hero */}
      <div className="rounded-2xl bg-gradient-to-br from-[#1A222E] to-[#12171F] border border-[#2D3748] p-4">
        <div className="flex items-center justify-between gap-2 mb-2">
          <span className="inline-flex items-center gap-1.5 text-[11px] font-bold uppercase tracking-wider text-[#00E5A3]">
            <Flag className="w-3.5 h-3.5" />
            {stealthMode === 'game' ? 'Final Extraction' : 'Projected Debt-Free Date'}
          </span>
          <span className="font-mono-num text-xs text-[#8B949E]">
            {activeSim.months} mo{activeSim.months === 1 ? '' : 's'}
          </span>
        </div>

        <div className="flex items-baseline justify-between gap-2">
          <div className="font-display font-bold text-3xl text-white">
            {activeSim.extractionDateLabel}
          </div>
          <div className="text-right">
            <div className="text-[11px] text-[#8B949E]">
              {stealthMode === 'game' ? 'Heat Avoided' : 'Interest Saved'}
            </div>
            <div className="font-mono-num font-bold text-sm text-[#FFB800]">
              +{formatCurrency(activeSim.interestSavedVsMinOnly, stealthMode)}
            </div>
          </div>
        </div>

        {/* Comparison Pill */}
        <div className="mt-3 pt-3 border-t border-[#262E3B] flex items-center justify-between text-[11px]">
          <span className="text-[#8B949E]">
            {altStrategy === 'heat-sweep' ? 'Heat Sweep' : 'Quick Clear'} comparison:
          </span>
          <span className="font-mono-num text-[#C9D1D9]">
            {altSim.extractionDateLabel} ({formatCurrency(altSim.totalInterestPaid, stealthMode)} heat)
          </span>
        </div>
      </div>

      {/* Monthly Strike Power Slider */}
      <div className="rounded-2xl bg-[#161B22] border border-[#262E3B] p-4 space-y-3">
        <div className="flex items-center justify-between">
          <span className="flex items-center gap-1.5 text-xs font-semibold text-white">
            <SlidersHorizontal className="w-3.5 h-3.5 text-[#00E5A3]" />
            {stealthMode === 'game' ? 'Extra Strike Ammo / mo' : 'Extra Monthly Payment'}
          </span>
          <span className="font-mono-num font-bold text-sm text-[#00E5A3]">
            +{formatCurrency(monthlyExtra, stealthMode)}
          </span>
        </div>

        <input
          type="range"
          min={0}
          max={1000}
          step={25}
          value={monthlyExtra}
          onChange={(e) => setMonthlyExtra(Number(e.target.value))}
          className="w-full accent-[#00E5A3] cursor-pointer"
        />

        <div className="flex items-center justify-between text-[11px] text-[#8B949E] font-mono-num">
          <span>Base Mins: {formatCurrency(totalMinDue, stealthMode)}/mo</span>
          <span>Total Rush: {formatCurrency(totalMinDue + monthlyExtra, stealthMode)}/mo</span>
        </div>
      </div>

      {/* Vertical Extraction Route */}
      <section className="space-y-2.5">
        <h3 className="font-display font-bold text-xs uppercase tracking-wider text-[#8B949E]">
          Extraction Route ({activeSim.milestones.length} Vaults)
        </h3>

        {activeSim.milestones.length === 0 ? (
          <div className="rounded-2xl bg-[#161B22] border border-[#262E3B] p-4 text-center text-xs text-[#8B949E]">
            <Sparkles className="w-5 h-5 text-[#00E5A3] mx-auto mb-1" />
            All vaults already cleared!
          </div>
        ) : (
          <div className="relative pl-5 space-y-3">
            <div className="absolute left-[7px] top-2 bottom-2 w-0.5 bg-[#262E3B]" />
            {activeSim.milestones.map((m, idx) => (
              <div
                key={m.vaultId}
                className="relative bg-[#161B22] border border-[#262E3B] rounded-xl p-3 flex items-center justify-between gap-3"
              >
                <span
                  className="absolute -left-[17px] w-3 h-3 rounded-full border-2 border-[#0D1117]"
                  style={{ backgroundColor: m.accentColor }}
                />
                <div className="min-w-0">
                  <div className="text-[10px] font-mono-num font-bold text-[#8B949E] uppercase">
                    Phase {idx + 1} • Month {m.monthIndex}
                  </div>
                  <div className="font-display font-bold text-sm text-white truncate">
                    {stealthMode === 'game' ? m.codename : m.realName}
                  </div>
                </div>
                <div className="flex items-center gap-1 text-xs font-mono-num font-bold text-[#00E5A3] shrink-0">
                  <Calendar className="w-3.5 h-3.5" />
                  <span>{m.monthLabel}</span>
                </div>
              </div>
            ))}
          </div>
        )}
      </section>
    </div>
  );
};
