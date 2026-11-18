import React from 'react';

interface VaultBossVisualProps {
  accentColor: string;
  hpPct: number;
  isHit?: boolean;
  isUrgent?: boolean;
  size?: 'sm' | 'lg' | 'xl';
}

export const VaultBossVisual: React.FC<VaultBossVisualProps> = ({
  accentColor,
  hpPct,
  isHit = false,
  isUrgent = false,
  size = 'lg',
}) => {
  const dim = size === 'xl' ? 148 : size === 'lg' ? 112 : 68;
  const showCracksMid = hpPct <= 65;
  const showCracksHeavy = hpPct <= 30;
  const gradId = `vault-grad-${accentColor.replace('#', '')}-${size}`;
  const coreId = `vault-core-${accentColor.replace('#', '')}-${size}`;

  return (
    <div
      className={`relative flex items-center justify-center shrink-0 transition-transform duration-150 select-none ${
        isHit ? 'scale-110 brightness-150' : 'scale-100'
      }`}
      style={{ width: dim, height: dim }}
    >
      {/* Ambient Radial Aura */}
      <div
        className="absolute inset-1 rounded-full blur-2xl opacity-40 transition-all duration-300"
        style={{ backgroundColor: isHit ? '#FFB800' : accentColor }}
      />

      {/* Hit Impact Sparks */}
      {isHit && (
        <div className="absolute inset-0 pointer-events-none z-20 flex items-center justify-center">
          {[
            { tx: '-38px', ty: '-32px', c: '#FFB800' },
            { tx: '42px', ty: '-26px', c: '#00E5A3' },
            { tx: '-34px', ty: '34px', c: '#FF4D6D' },
            { tx: '38px', ty: '30px', c: '#FFB800' },
            { tx: '0px', ty: '-46px', c: '#FFFFFF' },
          ].map((s, i) => (
            <span
              key={i}
              className="absolute w-2 h-2 rounded-full animate-spark"
              style={
                {
                  backgroundColor: s.c,
                  boxShadow: `0 0 8px ${s.c}`,
                  '--tx': s.tx,
                  '--ty': s.ty,
                } as React.CSSProperties
              }
            />
          ))}
        </div>
      )}

      <svg
        viewBox="0 0 140 140"
        className="w-full h-full relative z-10 overflow-visible drop-shadow-[0_10px_18px_rgba(0,0,0,0.65)]"
      >
        <defs>
          <linearGradient id={gradId} x1="0%" y1="0%" x2="100%" y2="100%">
            <stop offset="0%" stopColor="#263042" />
            <stop offset="50%" stopColor="#141A24" />
            <stop offset="100%" stopColor="#0B0E14" />
          </linearGradient>
          <radialGradient id={coreId} cx="50%" cy="50%" r="50%">
            <stop offset="0%" stopColor="#FFFFFF" stopOpacity="0.95" />
            <stop offset="35%" stopColor={isHit ? '#FFB800' : accentColor} stopOpacity="0.9" />
            <stop offset="100%" stopColor={accentColor} stopOpacity="0" />
          </radialGradient>
        </defs>

        {/* Outer Calibration Ring with Tick Marks */}
        <g
          className={
            isUrgent
              ? 'animate-[spin_6s_linear_infinite]'
              : 'animate-[spin_18s_linear_infinite]'
          }
          style={{ transformOrigin: '70px 70px' }}
        >
          <circle
            cx="70"
            cy="70"
            r="64"
            fill="none"
            stroke={isUrgent ? '#FF4D6D' : accentColor}
            strokeWidth="1.5"
            strokeDasharray="6 6"
            opacity="0.45"
          />
          {/* 4 Cardinal Lock Pins */}
          {[0, 90, 180, 270].map((deg) => (
            <rect
              key={deg}
              x="68"
              y="2"
              width="4"
              height="8"
              rx="1.5"
              fill={isUrgent ? '#FF4D6D' : accentColor}
              transform={`rotate(${deg} 70 70)`}
            />
          ))}
        </g>

        {/* Counter-Rotating Tumbler Ring */}
        <g
          className="animate-[spin_11s_linear_infinite_reverse]"
          style={{ transformOrigin: '70px 70px' }}
        >
          <circle
            cx="70"
            cy="70"
            r="54"
            fill="none"
            stroke="#2E384A"
            strokeWidth="4"
            strokeDasharray="22 8 6 8"
          />
          <circle
            cx="70"
            cy="70"
            r="54"
            fill="none"
            stroke={accentColor}
            strokeWidth="1.5"
            strokeDasharray="12 40"
            opacity="0.85"
          />
        </g>

        {/* Armored Octagon Chassis */}
        <polygon
          points="70,18 107,33 122,70 107,107 70,122 33,107 18,70 33,33"
          fill={`url(#${gradId})`}
          stroke={isHit ? '#FFB800' : '#334055'}
          strokeWidth="2.5"
        />

        {/* Inner Bevel Frame */}
        <polygon
          points="70,25 102,38 115,70 102,102 70,115 38,102 25,70 38,38"
          fill="none"
          stroke={accentColor}
          strokeWidth="1"
          opacity="0.35"
        />

        {/* Corner Armor Rivets */}
        {[
          [70, 27],
          [100, 40],
          [113, 70],
          [100, 100],
          [70, 113],
          [40, 100],
          [27, 70],
          [40, 40],
        ].map(([cx, cy], idx) => (
          <circle key={idx} cx={cx} cy={cy} r="2" fill="#4B586E" />
        ))}

        {/* Vault Locking Bars */}
        <g stroke="#2B3547" strokeWidth="4" strokeLinecap="round">
          <line x1="70" y1="34" x2="70" y2="48" />
          <line x1="70" y1="92" x2="70" y2="106" />
          <line x1="34" y1="70" x2="48" y2="70" />
          <line x1="92" y1="70" x2="106" y2="70" />
        </g>
        <g stroke={accentColor} strokeWidth="1.5" strokeLinecap="round" opacity="0.8">
          <line x1="70" y1="36" x2="70" y2="46" />
          <line x1="70" y1="94" x2="70" y2="104" />
          <line x1="36" y1="70" x2="46" y2="70" />
          <line x1="94" y1="70" x2="104" y2="70" />
        </g>

        {/* Central Core Housing */}
        <circle
          cx="70"
          cy="70"
          r="22"
          fill="#0B0F17"
          stroke={isHit ? '#FFB800' : accentColor}
          strokeWidth="2.5"
        />

        {/* Glowing Energy Core */}
        <circle cx="70" cy="70" r="17" fill={`url(#${coreId})`} />
        <circle
          cx="70"
          cy="70"
          r="7"
          fill={isHit ? '#FFFFFF' : accentColor}
        />

        {/* Progressive Damage Fractures */}
        {showCracksMid && (
          <path
            d="M39 45 L55 56 L51 64 M43 92 L55 83"
            fill="none"
            stroke="#FFB800"
            strokeWidth="2.2"
            strokeLinecap="round"
            strokeLinejoin="round"
          />
        )}
        {showCracksHeavy && (
          <path
            d="M101 47 L85 59 L93 74 M64 106 L68 91 L78 96 M88 94 L80 82"
            fill="none"
            stroke="#FF4D6D"
            strokeWidth="2.4"
            strokeLinecap="round"
            strokeLinejoin="round"
          />
        )}
      </svg>
    </div>
  );
};
