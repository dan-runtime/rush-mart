import { StealthMode, StrategyMode, VaultTarget } from '../types';

export function formatCurrency(amount: number, mode: StealthMode): string {
  const rounded = Math.round(amount);
  if (mode === 'game') {
    return `${rounded.toLocaleString()} CR`;
  }
  return `$${rounded.toLocaleString()}`;
}

export function getHeatLevel(apr: number): { label: string; level: number; color: string } {
  if (apr >= 22) {
    return { label: 'HEAT LV.3', level: 3, color: '#FF4D6D' };
  }
  if (apr >= 12) {
    return { label: 'HEAT LV.2', level: 2, color: '#FFB800' };
  }
  return { label: 'HEAT LV.1', level: 1, color: '#38BDF8' };
}

export function sortTargetsByStrategy(
  targets: VaultTarget[],
  strategy: StrategyMode
): VaultTarget[] {
  const copy = [...targets];
  if (strategy === 'quick-clear') {
    // Snowball: lowest current HP first
    return copy.sort((a, b) => a.currentHp - b.currentHp);
  }
  // Heat Sweep (Avalanche): highest APR first
  return copy.sort((a, b) => b.apr - a.apr);
}

export interface ExtractionMilestone {
  vaultId: string;
  codename: string;
  realName: string;
  monthIndex: number;
  monthLabel: string;
  accentColor: string;
}

export interface PayoffSimulation {
  months: number;
  extractionDateLabel: string;
  totalInterestPaid: number;
  interestSavedVsMinOnly: number;
  milestones: ExtractionMilestone[];
}

function addMonthsLabel(monthsToAdd: number): string {
  const base = new Date(2026, 10, 18); // Nov 2026
  const target = new Date(base.getFullYear(), base.getMonth() + monthsToAdd, 1);
  return target.toLocaleDateString('en-US', { month: 'short', year: 'numeric' });
}

function runRawSimulation(
  targets: VaultTarget[],
  strategy: StrategyMode,
  monthlyExtraBudget: number
): { months: number; totalInterest: number; milestones: ExtractionMilestone[] } {
  if (targets.length === 0) {
    return { months: 0, totalInterest: 0, milestones: [] };
  }

  // Clone balances
  const items = targets.map((t) => ({
    ...t,
    bal: t.currentHp,
    cleared: false,
  }));

  const milestones: ExtractionMilestone[] = [];
  let totalInterest = 0;
  let month = 0;
  const MAX_MONTHS = 120;

  while (items.some((i) => i.bal > 0.01) && month < MAX_MONTHS) {
    month += 1;

    // 1. Accrue monthly interest (Heat)
    for (const item of items) {
      if (item.bal > 0.01) {
        const interest = item.bal * (item.apr / 100 / 12);
        item.bal += interest;
        totalInterest += interest;
      }
    }

    // 2. Pay minimums on all active items, pooling freed minimums from cleared items
    let availableExtra = monthlyExtraBudget;
    for (const item of items) {
      if (item.bal <= 0.01) {
        availableExtra += item.minDue; // Snowball/Avalanche rollover
        continue;
      }
      const pay = Math.min(item.bal, item.minDue);
      item.bal -= pay;
      if (pay < item.minDue) {
        availableExtra += item.minDue - pay;
      }
    }

    // 3. Sort active items by strategy and apply availableExtra
    const activeOrder = items
      .filter((i) => i.bal > 0.01)
      .sort((a, b) =>
        strategy === 'quick-clear' ? a.bal - b.bal : b.apr - a.apr
      );

    for (const item of activeOrder) {
      if (availableExtra <= 0.01) break;
      const strike = Math.min(item.bal, availableExtra);
      item.bal -= strike;
      availableExtra -= strike;
    }

    // 4. Record newly cleared vaults
    for (const item of items) {
      if (!item.cleared && item.bal <= 0.01) {
        item.cleared = true;
        item.bal = 0;
        milestones.push({
          vaultId: item.id,
          codename: item.codename,
          realName: item.realName,
          monthIndex: month,
          monthLabel: addMonthsLabel(month),
          accentColor: item.accentColor,
        });
      }
    }
  }

  return { months: month, totalInterest, milestones };
}

export function simulatePayoff(
  targets: VaultTarget[],
  strategy: StrategyMode,
  monthlyExtraBudget: number
): PayoffSimulation {
  const active = runRawSimulation(targets, strategy, monthlyExtraBudget);
  const minOnly = runRawSimulation(targets, strategy, 0);

  return {
    months: active.months,
    extractionDateLabel: active.months === 0 ? 'Cleared!' : addMonthsLabel(active.months),
    totalInterestPaid: Math.round(active.totalInterest),
    interestSavedVsMinOnly: Math.max(0, Math.round(minOnly.totalInterest - active.totalInterest)),
    milestones: active.milestones,
  };
}
