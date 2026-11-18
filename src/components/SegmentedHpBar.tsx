import React from 'react';

interface SegmentedHpBarProps {
  current: number;
  max: number;
  accentColor: string;
  height?: 'sm' | 'md';
}

export const SegmentedHpBar: React.FC<SegmentedHpBarProps> = ({
  current,
  max,
  accentColor,
  height = 'md',
}) => {
  const pct = max > 0 ? Math.max(0, Math.min(100, (current / max) * 100)) : 0;
  const segments = height === 'md' ? 5 : 4;
  const hClass = height === 'md' ? 'h-3.5' : 'h-2';

  return (
    <div className={`w-full ${hClass} flex items-center gap-1`}>
      {Array.from({ length: segments }).map((_, idx) => {
        const segStart = (idx / segments) * 100;
        const segEnd = ((idx + 1) / segments) * 100;
        const segFill =
          pct >= segEnd
            ? 100
            : pct <= segStart
            ? 0
            : ((pct - segStart) / (segEnd - segStart)) * 100;

        return (
          <div
            key={idx}
            className="relative flex-1 h-full rounded-sm bg-[#161D29] border border-white/[0.07] overflow-hidden shadow-inner"
          >
            {segFill > 0 && (
              <div
                className="h-full transition-all duration-500 ease-out relative overflow-hidden"
                style={{
                  width: `${segFill}%`,
                  background: `linear-gradient(90deg, ${accentColor} 0%, #FFB800 100%)`,
                  boxShadow: `0 0 10px ${accentColor}55`,
                }}
              >
                <div className="absolute inset-0 w-1/2 bg-gradient-to-r from-transparent via-white/30 to-transparent animate-shimmer" />
              </div>
            )}
          </div>
        );
      })}
    </div>
  );
};
