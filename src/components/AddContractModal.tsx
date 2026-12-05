import React, { useState } from 'react';
import { PlusCircle, X } from 'lucide-react';
import { ContractCategory, GearContract } from '../types';

interface AddContractModalProps {
  isOpen: boolean;
  onClose: () => void;
  onAdd: (contract: GearContract) => void;
}

const COLORS: Record<ContractCategory, string> = {
  base: '#38BDF8',
  weapon: '#FF4D6D',
  gadget: '#00E5A3',
};

export const AddContractModal: React.FC<AddContractModalProps> = ({
  isOpen,
  onClose,
  onAdd,
}) => {
  const [gameName, setGameName] = useState('Plasma Katana');
  const [category, setCategory] = useState<ContractCategory>('gadget');
  const [goldCost, setGoldCost] = useState('350');
  const [dueDay, setDueDay] = useState('20');
  const [privateHint, setPrivateHint] = useState('Encrypted note');

  if (!isOpen) return null;

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    const day = Math.max(1, Math.min(31, Number(dueDay) || 15));
    const cost = Math.max(1, Number(goldCost) || 100);
    const daysLeft = Math.max(0, day - 5);

    onAdd({
      id: `c-${Date.now()}`,
      gameName: gameName.trim() || 'Cyber Relic',
      subtitle:
        category === 'base'
          ? 'Base Module • Monthly Upkeep'
          : category === 'weapon'
          ? `Heavy Weapon Rental • Day ${day}`
          : `Rented Gear • Day ${day}`,
      category,
      goldCost: cost,
      dueDateLabel: `Dec ${day}`,
      dueDay: day,
      daysLeft,
      cleared: false,
      accentColor: COLORS[category],
      weaponPower: category === 'weapon' ? 20 : category === 'base' ? 14 : 8,
      privateHint: privateHint.trim() || 'Private contract',
    });
    onClose();
  };

  return (
    <div className="absolute inset-0 z-50 flex items-end justify-center bg-black/75 backdrop-blur-sm">
      <div className="w-full hud-card border-t border-white/15 rounded-t-3xl p-5 pb-7 animate-toast-drop">
        <div className="flex items-center justify-between mb-4">
          <h3 className="font-display font-bold text-base text-white">
            Rent New Gear / Module
          </h3>
          <button
            type="button"
            onClick={onClose}
            className="w-8 h-8 rounded-full bg-[#090C12] border border-white/10 flex items-center justify-center text-[#8B949E] hover:text-white cursor-pointer"
          >
            <X className="w-4 h-4" />
          </button>
        </div>

        <form onSubmit={handleSubmit} className="space-y-3">
          <div>
            <label className="block text-[10px] font-mono-num font-bold uppercase text-[#8B949E] mb-1">
              Disguised Game Item Name
            </label>
            <input
              type="text"
              value={gameName}
              onChange={(e) => setGameName(e.target.value)}
              className="w-full bg-[#090C12] border border-white/10 rounded-xl px-3 py-2 text-xs text-white outline-none focus:border-[#00E5A3]"
            />
          </div>

          <div className="grid grid-cols-3 gap-2">
            {(['gadget', 'weapon', 'base'] as ContractCategory[]).map((cat) => (
              <button
                type="button"
                key={cat}
                onClick={() => setCategory(cat)}
                className={`py-2 rounded-xl border text-xs font-bold capitalize cursor-pointer ${
                  category === cat
                    ? 'bg-[#00E5A3]/15 border-[#00E5A3] text-[#00E5A3]'
                    : 'bg-[#090C12] border-white/10 text-[#8B949E]'
                }`}
              >
                {cat}
              </button>
            ))}
          </div>

          <div className="grid grid-cols-2 gap-2.5">
            <div>
              <label className="block text-[10px] font-mono-num font-bold uppercase text-[#8B949E] mb-1">
                Cost (Gold)
              </label>
              <input
                type="number"
                value={goldCost}
                onChange={(e) => setGoldCost(e.target.value)}
                className="w-full bg-[#090C12] border border-white/10 rounded-xl px-3 py-2 text-xs font-mono-num text-white outline-none focus:border-[#00E5A3]"
              />
            </div>
            <div>
              <label className="block text-[10px] font-mono-num font-bold uppercase text-[#8B949E] mb-1">
                Due Day (Dec 1–31)
              </label>
              <input
                type="number"
                min={1}
                max={31}
                value={dueDay}
                onChange={(e) => setDueDay(e.target.value)}
                className="w-full bg-[#090C12] border border-white/10 rounded-xl px-3 py-2 text-xs font-mono-num text-white outline-none focus:border-[#00E5A3]"
              />
            </div>
          </div>

          <div>
            <label className="block text-[10px] font-mono-num font-bold uppercase text-[#8B949E] mb-1">
              Hidden Decode Note (Never shown on main UI)
            </label>
            <input
              type="text"
              value={privateHint}
              onChange={(e) => setPrivateHint(e.target.value)}
              className="w-full bg-[#090C12] border border-white/10 rounded-xl px-3 py-2 text-xs text-[#C9D1D9] outline-none focus:border-[#FFB800]"
            />
          </div>

          <button
            type="submit"
            className="w-full py-3 rounded-2xl bg-[#00E5A3] text-[#080B10] font-display font-bold text-sm flex items-center justify-center gap-1.5 cursor-pointer active:scale-[0.98] transition-all"
          >
            <PlusCircle className="w-4 h-4" />
            <span>Equip Rented Gear</span>
          </button>
        </form>
      </div>
    </div>
  );
};
