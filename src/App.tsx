import { useEffect, useState } from 'react';
import {
  BatteryCharging,
  BellRing,
  Compass,
  Crosshair,
  ListChecks,
  RotateCcw,
  Signal,
  Trophy,
  Wifi,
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
import { sortTargetsByStrategy } from './utils/payoffEngine';
import {
  playEnergySpend,
  playPaydayDrop,
  playStrikeHit,
  playVaultCrack,
} from './utils/soundFx';
import { TopHud } from './components/TopHud';
import { LockScreenToast } from './components/LockScreenToast';
import { HqDashboard } from './components/HqDashboard';
import { MissionsScreen } from './components/MissionsScreen';
import { ExtractionMap } from './components/ExtractionMap';
import { TrophyVault } from './components/TrophyVault';
import { StrikeModal } from './components/StrikeModal';
import { AddTargetModal } from './components/AddTargetModal';
import { PaydayDropModal } from './components/PaydayDropModal';

const STORAGE_KEY = 'payday_rush_v2_state';

interface SavedState {
  stealthMode: StealthMode;
  strategy: StrategyMode;
  soundEnabled: boolean;
  targets: VaultTarget[];
  missions: SecurityMission[];
  trophies: TrophyVaultItem[];
  activity: ActivityLogItem[];
  level: number;
  xp: number;
  streak: number;
  dailyEnergy: number;
  bankedAmmo: number;
}

function loadSavedState(): Partial<SavedState> {
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    return raw ? (JSON.parse(raw) as Partial<SavedState>) : {};
  } catch {
    return {};
  }
}

