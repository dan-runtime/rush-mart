import React, { useState } from 'react';
import { PlusCircle, X } from 'lucide-react';
import { ExpenseCategory, StoreExpense } from '../types';

interface AddExpenseModalProps {
  isOpen: boolean;
  onClose: () => void;
  onAdd: (expense: StoreExpense) => void;
}

const COLORS: Record<ExpenseCategory, string> = {
  utility: '#FFB800',
  lease: '#38BDF8',
  supplier: '#00E5A3',
  loan: '#FF4D6D',
};

export const AddExpenseModal: React.FC<AddExpenseModalProps> = ({
  isOpen,
  onClose,
  onAdd,
}) => {
  const [title, setTitle] = useState('Supplier Tab #5 (Ice Cream)');
  const [category, setCategory] = useState<ExpenseCategory>('supplier');
  const [amount, setAmount] = useState('300');
  const [dueDay, setDueDay] = useState('21');
  const [privateHint, setPrivateHint] = useState('Private reminder note');

  if (!isOpen) return null;

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    const day = Math.max(1, Math.min(31, Number(dueDay) || 15));
    const cost = Math.max(1, Number(amount) || 100);
    onAdd({
      id: `exp-${Date.now()}`,
      title: title.trim() || 'Store Tab',
      subtitle: `${category.toUpperCase()} • Due Dec ${day}`,
      category,
      amount: cost,
      dueDateLabel: `Dec ${day}`,
      dueDay: day,
      daysLeft: Math.max(0, day - 5),
      paid: false,
      accentColor: COLORS[category],
      privateHint: privateHint.trim() || 'Private store note',
    });
    onClose();
  };

  return (
    <div className="absolute inset-0 z-50 flex items-end justify-center bg-black/75 backdrop-blur-sm">
      <div className="w-full hud-card border-t border-white/15 rounded-t-3xl p-5 pb-7 animate-toast-drop">
        <div className="flex items-center justify-between mb-4">
          <h3 className="font-display font-bold text-base text-white">
            Add Store Bill / Supplier Tab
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
              Store Item Name (Public)
            </label>
            <input
              type="text"
              value={title}
              onChange={(e) => setTitle(e.target.value)}
              className="w-full bg-[#090C12] border border-white/10 rounded-xl px-3 py-2 text-xs text-white outline-none focus:border-[#00E5A3]"
            />
          </div>

          <div className="grid grid-cols-4 gap-1.5">
            {(['supplier', 'utility', 'loan', 'lease'] as ExpenseCategory[]).map(
              (cat) => (
                <button
                  type="button"
                  key={cat}
                  onClick={() => setCategory(cat)}
                  className={`py-1.5 rounded-xl border text-[11px] font-bold capitalize cursor-pointer ${
                    category === cat
                      ? 'bg-[#00E5A3]/15 border-[#00E5A3] text-[#00E5A3]'
                      : 'bg-[#090C12] border-white/10 text-[#8B949E]'
                  }`}
                >
                  {cat}
                </button>
              )
            )}
          </div>

          <div className="grid grid-cols-2 gap-2.5">
            <div>
              <label className="block text-[10px] font-mono-num font-bold uppercase text-[#8B949E] mb-1">
                Amount (Coins)
              </label>
              <input
                type="number"
                value={amount}
                onChange={(e) => setAmount(e.target.value)}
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
              Hidden Manager Note (Press & Hold to Peek)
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
            className="w-full py-3 rounded-2xl bg-[#00E5A3] text-[#080B10] font-display font-bold text-sm flex items-center justify-center gap-1.5 cursor-pointer active:scale-[0.98]"
          >
            <PlusCircle className="w-4 h-4" />
            <span>Add to Clipboard</span>
          </button>
        </form>
      </div>
    </div>
  );
};
