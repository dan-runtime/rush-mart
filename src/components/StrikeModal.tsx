import React, { useEffect, useState } from 'react';
import { Coffee, Flame, X, Zap } from 'lucide-react';
import { StealthMode, VaultTarget } from '../types';
import { formatCurrency } from '../utils/payoffEngine';

interface StrikeModalProps {
  isOpen: boolean;
  targets: VaultTarget[];
  initialVaultId: string | null;
  stealthMode: StealthMode;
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

export const StrikeModal: React.FC<StrikeModalProps> = ({
  isOpen,
  targets,
  initialVaultId,
  stealthMode,
  onClose,
  onConfirmStrike,
  onConfirmEnergySpend,
}) => {
  const [actionTab, setActionTab] = useState<'strike' | 'energy'>('strike');
  const [selectedVaultId, setSelectedVaultId] = useState<string>('');
  const [amountInput, setAmountInput] = useState<string>('100');
  const [selectedPresetIdx, setSelectedPresetIdx] = useState<number>(0);

  useEffect(() => {
    if (!isOpen) return;
    const targetId = initialVaultId || targets[0]?.id || '';
    setSelectedVaultId(targetId);
    const found = targets.find((t) => t.id === targetId);
    if (found) {
      setAmountInput(String(Math.min(found.currentHp, found.minDue + 50)));
    }
    setActionTab(targets.length > 0 ? 'strike' : 'energy');
  }, [isOpen, initialVaultId, targets]);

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

  return (
    <div className="absolute inset-0 z-50 flex items-end justify-center bg-black/70 backdrop-blur-sm">
      <div className="w-full bg-[#161B22] border-t border-[#2D3748] rounded-t-3xl p-5 pb-7 shadow-[0_-16px_48px_rgba(0,0,0,0.6)] animate-toast-drop">
        {/* Header */}
        <div className="flex items-center justify-between mb-4">
          <div className="inline-flex bg-[#0D1117] border border-[#262E3B] rounded-xl p-1">
            <button
              type="button"
              onClick={() => setActionTab('strike')}
              disabled={targets.length === 0}
              className={`px-3 py-1.5 rounded-lg text-xs font-bold transition-all cursor-pointer ${
                actionTab === 'strike'
                  ? 'bg-[#00E5A3] text-[#0D1117]'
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
            className="w-8 h-8 rounded-full bg-[#0D1117] border border-[#262E3B] flex items-center justify-center text-[#8B949E] hover:text-white cursor-pointer"
          >
            <X className="w-4 h-4" />
          </button>
        </div>

        <form onSubmit={handleSubmit} className="space-y-4">
          {actionTab === 'strike' && selectedVault ? (
            <>
              {/* Target Selector */}
              <div>
                <label className="block text-[11px] font-bold uppercase tracking-wider text-[#8B949E] mb-1.5">
                  Target Vault
                </label>
                <div className="flex gap-2 overflow-x-auto no-scrollbar pb-1">
                  {targets.map((v) => (
                    <button
                      type="button"
                      key={v.id}
                      onClick={() => {
                        setSelectedVaultId(v.id);
                        setAmountInput(String(Math.min(v.currentHp, v.minDue + 50)));
                      }}
                      className={`px-3 py-2 rounded-xl border text-left shrink-0 transition-all cursor-pointer ${
                        v.id === selectedVaultId
                          ? 'bg-[#00E5A3]/15 border-[#00E5A3] text-white'
                          : 'bg-[#0D1117] border-[#262E3B] text-[#8B949E]'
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
              </div>

              {/* Quick Strike Presets */}
              <div className="grid grid-cols-3 gap-2">
                {[
                  { label: 'Min Due', val: Math.min(selectedVault.currentHp, selectedVault.minDue) },
                  { label: '+50 Crit', val: Math.min(selectedVault.currentHp, selectedVault.minDue + 50) },
                  { label: 'Crack All', val: selectedVault.currentHp },
                ].map((preset) => (
                  <button
                    type="button"
                    key={preset.label}
                    onClick={() => setAmountInput(String(preset.val))}
                    className="py-2 px-2 rounded-xl bg-[#0D1117] hover:bg-[#1C2330] border border-[#262E3B] text-center cursor-pointer active:scale-95 transition-all"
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
            /* Expense Presets */
            <div>
              <label className="block text-[11px] font-bold uppercase tracking-wider text-[#8B949E] mb-1.5">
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
                        : 'bg-[#0D1117] border-[#262E3B] text-[#8B949E]'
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

          {/* Amount Input */}
          <div>
            <label className="block text-[11px] font-bold uppercase tracking-wider text-[#8B949E] mb-1.5">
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
              className="w-full bg-[#0D1117] border border-[#262E3B] focus:border-[#00E5A3] rounded-2xl px-4 py-3 font-mono-num font-extrabold text-2xl text-white outline-none"
            />
          </div>

          {/* Live Crit / Crack Indicator */}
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
                  Standard Strike (+{Math.max(25, Math.round(numericAmount / 2))} XP)
                </span>
              )}
            </div>
          )}

          <button
            type="submit"
            className={`w-full py-3.5 rounded-2xl font-display font-bold text-sm flex items-center justify-center gap-2 active:scale-[0.98] transition-all cursor-pointer ${
              actionTab === 'strike'
                ? 'bg-gradient-to-r from-[#00E5A3] to-[#00C48C] text-[#0D1117] shadow-[0_0_24px_rgba(0,229,163,0.3)]'
                : 'bg-[#FF4D6D] text-white'
            }`}
          >
            <Zap className="w-4 h-4" />
            <span>
              {actionTab === 'strike'
                ? willCrack
                  ? 'CRACK VAULT!'
                  : isCrit
                  ? 'LAUNCH CRIT STRIKE'
                  : 'CONFIRM STRIKE'
                : 'DEDUCT ENERGY'}
            </span>
          </button>
        </form>
      </div>
    </div>
  );
};
