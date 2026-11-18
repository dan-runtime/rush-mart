import React from 'react';

interface VaultBossVisualProps {
  accentColor: string;
  hpPct: number;
  isHit?: boolean;
  isUrgent?: boolean;
  size?: 'sm' | 'lg';
}

export const VaultBossVisual: React.FC<VaultBossVisualProps> = ({
  accentColor,
  hpPct,
  isHit = false,
  isUrgent = false,
  size = 'lg',
}) => {
  const dim = size === 'lg' ? 104 : 68;
  const showCracksMid = hpPct <= 65;
  const showCracksHeavy = hpPct <= 30;

  return (
    <div
      className={`relative flex items-center justify-center shrink-0 transition-transform duration-150 ${
        isHit ? 'scale-110 brightness-150' : 'scale-100'
      }`}
      style={{ width: dim, height: dim }}
    >
      {/* Ambient Glow */}
      <div
        className="absolute inset-1 rounded-full blur-xl opacity-35 transition-opacity"
        style={{ backgroundColor: isHit ? '#FFB800' : accentColor }}
      />

      <svg
        viewBox="0 0 120 120"
        className="w-full h-full relative z-10 overflow-visible"
      >
        {/* Outer Rotating Security Ring */}
        <g className={isUrgent ? 'animate-[spin_5s_linear_infinite]' : 'animate-[spin_14s_linear_infinite]'} style={{ transformOrigin: '60px 60px' }}>
          <circle
            cx="60"
            cy="60"
            r="52"
            fill="none"
            stroke={isUrgent ? '#FF4D6D' : accentColor}
            strokeWidth="2.5"
            strokeDasharray="14 8 4 8"
            opacity="0.7"
          />
        </g>

        {/* Inner Counter-Rotating Ring */}
        <g className="animate-[spin_10s_linear_infinite_reverse]" style={{ transformOrigin: '60px 60px' }}>
          <circle
            cx="60"
            cy="60"
            r="42"
            fill="none"
            stroke="#303A4B"
            strokeWidth="3"
            strokeDasharray="24 10"
          />
        </g>

        {/* Vault Armor Hexagon */}
        <polygon
          points="60,22 93,41 93,79 60,98 27,79 27,41"
          fill="#11161F"
          stroke={isHit ? '#FFB800' : accentColor}
          strokeWidth="2.5"
        />

        {/* Core Lock */}
        <circle
          cx="60"
          cy="60"
          r="16"
          fill={`${accentColor}24`}
          stroke={accentColor}
          strokeWidth="2"
        />
        <circle cx="60" cy="60" r="6" fill={isHit ? '#FFB800' : accentColor} />

        {/* Crosshair Bolts */}
        <line x1="60" y1="28" x2="60" y2="40" stroke={accentColor} strokeWidth="2" opacity="0.7" />
        <line x1="60" y1="80" x2="60" y2="92" stroke={accentColor} strokeWidth="2" opacity="0.7" />
        <line x1="32" y1="60" x2="42" y2="60" stroke={accentColor} strokeWidth="2" opacity="0.7" />
        <line x1="78" y1="60" x2="88" y2="60" stroke={accentColor} strokeWidth="2" opacity="0.7" />

        {/* Progressive Damage Cracks */}
        {showCracksMid && (
          <path
            d="M36 44 L50 53 L46 61"
            fill="none"
            stroke="#FFB800"
            strokeWidth="2"
            strokeLinecap="round"
          />
        )}
        {showCracksHeavy && (
          <path
            d="M84 46 L70 57 L78 72 M54 88 L58 75 L66 78"
            fill="none"
            stroke="#FF4D6D"
            strokeWidth="2.2"
            strokeLinecap="round"
          />
        )}
      </svg>
    </div>
  );
};
