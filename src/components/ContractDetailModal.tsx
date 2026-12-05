import React, { useState } from 'react';
import {
  CheckCircle2,
  Clock,
  Eye,
  Lock,
  Shield,
  Sword,
  Wrench,
  X,
  Zap,
} from 'lucide-react';
import { GearContract } from '../types';

interface ContractDetailModalProps {
  contract: GearContract | null;
  onClose: () => void;
  onToggleClear: (id: string) => void;
}

export const ContractDetailModal: React.FC<ContractDetailModalProps> = ({
  contract,
  onClose,
  onToggleClear,
}) => {
  const [peeking, setPeeking] = useState(false);

  if (!contract) return null;

  const CategoryIcon =
    contract.category === 'base'
      ? Shield
      : contract.category === 'weapon'
      ? Sword
      : Wrench;

  return (
    <div className="absolute inset-0 z-50 flex items-end justify-center bg-black/75 backdrop-blur-sm">
      <div className="w-full hud-card border-t border-white/15 rounded-t-3xl p-5 pb-7 animate-toast-drop">
        <div className="flex items-start justify-between gap-3 mb-4">
          <div className="flex items-center gap-3">
            <div
              className="w-11 h-11 rounded-2xl flex items-center justify-center border"
              style={{
                backgroundColor: `${contract.accentColor}1E`,
                borderColor: `${contract.accentColor}55`,
                color: contract.accentColor,
              }}
            >
              <CategoryIcon className="w-5 h-5" />
            </div>
            <div>
              <h3 className="font-display font-bold text-lg text-white">
                {contract.gameName}
              </h3>
              <p className="text-xs text-[#8B949E]">{contract.subtitle}</p>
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

        {/* Stats Grid */}
        <div className="grid grid-cols-3 gap-2 mb-4">
          <div className="rounded-xl bg-[#090C12] border border-white/10 p-2.5">
            <div className="text-[10px] font-mono-num text-[#8B949E]">COST</div>
            <div className="font-mono-num font-bold text-sm text-[#FFB800] mt-0.5">
              {contract.goldCost.toLocaleString()} G
            </div>
          </div>
          <div className="rounded-xl bg-[#090C12] border border-white/10 p-2.5">
            <div className="text-[10px] font-mono-num text-[#8B949E]">DUE</div>
            <div className="font-mono-num font-bold text-sm text-white mt-0.5">
              {contract.dueDateLabel}
            </div>
          </div>
          <div className="rounded-xl bg-[#090C12] border border-white/10 p-2.5">
            <div className="text-[10px] font-mono-num text-[#8B949E]">BUFF</div>
            <div className="font-mono-num font-bold text-sm text-[#00E5A3] mt-0.5">
              +{contract.weaponPower} ATK
            </div>
          </div>
        </div>

        {/* Secret Press-and-Hold Decode Pill */}
        <div className="rounded-xl bg-[#090C12] border border-white/10 p-3 mb-4 flex items-center justify-between gap-2">
          <div className="flex items-center gap-2 min-w-0">
            {peeking ? (
              <Eye className="w-4 h-4 text-[#FFB800] shrink-0" />
            ) : (
              <Lock className="w-4 h-4 text-[#8B949E] shrink-0" />
            )}
            <span className="text-xs font-mono-num truncate text-[#C9D1D9]">
              {peeking ? contract.privateHint : '••••••••••••••••••••'}
            </span>
          </div>
          <button
            type="button"
            onPointerDown={() => setPeeking(true)}
            onPointerUp={() => setPeeking(false)}
            onPointerLeave={() => setPeeking(false)}
            className="px-2.5 py-1 rounded-lg bg-white/[0.06] hover:bg-white/10 border border-white/10 text-[10px] font-mono-num font-bold text-[#8B949E] hover:text-white select-none cursor-pointer shrink-0"
          >
            HOLD TO DECODE
          </button>
        </div>

        {/* Countdown Info */}
        {!contract.cleared && (
          <div className="flex items-center gap-1.5 text-xs text-[#8B949E] mb-4 px-1">
            <Clock className="w-3.5 h-3.5 text-[#FFB800]" />
            <span>
              {contract.earlyScrollDays
                ? `Courier scroll drops ${contract.earlyScrollDays} days before ${contract.dueDateLabel}.`
                : `Expires in ${contract.daysLeft} day${contract.daysLeft === 1 ? '' : 's'} — clearing fires an Overdrive Beam in the Arena!`}
            </span>
          </div>
        )}

        {/* Primary CTA */}
        <button
          type="button"
          onClick={() => {
            onToggleClear(contract.id);
            onClose();
          }}
          className={`w-full py-3.5 rounded-2xl font-display font-bold text-sm flex items-center justify-center gap-2 active:scale-[0.98] transition-all cursor-pointer ${
            contract.cleared
              ? 'bg-white/10 text-white border border-white/15'
              : 'bg-gradient-to-r from-[#00E5A3] to-[#00C48C] text-[#080B10] shadow-[0_0_24px_rgba(0,229,163,0.35)]'
          }`}
        >
          {contract.cleared ? (
            <>
              <CheckCircle2 className="w-4 h-4 text-[#00E5A3]" />
              <span>REACTIVATE RENTAL</span>
            </>
          ) : (
            <>
              <Zap className="w-4 h-4 fill-[#080B10]" />
              <span>
                CLEAR & OVERDRIVE ({contract.goldCost.toLocaleString()} G)
              </span>
            </>
          )}
        </button>
      </div>
    </div>
  );
};
