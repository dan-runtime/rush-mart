# Payday Rush

A gamified, coworker-proof budget & debt tracker for iOS and Android.

## Core Concept
Instead of plain debt reminders on your lock screen, **Payday Rush** disguises your debt payoff and daily budget as a sleek heist/bounty-rush mobile game:
- **Debts** → Targets / Vaults (balance = HP, APR = Heat Level, minimum due = Security Timer)
- **Payments** → Strikes (extra payments above the minimum trigger **CRIT HITS**)
- **Payoff Strategies** → **Quick Clear** (Snowball) & **Heat Sweep** (Avalanche)
- **Daily/Weekly Budget** → Crew Energy Bar
- **Stealth Mask Toggle** → Switch between `🎭 Game Mode` (safe in public) and `💵 Ledger Mode` (real `$` & account names in private)

## Stealth Notifications (Coworker-Proof)
- **Due Date:** `🚨 [Payday Rush] Vault #2 security resets in 12h! Drop 85 Credits to disarm.`
- **Payday:** `💰 [Payday Rush] The Drop is live! Launch your Rush and hit your primary target.`
- **Budget Low:** `⚡ [Payday Rush] Crew Energy at 15% — conserve fuel until Sunday.`
- **Debt Paid Off:** `🏆 [Payday Rush] TARGET CLEARED! Obsidian Vault cracked (+1,500 XP).`

## Visual Direction (Dark-Mode Heist Arcade)
- Background: `#0D1117` (deep charcoal)
- Credits / Loot: `#00E5A3` (neon mint)
- XP / Crit Hits: `#FFB800` (electric gold)
- High-Heat / Timers: `#FF4D6D` (crimson)

## Planned Screens (UI/UX First)
1. **HQ / Rush Dashboard** — Crew Level, Streak Multiplier, Daily Energy Bar, Mask Toggle, Primary Target Hero Card, and Target Queue.
2. **Missions / Timers** — Timed Security Locks for recurring bills and minimum payments.
3. **The Strike Modal** — Fast 2-tap logging for debt payments (with damage/crit feedback) and daily expenses.
4. **Extraction Map** — Debt-free timeline with live Quick Clear vs. Heat Sweep comparison.
5. **Trophy Vault** — Cracked Vault cards for paid-off debts and total Heat (interest) avoided.

## Next Steps
- Build and preview the interactive UI/UX prototype first before wiring up full iOS/Android persistence and local notifications (React Native / Expo).
