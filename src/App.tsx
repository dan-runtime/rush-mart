import { useCallback, useEffect, useMemo, useState } from 'react';
import {
  BatteryCharging,
  Bell,
  BellRing,
  Calendar,
  CheckCircle2,
  Flame,
  Plus,
  RotateCcw,
  Shield,
  Signal,
  Sword,
  Volume2,
  VolumeX,
  Wifi,
  Wrench,
} from 'lucide-react';
import { INITIAL_CONTRACTS, STEALTH_ALERTS } from './data/contractsData';
import {
  ArenaOverdriveEvent,
  GearContract,
  StealthAlert,
  TabId,
} from './types';
import { CyberArenaCanvas } from './components/CyberArenaCanvas';
import { ContractDetailModal } from './components/ContractDetailModal';
import { AddContractModal } from './components/AddContractModal';

const STORAGE_KEY = 'payday_rush_v3_2d_state';

interface SavedV3 {
  contracts: GearContract[];
  level: number;
  xp: number;
  scrap: number;
  soundEnabled: boolean;
}

function loadSaved(): Partial<SavedV3> {
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    return raw ? (JSON.parse(raw) as Partial<SavedV3>) : {};
  } catch {
    return {};
  }
}

export function App() {
  const saved = loadSaved();

  const [activeTab, setActiveTab] = useState<TabId>('armory');
  const [contracts, setContracts] = useState<GearContract[]>(
    saved.contracts ?? INITIAL_CONTRACTS
  );
  const [level, setLevel] = useState(saved.level ?? 7);
  const [xp, setXp] = useState(saved.xp ?? 420);
  const xpToNext = 1000;
  const [scrap, setScrap] = useState(saved.scrap ?? 145);
  const [soundEnabled, setSoundEnabled] = useState(saved.soundEnabled ?? true);

  const [selectedContract, setSelectedContract] = useState<GearContract | null>(
    null
  );
  const [addOpen, setAddOpen] = useState(false);
  const [activeToast, setActiveToast] = useState<StealthAlert | null>(null);
  const [overdriveEvent, setOverdriveEvent] =
    useState<ArenaOverdriveEvent | null>(null);

  // Persist state
  useEffect(() => {
    try {
      const payload: SavedV3 = {
        contracts,
        level,
        xp,
        scrap,
        soundEnabled,
      };
      localStorage.setItem(STORAGE_KEY, JSON.stringify(payload));
    } catch {
      // Ignore quota errors
    }
  }, [contracts, level, xp, scrap, soundEnabled]);

  useEffect(() => {
    if (!activeToast) return;
    const t = setTimeout(() => setActiveToast(null), 4600);
    return () => clearTimeout(t);
  }, [activeToast]);

  const gainXp = useCallback((amount: number) => {
    setXp((prev) => {
      const total = prev + amount;
      if (total >= xpToNext) {
        setLevel((lvl) => lvl + Math.floor(total / xpToNext));
        return total % xpToNext;
      }
      return total;
    });
  }, []);

  const handleScoreGain = useCallback(
    (xpGain: number, scrapGain: number) => {
      gainXp(xpGain);
      setScrap((s) => s + scrapGain);
    },
    [gainXp]
  );

  const handleToggleClear = (id: string) => {
    const target = contracts.find((c) => c.id === id);
    if (!target) return;
    const nextCleared = !target.cleared;

    setContracts((prev) =>
      prev.map((c) => (c.id === id ? { ...c, cleared: nextCleared } : c))
    );

    if (nextCleared) {
      gainXp(350);
      setScrap((s) => s + 50);
      setOverdriveEvent({
        id: Date.now(),
        label: `OVERDRIVE! ${target.gameName.toUpperCase()} CLEARED (+350 XP)`,
        color: target.accentColor,
      });
      setActiveToast({
        id: `al-${Date.now()}`,
        tag: 'cleared',
        title: 'Payday Rush',
        body: `🏆 [Payday Rush] ${target.gameName} (${target.goldCost.toLocaleString()} G) cleared! Base Overdrive triggered.`,
        timeAgo: 'now',
      });
    }
  };

  const handleReset = () => {
    localStorage.removeItem(STORAGE_KEY);
    setContracts(INITIAL_CONTRACTS);
    setLevel(7);
    setXp(420);
    setScrap(145);
    setActiveToast(null);
  };

  // Live game stats derived from active gear contracts
  const totalAtk = useMemo(() => {
    const baseAtk = 18;
    const gearBonus = contracts.reduce(
      (sum, c) => sum + (c.cleared ? Math.round(c.weaponPower * 1.4) : c.weaponPower),
      0
    );
    return baseAtk + Math.round(gearBonus / 3);
  }, [contracts]);

  const powerCore = contracts.find((c) => c.id === 'c-power');
  const signalTower = contracts.find((c) => c.id === 'c-signal');

  const sortedContracts = useMemo(() => {
    return [...contracts].sort((a, b) => {
      if (a.cleared !== b.cleared) return a.cleared ? 1 : -1;
      return a.dueDay - b.dueDay;
    });
  }, [contracts]);

  const activeContracts = contracts.filter((c) => !c.cleared);
  const dueThisWeekGold = activeContracts
    .filter((c) => c.daysLeft <= 7)
    .reduce((sum, c) => sum + c.goldCost, 0);
  const totalMonthGold = activeContracts.reduce((sum, c) => sum + c.goldCost, 0);

  // Group by dueDateLabel for Wave Radar
  const radarGroups = useMemo(() => {
    const map = new Map<number, GearContract[]>();
    contracts.forEach((c) => {
      const list = map.get(c.dueDay) ?? [];
      list.push(c);
      map.set(c.dueDay, list);
    });
    return Array.from(map.entries()).sort((a, b) => a[0] - b[0]);
  }, [contracts]);

  const xpPct = Math.min(100, Math.round((xp / xpToNext) * 100));

  return (
    <div className="min-h-screen bg-[#06080D] flex flex-col items-center justify-center p-0 sm:p-4 relative overflow-hidden">
      {/* Ambient Stage Glow */}
      <div className="hidden sm:block pointer-events-none absolute top-1/4 left-1/2 -translate-x-1/2 w-[580px] h-[580px] rounded-full bg-[#00E5A3]/7 blur-[130px]" />

      {/* Desktop Preview Toolbar */}
      <div className="hidden sm:flex items-center justify-between w-full max-w-[420px] mb-2 px-1 relative z-10 shrink-0">
        <div className="flex items-center gap-2 whitespace-nowrap">
          <span className="w-2 h-2 rounded-full bg-[#00E5A3] animate-pulse shrink-0" />
          <span className="text-[11px] font-mono-num font-semibold text-[#8B949E]">
            PAYDAY RUSH 2D // STEALTH
          </span>
        </div>
        <div className="flex items-center gap-2 shrink-0">
          <button
            onClick={() => setActiveToast(STEALTH_ALERTS[0])}
            className="flex items-center gap-1 px-2.5 py-1 rounded-lg bg-[#141A24] hover:bg-[#1C2432] border border-white/10 text-[11px] font-medium text-[#FFB800] cursor-pointer whitespace-nowrap"
          >
            <BellRing className="w-3 h-3 shrink-0" />
            <span>Test Alert</span>
          </button>
          <button
            onClick={handleReset}
            className="flex items-center gap-1 px-2.5 py-1 rounded-lg bg-[#141A24] hover:bg-[#1C2432] border border-white/10 text-[11px] font-medium text-[#8B949E] hover:text-white cursor-pointer whitespace-nowrap"
          >
            <RotateCcw className="w-3 h-3 shrink-0" />
            <span>Reset</span>
          </button>
        </div>
      </div>

      {/* Mobile Device Shell */}
      <div className="relative z-10 w-full sm:w-[412px] h-screen sm:h-[min(820px,calc(100vh-56px))] bg-tactical-grid sm:rounded-[40px] sm:border-[6px] sm:border-[#1E2634] sm:shadow-[0_28px_90px_rgba(0,0,0,0.85),0_0_0_1px_rgba(255,255,255,0.06)] flex flex-col overflow-hidden">
        {/* Simulated Mobile Status Bar */}
        <div className="hidden sm:flex items-center justify-between px-7 pt-2.5 pb-1 bg-[#070B14] text-[11px] font-mono-num font-bold text-white/80 select-none">
          <span>9:41</span>
          <div className="w-20 h-4 rounded-full bg-black border border-white/10" />
          <div className="flex items-center gap-1.5">
            <Signal className="w-3 h-3" />
            <Wifi className="w-3 h-3" />
            <BatteryCharging className="w-3.5 h-3.5 text-[#00E5A3]" />
          </div>
        </div>

        {/* Simulated Stealth Lock-Screen Toast */}
        {activeToast && (
          <div className="absolute top-3 left-3 right-3 z-50 animate-toast-drop">
            <div className="bg-[#0F1520] border border-white/20 rounded-2xl p-3 shadow-[0_18px_48px_rgba(0,0,0,0.9)]">
              <div className="flex items-start gap-2.5">
                <div className="w-8 h-8 rounded-lg bg-gradient-to-br from-[#00E5A3] to-[#00996B] flex items-center justify-center shrink-0 mt-0.5">
                  <Shield className="w-4 h-4 text-[#080B10]" />
                </div>
                <div className="flex-1 min-w-0">
                  <div className="flex items-center justify-between gap-2">
                    <span className="text-[10px] font-mono-num font-bold uppercase tracking-wider text-[#8B949E]">
                      LOCK SCREEN • {activeToast.timeAgo}
                    </span>
                    <button
                      onClick={() => setActiveToast(null)}
                      className="text-xs text-[#8B949E] hover:text-white cursor-pointer"
                    >
                      ✕
                    </button>
                  </div>
                  <p className="text-xs font-medium text-[#E6EDF3] mt-0.5 leading-snug">
                    {activeToast.body}
                  </p>
                </div>
              </div>
            </div>
          </div>
        )}

        {/* Compact Game Header */}
        <header className="bg-[#0B0F17] border-b border-white/[0.08] px-3.5 py-2 flex items-center justify-between gap-2">
          <div className="flex items-center gap-2 min-w-0">
            <div className="w-8 h-8 rounded-xl bg-gradient-to-br from-[#00E5A3] to-[#00996B] flex items-center justify-center shadow-[0_0_14px_rgba(0,229,163,0.3)] shrink-0">
              <span className="font-display font-bold text-[#080B10] text-xs">
                L{level}
              </span>
            </div>
            <div className="min-w-0">
              <div className="flex items-center gap-1.5">
                <span className="font-display font-bold text-xs tracking-wide text-white truncate">
                  PAYDAY RUSH 2D
                </span>
                <span className="px-1.5 py-0.5 rounded bg-[#FFB800]/15 border border-[#FFB800]/35 text-[#FFB800] text-[10px] font-mono-num font-bold">
                  {scrap} SCRAP
                </span>
              </div>
              <div className="flex items-center gap-1.5 mt-0.5">
                <div className="w-20 h-1.5 bg-[#161C28] rounded-full overflow-hidden">
                  <div
                    className="h-full bg-gradient-to-r from-[#00E5A3] to-[#FFB800] rounded-full transition-all duration-300"
                    style={{ width: `${xpPct}%` }}
                  />
                </div>
                <span className="text-[10px] font-mono-num text-[#8B949E]">
                  {xp}/{xpToNext} XP
                </span>
              </div>
            </div>
          </div>

          <div className="flex items-center gap-1.5 shrink-0">
            <button
              onClick={() => setAddOpen(true)}
              className="flex items-center gap-1 px-2 py-1.5 rounded-xl bg-[#00E5A3]/15 hover:bg-[#00E5A3]/25 border border-[#00E5A3]/40 text-[#00E5A3] text-[11px] font-bold cursor-pointer active:scale-95 transition-all"
            >
              <Plus className="w-3.5 h-3.5" />
              <span>Rent</span>
            </button>
            <button
              onClick={() => setSoundEnabled((s) => !s)}
              className="w-8 h-8 rounded-xl bg-white/[0.04] border border-white/10 flex items-center justify-center text-[#8B949E] hover:text-white cursor-pointer"
              title="Toggle Arcade SFX"
            >
              {soundEnabled ? (
                <Volume2 className="w-3.5 h-3.5 text-[#00E5A3]" />
              ) : (
                <VolumeX className="w-3.5 h-3.5" />
              )}
            </button>
          </div>
        </header>

        {/* LIVE 60FPS PLAYABLE 2D GAME CANVAS */}
        <CyberArenaCanvas
          totalAtk={totalAtk}
          powerCoreUrgent={Boolean(powerCore && !powerCore.cleared && powerCore.daysLeft <= 3)}
          powerCoreCleared={Boolean(powerCore?.cleared)}
          signalCleared={Boolean(signalTower?.cleared)}
          soundEnabled={soundEnabled}
          overdriveEvent={overdriveEvent}
          onScoreGain={handleScoreGain}
        />

        {/* Scrollable Game Armory / Wave Radar / Stealth Alerts */}
        <main className="flex-1 overflow-y-auto no-scrollbar px-3.5 py-3 pb-20 space-y-3">
          {activeTab === 'armory' && (
            <>
              {/* Quick Gold Summary Strip */}
              <div className="grid grid-cols-2 gap-2">
                <div className="hud-card-subtle rounded-xl p-2.5 border-l-2 border-l-[#FFB800]">
                  <div className="text-[10px] font-mono-num text-[#8B949E]">
                    DUE THIS WEEK
                  </div>
                  <div className="font-mono-num font-bold text-base text-[#FFB800]">
                    {dueThisWeekGold.toLocaleString()} G
                  </div>
                </div>
                <div className="hud-card-subtle rounded-xl p-2.5 border-l-2 border-l-[#38BDF8]">
                  <div className="text-[10px] font-mono-num text-[#8B949E]">
                    ACTIVE RENTALS ({activeContracts.length})
                  </div>
                  <div className="font-mono-num font-bold text-base text-white">
                    {totalMonthGold.toLocaleString()} G
                  </div>
                </div>
              </div>

              {/* Gear & Base Module Cards */}
              <div className="space-y-2">
                {sortedContracts.map((item) => {
                  const Icon =
                    item.category === 'base'
                      ? Shield
                      : item.category === 'weapon'
                      ? Sword
                      : Wrench;
                  const isUrgent = !item.cleared && item.daysLeft <= 3;

                  return (
                    <div
                      key={item.id}
                      onClick={() => setSelectedContract(item)}
                      className={`rounded-2xl p-3 flex items-center justify-between gap-2.5 cursor-pointer transition-all active:scale-[0.99] border-l-2 ${
                        item.cleared
                          ? 'hud-card-subtle opacity-65'
                          : isUrgent
                          ? 'bg-[#1D151B] border border-[#FF4D6D]/50 animate-pulse-crimson'
                          : 'hud-card-subtle hover:border-white/20'
                      }`}
                      style={{
                        borderLeftColor: item.cleared ? '#00E5A3' : item.accentColor,
                      }}
                    >
                      <div className="flex items-center gap-2.5 min-w-0">
                        <div
                          className="w-9 h-9 rounded-xl flex items-center justify-center shrink-0 border"
                          style={{
                            backgroundColor: `${item.accentColor}1A`,
                            borderColor: `${item.accentColor}44`,
                            color: item.accentColor,
                          }}
                        >
                          {item.cleared ? (
                            <CheckCircle2 className="w-4 h-4 text-[#00E5A3]" />
                          ) : (
                            <Icon className="w-4 h-4" />
                          )}
                        </div>

                        <div className="min-w-0">
                          <div className="flex items-center gap-1.5">
                            <span className="font-display font-bold text-sm text-white truncate">
                              {item.gameName}
                            </span>
                            <span className="text-[10px] font-mono-num text-[#00E5A3]">
                              +{item.weaponPower} ATK
                            </span>
                          </div>
                          <div className="flex items-center gap-2 text-[10px] font-mono-num mt-0.5">
                            <span
                              className={
                                isUrgent
                                  ? 'text-[#FF4D6D] font-bold'
                                  : 'text-[#8B949E]'
                              }
                            >
                              {item.dueDateLabel} •{' '}
                              {item.cleared ? 'CLEARED' : `${item.daysLeft}d left`}
                            </span>
                            {item.earlyScrollDays && !item.cleared && (
                              <span className="px-1.5 py-0.2 rounded bg-[#38BDF8]/15 text-[#38BDF8]">
                                Scroll Dec 26
                              </span>
                            )}
                          </div>
                        </div>
                      </div>

                      <div className="text-right shrink-0">
                        <div className="font-mono-num font-bold text-xs text-[#FFB800] mb-1">
                          {item.goldCost.toLocaleString()} G
                        </div>
                        {item.cleared ? (
                          <span className="inline-block px-2 py-0.5 rounded-md bg-[#00E5A3]/15 border border-[#00E5A3]/35 text-[#00E5A3] text-[10px] font-mono-num font-bold">
                            ACTIVE
                          </span>
                        ) : (
                          <button
                            type="button"
                            onClick={(e) => {
                              e.stopPropagation();
                              handleToggleClear(item.id);
                            }}
                            className="px-2.5 py-1 rounded-lg bg-[#00E5A3] hover:brightness-110 text-[#080B10] font-display font-bold text-[10px] cursor-pointer active:scale-95"
                          >
                            CLEAR
                          </button>
                        )}
                      </div>
                    </div>
                  );
                })}
              </div>
            </>
          )}

          {activeTab === 'radar' && (
            <div className="space-y-3">
              <div className="flex items-center justify-between">
                <h2 className="font-display font-bold text-sm text-white">
                  DECEMBER WAVE RADAR
                </h2>
                <span className="text-[10px] font-mono-num text-[#8B949E]">
                  Today: Dec 5
                </span>
              </div>

              <div className="relative pl-4 space-y-2.5">
                <div className="absolute left-[5px] top-2 bottom-2 w-0.5 bg-white/10" />
                {radarGroups.map(([day, items]) => {
                  const isDouble = items.length > 1;
                  const dayTotal = items.reduce((s, i) => s + i.goldCost, 0);
                  const allCleared = items.every((i) => i.cleared);
                  return (
                    <div
                      key={day}
                      className="relative hud-card-subtle rounded-xl p-3"
                    >
                      <span
                        className="absolute -left-[15px] top-4 w-2.5 h-2.5 rounded-full border-2 border-[#0B0F17]"
                        style={{
                          backgroundColor: allCleared
                            ? '#00E5A3'
                            : isDouble
                            ? '#A78BFA'
                            : items[0].accentColor,
                        }}
                      />
                      <div className="flex items-center justify-between mb-1.5">
                        <div className="flex items-center gap-1.5">
                          <span className="font-mono-num font-bold text-xs text-white">
                            Dec {day}
                          </span>
                          {isDouble && (
                            <span className="inline-flex items-center gap-0.5 px-1.5 py-0.5 rounded bg-[#A78BFA]/20 border border-[#A78BFA]/40 text-[#A78BFA] text-[9px] font-mono-num font-bold">
                              <Flame className="w-2.5 h-2.5" />
                              DOUBLE WAVE
                            </span>
                          )}
                        </div>
                        <span className="font-mono-num font-bold text-xs text-[#FFB800]">
                          {dayTotal.toLocaleString()} G
                        </span>
                      </div>

                      <div className="space-y-1">
                        {items.map((it) => (
                          <button
                            key={it.id}
                            onClick={() => setSelectedContract(it)}
                            className="w-full flex items-center justify-between text-left text-xs py-1 px-2 rounded-lg bg-[#090C12] hover:bg-white/[0.05] cursor-pointer"
                          >
                            <span
                              className={
                                it.cleared
                                  ? 'line-through text-[#8B949E]'
                                  : 'text-[#E6EDF3] font-medium'
                              }
                            >
                              {it.gameName}
                            </span>
                            <span className="font-mono-num text-[11px] text-[#00E5A3]">
                              {it.goldCost.toLocaleString()} G
                            </span>
                          </button>
                        ))}
                      </div>
                    </div>
                  );
                })}
              </div>
            </div>
          )}

          {activeTab === 'alerts' && (
            <div className="space-y-3">
              <div>
                <h2 className="font-display font-bold text-sm text-white">
                  STEALTH LOCK-SCREEN ALERTS
                </h2>
                <p className="text-[11px] text-[#8B949E] mt-0.5">
                  Zero real names. Tap any alert to preview how your phone
                  notifies you about due dates in public:
                </p>
              </div>

              <div className="space-y-2">
                {STEALTH_ALERTS.map((al) => (
                  <button
                    key={al.id}
                    onClick={() => setActiveToast(al)}
                    className="w-full text-left hud-card-subtle hover:border-[#00E5A3]/40 rounded-xl p-3 flex items-start gap-2.5 cursor-pointer active:scale-[0.99] transition-all"
                  >
                    <Bell className="w-4 h-4 text-[#FFB800] shrink-0 mt-0.5" />
                    <p className="text-xs text-[#E6EDF3] leading-snug">
                      {al.body}
                    </p>
                  </button>
                ))}
              </div>
            </div>
          )}
        </main>

        {/* Bottom 3-Tab Game Nav */}
        <nav className="bg-[#0B0F17]/95 backdrop-blur-xl border-t border-white/[0.08] px-4 py-2 flex items-center justify-around">
          {[
            { id: 'armory' as TabId, label: 'Armory', icon: Sword },
            { id: 'radar' as TabId, label: 'Wave Radar', icon: Calendar },
            { id: 'alerts' as TabId, label: 'Stealth Alerts', icon: Bell },
          ].map((t) => {
            const Icon = t.icon;
            const active = activeTab === t.id;
            return (
              <button
                key={t.id}
                onClick={() => setActiveTab(t.id)}
                className={`flex flex-col items-center gap-0.5 px-4 py-1 rounded-xl cursor-pointer transition-colors ${
                  active ? 'text-[#00E5A3]' : 'text-[#8B949E] hover:text-white'
                }`}
              >
                <Icon className="w-4 h-4" />
                <span className="text-[10px] font-semibold">{t.label}</span>
              </button>
            );
          })}
        </nav>

        {/* Modals */}
        <ContractDetailModal
          contract={selectedContract}
          onClose={() => setSelectedContract(null)}
          onToggleClear={handleToggleClear}
        />

        <AddContractModal
          isOpen={addOpen}
          onClose={() => setAddOpen(false)}
          onAdd={(c) => setContracts((prev) => [...prev, c])}
        />
      </div>
    </div>
  );
}

export default App;
