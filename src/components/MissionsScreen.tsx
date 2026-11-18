import React from 'react';
import { Bell, CheckCircle2, Clock, Lock, ShieldCheck } from 'lucide-react';
import { SecurityMission, StealthMode, StealthNotification } from '../types';
import { STEALTH_NOTIFICATIONS } from '../data/initialData';
import { formatCurrency } from '../utils/payoffEngine';

interface MissionsScreenProps {
  missions: SecurityMission[];
  stealthMode: StealthMode;
  onDisarmMission: (mission: SecurityMission) => void;
  onTriggerNotification: (notif: StealthNotification) => void;
}

export const MissionsScreen: React.FC<MissionsScreenProps> = ({
  missions,
  stealthMode,
  onDisarmMission,
  onTriggerNotification,
}) => {
  const activeCount = missions.filter((m) => !m.disarmed).length;

  return (
    <div className="px-4 py-4 space-y-5 pb-28">
      {/* Header */}
      <div className="flex items-center justify-between">
        <div>
          <h2 className="font-display font-bold text-lg text-white">
            {stealthMode === 'game' ? 'Security Locks' : 'Bills & Minimums'}
          </h2>
          <p className="text-xs text-[#8B949E]">
            {activeCount} active timer{activeCount === 1 ? '' : 's'} remaining this cycle
          </p>
        </div>
        <span className="px-2.5 py-1 rounded-full bg-[#161B22] border border-[#262E3B] text-[11px] font-mono-num text-[#00E5A3] font-bold">
          {missions.length - activeCount}/{missions.length} Disarmed
        </span>
      </div>

      {/* Mission Cards */}
      <div className="space-y-2.5">
        {missions.map((mission) => {
          const isUrgent = !mission.disarmed && mission.dueInHours <= 24;
          return (
            <div
              key={mission.id}
              className={`rounded-2xl border p-3.5 transition-all ${
                mission.disarmed
                  ? 'bg-[#161B22]/50 border-[#262E3B]/60 opacity-65'
                  : isUrgent
                  ? 'bg-[#1B1419] border-[#FF4D6D]/60 animate-pulse-crimson'
                  : 'bg-[#161B22] border-[#262E3B]'
              }`}
            >
              <div className="flex items-center justify-between gap-3">
                <div className="flex items-center gap-3 min-w-0">
                  <div
                    className={`w-10 h-10 rounded-xl flex items-center justify-center shrink-0 ${
                      mission.disarmed
                        ? 'bg-[#00E5A3]/15 text-[#00E5A3]'
                        : isUrgent
                        ? 'bg-[#FF4D6D]/20 text-[#FF4D6D]'
                        : 'bg-[#FFB800]/15 text-[#FFB800]'
                    }`}
                  >
                    {mission.disarmed ? (
                      <CheckCircle2 className="w-5 h-5" />
                    ) : (
                      <Lock className="w-5 h-5" />
                    )}
                  </div>
                  <div className="min-w-0">
                    <h3 className="font-display font-bold text-sm text-white truncate">
                      {stealthMode === 'game' ? mission.codename : mission.realName}
                    </h3>
                    <div className="flex items-center gap-2 mt-0.5 text-[11px]">
                      <span
                        className={`flex items-center gap-1 font-mono-num ${
                          isUrgent ? 'text-[#FF4D6D] font-bold' : 'text-[#8B949E]'
                        }`}
                      >
                        <Clock className="w-3 h-3" />
                        {mission.disarmed ? 'Cleared' : `${mission.dueInHours}h left`}
                      </span>
                      <span className="text-[#FFB800] font-mono-num">
                        +{mission.xpReward} XP
                      </span>
                    </div>
                  </div>
                </div>

                {mission.disarmed ? (
                  <span className="text-[11px] font-mono-num font-bold text-[#00E5A3] px-2.5 py-1 rounded-lg bg-[#00E5A3]/15 border border-[#00E5A3]/35">
                    DISARMED
                  </span>
                ) : (
                  <button
                    onClick={() => onDisarmMission(mission)}
                    className="px-3.5 py-2 rounded-xl bg-[#00E5A3] hover:brightness-110 text-[#0D1117] font-display font-bold text-xs shrink-0 active:scale-95 transition-all cursor-pointer"
                  >
                    Drop {formatCurrency(mission.amount, stealthMode)}
                  </button>
                )}
              </div>
            </div>
          );
        })}
      </div>

      {/* Coworker-Proof Lock-Screen Notification Simulator */}
      <section className="rounded-2xl bg-[#161B22] border border-[#262E3B] p-4 space-y-3">
        <div className="flex items-center gap-2">
          <ShieldCheck className="w-4 h-4 text-[#00E5A3]" />
          <h3 className="font-display font-bold text-sm text-white">
            Stealth Lock-Screen Simulator
          </h3>
        </div>
        <p className="text-xs text-[#8B949E] leading-relaxed">
          Tap any alert below to preview how <strong className="text-white">Payday Rush</strong> disguises
          reminders on your lock screen so coworkers only see a mobile game:
        </p>

        <div className="grid grid-cols-2 gap-2">
          {STEALTH_NOTIFICATIONS.map((notif) => (
            <button
              key={notif.id}
              onClick={() => onTriggerNotification(notif)}
              className="flex items-center gap-2 px-3 py-2.5 rounded-xl bg-[#0D1117] hover:bg-[#1C2330] border border-[#262E3B] text-left transition-all active:scale-95 cursor-pointer"
            >
              <Bell className="w-3.5 h-3.5 text-[#FFB800] shrink-0" />
              <span className="text-xs font-semibold text-[#E6EDF3] capitalize">
                {notif.tag === 'due'
                  ? 'Due Date Alert'
                  : notif.tag === 'payday'
                  ? 'Payday Drop'
                  : notif.tag === 'energy'
                  ? 'Low Energy'
                  : 'Vault Cracked'}
              </span>
            </button>
          ))}
        </div>
      </section>
    </div>
  );
};
