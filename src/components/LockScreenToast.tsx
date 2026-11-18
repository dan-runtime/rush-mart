import React from 'react';
import { X, Shield } from 'lucide-react';
import { StealthNotification } from '../types';

interface LockScreenToastProps {
  notification: StealthNotification | null;
  onDismiss: () => void;
}

export const LockScreenToast: React.FC<LockScreenToastProps> = ({
  notification,
  onDismiss,
}) => {
  if (!notification) return null;

  return (
    <div className="absolute top-3 left-3 right-3 z-50 animate-toast-drop">
      <div className="bg-[#161B22]/95 backdrop-blur-xl border border-[#303A4B] rounded-2xl p-3 shadow-[0_14px_40px_rgba(0,0,0,0.65)]">
        <div className="flex items-start gap-2.5">
          <div className="w-8 h-8 rounded-lg bg-gradient-to-br from-[#00E5A3] to-[#00996B] flex items-center justify-center shrink-0 mt-0.5">
            <Shield className="w-4 h-4 text-[#0D1117]" />
          </div>
          <div className="flex-1 min-w-0">
            <div className="flex items-center justify-between gap-2">
              <span className="text-[11px] font-bold uppercase tracking-wider text-[#8B949E]">
                LOCK SCREEN PREVIEW • {notification.timeAgo}
              </span>
              <button
                onClick={onDismiss}
                className="text-[#8B949E] hover:text-white p-0.5 cursor-pointer"
                aria-label="Dismiss notification"
              >
                <X className="w-3.5 h-3.5" />
              </button>
            </div>
            <p className="text-xs font-medium text-[#E6EDF3] mt-0.5 leading-snug">
              {notification.body}
            </p>
          </div>
        </div>
      </div>
    </div>
  );
};
