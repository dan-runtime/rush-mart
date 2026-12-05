import { useCallback, useEffect, useMemo, useState } from 'react';
import {
  ArrowUpCircle,
  BatteryCharging,
  Bell,
  BellRing,
  Building2,
  CheckCircle2,
  ClipboardList,
  Coffee,
  Coins,
  Flame,
  Landmark,
  Package,
  Plus,
  RotateCcw,
  ScanBarcode,
  Signal,
  Sparkles,
  Store,
  Users,
  Volume2,
  VolumeX,
  Wifi,
  Zap,
} from 'lucide-react';
import {
  INITIAL_EXPENSES,
  INITIAL_UPGRADES,
  STORE_STEALTH_ALERTS,
} from './data/storeData';
import {
  StealthAlert,
  StoreExpense,
  StoreTabId,
  StoreUpgrade,
} from './types';
import { StoreCanvas } from './components/StoreCanvas';
import { ExpenseDetailModal } from './components/ExpenseDetailModal';
import { AddExpenseModal } from './components/AddExpenseModal';
import { playFeverFanfare, playUpgradeChime } from './utils/soundFx';

const STORAGE_KEY = 'rush_mart_247_v4_state';

interface SavedV4 {
  coins: number;
  level: number;
  xp: number;
  customersServed: number;
  upgrades: StoreUpgrade[];
  expenses: StoreExpense[];
  soundEnabled: boolean;
}

function loadSaved(): Partial<SavedV4> {
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    return raw ? (JSON.parse(raw) as Partial<SavedV4>) : {};
  } catch {
    return {};
  }
}

