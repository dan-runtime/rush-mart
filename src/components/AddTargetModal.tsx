import React, { useState } from 'react';
import { X, PlusCircle } from 'lucide-react';
import { VaultTarget } from '../types';

interface AddTargetModalProps {
  isOpen: boolean;
  onClose: () => void;
  onAddTarget: (target: VaultTarget) => void;
}

const ACCENTS = ['#00E5A3', '#FFB800', '#FF4D6D', '#38BDF8', '#A78BFA'];

export const AddTargetModal: React.FC<AddTargetModalProps> = ({
  isOpen,
  onClose,
  onAddTarget,
}) => {
  const [codename, setCodename] = useState('Titanium Vault');
  const [realName, setRealName] = useState('Discover It Card');
  const [balance, setBalance] = useState('750');
  const [apr, setApr] = useState('21.9');
  const [minDue, setMinDue] = useState('35');

  if (!isOpen) return null;

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    const hp = Math.max(10, Number(balance) || 500);
    const target: VaultTarget = {
      id: `v-${Date.now()}`,
      codename: codename.trim() || 'Phantom Vault',
      realName: realName.trim() || 'Custom Debt',
      category: 'card',
      maxHp: hp,
      currentHp: hp,
      apr: Math.max(0, Number(apr) || 0),
      minDue: Math.max(5, Number(minDue) || 25),
      dueInHours: 120,
      accentColor: ACCENTS[Math.floor(Math.random() * ACCENTS.length)],
    };
    onAddTarget(target);
    onClose();
  };

  return (
    <div className="absolute inset-0 z-50 flex items-end justify-center bg-black/70 backdrop-blur-sm">
      <div className="w-full bg-[#161B22] border-t border-[#2D3748] rounded-t-3xl p-5 pb-7 animate-toast-drop">
        <div className="flex items-center justify-between mb-4">
          <h3 className="font-display font-bold text-base text-white">
            Add New Target Vault
          </h3>
          <button
            type="button"
            onClick={onClose}
            className="w-8 h-8 rounded-full bg-[#0D1117] border border-[#262E3B] flex items-center justify-center text-[#8B949E] hover:text-white cursor-pointer"
          >
            <X className="w-4 h-4" />
          </button>
        </div>

        <form onSubmit={handleSubmit} className="space-y-3">
          <div className="grid grid-cols-2 gap-2.5">
            <div>
              <label className="block text-[10px] font-bold uppercase text-[#8B949E] mb-1">
                Game Codename
              </label>
              <input
                type="text"
                value={codename}
                onChange={(e) => setCodename(e.target.value)}
                className="w-full bg-[#0D1117] border border-[#262E3B] rounded-xl px-3 py-2 text-xs text-white outline-none focus:border-[#00E5A3]"
              />
            </div>
            <div>
              <label className="block text-[10px] font-bold uppercase text-[#8B949E] mb-1">
                Real Account (Ledger)
              </label>
              <input
                type="text"
                value={realName}
                onChange={(e) => setRealName(e.target.value)}
                className="w-full bg-[#0D1117] border border-[#262E3B] rounded-xl px-3 py-2 text-xs text-white outline-none focus:border-[#00E5A3]"
              />
            </div>
          </div>

          <div className="grid grid-cols-3 gap-2.5">
            <div>
              <label className="block text-[10px] font-bold uppercase text-[#8B949E] mb-1">
                HP / Balance
              </label>
              <input
                type="number"
                value={balance}
                onChange={(e) => setBalance(e.target.value)}
                className="w-full bg-[#0D1117] border border-[#262E3B] rounded-xl px-3 py-2 text-xs font-mono-num text-white outline-none focus:border-[#00E5A3]"
              />
            </div>
            <div>
              <label className="block text-[10px] font-bold uppercase text-[#8B949E] mb-1">
                Heat (APR %)
              </label>
              <input
                type="number"
                step="0.1"
                value={apr}
                onChange={(e) => setApr(e.target.value)}
                className="w-full bg-[#0D1117] border border-[#262E3B] rounded-xl px-3 py-2 text-xs font-mono-num text-white outline-none focus:border-[#00E5A3]"
              />
            </div>
            <div>
              <label className="block text-[10px] font-bold uppercase text-[#8B949E] mb-1">
                Min Due
              </label>
              <input
                type="number"
                value={minDue}
                onChange={(e) => setMinDue(e.target.value)}
                className="w-full bg-[#0D1117] border border-[#262E3B] rounded-xl px-3 py-2 text-xs font-mono-num text-white outline-none focus:border-[#00E5A3]"
              />
            </div>
          </div>

          <button
            type="submit"
            className="w-full py-3 rounded-2xl bg-[#00E5A3] text-[#0D1117] font-display font-bold text-sm flex items-center justify-center gap-1.5 cursor-pointer active:scale-[0.98] transition-all"
          >
            <PlusCircle className="w-4 h-4" />
            <span>Deploy Target</span>
          </button>
        </form>
      </div>
    </div>
  );
};
