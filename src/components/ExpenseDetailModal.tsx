import React, { useState } from 'react';
import {
  Building2,
  CheckCircle2,
  Eye,
  Landmark,
  Lock,
  Package,
  Sparkles,
  X,
  Zap,
} from 'lucide-react';
import { StoreExpense } from '../types';

interface ExpenseDetailModalProps {
  expense: StoreExpense | null;
  onClose: () => void;
  onTogglePaid: (id: string) => void;
}

export const ExpenseDetailModal: React.FC<ExpenseDetailModalProps> = ({
  expense,
  onClose,
  onTogglePaid,
}) => {
  const [peeking, setPeeking] = useState(false);

  if (!expense) return null;

  const Icon =
    expense.category === 'utility'
      ? Zap
      : expense.category === 'lease'
      ? Building2
      : expense.category === 'loan'
      ? Landmark
      : Package;

  return (
    <div className="absolute inset-0 z-50 flex items-end justify-center bg-black/75 backdrop-blur-sm">
      <div className="w-full hud-card border-t border-white/15 rounded-t-3xl p-5 pb-7 animate-toast-drop">
        <div className="flex items-start justify-between gap-3 mb-4">
          <div className="flex items-center gap-3">
            <div
              className="w-11 h-11 rounded-2xl flex items-center justify-center border"
              style={{
                backgroundColor: `${expense.accentColor}1E`,
                borderColor: `${expense.accentColor}55`,
                color: expense.accentColor,
              }}
            >
              <Icon className="w-5 h-5" />
            </div>
            <div>
              <h3 className="font-display font-bold text-lg text-white">
                {expense.title}
              </h3>
              <p className="text-xs text-[#8B949E]">{expense.subtitle}</p>
            </div>
          </div>

          <button
            type="button"
            onClick={onClose}
            className="w-8 h-8 rounded-full bg-[#090C12] border border-white/10 flex items-center justify-center text-[#8B949E] hover:text-white cursor-pointer"
          >
            <X className="w-4 h-4" />
          </button>
        </div>

        <div className="grid grid-cols-3 gap-2 mb-4">
          <div className="rounded-xl bg-[#090C12] border border-white/10 p-2.5">
            <div className="text-[10px] font-mono-num text-[#8B949E]">AMOUNT</div>
            <div className="font-mono-num font-bold text-sm text-[#FFB800] mt-0.5">
              {expense.amount.toLocaleString()} C
            </div>
          </div>
          <div className="rounded-xl bg-[#090C12] border border-white/10 p-2.5">
            <div className="text-[10px] font-mono-num text-[#8B949E]">DUE DATE</div>
            <div className="font-mono-num font-bold text-sm text-white mt-0.5">
              {expense.dueDateLabel}
            </div>
          </div>
          <div className="rounded-xl bg-[#090C12] border border-white/10 p-2.5">
            <div className="text-[10px] font-mono-num text-[#8B949E]">BONUS</div>
            <div className="font-mono-num font-bold text-sm text-[#00E5A3] mt-0.5">
              FEVER 2x
            </div>
          </div>
        </div>

        {/* Secret Press-and-Hold Manager Note */}
        <div className="rounded-xl bg-[#090C12] border border-white/10 p-3 mb-4 flex items-center justify-between gap-2">
          <div className="flex items-center gap-2 min-w-0">
            {peeking ? (
              <Eye className="w-4 h-4 text-[#FFB800] shrink-0" />
            ) : (
              <Lock className="w-4 h-4 text-[#8B949E] shrink-0" />
            )}
            <span className="text-xs font-mono-num truncate text-[#C9D1D9]">
              {peeking ? expense.privateHint : '••••••••••••••••••••'}
            </span>
          </div>
          <button
            type="button"
            onPointerDown={() => setPeeking(true)}
            onPointerUp={() => setPeeking(false)}
            onPointerLeave={() => setPeeking(false)}
            className="px-2.5 py-1 rounded-lg bg-white/[0.06] hover:bg-white/10 border border-white/10 text-[10px] font-mono-num font-bold text-[#8B949E] hover:text-white select-none cursor-pointer shrink-0"
          >
            HOLD TO PEEK
          </button>
        </div>

        <button
          type="button"
          onClick={() => {
            onTogglePaid(expense.id);
            onClose();
          }}
          className={`w-full py-3.5 rounded-2xl font-display font-bold text-sm flex items-center justify-center gap-2 active:scale-[0.98] transition-all cursor-pointer ${
            expense.paid
              ? 'bg-white/10 text-white border border-white/15'
              : 'bg-gradient-to-r from-[#00E5A3] to-[#00C48C] text-[#080B10] shadow-[0_0_24px_rgba(0,229,163,0.35)]'
          }`}
        >
          {expense.paid ? (
            <>
              <CheckCircle2 className="w-4 h-4 text-[#00E5A3]" />
              <span>MARK AS UNPAID</span>
            </>
          ) : (
            <>
              <Sparkles className="w-4 h-4" />
              <span>SETTLE & TRIGGER RUSH FEVER!</span>
            </>
          )}
        </button>
      </div>
    </div>
  );
};