export function App() {
  const saved = loadSaved();

  const [activeTab, setActiveTab] = useState<StoreTabId>('store');
  const [coins, setCoins] = useState(saved.coins ?? 350);
  const [level, setLevel] = useState(saved.level ?? 3);
  const [xp, setXp] = useState(saved.xp ?? 240);
  const xpToNext = 500;
  const [customersServed, setCustomersServed] = useState(
    saved.customersServed ?? 18
  );
  const [upgrades, setUpgrades] = useState<StoreUpgrade[]>(
    saved.upgrades ?? INITIAL_UPGRADES
  );
  const [expenses, setExpenses] = useState<StoreExpense[]>(
    saved.expenses ?? INITIAL_EXPENSES
  );
  const [soundEnabled, setSoundEnabled] = useState(saved.soundEnabled ?? true);

  const [feverSeconds, setFeverSeconds] = useState(0);
  const [selectedExpense, setSelectedExpense] = useState<StoreExpense | null>(
    null
  );
  const [addOpen, setAddOpen] = useState(false);
  const [activeToast, setActiveToast] = useState<StealthAlert | null>(null);

  // Persist to localStorage
  useEffect(() => {
    try {
      const payload: SavedV4 = {
        coins,
        level,
        xp,
        customersServed,
        upgrades,
        expenses,
        soundEnabled,
      };
      localStorage.setItem(STORAGE_KEY, JSON.stringify(payload));
    } catch {
      // Ignore quota errors
    }
  }, [coins, level, xp, customersServed, upgrades, expenses, soundEnabled]);

  // Fever countdown timer
  useEffect(() => {
    if (feverSeconds <= 0) return;
    const t = setInterval(() => {
      setFeverSeconds((s) => Math.max(0, s - 1));
    }, 1000);
    return () => clearInterval(t);
  }, [feverSeconds]);

  // Auto-dismiss lock screen toast
  useEffect(() => {
    if (!activeToast) return;
    const t = setTimeout(() => setActiveToast(null), 4500);
    return () => clearTimeout(t);
  }, [activeToast]);

  const gainXp = useCallback((amount: number) => {
    setXp((prev) => {
      const total = prev + amount;
      if (total >= xpToNext) {
        setLevel((l) => l + Math.floor(total / xpToNext));
        return total % xpToNext;
      }
      return total;
    });
  }, []);

  const handleServeCustomer = useCallback(
    (earned: number, xpEarned: number) => {
      setCoins((c) => c + earned);
      setCustomersServed((n) => n + 1);
      gainXp(xpEarned);
    },
    [gainXp]
  );

  const getUpgradeCost = (u: StoreUpgrade) =>
    Math.round(u.baseCost * Math.pow(1.55, u.level));

  const handleBuyUpgrade = (id: string) => {
    const upg = upgrades.find((u) => u.id === id);
    if (!upg || upg.level >= upg.maxLevel) return;
    const cost = getUpgradeCost(upg);
    if (coins < cost) return;

    playUpgradeChime(soundEnabled);
    setCoins((c) => c - cost);
    setUpgrades((prev) =>
      prev.map((u) => (u.id === id ? { ...u, level: u.level + 1 } : u))
    );
    gainXp(120);
  };

  const handleTogglePaid = (id: string) => {
    const target = expenses.find((e) => e.id === id);
    if (!target) return;
    const nextPaid = !target.paid;

    setExpenses((prev) =>
      prev.map((e) => (e.id === id ? { ...e, paid: nextPaid } : e))
    );

    if (nextPaid) {
      playFeverFanfare(soundEnabled);
      setFeverSeconds(15);
      setCoins((c) => c + 500);
      gainXp(250);
      setActiveToast({
        id: `al-${Date.now()}`,
        body: `🎉 [Rush Mart 24/7] ${target.title} settled! 15s RUSH HOUR FEVER + 500 Bonus Coins!`,
        timeAgo: 'now',
      });
    }
  };

  const handleReset = () => {
    localStorage.removeItem(STORAGE_KEY);
    setCoins(350);
    setLevel(3);
    setXp(240);
    setCustomersServed(18);
    setUpgrades(INITIAL_UPGRADES);
    setExpenses(INITIAL_EXPENSES);
    setFeverSeconds(0);
    setActiveToast(null);
  };

  const upgLevel = (id: string) =>
    upgrades.find((u) => u.id === id)?.level ?? 0;

  const sortedExpenses = useMemo(() => {
    return [...expenses].sort((a, b) => {
      if (a.paid !== b.paid) return a.paid ? 1 : -1;
      return a.dueDay - b.dueDay;
    });
  }, [expenses]);

  const unpaidExpenses = expenses.filter((e) => !e.paid);
  const nextDue = sortedExpenses.find((e) => !e.paid);
  const dueThisWeek = unpaidExpenses
    .filter((e) => e.daysLeft <= 7)
    .reduce((s, e) => s + e.amount, 0);
  const totalMonthDue = unpaidExpenses.reduce((s, e) => s + e.amount, 0);
  const powerExpense = expenses.find((e) => e.id === 'exp-power');
  const xpPct = Math.min(100, Math.round((xp / xpToNext) * 100));

  const renderUpgradeIcon = (icon: StoreUpgrade['icon']) => {
    switch (icon) {
      case 'scanner':
        return <ScanBarcode className="w-4 h-4" />;
      case 'steamer':
        return <Coffee className="w-4 h-4" />;
      case 'slurpee':
        return <Sparkles className="w-4 h-4" />;
      case 'cashier':
        return <Users className="w-4 h-4" />;
      case 'restocker':
        return <Package className="w-4 h-4" />;
      case 'neon':
        return <Zap className="w-4 h-4" />;
    }
  };

  return (
    <div className="min-h-screen bg-[#06080D] flex flex-col items-center justify-center p-0 sm:p-4 relative overflow-hidden">
      <div className="hidden sm:block pointer-events-none absolute top-1/4 left-1/2 -translate-x-1/2 w-[560px] h-[560px] rounded-full bg-[#00E5A3]/7 blur-[130px]" />

      {/* Desktop Preview Toolbar */}
      <div className="hidden sm:flex items-center justify-between w-full max-w-[420px] mb-2 px-1 relative z-10 shrink-0">
        <div className="flex items-center gap-2 whitespace-nowrap">
          <span className="w-2 h-2 rounded-full bg-[#00E5A3] animate-pulse shrink-0" />
          <span className="text-[11px] font-mono-num font-semibold text-[#8B949E]">
            RUSH MART 24/7 // TYCOON SIM
          </span>
        </div>
        <div className="flex items-center gap-2 shrink-0">
          <button
            onClick={() => setActiveToast(STORE_STEALTH_ALERTS[0])}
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
      <div className="relative z-10 w-full sm:w-[412px] h-screen sm:h-[min(812px,calc(100vh-64px))] bg-[#0B101A] sm:rounded-[40px] sm:border-[6px] sm:border-[#1E2634] sm:shadow-[0_28px_90px_rgba(0,0,0,0.85),0_0_0_1px_rgba(255,255,255,0.06)] flex flex-col overflow-hidden">
        {/* Simulated Mobile Status Bar */}
        <div className="hidden sm:flex items-center justify-between px-7 pt-2 pb-1 bg-[#090D16] text-[11px] font-mono-num font-bold text-white/80 select-none">
          <span>9:41</span>
          <div className="w-20 h-4 rounded-full bg-black border border-white/10" />
          <div className="flex items-center gap-1.5">
            <Signal className="w-3 h-3" />
            <Wifi className="w-3 h-3" />
            <BatteryCharging className="w-3.5 h-3.5 text-[#00E5A3]" />
          </div>
        </div>

        {/* Solid Stealth Lock-Screen Toast */}
        {activeToast && (
          <div className="absolute top-3 left-3 right-3 z-50 animate-toast-drop">
            <div className="bg-[#0F1520] border border-white/20 rounded-2xl p-3 shadow-[0_18px_48px_rgba(0,0,0,0.92)]">
              <div className="flex items-start gap-2.5">
                <div className="w-8 h-8 rounded-lg bg-gradient-to-br from-[#00E5A3] to-[#FF7A00] flex items-center justify-center shrink-0 mt-0.5">
                  <Store className="w-4 h-4 text-[#080B10]" />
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

        {/* Store Manager Header */}
        <header className="bg-[#090D16] border-b border-white/[0.08] px-3.5 py-2 flex items-center justify-between gap-2">
          <div className="flex items-center gap-2 min-w-0">
            <div className="w-8 h-8 rounded-xl bg-gradient-to-br from-[#00E5A3] via-[#FFB800] to-[#FF4D6D] flex items-center justify-center shrink-0 shadow-[0_0_12px_rgba(0,229,163,0.3)]">
              <span className="font-display font-bold text-[#080B10] text-xs">
                L{level}
              </span>
            </div>
            <div className="min-w-0">
              <div className="flex items-center gap-1.5">
                <span className="font-display font-bold text-xs tracking-wide text-white truncate">
                  RUSH MART 24/7
                </span>
                {feverSeconds > 0 && (
                  <span className="px-1.5 py-0.5 rounded bg-[#FFB800] text-[#080B10] text-[9px] font-mono-num font-extrabold">
                    FEVER {feverSeconds}s
                  </span>
                )}
              </div>
              <div className="flex items-center gap-1.5 mt-0.5">
                <div className="w-20 h-1.5 bg-[#161C28] rounded-full overflow-hidden">
                  <div
                    className="h-full bg-gradient-to-r from-[#00E5A3] to-[#FFB800] rounded-full transition-all duration-300"
                    style={{ width: `${xpPct}%` }}
                  />
                </div>
                <span className="text-[10px] font-mono-num text-[#8B949E]">
                  {customersServed} served
                </span>
              </div>
            </div>
          </div>

          <div className="flex items-center gap-1.5 shrink-0">
            <div className="flex items-center gap-1 px-2.5 py-1 rounded-xl bg-[#FFB800]/15 border border-[#FFB800]/35 text-[#FFB800] font-mono-num font-bold text-xs">
              <Coins className="w-3.5 h-3.5" />
              <span>{coins.toLocaleString()} C</span>
            </div>
            <button
              onClick={() => setSoundEnabled((s) => !s)}
              className="w-8 h-8 rounded-xl bg-white/[0.04] border border-white/10 flex items-center justify-center text-[#8B949E] hover:text-white cursor-pointer"
              title="Toggle Store SFX"
            >
              {soundEnabled ? (
                <Volume2 className="w-3.5 h-3.5 text-[#00E5A3]" />
              ) : (
                <VolumeX className="w-3.5 h-3.5" />
              )}
            </button>
          </div>
        </header>

        {/* LIVE 60FPS 2D CONVENIENCE STORE */}
        <StoreCanvas
          scannerLevel={upgLevel('upg-scanner')}
          steamerLevel={upgLevel('upg-steamer')}
          slurpeeLevel={upgLevel('upg-slurpee')}
          cashierLevel={upgLevel('upg-cashier')}
          restockerLevel={upgLevel('upg-restocker')}
          neonLevel={upgLevel('upg-neon')}
          feverActive={feverSeconds > 0}
          powerUrgent={Boolean(powerExpense && !powerExpense.paid)}
          soundEnabled={soundEnabled}
          onServeCustomer={handleServeCustomer}
        />

        {/* Scrollable Bottom Area */}
        <main className="flex-1 overflow-y-auto no-scrollbar px-3.5 py-3 pb-16 space-y-3">
          {activeTab === 'store' && (
            <>
              {/* Next Store Bill Subtle Alert Banner */}
              {nextDue && (
                <button
                  onClick={() => setActiveTab('clipboard')}
                  className="w-full text-left hud-card-subtle hover:border-[#FFB800]/40 rounded-2xl p-3 flex items-center justify-between gap-2 border-l-2 border-l-[#FFB800] cursor-pointer transition-all"
                >
                  <div className="min-w-0">
                    <div className="text-[10px] font-mono-num font-bold text-[#FFB800] uppercase">
                      MANAGER CLIPBOARD • NEXT DUE ({nextDue.dueDateLabel})
                    </div>
                    <div className="font-display font-bold text-sm text-white truncate mt-0.5">
                      {nextDue.title}
                    </div>
                  </div>
                  <div className="text-right shrink-0">
                    <div className="font-mono-num font-bold text-sm text-[#FFB800]">
                      {nextDue.amount.toLocaleString()} C
                    </div>
                    <div className="text-[10px] font-mono-num text-[#8B949E]">
                      {nextDue.daysLeft}d left →
                    </div>
                  </div>
                </button>
              )}

              {/* Store Overview Stats */}
              <div className="grid grid-cols-3 gap-2">
                <div className="hud-card-subtle rounded-xl p-2.5 text-center">
                  <div className="text-[10px] font-mono-num text-[#8B949E]">
                    CHECKOUT
                  </div>
                  <div className="font-mono-num font-bold text-sm text-[#00E5A3] mt-0.5">
                    +{25 + upgLevel('upg-scanner') * 15} C
                  </div>
                </div>
                <div className="hud-card-subtle rounded-xl p-2.5 text-center">
                  <div className="text-[10px] font-mono-num text-[#8B949E]">
                    CREW
                  </div>
                  <div className="font-mono-num font-bold text-sm text-[#38BDF8] mt-0.5">
                    {upgLevel('upg-cashier') > 0
                      ? `Lv.${upgLevel('upg-cashier')} Auto`
                      : 'Solo'}
                  </div>
                </div>
                <div className="hud-card-subtle rounded-xl p-2.5 text-center">
                  <div className="text-[10px] font-mono-num text-[#8B949E]">
                    OPEN TABS
                  </div>
                  <div className="font-mono-num font-bold text-sm text-[#FFB800] mt-0.5">
                    {unpaidExpenses.length}
                  </div>
                </div>
              </div>

              {/* Quick Tip */}
              <div className="rounded-xl bg-white/[0.03] border border-white/[0.06] px-3 py-2.5 text-[11px] text-[#8B949E] leading-relaxed">
                <strong className="text-white">How to play:</strong> Tap{' '}
                <strong className="text-[#00E5A3]">SCAN</strong> (or tap the
                Checkout Counter) to ring up customers, tap low shelves to{' '}
                <strong className="text-[#FFB800]">RESTOCK</strong>, and spend
                Coins in <strong className="text-white">Upgrades</strong> to
                hire helpers & unlock machines!
              </div>
            </>
          )}

          {activeTab === 'upgrades' && (
            <div className="space-y-2">
              <div className="flex items-center justify-between">
                <h2 className="font-display font-bold text-sm text-white">
                  STORE UPGRADES & CREW
                </h2>
                <span className="text-[10px] font-mono-num text-[#FFB800]">
                  {coins.toLocaleString()} C available
                </span>
              </div>

              {upgrades.map((u) => {
                const cost = getUpgradeCost(u);
                const maxed = u.level >= u.maxLevel;
                const canAfford = coins >= cost && !maxed;

                return (
                  <div
                    key={u.id}
                    className="hud-card-subtle rounded-2xl p-3 flex items-center justify-between gap-2.5"
                  >
                    <div className="flex items-center gap-2.5 min-w-0">
                      <div className="w-9 h-9 rounded-xl bg-[#00E5A3]/15 border border-[#00E5A3]/30 text-[#00E5A3] flex items-center justify-center shrink-0">
                        {renderUpgradeIcon(u.icon)}
                      </div>
                      <div className="min-w-0">
                        <div className="flex items-center gap-1.5">
                          <span className="font-display font-bold text-xs text-white truncate">
                            {u.name}
                          </span>
                          <span className="text-[10px] font-mono-num text-[#38BDF8]">
                            Lv.{u.level}/{u.maxLevel}
                          </span>
                        </div>
                        <p className="text-[10px] text-[#8B949E] truncate mt-0.5">
                          {u.description}
                        </p>
                      </div>
                    </div>

                    <button
                      type="button"
                      disabled={!canAfford}
                      onClick={() => handleBuyUpgrade(u.id)}
                      className={`px-3 py-1.5 rounded-xl font-mono-num font-bold text-[11px] shrink-0 transition-all cursor-pointer ${
                        maxed
                          ? 'bg-white/5 text-[#8B949E]'
                          : canAfford
                          ? 'bg-[#FFB800] text-[#080B10] active:scale-95 shadow-[0_0_12px_rgba(255,184,0,0.3)]'
                          : 'bg-white/5 text-[#8B949E] opacity-60 cursor-not-allowed'
                      }`}
                    >
                      {maxed ? 'MAX' : `${cost} C`}
                    </button>
                  </div>
                );
              })}
            </div>
          )}

          {activeTab === 'clipboard' && (
            <div className="space-y-3">
              {/* Clipboard Header + Add Button */}
              <div className="flex items-center justify-between">
                <div>
                  <h2 className="font-display font-bold text-sm text-white">
                    MANAGER&apos;S CLIPBOARD
                  </h2>
                  <p className="text-[10px] text-[#8B949E]">
                    Settle store bills & supplier tabs to trigger 2x Rush Fever
                  </p>
                </div>
                <button
                  onClick={() => setAddOpen(true)}
                  className="flex items-center gap-1 px-2.5 py-1.5 rounded-xl bg-[#00E5A3]/15 border border-[#00E5A3]/35 text-[#00E5A3] text-[11px] font-bold cursor-pointer active:scale-95"
                >
                  <Plus className="w-3.5 h-3.5" />
                  <span>Add Tab</span>
                </button>
              </div>

              {/* Totals Strip */}
              <div className="grid grid-cols-2 gap-2">
                <div className="hud-card-subtle rounded-xl p-2.5 border-l-2 border-l-[#FFB800]">
                  <div className="text-[10px] font-mono-num text-[#8B949E]">
                    DUE THIS WEEK
                  </div>
                  <div className="font-mono-num font-bold text-sm text-[#FFB800]">
                    {dueThisWeek.toLocaleString()} C
                  </div>
                </div>
                <div className="hud-card-subtle rounded-xl p-2.5 border-l-2 border-l-[#38BDF8]">
                  <div className="text-[10px] font-mono-num text-[#8B949E]">
                    REMAINING ({unpaidExpenses.length})
                  </div>
                  <div className="font-mono-num font-bold text-sm text-white">
                    {totalMonthDue.toLocaleString()} C
                  </div>
                </div>
              </div>

              {/* Expense List */}
              <div className="space-y-2">
                {sortedExpenses.map((exp) => {
                  const Icon =
                    exp.category === 'utility'
                      ? Zap
                      : exp.category === 'lease'
                      ? Building2
                      : exp.category === 'loan'
                      ? Landmark
                      : Package;
                  const isUrgent = !exp.paid && exp.daysLeft <= 3;

                  return (
                    <div
                      key={exp.id}
                      onClick={() => setSelectedExpense(exp)}
                      className={`rounded-2xl p-3 flex items-center justify-between gap-2.5 cursor-pointer border-l-2 transition-all ${
                        exp.paid
                          ? 'hud-card-subtle opacity-65'
                          : isUrgent
                          ? 'bg-[#1E161B] border border-[#FF4D6D]/50'
                          : 'hud-card-subtle hover:border-white/20'
                      }`}
                      style={{
                        borderLeftColor: exp.paid ? '#00E5A3' : exp.accentColor,
                      }}
                    >
                      <div className="flex items-center gap-2.5 min-w-0">
                        <div
                          className="w-8 h-8 rounded-xl flex items-center justify-center shrink-0"
                          style={{
                            backgroundColor: `${exp.accentColor}1E`,
                            color: exp.accentColor,
                          }}
                        >
                          {exp.paid ? (
                            <CheckCircle2 className="w-4 h-4 text-[#00E5A3]" />
                          ) : (
                            <Icon className="w-4 h-4" />
                          )}
                        </div>
                        <div className="min-w-0">
                          <div className="font-display font-bold text-xs text-white truncate">
                            {exp.title}
                          </div>
                          <div className="flex items-center gap-1.5 text-[10px] font-mono-num mt-0.5">
                            <span
                              className={
                                isUrgent
                                  ? 'text-[#FF4D6D] font-bold'
                                  : 'text-[#8B949E]'
                              }
                            >
                              {exp.dueDateLabel} •{' '}
                              {exp.paid ? 'SETTLED' : `${exp.daysLeft}d left`}
                            </span>
                            {exp.dueDay === 23 && !exp.paid && (
                              <span className="inline-flex items-center gap-0.5 px-1 rounded bg-[#A78BFA]/20 text-[#A78BFA]">
                                <Flame className="w-2.5 h-2.5" />
                                2x Day
                              </span>
                            )}
                          </div>
                        </div>
                      </div>

                      <div className="text-right shrink-0">
                        <div className="font-mono-num font-bold text-xs text-[#FFB800] mb-1">
                          {exp.amount.toLocaleString()} C
                        </div>
                        {exp.paid ? (
                          <span className="px-2 py-0.5 rounded bg-[#00E5A3]/15 border border-[#00E5A3]/35 text-[#00E5A3] text-[9px] font-mono-num font-bold">
                            PAID
                          </span>
                        ) : (
                          <button
                            type="button"
                            onClick={(e) => {
                              e.stopPropagation();
                              handleTogglePaid(exp.id);
                            }}
                            className="px-2.5 py-1 rounded-lg bg-[#00E5A3] text-[#080B10] font-display font-bold text-[10px] cursor-pointer active:scale-95"
                          >
                            SETTLE
                          </button>
                        )}
                      </div>
                    </div>
                  );
                })}
              </div>

              {/* Stealth Alert Preview Strip */}
              <div className="pt-2 space-y-1.5">
                <div className="text-[10px] font-mono-num font-bold text-[#8B949E] uppercase">
                  PREVIEW LOCK-SCREEN STORE ALERTS
                </div>
                <div className="grid grid-cols-2 gap-1.5">
                  {STORE_STEALTH_ALERTS.map((al, i) => (
                    <button
                      key={al.id}
                      onClick={() => setActiveToast(al)}
                      className="flex items-center gap-1.5 px-2.5 py-2 rounded-xl bg-[#090D16] hover:bg-white/[0.06] border border-white/10 text-[10px] font-semibold text-[#C9D1D9] cursor-pointer"
                    >
                      <Bell className="w-3 h-3 text-[#FFB800] shrink-0" />
                      <span className="truncate">
                        {i === 0
                          ? 'Dec 7 Power'
                          : i === 1
                          ? 'Dec 23 Double'
                          : i === 2
                          ? 'Dec 26 Lease'
                          : 'Dec 28 Loan'}
                      </span>
                    </button>
                  ))}
                </div>
              </div>
            </div>
          )}
        </main>

        {/* Bottom 3-Tab Navigation */}
        <nav className="bg-[#090D16]/95 backdrop-blur-xl border-t border-white/[0.08] px-4 py-2 flex items-center justify-around">
          {[
            { id: 'store' as StoreTabId, label: 'Store', icon: Store },
            {
              id: 'upgrades' as StoreTabId,
              label: 'Upgrades',
              icon: ArrowUpCircle,
            },
            {
              id: 'clipboard' as StoreTabId,
              label: 'Clipboard',
              icon: ClipboardList,
              badge: unpaidExpenses.filter((e) => e.daysLeft <= 3).length,
            },
          ].map((t) => {
            const Icon = t.icon;
            const active = activeTab === t.id;
            return (
              <button
                key={t.id}
                onClick={() => setActiveTab(t.id)}
                className={`relative flex flex-col items-center gap-0.5 px-4 py-1 rounded-xl cursor-pointer transition-colors ${
                  active ? 'text-[#00E5A3]' : 'text-[#8B949E] hover:text-white'
                }`}
              >
                <Icon className="w-4 h-4" />
                <span className="text-[10px] font-semibold">{t.label}</span>
                {t.badge && t.badge > 0 ? (
                  <span className="absolute top-0 right-2 w-4 h-4 rounded-full bg-[#FF4D6D] text-white text-[9px] font-mono-num font-bold flex items-center justify-center">
                    {t.badge}
                  </span>
                ) : null}
              </button>
            );
          })}
        </nav>

        <ExpenseDetailModal
          expense={selectedExpense}
          onClose={() => setSelectedExpense(null)}
          onTogglePaid={handleTogglePaid}
        />

        <AddExpenseModal
          isOpen={addOpen}
          onClose={() => setAddOpen(false)}
          onAdd={(exp) => setExpenses((prev) => [...prev, exp])}
        />
      </div>
    </div>
  );
}

export default App;
