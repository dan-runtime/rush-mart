export type StealthMode = 'game' | 'ledger';
export type StrategyMode = 'quick-clear' | 'heat-sweep';
export type TabId = 'hq' | 'missions' | 'map' | 'vault';

export interface VaultTarget {
  id: string;
  codename: string;
  realName: string;
  category: 'card' | 'loan' | 'bnpl';
  maxHp: number; // Original balance
  currentHp: number; // Current balance
  apr: number; // Annual percentage rate (Heat)
  minDue: number; // Minimum monthly payment
  dueInHours: number; // Security timer countdown
  accentColor: string;
}

export interface SecurityMission {
  id: string;
  codename: string;
  realName: string;
  amount: number;
  dueInHours: number;
  xpReward: number;
  disarmed: boolean;
  linkedVaultId?: string;
}

export interface TrophyVaultItem {
  id: string;
  codename: string;
  realName: string;
  originalHp: number;
  clearedDate: string;
  heatAvoided: number; // Interest saved
  xpEarned: number;
}

export interface ActivityLogItem {
  id: string;
  type: 'strike' | 'crit' | 'energy' | 'crack' | 'disarm';
  gameText: string;
  ledgerText: string;
  amount: number;
  xp: number;
  timestamp: string;
}

export interface StealthNotification {
  id: string;
  tag: 'due' | 'payday' | 'energy' | 'cleared';
  title: string;
  body: string;
  timeAgo: string;
}

export interface FloatingDamage {
  id: string;
  amount: number;
  isCrit: boolean;
  isCrack?: boolean;
}
