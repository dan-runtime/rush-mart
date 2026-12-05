export type StoreTabId = 'store' | 'upgrades' | 'clipboard';
export type ExpenseCategory = 'utility' | 'lease' | 'supplier' | 'loan';

export interface StoreExpense {
  id: string;
  title: string;
  subtitle: string;
  category: ExpenseCategory;
  amount: number;
  dueDateLabel: string;
  dueDay: number;
  daysLeft: number;
  paid: boolean;
  accentColor: string;
  earlyNoticeDay?: number;
  privateHint: string;
}

export interface StoreUpgrade {
  id: string;
  name: string;
  description: string;
  baseCost: number;
  level: number;
  maxLevel: number;
  icon: 'scanner' | 'steamer' | 'slurpee' | 'cashier' | 'restocker' | 'neon';
}

export interface StealthAlert {
  id: string;
  body: string;
  timeAgo: string;
}
