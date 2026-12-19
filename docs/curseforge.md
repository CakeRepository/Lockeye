# CurseForge project page

Created on CurseForge as project **1820221**:
https://www.curseforge.com/wow/addons/lockeye-warlock-dot-timers-nightfall-alert-wand
(visible once a moderator approves the first file; v0.3.0 was uploaded by hand on 2026-11-20). The text below is what was entered, kept here so the
page can be edited later. Settings: comments off, third-party distribution allowed (as Deadeye), source linked to GitHub.

**Name:** Lockeye - Warlock DoT Timers, Nightfall Alert & Wand Bar (Forever)

CurseForge search matches words in project titles, so the title carries the words players search
for: warlock, DoT, timers, Nightfall, wand, forever.

**Summary:**
Timers for your Corruption, bane, Immolate, Siphon Life and curse on your target and every enemy you fight, a Nightfall alert for instant Shadow Bolts, and a wand Shoot bar, for WoW: Forever warlocks.

**Logo:** `docs/logo.png`

**Screenshots** (Media tab), in `docs/screenshots/`, with captions:
1. `1-nightfall-alert.png`: The Nightfall alert: your next Shadow Bolt is instant, with the seconds left
2. `2-dot-timers.png`: DoT timers on your target, and every other enemy you're fighting below
3. `3-wand-bar.png`: The wand bar: where to stand still for the next shot, and what a cast would cost

**Category:** Warlock, with Buffs & Debuffs and Combat as additional categories

**License:** MIT License

**Source:** https://github.com/CakeRepository/Lockeye

**Game version for the file:** WoW: Forever 1.60.1 &nbsp;·&nbsp; **Release type:** Release

---

**Description:**

# Lockeye

A warlock toolkit built for **World of Warcraft: Forever**. A sibling of Deadeye, the hunter
toolkit.

## DoT timers

One row per DoT on your target: **Corruption**, your **bane** (Agony, Doom or Havoc),
**Immolate**, **Siphon Life** and your **curse**, each with the time left.

- In a fight, a DoT that isn't on your target turns red: **Missing**.
- A DoT about to run out turns orange (under 3 seconds; you can change that), with an optional
  sound.
- Every rank counts. Forever's Bane of Agony and Bane of Doom are in, and each of your banes and
  curses shares one row, as you keep one of each on an enemy.
- Tab to another target and back: your DoTs on each enemy are remembered.

## Every enemy you fight

Below your target's rows, a line for each other enemy you're fighting (from enemy nameplates):
its name and a small icon per DoT with its time, missing ones grayed out. A **green check mark**
means it's fully dotted. The enemies missing the most DoTs are on top. Above the list: "Other
enemies: 2 of 3 fully dotted".

## Nightfall alert

When Nightfall puts you in a Shadow Trance, a purple line shows above your character with the
Shadow Bolt icon and "Instant Shadow Bolt", draining as the trance runs out. It goes away as
soon as you cast it.

## Wand bar

When your next wand shot goes off, where to stand still for it, where a cast still fits before
it, and what moving or casting costs you. It says so when Shoot is off in a fight.

## What your demons know, at the demon trainer

A demon's abilities only show while it's summoned. Lockeye notes them, with their ranks, each time
you summon one. At the demon trainer, every grimoire is marked **Known**, **Upgrade** or **New**
for its demon, and a list of your demons and their ranks opens beside the trainer's window.
Grimoire tooltips say what your demon has. **/lockeye demons** shows the list anywhere.

## Armor, Firestone and Soulstone reminders

A line above your character while your armor spell is off ("No Demon Armor on you"), one while Soul
Link is off once you know it ("Summon a demon first" when no demon is out), and one while
your weapon has no Firestone or Spellstone ("No Firestone on your weapon", with a note when you
have none left to put on). An oil on your weapon doesn't count as a stone, and there's nothing
about a stone while you hold a fishing pole. When your Soulstone's cooldown is up, "Soulstone
ready" says who to put it on: you, or a healer in your group who doesn't have one yet. "No Demonic Sacrifice on
you" is for builds that sacrifice their demon. "No Healthstone in your bags" and "Low on Soul
Shards" show out of fights. They stay
away in towns and inns, while you're dead and on flights, and work in every language.
**/lockeye reminders** changes them.

For leveling, two more you can turn on under Reminders in the options (they're off at first):
"No oil on your weapon" while your weapon has no wizard oil or mana oil, and "Not Well Fed" while
you don't have a food buff (not shown in fights, since you can't eat then).

## Built for Forever's addon rules

In combat, Forever hides the details of enemy debuffs from addons. Lockeye times each DoT from
your own cast and how long that rank lasts (from the game's spell data, or what it read from the
debuff before), remembers it per enemy, and reads your debuffs in full whenever the game allows. Your own buffs
are hidden too, in combat and all through a boss fight, so the reminders go by what Lockeye read
before.

## Options

Type **/lockeye** for the options window, with a live preview. Every frame can be moved
(**/lockeye move**, or Blizzard's Edit Mode), resized and recolored. **/lockeye test** shows them
all with made-up timers, and **/lockeye help** lists every command.
