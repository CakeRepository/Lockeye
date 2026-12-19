# Lockeye

A warlock toolkit for **World of Warcraft: Forever**. A sibling of
[Deadeye](https://github.com/CakeRepository/Deadeye), the hunter toolkit.

- **DoT tracker:** your Corruption, bane, Immolate, Siphon Life and curse on your target, with the
  time left on each. Ones that are missing turn red, ones about to run out turn orange. Below it,
  the other enemies you're fighting, with a check mark on the ones that are fully dotted.
- **Nightfall alert:** a purple line above your character while your next Shadow Bolt is instant.
- **Wand bar:** when your next wand shot goes off, where to stand still for it, where a cast still
  fits before it, and what moving or casting costs you.
- **Demon abilities:** what each of your demons knows, noted whenever you summon it. At the demon
  trainer, each grimoire is marked Known, Upgrade or New for its demon, and a list of your demons
  and their ranks sits beside the trainer's window.
- **Reminders:** a line above your character while your armor spell is off, your weapon has no
  Firestone or Spellstone, or your Soulstone is ready to use again (with who to put it on). For
  leveling, you can also turn on reminders for an oil on your weapon and being Well Fed.

Type `/lockeye` (or `/leye`) for the options. `/lockeye test` shows every frame with made-up timers.

| DoT timers | Nightfall alert | Wand bar |
| --- | --- | --- |
| ![DoT timers on your target and the other enemies you fight](docs/screenshots/2-dot-timers.png) | ![The Nightfall alert above your character](docs/screenshots/1-nightfall-alert.png) | ![The wand bar](docs/screenshots/3-wand-bar.png) |

## The DoT tracker

One row per spell, top to bottom: **Corruption**, your **bane**, **Immolate**, **Siphon Life** and
your **curse**. Forever renamed Curse of Agony and Curse of Doom to Bane of Agony and Bane of Doom,
and you keep one bane and one curse on an enemy, so each of those has one row that shows whichever
of yours is on.

- In a fight, a row you know the spell for turns red with "Missing" when it isn't on your target.
  The curse row only shows while a curse is on; you can make it flag a missing curse too, or turn
  any row off, in the options.
- A row turns orange when it has less than 3 seconds left (you can change that). You can pick a
  sound for it.
- Every rank counts.

Lockeye remembers your DoTs on each enemy, so when you tab to another target and back, the timers
are still there.

**Other enemies:** with enemy nameplates on (V by default), every other enemy you're fighting gets
a line: its name and a small icon per row with its time, missing ones grayed out. A green check
mark means it's fully dotted. The ones missing the most DoTs are on top, then the ones whose DoTs
run out soonest; fully dotted ones go last. Above the list: "Other enemies: 2 of 3 fully dotted".
You can leave out the enemies you haven't dotted yet in the options.

### What the game lets the addon see

Forever follows the new addon rules: in combat, the details of an enemy's debuffs (which spell,
when it ends) are hidden from addons. Sometimes even the list of your debuffs on an enemy comes back
empty, and a debuff can get a new ID when you target its enemy again. So Lockeye:

- remembers your DoTs per enemy: a DoT you cast at your target starts its timer on that enemy,
  timed from your cast and how long that rank lasts (from the game's spell data, or what it saw
  before);