export function App() {
  const saved = loadSavedState();

  const [activeTab, setActiveTab] = useState<TabId>('hq');
  const [stealthMode, setStealthMode] = useState<StealthMode>(
    saved.stealthMode ?? 'game'
  );
  const [strategy, setStrategy] = useState<StrategyMode>(
    saved.strategy ?? 'quick-clear'
  );
  const [soundEnabled, setSoundEnabled] = useState<boolean>(
    saved.soundEnabled ?? true
  );

  const [targets, setTargets] = useState<VaultTarget[]>(
    saved.targets ?? INITIAL_TARGETS
  );
  const [missions, setMissions] = useState<SecurityMission[]>(
    saved.missions ?? INITIAL_MISSIONS
  );
  const [trophies, setTrophies] = useState<TrophyVaultItem[]>(
    saved.trophies ?? INITIAL_TROPHIES
  );
  const [activity, setActivity] = useState<ActivityLogItem[]>(
    saved.activity ?? INITIAL_ACTIVITY
  );

  const [level, setLevel] = useState(saved.level ?? 7);
  const [xp, setXp] = useState(saved.xp ?? 640);
  const xpToNext = 1000;
  const [streak, setStreak] = useState(saved.streak ?? 5);

  const dailyEnergyMax = 80;
  const [dailyEnergy, setDailyEnergy] = useState(saved.dailyEnergy ?? 54);
  const [bankedAmmo, setBankedAmmo] = useState(saved.bankedAmmo ?? 0);

  // Visual micro-interaction state
  const [shakingVaultId, setShakingVaultId] = useState<string | null>(null);
  const [floatingDamages, setFloatingDamages] = useState<FloatingDamage[]>([]);
  const [activeToast, setActiveToast] = useState<StealthNotification | null>(null);

  // Modals
  const [strikeOpen, setStrikeOpen] = useState(false);
  const [strikeVaultId, setStrikeVaultId] = useState<string | null>(null);
  const [addTargetOpen, setAddTargetOpen] = useState(false);
  const [paydayDropOpen, setPaydayDropOpen] = useState(false);

  // Persist to localStorage
  useEffect(() => {
    try {
      const payload: SavedState = {
        stealthMode,
        strategy,
        soundEnabled,
        targets,
        missions,
        trophies,
        activity,
        level,
        xp,
        streak,
        dailyEnergy,
        bankedAmmo,
      };
      localStorage.setItem(STORAGE_KEY, JSON.stringify(payload));
    } catch {
      // Ignore storage quota errors
    }
  }, [
    stealthMode,
    strategy,
    soundEnabled,
    targets,
    missions,
    trophies,
    activity,
    level,
    xp,
    streak,
    dailyEnergy,
    bankedAmmo,
  ]);

  useEffect(() => {
    if (!activeToast) return;
    const timer = setTimeout(() => setActiveToast(null), 4800);
    return () => clearTimeout(timer);
  }, [activeToast]);

  const gainXp = (amount: number) => {
    setXp((prev) => {
      const total = prev + amount;
      if (total >= xpToNext) {
        setLevel((lvl) => lvl + Math.floor(total / xpToNext));
        return total % xpToNext;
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

    if (isCrack) {
      playVaultCrack(soundEnabled);
    } else {
      playStrikeHit(soundEnabled, isCrit);
    }

    setBankedAmmo(0);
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
    playEnergySpend(soundEnabled);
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

  const handleBankEnergy = () => {
    if (dailyEnergy <= 0) return;
    playPaydayDrop(soundEnabled);
    const banked = dailyEnergy;
    setBankedAmmo((prev) => prev + banked);
    setDailyEnergy(dailyEnergyMax); // Start fresh next day
    setStreak((s) => s + 1);
    gainXp(75);
    setActivity((prev) => [
      {
        id: `act-${Date.now()}`,
        type: 'crit',
        gameText: `Banked ${banked} CR Fuel → Crit Ammo`,
        ledgerText: `Saved ${banked} budget → Next debt payment`,
        amount: banked,
        xp: 75,
        timestamp: 'Day End',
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
    playStrikeHit(soundEnabled, false);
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

  const handleLaunchPaydayRush = (energyBoost: number, strikeAmount: number) => {
    playPaydayDrop(soundEnabled);
    setDailyEnergy((prev) => Math.min(dailyEnergyMax, prev + energyBoost));

    const primary = sortTargetsByStrategy(targets, strategy)[0];
    if (primary && strikeAmount > 0) {
      setActiveTab('hq');
      setTimeout(() => {
        handleConfirmStrike(primary.id, strikeAmount + bankedAmmo);
      }, 150);
    }
  };

  const handleResetDemo = () => {
    localStorage.removeItem(STORAGE_KEY);
    setTargets(INITIAL_TARGETS);
    setMissions(INITIAL_MISSIONS);
    setTrophies(INITIAL_TROPHIES);
    setActivity(INITIAL_ACTIVITY);
    setLevel(7);
    setXp(640);
    setStreak(5);
    setDailyEnergy(54);
    setBankedAmmo(0);
    setActiveToast(null);
  };

  const activeMissionsCount = missions.filter((m) => !m.disarmed).length;
  const primaryTarget = sortTargetsByStrategy(targets, strategy)[0];

  return (
    <div className="min-h-screen bg-[#06080D] flex flex-col items-center justify-center p-0 sm:p-4 relative overflow-hidden">
      {/* Subtle Ambient Stage Glow on Desktop */}
      <div className="hidden sm:block pointer-events-none absolute top-1/4 left-1/2 -translate-x-1/2 w-[560px] h-[560px] rounded-full bg-[#00E5A3]/6 blur-[120px]" />

      {/* Desktop Preview Toolbar */}
      <div className="hidden sm:flex items-center justify-between w-full max-w-[420px] mb-3 px-1 relative z-10">
        <div className="flex items-center gap-2">
          <span className="w-2 h-2 rounded-full bg-[#00E5A3] animate-pulse" />
          <span className="text-xs font-mono-num font-semibold text-[#8B949E]">
            PAYDAY RUSH // PROTOTYPE
          </span>
        </div>
        <div className="flex items-center gap-2">
          <button
            onClick={() => setActiveToast(STEALTH_NOTIFICATIONS[1])}
            className="flex items-center gap-1 px-2.5 py-1 rounded-lg bg-[#141A24] hover:bg-[#1C2432] border border-white/10 text-[11px] font-medium text-[#FFB800] cursor-pointer transition-colors"
          >
            <BellRing className="w-3 h-3" />
            <span>Preview Alert</span>
          </button>
          <button
            onClick={handleResetDemo}
            className="flex items-center gap-1 px-2.5 py-1 rounded-lg bg-[#141A24] hover:bg-[#1C2432] border border-white/10 text-[11px] font-medium text-[#8B949E] hover:text-white cursor-pointer transition-colors"
          >
            <RotateCcw className="w-3 h-3" />
            <span>Reset</span>
          </button>
        </div>
      </div>

      {/* Mobile Device Shell */}
      <div className="relative z-10 w-full sm:w-[412px] h-screen sm:h-[852px] bg-tactical-grid sm:rounded-[44px] sm:border-[6px] sm:border-[#1E2634] sm:shadow-[0_28px_90px_rgba(0,0,0,0.85),0_0_0_1px_rgba(255,255,255,0.06)] flex flex-col overflow-hidden">
        {/* Simulated Mobile Status Bar (Desktop Preview) */}
        <div className="hidden sm:flex items-center justify-between px-7 pt-2.5 pb-1 bg-[#0B0F17]/95 text-[11px] font-mono-num font-bold text-white/80 select-none">
          <span>9:41</span>
          <div className="w-20 h-4 rounded-full bg-black border border-white/10" />
          <div className="flex items-center gap-1.5">
            <Signal className="w-3 h-3" />
            <Wifi className="w-3 h-3" />
            <BatteryCharging className="w-3.5 h-3.5 text-[#00E5A3]" />
          </div>
        </div>

        <LockScreenToast
          notification={activeToast}
          onDismiss={() => setActiveToast(null)}
        />

        <TopHud
          level={level}
          xp={xp}
          xpToNext={xpToNext}
          streak={streak}
          dailyEnergy={dailyEnergy}
          dailyEnergyMax={dailyEnergyMax}
          bankedAmmo={bankedAmmo}
          stealthMode={stealthMode}
          soundEnabled={soundEnabled}
          onToggleStealth={() =>
            setStealthMode((m) => (m === 'game' ? 'ledger' : 'game'))
          }
          onToggleSound={() => setSoundEnabled((s) => !s)}
          onOpenPaydayDrop={() => setPaydayDropOpen(true)}
          onBankEnergy={handleBankEnergy}
        />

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

        {/* Bottom Navigation Bar */}
        <nav className="relative z-30 bg-[#0B0F17]/95 backdrop-blur-xl border-t border-white/[0.08] px-3 pt-2 pb-3 flex items-center justify-around">
          {[
            { id: 'hq' as TabId, label: 'HQ', icon: Crosshair },
            {
              id: 'missions' as TabId,
              label: 'Missions',
              icon: ListChecks,
              badge: activeMissionsCount,
            },
          ].map((item) => {
            const Icon = item.icon;
            const active = activeTab === item.id;
            return (
              <button
                key={item.id}
                onClick={() => setActiveTab(item.id)}
                className={`relative flex flex-col items-center gap-0.5 px-3 py-1 rounded-xl cursor-pointer transition-all ${
                  active ? 'text-[#00E5A3]' : 'text-[#8B949E] hover:text-white'
                }`}
              >
                <Icon className="w-5 h-5" />
                <span className="text-[10px] font-semibold">{item.label}</span>
                {item.badge && item.badge > 0 ? (
                  <span className="absolute top-0 right-1.5 w-4 h-4 rounded-full bg-[#FF4D6D] text-white text-[9px] font-mono-num font-bold flex items-center justify-center shadow-[0_0_8px_rgba(255,77,109,0.6)]">
                    {item.badge}
                  </span>
                ) : null}
              </button>
            );
          })}

          <button
            onClick={() => handleOpenStrike()}
            className="-mt-8 w-14 h-14 rounded-2xl bg-gradient-to-br from-[#00E5A3] to-[#00B37E] text-[#080B10] flex items-center justify-center shadow-[0_10px_28px_rgba(0,229,163,0.45)] border-4 border-[#0B0F17] hover:brightness-110 active:scale-95 transition-all cursor-pointer"
            aria-label="Launch Strike"
          >
            <Zap className="w-6 h-6 fill-[#080B10]" />
          </button>

          {[
            { id: 'map' as TabId, label: 'Map', icon: Compass },
            { id: 'vault' as TabId, label: 'Vault', icon: Trophy },
          ].map((item) => {
            const Icon = item.icon;
            const active = activeTab === item.id;
            return (
              <button
                key={item.id}
                onClick={() => setActiveTab(item.id)}
                className={`flex flex-col items-center gap-0.5 px-3 py-1 rounded-xl cursor-pointer transition-all ${
                  active ? 'text-[#00E5A3]' : 'text-[#8B949E] hover:text-white'
                }`}
              >
                <Icon className="w-5 h-5" />
                <span className="text-[10px] font-semibold">{item.label}</span>
              </button>
            );
          })}
        </nav>

        <StrikeModal
          isOpen={strikeOpen}
          targets={targets}
          initialVaultId={strikeVaultId}
          stealthMode={stealthMode}
          soundEnabled={soundEnabled}
          bankedAmmo={bankedAmmo}
          onClose={() => setStrikeOpen(false)}
          onConfirmStrike={handleConfirmStrike}
          onConfirmEnergySpend={handleConfirmEnergySpend}
        />

        <PaydayDropModal
          isOpen={paydayDropOpen}
          primaryTarget={primaryTarget}
          stealthMode={stealthMode}
          onClose={() => setPaydayDropOpen(false)}
          onLaunchPaydayRush={handleLaunchPaydayRush}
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
