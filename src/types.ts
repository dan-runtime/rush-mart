export type ContractCategory = 'base' | 'weapon' | 'gadget';
export type TabId = 'armory' | 'radar' | 'alerts';

export interface GearContract {
  id: string;
  gameName: string;
  subtitle: string;
  category: ContractCategory;
  goldCost: number;
  dueDateLabel: string; // e.g. "Dec 7"
  dueDay: number; // Day of month (1-31)
  daysLeft: number; // Days from current date (Dec 5)
  cleared: boolean;
  accentColor: string;
  weaponPower: number; // Bonus DPS in the 2D canvas game
  earlyScrollDays?: number; // e.g. 5 days before due date for Lease Scroll
  privateHint: string; // Hidden behind press-and-hold "Decode" only
}

export interface StealthAlert {
  id: string;
  title: string;
  body: string;
  timeAgo: string;
  tag: 'urgent' | 'double' | 'scroll' | 'weapon' | 'cleared';
}

export interface ArenaOverdriveEvent {
  id: number;
  label: string;
  color: string;
}