- reads your debuffs in full whenever the game allows it (out of combat, or debuffs the game
  doesn't hide), and remembers how long each rank lasted;
- uses the list of your debuffs whenever the game shows it: a DoT whose debuff leaves the list is
  gone (run out, dispelled), and a cast whose debuff never shows up was resisted;
- when your debuffs come back under new IDs, tells which is which from the order the game sorts
  them in, which it can do even while it hides the details.

Limits: when the game shows no list, Lockeye can't see a resist or a dispel, so it goes by the
timer. A DoT you cast with a mouseover macro counts for your target. `/lockeye check` says what
Lockeye can see of your target right now.

## The Nightfall alert

When the Nightfall talent puts you in a Shadow Trance, your next Shadow Bolt has no cast time. A
purple line shows above your character with the Shadow Bolt icon and "Instant Shadow Bolt", and
drains as the trance runs out. It goes away as soon as you cast it. Lockeye sees the trance from
Shadow Bolt's cast time dropping to zero, which the game keeps readable in combat, and from the
buff itself whenever the game shows it.

Drag it with `/lockeye move`. Its color, size, icon, text, pulse and a sound are under Nightfall
alert in the options, or `/lockeye nightfall <setting> <value>`.

## The wand bar

The bar fills as your wand reloads after each shot. The green stretch at the end is where you
must stand still for the next shot; moving or casting there turns it red, and the shot waits. A
blue line marks the last moment to start a cast so it ends before that stretch, for the last attack
you cast with a cast time (or a spell you pick). If it can't fit, the line moves to the start with
the least it will cost, like "+0.8". While you cast, a line shows where the cast ends.

If Shoot turns off in a fight you were wanding in, the bar says "Shoot is off".

The stand-still stretch is 0.5 seconds plus your latency. If your wand fires while you move, set
it to 0 under Wand: text and timing.

## Demon abilities at the trainer

A demon's abilities only show in its spellbook while it's summoned, so it's hard to tell at the
demon trainer which grimoires your demons still need. Lockeye notes each demon's abilities and
their ranks whenever you summon it, for each of your characters. Summon each demon once and it
knows them all from then on, including after it learns a new rank.

At a vendor that sells grimoires, each one gets a mark on its icon:

- **Known** (green): your demon has this rank or a higher one.
- **Upgrade** (gold): your demon has a lower rank.
- **New** (blue): your demon doesn't have this ability yet.
- **?** (gray): you haven't summoned that demon since installing Lockeye.

The grimoire's tooltip says the same in words, like "Upgrade: your Imp has Firebolt (Rank 3)", in
your bags too. Beside the trainer's window, a list of your demons shows every ability and its rank,
with the ones a demon lacks grayed out. Close it with its X and it stays closed until your next
visit. `/lockeye demons` shows the list anywhere. Each of the three can be turned off under Demon
abilities in the options.

## Reminders

Above your character, with the spell's or the stone's icon:

- **"No Demon Armor on you"** while your armor spell is off. It names the best armor you know
  (Demon Skin, Demon Armor or Fel Armor), and any of them counts. In combat, and all through a boss
  fight, the game hides your buffs from addons, so Lockeye goes by what it read before, when the
  armor was due to run out, and your own armor casts.
- **"No Soul Link on you"** while Soul Link is off, once you know it (the Demonology talent), with
  "Summon a demon first" when no demon is out. It shows in fights too: your demon dying or going
  away breaks the link, and the line goes away when you cast Soul Link again.
- **"No Firestone on your weapon"** while the weapon in your main hand has no Firestone or
  Spellstone (on Forever both are weapon buffs), with "None in your bags: make one" when you're
  out. It names the stones you make ("No Spellstone on your weapon", or "No Firestone or
  Spellstone on your weapon" when you make both). It starts once you know Create Firestone or
  Create Spellstone, so a warlock who can't make one yet isn't told to. It stays quiet while you
  hold a fishing pole or no weapon. On Forever a stone and an oil can be on a weapon together, so
  an oil doesn't count: Lockeye looks for the stone itself: the game lists it on your weapon as an
  imbue (an oil is a temporary enchant), and it has a line on the weapon's tooltip ("Firestone 1
  (2 hours)").
- **"No Demonic Sacrifice on you"** once you know Demonic Sacrifice, saying to sacrifice your demon
  or to summon one first. With Soul Link too, the Soul Link line goes instead, quiet while your
  demon is sacrificed.
- **"No Healthstone in your bags"** out of fights, once you know Create Healthstone, with "No Soul
  Shards to make one" when you're out of shards.
- **"Low on Soul Shards"** out of fights while you have fewer than 3 (you can change the number),
  with how many are left. It starts once a Soul Shard has been in your bags.
- **"Soulstone ready"** when your Soulstone's 30-minute cooldown is up, with who to put it on:
  yourself when you're alone, and in a group a healer who doesn't have one yet (another warlock may
  have put one on already), or you. It needs the group to have picked roles to know who heals. It
  stays away in fights. Lockeye reads the cooldown from a Soulstone in your bags, and remembers
  when you used one, between sessions too.

Spells and items are found by their IDs, so the reminders work in every language the game comes
in. `/lockeye reminders check` prints what Lockeye sees of your weapons, the buffs on them, your
stones and oils, your Soulstone's cooldown and your own buffs.

For leveling, two more are under Reminders in the options. They're off until you turn them on:

- **"No oil on your weapon"** while the weapon in your main hand has no oil on it. Any wizard oil
  or mana oil counts (the game lists an oil as a temporary enchant), and a stone doesn't. With
  "None in your bags" when you're out. It also stays quiet while you hold a fishing pole or no
  weapon.
- **"Not Well Fed"** while you don't have the Well Fed buff from buff food. Eating doesn't count
  until Well Fed shows up. It stays away in fights, since you can't eat in one.

They all stay away in towns and inns (you can turn that off), while you're dead and on flights.
Move them with `/lockeye move`; each can be turned off under Reminders in the options.

## Commands

| Command | What it does |
| --- | --- |
| `/lockeye` | Open or close the options |
| `/lockeye test` | Show every frame with made-up timers |
| `/lockeye move` | Unlock the frames to drag them; again to lock |
| `/lockeye dots on` / `off` | Turn the DoT tracker on or off |
| `/lockeye nightfall on` / `off` | Turn the Nightfall alert on or off |
| `/lockeye <setting> <value>` | Change a wand bar setting, like `/lockeye width 250` |
| `/lockeye dots <setting> <value>` | Change a DoT tracker setting, like `/lockeye dots threshold 4` |
| `/lockeye reminders armor off` | Turn off the armor reminder (also `firestone`, `soulstone`, `resting`) |
| `/lockeye reminders oil on` | Turn on the oil reminder for leveling (also `food` for Well Fed) |
| `/lockeye demons` | Show or hide what your demons know |
| `/lockeye demons marks off` | Turn off the grimoire marks (also `tooltips`, `panel`) |
| `/lockeye settings` / `dots settings` / `demons settings` | List the settings |
| `/lockeye check` | Say what Lockeye can see of your target's DoTs |
| `/lockeye log on` / `off` / `clear` | Keep a log of what Lockeye sees, saved at `/reload` (on by default) |
| `/lockeye debug` | Also print that log to chat as it happens |
| `/lockeye reset` | Reset all settings |

## Tests

The tests load the addon into a mock of the Forever client on Lua 5.1 and play out fights:

```bash
pip install lupa
python tests/run_tests.py
```

`lua5.1 tests/run.lua` also works if you have a standalone Lua 5.1.

## Releases

Push a tag such as `v0.3.0` and the [BigWigs packager](https://github.com/BigWigsMods/packager)
workflow builds the zip and creates a GitHub release. A tag with "beta" or "alpha" in it is marked
that way. It also uploads the zip to the CurseForge project (set in `Lockeye.toc` as
`## X-Curse-Project-ID`) when the repository has a CurseForge API token as the secret
`CF_API_TOKEN`. The CurseForge page's text is kept in `docs/curseforge.md`.

## License

MIT
