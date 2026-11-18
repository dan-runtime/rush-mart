import React, { useEffect, useState } from 'react';
import { Coffee, Crosshair, Flame, X, Zap } from 'lucide-react';
import { StealthMode, VaultTarget } from '../types';
import { formatCurrency } from '../utils/payoffEngine';
import { VaultBossVisual } from './VaultBossVisual';
import { playTapPulse } from '../utils/soundFx';

interface StrikeModalProps {
  isOpen: boolean;
  targets: VaultTarget[];
  initialVaultId: string | null;
  stealthMode: StealthMode;
  soundEnabled: boolean;
  bankedAmmo: number;
  onClose: () => void;
  onConfirmStrike: (vaultId: string, amount: number) => void;
  onConfirmEnergySpend: (amount: number, labelGame: string, labelLedger: string) => void;
}

const EXPENSE_PRESETS = [
  { game: 'Street Rations', ledger: 'Lunch / Coffee', amount: 15 },
  { game: 'Transit Fuel', ledger: 'Gas / Rideshare', amount: 25 },
  { game: 'Supply Drop', ledger: 'Groceries', amount: 45 },
  { game: 'Gear Upgrade', ledger: 'Shopping', amount: 60 },
];

const BREACH_HITS_REQUIRED = 5;

export const StrikeModal: React.FC<StrikeModalProps> = ({
  isOpen,
  targets,
  initialVaultId,
  stealthMode,
  soundEnabled,
  bankedAmmo,
  onClose,
  onConfirmStrike,
  onConfirmEnergySpend,
}) => {
  const [actionTab, setActionTab] = useState<'strike' | 'energy'>('strike');
  const [selectedVaultId, setSelectedVaultId] = useState<string>('');
  const [amountInput, setAmountInput] = useState<string>('100');
  const [selectedPresetIdx, setSelectedPresetIdx] = useState<number>(0);

  // Interactive Breach Combat State
  const [breachMode, setBreachMode] = useState(false);
  const [breachHits, setBreachHits] = useState(0);
  const [isBossHit, setIsBossHit] = useState(false);

  useEffect(() => {
    if (!isOpen) return;
    const targetId = initialVaultId || targets[0]?.id || '';
    setSelectedVaultId(targetId);
    const found = targets.find((t) => t.id === targetId);
    if (found) {
      setAmountInput(
        String(Math.min(found.currentHp, found.minDue + 50 + bankedAmmo))
      );
    }
    setActionTab(targets.length > 0 ? 'strike' : 'energy');
    setBreachMode(false);
    setBreachHits(0);
    setIsBossHit(false);
  }, [isOpen, initialVaultId, targets, bankedAmmo]);

  if (!isOpen) return null;

  const selectedVault = targets.find((t) => t.id === selectedVaultId);
  const numericAmount = Math.max(0, Number(amountInput) || 0);
  const isCrit = selectedVault ? numericAmount > selectedVault.minDue : false;
  const willCrack = selectedVault ? numericAmount >= selectedVault.currentHp : false;

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (numericAmount <= 0) return;
    if (actionTab === 'strike' && selectedVault) {
      onConfirmStrike(selectedVault.id, numericAmount);
      onClose();
    } else if (actionTab === 'energy') {
      const preset = EXPENSE_PRESETS[selectedPresetIdx];
      onConfirmEnergySpend(
        numericAmount,
        `Crew Fuel: ${preset.game}`,
        preset.ledger
      );
      onClose();
    }
  };

  const handleBreachTap = () => {
    if (!selectedVault || numericAmount <= 0) return;
    const nextHits = breachHits + 1;
    setBreachHits(nextHits);
    setIsBossHit(true);
    playTapPulse(soundEnabled, nextHits);
    setTimeout(() => setIsBossHit(false), 140);

    if (nextHits >= BREACH_HITS_REQUIRED) {
      setTimeout(() => {
        onConfirmStrike(selectedVault.id, numericAmount);
        onClose();
      }, 180);
    }
  };

  // Deduplicated quick presets
  const strikePresets = selectedVault
    ? [
        {
          label: 'Min Due',
          val: Math.min(selectedVault.currentHp, selectedVault.minDue),
        },
        {
          label: bankedAmmo > 0 ? '+Ammo Crit' : '+50 Crit',
          val: Math.min(
            selectedVault.currentHp,
            selectedVault.minDue + 50 + bankedAmmo
          ),
        },
        {
          label: 'Crack All',
          val: selectedVault.currentHp,
        },
      ].filter(
        (preset, idx, arr) =>
          idx === arr.findIndex((p) => p.val === preset.val)
      )
    : [];

  return (
    <div className="absolute inset-0 z-50 flex items-end justify-center bg-black/75 backdrop-blur-sm">
      <div className="w-full hud-card border-t border-white/15 rounded-t-3xl p-5 pb-7 animate-toast-drop">
        {breachMode && selectedVault ? (
          /* Interactive Arcade Breach Mini-Battle */
          <div className="space-y-4 text-center">
            <div className="flex items-center justify-between">
              <span className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-[#FFB800]/15 border border-[#FFB800]/40 text-[#FFB800] text-xs font-mono-num font-bold shadow-[0_0_14px_rgba(255,184,0,0.2)]">
                <Zap className="w-3.5 h-3.5 fill-[#FFB800]" />
                {breachHits >= 4 ? 'OVERDRIVE!' : `COMBO x${breachHits + 1}`}
              </span>
              <button
                type="button"
                onClick={() => setBreachMode(false)}
                className="text-xs text-[#8B949E] hover:text-white cursor-pointer"
              >
                Cancel
              </button>
            </div>

            {/* Contained Reticle Arena */}
            <div className="relative h-48 flex items-center justify-center">
              <div className="pointer-events-none absolute w-44 h-44 rounded-full border border-dashed border-[#00E5A3]/30 animate-[spin_20s_linear_infinite]" />
              <div className="pointer-events-none absolute w-36 h-36 rounded-full border border-white/[0.06]" />

              <button
                type="button"
                onClick={handleBreachTap}
                className={`relative z-10 p-2 rounded-full cursor-pointer active:scale-90 transition-transform ${
                  isBossHit ? 'animate-shake' : ''
                }`}
              >
                <VaultBossVisual
                  accentColor={selectedVault.accentColor}
                  hpPct={Math.max(
                    5,
                    Math.round(
                      ((selectedVault.currentHp -
                        (numericAmount * breachHits) / BREACH_HITS_REQUIRED) /
                        selectedVault.maxHp) *
                        100
                    )
                  )}
                  isHit={isBossHit}
                  isUrgent={true}
                  size="xl"
                />
              </button>
            </div>

            <div>
              <h3 className="font-display font-bold text-lg text-white">
                {stealthMode === 'game' ? selectedVault.codename : selectedVault.realName}
              </h3>
              <p className="text-xs text-[#00E5A3] font-mono-num font-bold mt-0.5">
                Firing {formatCurrency(numericAmount, stealthMode)} Strike!
              </p>
            </div>

            <div className="space-y-1.5">
              <div className="w-full h-3.5 bg-[#090C12] rounded-full overflow-hidden border border-white/10 p-0.5">
                <div
                  className="h-full rounded-full bg-gradient-to-r from-[#00E5A3] via-[#FFB800] to-[#FF4D6D] transition-all duration-150"
                  style={{ width: `${(breachHits / BREACH_HITS_REQUIRED) * 100}%` }}
                />
              </div>
              <p className="text-xs font-mono-num font-bold text-[#C9D1D9]">
                TAP THE VAULT TO BREACH ({breachHits}/{BREACH_HITS_REQUIRED})
              </p>
            </div>
          </div>
        ) : (
          /* Standard 2-Tap Form */
          <>
            <div className="flex items-center justify-between mb-4">
              <div className="inline-flex bg-[#090C12] border border-white/10 rounded-xl p-1">
                <button
                  type="button"
                  onClick={() => setActionTab('strike')}
                  disabled={targets.length === 0}
                  className={`px-3 py-1.5 rounded-lg text-xs font-bold transition-all cursor-pointer ${
                    actionTab === 'strike'
                      ? 'bg-[#00E5A3] text-[#080B10]'
                      : 'text-[#8B949E] hover:text-white disabled:opacity-40'
                  }`}
                >
                  ⚡ {stealthMode === 'game' ? 'Hit Target' : 'Log Payment'}
                </button>
                <button
                  type="button"
                  onClick={() => {
                    setActionTab('energy');
                    setAmountInput(String(EXPENSE_PRESETS[selectedPresetIdx].amount));
                  }}
                  className={`px-3 py-1.5 rounded-lg text-xs font-bold transition-all cursor-pointer ${
                    actionTab === 'energy'
                      ? 'bg-[#FF4D6D] text-white'
                      : 'text-[#8B949E] hover:text-white'
                  }`}
                >
                  ☕ {stealthMode === 'game' ? 'Spend Energy' : 'Log Expense'}
                </button>
              </div>

              <button
                type="button"
                onClick={onClose}
                className="w-8 h-8 rounded-full bg-[#090C12] border border-white/10 flex items-center justify-center text-[#8B949E] hover:text-white cursor-pointer"
              >
                <X className="w-4 h-4" />
              </button>
            </div>

            <form onSubmit={handleSubmit} className="space-y-4">
              {actionTab === 'strike' && selectedVault ? (
                <>
                  <div className="relative">
                    <label className="block text-[11px] font-mono-num font-bold uppercase tracking-wider text-[#8B949E] mb-1.5">
                      Target Vault
                    </label>
                    <div className="flex gap-2 overflow-x-auto no-scrollbar pb-1 pr-6">
                      {targets.map((v) => (
                        <button
                          type="button"
                          key={v.id}
                          onClick={() => {
                            setSelectedVaultId(v.id);
                            setAmountInput(
                              String(Math.min(v.currentHp, v.minDue + 50 + bankedAmmo))
                            );
                          }}
                          className={`px-3 py-2 rounded-xl border text-left shrink-0 transition-all cursor-pointer ${
                            v.id === selectedVaultId
                              ? 'bg-[#00E5A3]/15 border-[#00E5A3] text-white'
                              : 'bg-[#090C12] border-white/10 text-[#8B949E]'
                          }`}
                        >
                          <div className="text-xs font-bold">
                            {stealthMode === 'game' ? v.codename : v.realName}
                          </div>
                          <div className="text-[10px] font-mono-num">
                            {formatCurrency(v.currentHp, stealthMode)}
                          </div>
                        </button>
                      ))}
                    </div>
                    <div className="pointer-events-none absolute top-6 right-0 bottom-1 w-6 bg-gradient-to-l from-[#141A24] to-transparent" />
                  </div>

                  <div
                    className="grid gap-2"
                    style={{
                      gridTemplateColumns: `repeat(${strikePresets.length}, minmax(0, 1fr))`,
                    }}
                  >
                    {strikePresets.map((preset) => (
                      <button
                        type="button"
                        key={preset.label}
                        onClick={() => setAmountInput(String(preset.val))}
                        className="py-2 px-2 rounded-xl bg-[#090C12] hover:bg-[#161E2B] border border-white/10 text-center cursor-pointer active:scale-95 transition-all"
                      >
                        <div className="text-[10px] text-[#8B949E]">{preset.label}</div>
                        <div className="font-mono-num font-bold text-xs text-white">
                          {formatCurrency(preset.val, stealthMode)}
                        </div>
                      </button>
                    ))}
                  </div>
                </>
              ) : (
                <div>
                  <label className="block text-[11px] font-mono-num font-bold uppercase tracking-wider text-[#8B949E] mb-1.5">
                    Category
                  </label>
                  <div className="grid grid-cols-2 gap-2">
                    {EXPENSE_PRESETS.map((p, idx) => (
                      <button
                        type="button"
                        key={p.game}
                        onClick={() => {
                          setSelectedPresetIdx(idx);
                          setAmountInput(String(p.amount));
                        }}
                        className={`flex items-center gap-2 px-3 py-2.5 rounded-xl border text-left cursor-pointer ${
                          selectedPresetIdx === idx
                            ? 'bg-[#FF4D6D]/15 border-[#FF4D6D] text-white'
                            : 'bg-[#090C12] border-white/10 text-[#8B949E]'
                        }`}
                      >
                        <Coffee className="w-3.5 h-3.5 shrink-0" />
                        <span className="text-xs font-semibold truncate">
                          {stealthMode === 'game' ? p.game : p.ledger}
                        </span>
                      </button>
                    ))}
                  </div>
                </div>
              )}

              <div>
                <label className="block text-[11px] font-mono-num font-bold uppercase tracking-wider text-[#8B949E] mb-1.5">
                  {actionTab === 'strike'
                    ? stealthMode === 'game'
                      ? 'Strike Power (Credits)'
                      : 'Payment Amount ($)'
                    : stealthMode === 'game'
                    ? 'Energy Spent (Credits)'
                    : 'Expense Amount ($)'}
                </label>
                <input
                  type="number"
                  min={1}
                  value={amountInput}
                  onChange={(e) => setAmountInput(e.target.value)}
                  className="w-full bg-[#090C12] border border-white/10 focus:border-[#00E5A3] rounded-2xl px-4 py-3 font-mono-num font-extrabold text-2xl text-white outline-none"
                />
              </div>

              {actionTab === 'strike' && selectedVault && (
                <div className="flex items-center justify-between text-xs px-1">
                  {willCrack ? (
                    <span className="flex items-center gap-1 font-bold text-[#FFB800]">
                      <Flame className="w-4 h-4" />
                      FINISHING BLOW! Vault will crack (+1,500 XP)
                    </span>
                  ) : isCrit ? (
                    <span className="flex items-center gap-1 font-bold text-[#FFB800]">
                      <Zap className="w-4 h-4 fill-[#FFB800]" />
                      CRIT HIT! Extra damage above minimum (+2x XP)
                    </span>
                  ) : (
                    <span className="text-[#8B949E]">
                      Standard Strike (+{Math.max(30, Math.round(numericAmount / 2))} XP)
                    </span>
                  )}
                </div>
              )}

              {actionTab === 'strike' ? (
                <div className="grid grid-cols-2 gap-2.5">
                  <button
                    type="button"
                    onClick={() => {
                      if (numericAmount > 0 && selectedVault) {
                        setBreachHits(0);
                        setBreachMode(true);
                      }
                    }}
                    className="py-3.5 rounded-2xl bg-gradient-to-r from-[#FFB800] to-[#FF8A00] text-[#080B10] font-display font-bold text-xs flex items-center justify-center gap-1.5 shadow-[0_0_18px_rgba(255,184,0,0.35)] active:scale-[0.98] transition-all cursor-pointer"
                  >
                    <Crosshair className="w-4 h-4" />
                    <span>BREACH MODE</span>
                  </button>

                  <button
                    type="submit"
                    className="py-3.5 rounded-2xl bg-gradient-to-r from-[#00E5A3] to-[#00C48C] text-[#080B10] font-display font-bold text-xs flex items-center justify-center gap-1.5 shadow-[0_0_20px_rgba(0,229,163,0.35)] active:scale-[0.98] transition-all cursor-pointer"
                  >
                    <Zap className="w-4 h-4 fill-[#080B10]" />
                    <span>{willCrack ? 'CRACK NOW' : 'INSTANT HIT'}</span>
                  </button>
                </div>
              ) : (
                <button
                  type="submit"
                  className="w-full py-3.5 rounded-2xl bg-[#FF4D6D] text-white font-display font-bold text-sm flex items-center justify-center gap-2 active:scale-[0.98] transition-all cursor-pointer"
                >
                  <Zap className="w-4 h-4" />
                  <span>DEDUCT ENERGY</span>
                </button>
              )}
            </form>
          </>
        )}
      </div>
    </div>
  );
};
