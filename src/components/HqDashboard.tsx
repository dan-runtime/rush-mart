import React from 'react';
import {
  Crosshair,
  Flame,
  Clock,
  Zap,
  ChevronRight,
  Sparkles,
  TrendingDown,
} from 'lucide-react';
import {
  ActivityLogItem,
  FloatingDamage,
  StealthMode,
  StrategyMode,
  VaultTarget,
} from '../types';
import {
  formatCurrency,
  getHeatLevel,
  sortTargetsByStrategy,
} from '../utils/payoffEngine';
import { VaultBossVisual } from './VaultBossVisual';

interface HqDashboardProps {
  targets: VaultTarget[];
  strategy: StrategyMode;
  stealthMode: StealthMode;
  activity: ActivityLogItem[];
  shakingVaultId: string | null;
  floatingDamages: FloatingDamage[];
  onStrikeTarget: (vault: VaultTarget) => void;
  onSwitchStrategy: (strategy: StrategyMode) => void;
  onNavigateMap: () => void;
}

export const HqDashboard: React.FC<HqDashboardProps> = ({
  targets,
  strategy,
  stealthMode,
  activity,
  shakingVaultId,
  floatingDamages,
  onStrikeTarget,
  onSwitchStrategy,
  onNavigateMap,
}) => {
  const ordered = sortTargetsByStrategy(targets, strategy);
  const primary = ordered[0];
  const queue = ordered.slice(1);
  const totalHp = targets.reduce((acc, t) => acc + t.currentHp, 0);

  return (
    <div className="px-4 py-4 space-y-5 pb-28">
      {/* Strategy Quick Switcher + Total Remaining */}
      <div className="flex items-center justify-between gap-2">
        <div className="inline-flex bg-[#161B22] border border-[#262E3B] rounded-xl p-1">
          <button
            onClick={() => onSwitchStrategy('quick-clear')}
            className={`px-2.5 py-1 rounded-lg text-[11px] font-semibold transition-all cursor-pointer ${
              strategy === 'quick-clear'
                ? 'bg-[#00E5A3] text-[#0D1117]'
                : 'text-[#8B949E] hover:text-white'
            }`}
          >
            Quick Clear
          </button>
          <button
            onClick={() => onSwitchStrategy('heat-sweep')}
            className={`px-2.5 py-1 rounded-lg text-[11px] font-semibold transition-all cursor-pointer ${
              strategy === 'heat-sweep'
                ? 'bg-[#FF4D6D] text-white'
                : 'text-[#8B949E] hover:text-white'
            }`}
          >
            Heat Sweep
          </button>
        </div>

        <button
          onClick={onNavigateMap}
          className="flex items-center gap-1 text-[11px] font-mono-num text-[#8B949E] hover:text-[#00E5A3] transition-colors cursor-pointer"
        >
          <span>
            {stealthMode === 'game' ? 'Total HP:' : 'Total Debt:'}{' '}
            <strong className="text-white">{formatCurrency(totalHp, stealthMode)}</strong>
          </span>
          <ChevronRight className="w-3.5 h-3.5" />
        </button>
      </div>

      {/* Primary Target Boss Arena Card */}
      {primary ? (
        <section
          className={`relative overflow-hidden rounded-2xl bg-gradient-to-b from-[#1A212D] to-[#131820] border border-[#2D3748] p-4 shadow-[0_12px_32px_rgba(0,0,0,0.45)] ${
            shakingVaultId === primary.id ? 'animate-shake' : ''
          }`}
        >
          {/* Floating Damage Popups */}
          {floatingDamages.map((dmg) => (
            <div
              key={dmg.id}
              className="pointer-events-none absolute left-1/2 top-1/2 z-30 animate-float-dmg"
            >
              <div
                className={`px-3 py-1 rounded-full font-display font-bold text-base shadow-lg whitespace-nowrap ${
                  dmg.isCrit
                    ? 'bg-[#FFB800] text-[#0D1117] shadow-[0_0_20px_rgba(255,184,0,0.6)]'
                    : 'bg-[#00E5A3] text-[#0D1117]'
                }`}
              >
                {dmg.isCrit ? '⚡ CRIT HIT! ' : ''}
                -{dmg.amount} {stealthMode === 'game' ? 'HP' : '$'}
              </div>
            </div>
          ))}

          {/* Top Badges */}
          <div className="flex items-center justify-between gap-2 mb-3">
            <span className="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full bg-[#00E5A3]/15 border border-[#00E5A3]/30 text-[#00E5A3] text-[10px] font-bold tracking-wider uppercase">
              <Crosshair className="w-3 h-3" />
              Primary Target
            </span>

            {(() => {
              const heat = getHeatLevel(primary.apr);
              return (
                <span
                  className="inline-flex items-center gap-1 px-2 py-1 rounded-full text-[10px] font-mono-num font-bold border"
                  style={{
                    backgroundColor: `${heat.color}18`,
                    borderColor: `${heat.color}44`,
                    color: heat.color,
                  }}
                >
                  <Flame className="w-3 h-3" />
                  {stealthMode === 'game' ? heat.label : `${primary.apr}% APR`}
                </span>
              );
            })()}
          </div>

          {/* Animated Vault Boss + Target Stats */}
          <div className="flex items-center gap-3.5 mb-3.5">
            <button
              onClick={() => onStrikeTarget(primary)}
              className="cursor-pointer active:scale-95 transition-transform"
              title="Tap Boss to Strike"
            >
              <VaultBossVisual
                accentColor={primary.accentColor}
                hpPct={Math.round((primary.currentHp / primary.maxHp) * 100)}
                isHit={shakingVaultId === primary.id}
                isUrgent={primary.dueInHours <= 24}
                size="lg"
              />
            </button>

            <div className="flex-1 min-w-0">
              <h2 className="font-display font-bold text-xl text-white tracking-tight truncate">
                {stealthMode === 'game' ? primary.codename : primary.realName}
              </h2>
              <p className="text-[11px] text-[#8B949E] mt-0.5 truncate">
                {stealthMode === 'game'
                  ? `Focus: ${strategy === 'quick-clear' ? 'Lowest HP' : 'Highest Heat'}`
                  : `${primary.codename} • Min ${formatCurrency(primary.minDue, stealthMode)}`}
              </p>

              <div className="mt-2 flex items-baseline gap-1.5">
                <span className="font-mono-num font-extrabold text-2xl text-white leading-none">
                  {formatCurrency(primary.currentHp, stealthMode)}
                </span>
                <span className="text-[11px] font-mono-num text-[#8B949E]">
                  / {formatCurrency(primary.maxHp, stealthMode)}
                </span>
              </div>
            </div>
          </div>

          {/* Segmented HP Bar */}
          <div className="w-full h-3.5 bg-[#0D1117] rounded-full overflow-hidden border border-[#262E3B] p-0.5 mb-3">
            <div
              className="h-full rounded-full transition-all duration-500"
              style={{
                width: `${Math.max(4, Math.round((primary.currentHp / primary.maxHp) * 100))}%`,
                background: `linear-gradient(90deg, ${primary.accentColor}, #FFB800)`,
              }}
            />
          </div>

          {/* Security Timer + Big Strike CTA */}
          <div className="flex items-center justify-between gap-3 pt-1">
            <div
              className={`flex items-center gap-1.5 text-xs font-mono-num ${
                primary.dueInHours <= 24 ? 'text-[#FF4D6D] font-bold' : 'text-[#8B949E]'
              }`}
            >
              <Clock className="w-3.5 h-3.5" />
              <span>
                {stealthMode === 'game'
                  ? `Security resets in ${primary.dueInHours}h`
                  : `Due in ${primary.dueInHours}h (${formatCurrency(primary.minDue, stealthMode)})`}
              </span>
            </div>

            <button
              onClick={() => onStrikeTarget(primary)}
              className="flex items-center gap-1.5 px-5 py-2.5 rounded-xl bg-gradient-to-r from-[#00E5A3] to-[#00C48C] text-[#0D1117] font-display font-bold text-sm shadow-[0_0_20px_rgba(0,229,163,0.35)] hover:brightness-110 active:scale-95 transition-all cursor-pointer"
            >
              <Zap className="w-4 h-4 fill-[#0D1117]" />
              <span>STRIKE</span>
            </button>
          </div>
        </section>
      ) : (
        <div className="rounded-2xl bg-[#161B22] border border-[#00E5A3]/40 p-6 text-center">
          <Sparkles className="w-8 h-8 text-[#00E5A3] mx-auto mb-2" />
          <h2 className="font-display font-bold text-lg text-white">
            ALL TARGETS CLEARED!
          </h2>
          <p className="text-xs text-[#8B949E] mt-1">
            Zero active vaults remaining. Check your Trophy Vault for your haul!
          </p>
        </div>
      )}

      {/* Target Queue */}
      {queue.length > 0 && (
        <section>
          <div className="flex items-center justify-between mb-2.5">
            <h3 className="font-display font-bold text-xs uppercase tracking-wider text-[#8B949E]">
              Target Queue ({queue.length})
            </h3>
            <span className="text-[11px] text-[#8B949E]">Tap to Strike</span>
          </div>

          <div className="flex gap-3 overflow-x-auto no-scrollbar pb-1">
            {queue.map((vault) => {
              const hpPct = Math.max(
                4,
                Math.round((vault.currentHp / vault.maxHp) * 100)
              );
              const heat = getHeatLevel(vault.apr);
              return (
                <button
                  key={vault.id}
                  onClick={() => onStrikeTarget(vault)}
                  className="min-w-[168px] text-left bg-[#161B22] hover:bg-[#1B222C] border border-[#262E3B] hover:border-[#384457] rounded-2xl p-3 transition-all active:scale-95 cursor-pointer shrink-0"
                >
                  <div className="flex items-center justify-between gap-1 mb-1.5">
                    <span
                      className="text-[10px] font-mono-num font-bold px-1.5 py-0.5 rounded"
                      style={{
                        backgroundColor: `${heat.color}1A`,
                        color: heat.color,
                      }}
                    >
                      {stealthMode === 'game' ? heat.label : `${vault.apr}%`}
                    </span>
                    <span className="text-[10px] font-mono-num text-[#8B949E]">
                      {vault.dueInHours}h
                    </span>
                  </div>
                  <div className="font-display font-bold text-sm text-white truncate">
                    {stealthMode === 'game' ? vault.codename : vault.realName}
                  </div>
                  <div className="font-mono-num font-bold text-base text-[#E6EDF3] mt-0.5">
                    {formatCurrency(vault.currentHp, stealthMode)}
                  </div>
                  <div className="w-full h-1.5 bg-[#0D1117] rounded-full overflow-hidden mt-2">
                    <div
                      className="h-full rounded-full"
                      style={{
                        width: `${hpPct}%`,
                        backgroundColor: vault.accentColor,
                      }}
                    />
                  </div>
                </button>
              );
            })}
          </div>
        </section>
      )}

      {/* Recent Heist Log */}
      <section>
        <h3 className="font-display font-bold text-xs uppercase tracking-wider text-[#8B949E] mb-2.5">
          {stealthMode === 'game' ? 'Recent Rush Log' : 'Recent Activity'}
        </h3>
        <div className="space-y-2">
          {activity.slice(0, 4).map((item) => (
            <div
              key={item.id}
              className="flex items-center justify-between gap-3 bg-[#161B22] border border-[#262E3B] rounded-xl px-3 py-2.5"
            >
              <div className="flex items-center gap-2.5 min-w-0">
                <div
                  className={`w-7 h-7 rounded-lg flex items-center justify-center shrink-0 ${
                    item.type === 'crit'
                      ? 'bg-[#FFB800]/15 text-[#FFB800]'
                      : item.type === 'energy'
                      ? 'bg-[#FF4D6D]/15 text-[#FF4D6D]'
                      : 'bg-[#00E5A3]/15 text-[#00E5A3]'
                  }`}
                >
                  {item.type === 'energy' ? (
                    <TrendingDown className="w-3.5 h-3.5" />
                  ) : (
                    <Zap className="w-3.5 h-3.5" />
                  )}
                </div>
                <div className="min-w-0">
                  <p className="text-xs font-semibold text-white truncate">
                    {stealthMode === 'game' ? item.gameText : item.ledgerText}
                  </p>
                  <p className="text-[10px] text-[#8B949E]">
                    {item.timestamp}
                    {item.xp > 0 ? ` • +${item.xp} XP` : ''}
                  </p>
                </div>
              </div>
              <span
                className={`font-mono-num text-xs font-bold shrink-0 ${
                  item.type === 'energy' ? 'text-[#FF4D6D]' : 'text-[#00E5A3]'
                }`}
              >
                -{formatCurrency(item.amount, stealthMode)}
              </span>
            </div>
          ))}
        </div>
      </section>
    </div>
  );
};
