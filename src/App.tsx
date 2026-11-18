import { useEffect, useState } from 'react';
import {
  BellRing,
  Compass,
  Crosshair,
  ListChecks,
  RotateCcw,
  Trophy,
  Zap,
} from 'lucide-react';
import {
  INITIAL_ACTIVITY,
  INITIAL_MISSIONS,
  INITIAL_TARGETS,
  INITIAL_TROPHIES,
  STEALTH_NOTIFICATIONS,
} from './data/initialData';
import {
  ActivityLogItem,
  FloatingDamage,
  SecurityMission,
  StealthMode,
  StealthNotification,
  StrategyMode,
  TabId,
  TrophyVaultItem,
  VaultTarget,
} from './types';
import { TopHud } from './components/TopHud';
import { LockScreenToast } from './components/LockScreenToast';
import { HqDashboard } from './components/HqDashboard';
import { MissionsScreen } from './components/MissionsScreen';
import { ExtractionMap } from './components/ExtractionMap';
import { TrophyVault } from './components/TrophyVault';
import { StrikeModal } from './components/StrikeModal';
import { AddTargetModal } from './components/AddTargetModal';

export function App() {
  const [activeTab, setActiveTab] = useState<TabId>('hq');
  const [stealthMode, setStealthMode] = useState<StealthMode>('game');
  const [strategy, setStrategy] = useState<StrategyMode>('quick-clear');

  const [targets, setTargets] = useState<VaultTarget[]>(INITIAL_TARGETS);
  const [missions, setMissions] = useState<SecurityMission[]>(INITIAL_MISSIONS);
  const [trophies, setTrophies] = useState<TrophyVaultItem[]>(INITIAL_TROPHIES);
  const [activity, setActivity] = useState<ActivityLogItem[]>(INITIAL_ACTIVITY);

  const [level, setLevel] = useState(7);
  const [xp, setXp] = useState(640);
  const xpToNext = 1000;
  const [streak, setStreak] = useState(5);

  const dailyEnergyMax = 80;
  const [dailyEnergy, setDailyEnergy] = useState(54);

  // Visual micro-interaction state
  const [shakingVaultId, setShakingVaultId] = useState<string | null>(null);
  const [floatingDamages, setFloatingDamages] = useState<FloatingDamage[]>([]);
  const [activeToast, setActiveToast] = useState<StealthNotification | null>(null);

  // Modals
  const [strikeOpen, setStrikeOpen] = useState(false);
  const [strikeVaultId, setStrikeVaultId] = useState<string | null>(null);
  const [addTargetOpen, setAddTargetOpen] = useState(false);

  // Auto-dismiss lock screen notification preview
  useEffect(() => {
    if (!activeToast) return;
    const timer = setTimeout(() => setActiveToast(null), 4800);
    return () => clearTimeout(timer);
  }, [activeToast]);

  const gainXp = (amount: number) => {
    setXp((prev) => {
      const total = prev + amount;
      if (total >= xpToNext) {
        setLevel((lvl) => lvl + 1);
        return total - xpToNext;
      }
      return total;
    });
  };

  const handleOpenStrike = (vault?: VaultTarget) => {
    setStrikeVaultId(vault ? vault.id : null);
    setStrikeOpen(true);
  };

  const handleConfirmStrike = (vaultId: string, amount: number) => {
    const target = targets.find((t) => t.id === vaultId);
    if (!target) return;

    const damage = Math.min(target.currentHp, amount);
    const isCrit = damage > target.minDue;
    const isCrack = damage >= target.currentHp;
    const xpGained = isCrack
      ? 1500
      : isCrit
      ? Math.max(80, Math.round(damage))
      : Math.max(30, Math.round(damage / 2));

    // Trigger shake & floating damage number
    setShakingVaultId(vaultId);
    setTimeout(() => setShakingVaultId(null), 450);

    const dmgId = `dmg-${Date.now()}`;
    setFloatingDamages((prev) => [
      ...prev,
      { id: dmgId, amount: damage, isCrit, isCrack },
    ]);
    setTimeout(() => {
      setFloatingDamages((prev) => prev.filter((d) => d.id !== dmgId));
    }, 1300);

    gainXp(xpGained);
    if (isCrit) {
      setStreak((s) => s + 1);
    }

    if (isCrack) {
      // Remove from active targets & add to Trophy Vault
      setTargets((prev) => prev.filter((t) => t.id !== vaultId));
      setMissions((prev) =>
        prev.map((m) =>
          m.linkedVaultId === vaultId ? { ...m, disarmed: true } : m
        )
      );
      setTrophies((prev) => [
        {
          id: `t-${Date.now()}`,
          codename: target.codename,
          realName: target.realName,
          originalHp: target.maxHp,
          clearedDate: 'Today',
          heatAvoided: Math.round(target.maxHp * (target.apr / 100) * 0.4),
          xpEarned: xpGained,
        },
        ...prev,
      ]);
      setActiveToast({
        id: `n-${Date.now()}`,
        tag: 'cleared',
        title: 'Payday Rush',
        body: `🏆 [Payday Rush] TARGET CLEARED! ${target.codename} cracked (+1,500 XP).`,
        timeAgo: 'now',
      });
    } else {
      setTargets((prev) =>
        prev.map((t) =>
          t.id === vaultId ? { ...t, currentHp: t.currentHp - damage } : t
        )
      );
    }

    setActivity((prev) => [
      {
        id: `act-${Date.now()}`,
        type: isCrack ? 'crack' : isCrit ? 'crit' : 'strike',
        gameText: isCrack
          ? `CRACKED ${target.codename}!`
          : isCrit
          ? `CRIT HIT on ${target.codename}`
          : `Strike on ${target.codename}`,
        ledgerText: isCrack
          ? `Paid off ${target.realName}!`
          : `Payment to ${target.realName}`,
        amount: damage,
        xp: xpGained,
        timestamp: 'Just now',
      },
      ...prev,
    ]);
  };

  const handleConfirmEnergySpend = (
    amount: number,
    labelGame: string,
    labelLedger: string
  ) => {
    const nextEnergy = Math.max(0, dailyEnergy - amount);
    setDailyEnergy(nextEnergy);

    if (nextEnergy / dailyEnergyMax <= 0.2) {
      setActiveToast(STEALTH_NOTIFICATIONS[2]);
    }

    setActivity((prev) => [
      {
        id: `act-${Date.now()}`,
        type: 'energy',
        gameText: labelGame,
        ledgerText: labelLedger,
        amount,
        xp: 0,
        timestamp: 'Just now',
      },
      ...prev,
    ]);
  };

  const handleDisarmMission = (mission: SecurityMission) => {
    if (mission.linkedVaultId) {
      const linked = targets.find((t) => t.id === mission.linkedVaultId);
      if (linked) {
        handleOpenStrike(linked);
        return;
      }
    }
    setMissions((prev) =>
      prev.map((m) => (m.id === mission.id ? { ...m, disarmed: true } : m))
    );
    gainXp(mission.xpReward);
    setActivity((prev) => [
      {
        id: `act-${Date.now()}`,
        type: 'disarm',
        gameText: `Disarmed ${mission.codename}`,
        ledgerText: `Paid ${mission.realName}`,
        amount: mission.amount,
        xp: mission.xpReward,
        timestamp: 'Just now',
      },
      ...prev,
    ]);
  };

  const handleResetDemo = () => {
    setTargets(INITIAL_TARGETS);
    setMissions(INITIAL_MISSIONS);
    setTrophies(INITIAL_TROPHIES);
    setActivity(INITIAL_ACTIVITY);
    setLevel(7);
    setXp(640);
    setStreak(5);
    setDailyEnergy(54);
    setActiveToast(null);
  };

  const activeMissionsCount = missions.filter((m) => !m.disarmed).length;

  return (
    <div className="min-h-screen bg-[#080B10] flex flex-col items-center justify-center p-0 sm:p-4">
      {/* Desktop Preview Toolbar (outside phone frame) */}
      <div className="hidden sm:flex items-center justify-between w-full max-w-[420px] mb-3 px-1">
        <div className="flex items-center gap-2">
          <span className="w-2 h-2 rounded-full bg-[#00E5A3] animate-pulse" />
          <span className="text-xs font-medium text-[#8B949E]">
            Interactive Mobile Prototype
          </span>
        </div>
        <div className="flex items-center gap-2">
          <button
            onClick={() => setActiveToast(STEALTH_NOTIFICATIONS[1])}
            className="flex items-center gap-1 px-2.5 py-1 rounded-lg bg-[#161B22] hover:bg-[#1E2631] border border-[#262E3B] text-[11px] font-medium text-[#FFB800] cursor-pointer"
          >
            <BellRing className="w-3 h-3" />
            <span>Payday Drop</span>
          </button>
          <button
            onClick={handleResetDemo}
            className="flex items-center gap-1 px-2.5 py-1 rounded-lg bg-[#161B22] hover:bg-[#1E2631] border border-[#262E3B] text-[11px] font-medium text-[#8B949E] hover:text-white cursor-pointer"
          >
            <RotateCcw className="w-3 h-3" />
            <span>Reset</span>
          </button>
        </div>
      </div>

      {/* Mobile Device Shell */}
      <div className="relative w-full sm:w-[412px] h-screen sm:h-[844px] bg-[#0D1117] sm:rounded-[38px] sm:border-[6px] sm:border-[#1E2633] sm:shadow-[0_24px_80px_rgba(0,0,0,0.8)] flex flex-col overflow-hidden">
        {/* Simulated Lock-Screen Notification Toast */}
        <LockScreenToast
          notification={activeToast}
          onDismiss={() => setActiveToast(null)}
        />

        {/* Persistent Top HUD */}
        <TopHud
          level={level}
          xp={xp}
          xpToNext={xpToNext}
          streak={streak}
          dailyEnergy={dailyEnergy}
          dailyEnergyMax={dailyEnergyMax}
          stealthMode={stealthMode}
          onToggleStealth={() =>
            setStealthMode((m) => (m === 'game' ? 'ledger' : 'game'))
          }
        />

        {/* Scrollable Screen Body */}
        <main className="flex-1 overflow-y-auto no-scrollbar">
          {activeTab === 'hq' && (
            <HqDashboard
              targets={targets}
              strategy={strategy}
              stealthMode={stealthMode}
              activity={activity}
              shakingVaultId={shakingVaultId}
              floatingDamages={floatingDamages}
              onStrikeTarget={handleOpenStrike}
              onSwitchStrategy={setStrategy}
              onNavigateMap={() => setActiveTab('map')}
            />
          )}

          {activeTab === 'missions' && (
            <MissionsScreen
              missions={missions}
              stealthMode={stealthMode}
              onDisarmMission={handleDisarmMission}
              onTriggerNotification={setActiveToast}
            />
          )}

          {activeTab === 'map' && (
            <ExtractionMap
              targets={targets}
              strategy={strategy}
              stealthMode={stealthMode}
              onSwitchStrategy={setStrategy}
            />
          )}

          {activeTab === 'vault' && (
            <TrophyVault
              trophies={trophies}
              stealthMode={stealthMode}
              onOpenAddTarget={() => setAddTargetOpen(true)}
            />
          )}
        </main>

        {/* Bottom Navigation Bar with Central Strike FAB */}
        <nav className="relative z-30 bg-[#0D1117]/95 backdrop-blur-md border-t border-[#262E3B] px-3 py-2 flex items-center justify-around">
          <button
            onClick={() => setActiveTab('hq')}
            className={`flex flex-col items-center gap-0.5 px-3 py-1 rounded-xl cursor-pointer transition-colors ${
              activeTab === 'hq' ? 'text-[#00E5A3]' : 'text-[#8B949E] hover:text-white'
            }`}
          >
            <Crosshair className="w-5 h-5" />
            <span className="text-[10px] font-semibold">HQ</span>
          </button>

          <button
            onClick={() => setActiveTab('missions')}
            className={`relative flex flex-col items-center gap-0.5 px-3 py-1 rounded-xl cursor-pointer transition-colors ${
              activeTab === 'missions'
                ? 'text-[#00E5A3]'
                : 'text-[#8B949E] hover:text-white'
            }`}
          >
            <ListChecks className="w-5 h-5" />
            <span className="text-[10px] font-semibold">Missions</span>
            {activeMissionsCount > 0 && (
              <span className="absolute top-0.5 right-2 w-4 h-4 rounded-full bg-[#FF4D6D] text-white text-[9px] font-mono-num font-bold flex items-center justify-center">
                {activeMissionsCount}
              </span>
            )}
          </button>

          {/* Central Strike FAB */}
          <button
            onClick={() => handleOpenStrike()}
            className="-mt-7 w-14 h-14 rounded-2xl bg-gradient-to-br from-[#00E5A3] to-[#00B37E] text-[#0D1117] flex items-center justify-center shadow-[0_8px_24px_rgba(0,229,163,0.45)] border-4 border-[#0D1117] hover:brightness-110 active:scale-95 transition-all cursor-pointer"
            aria-label="Launch Strike"
          >
            <Zap className="w-6 h-6 fill-[#0D1117]" />
          </button>

          <button
            onClick={() => setActiveTab('map')}
            className={`flex flex-col items-center gap-0.5 px-3 py-1 rounded-xl cursor-pointer transition-colors ${
              activeTab === 'map' ? 'text-[#00E5A3]' : 'text-[#8B949E] hover:text-white'
            }`}
          >
            <Compass className="w-5 h-5" />
            <span className="text-[10px] font-semibold">Map</span>
          </button>

          <button
            onClick={() => setActiveTab('vault')}
            className={`flex flex-col items-center gap-0.5 px-3 py-1 rounded-xl cursor-pointer transition-colors ${
              activeTab === 'vault' ? 'text-[#00E5A3]' : 'text-[#8B949E] hover:text-white'
            }`}
          >
            <Trophy className="w-5 h-5" />
            <span className="text-[10px] font-semibold">Vault</span>
          </button>
        </nav>

        {/* Modals */}
        <StrikeModal
          isOpen={strikeOpen}
          targets={targets}
          initialVaultId={strikeVaultId}
          stealthMode={stealthMode}
          onClose={() => setStrikeOpen(false)}
          onConfirmStrike={handleConfirmStrike}
          onConfirmEnergySpend={handleConfirmEnergySpend}
        />

        <AddTargetModal
          isOpen={addTargetOpen}
          onClose={() => setAddTargetOpen(false)}
          onAddTarget={(target) => setTargets((prev) => [...prev, target])}
        />
      </div>
    </div>
  );
}

export default App;
