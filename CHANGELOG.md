# Lockeye changelog

## v0.9.0

- **"No Demonic Sacrifice on you".** For builds that sacrifice their demon: once you know Demonic
  Sacrifice, a line while none of its buffs is on you, saying "Sacrifice your demon" or "Summon a
  demon, then sacrifice it". It shows in fights too, going by when the buff runs out. If you know
  Soul Link as well, the Soul Link line is the one you get, and it stays quiet while your demon is
  sacrificed. `/lockeye reminders sacrifice off` turns it off.
- **"No Healthstone in your bags".** Once you know Create Healthstone, a line out of fights while
  you have no Healthstone, with "No Soul Shards to make one" when you're out of shards.
- **"Low on Soul Shards".** A line out of fights while you have fewer than 3 Soul Shards, with how
  many are left. You can change the number under Reminders in the options
  (`/lockeye reminders shardsmin 5`). It starts once a Soul Shard has been in your bags.
- Both are on at first; `/lockeye reminders healthstone off` and `/lockeye reminders shards off`
  turn them off. `/lockeye reminders check` also says what Lockeye sees of them.

## v0.8.0

- **"No Soul Link on you".** For warlocks with the Soul Link talent: a line while Soul Link is off,
  with "Summon a demon first" when no demon is out. It shows in fights too, since your demon
  dying or going away breaks the link, and goes away when you cast Soul Link again. On once you
  know Soul Link; `/lockeye reminders soullink off` turns it off.
- `/lockeye reminders check` also says whether you know Soul Link, whether your demon is out, and
  what the Soul Link line sees.

## v0.7.1

- **No more "No Demon Armor on you" in boss fights while your armor is on.** Through a boss fight
  the game hides your buffs from addons, even at moments you aren't in combat (such as the pull),
  and Lockeye took a hidden armor for a missing one until the boss died. Now it goes by what it
  read before the boss fight, the same as in any other fight. The same goes for Well Fed, and the
  Soulstone line waits until the boss is dead.

## v0.7.0

- **The reminders work in every language.** In German (and every language but English) the
  Firestone reminder never showed: Lockeye looked for Create Firestone and your Firestones by their
  English names. Spells and items are now found by their IDs, which are the same in every
  language. The same goes for oils and Well Fed.
- **Spellstone.** On Forever the Spellstone is a weapon buff like the Firestone. The weapon line
  counts either one, names the stones you make ("No Spellstone on your weapon", "No Firestone or
  Spellstone on your weapon"), and starts once you know Create Firestone or Create Spellstone.
- **"Soulstone ready".** A line when your Soulstone's 30-minute cooldown is up, out of fights, with
  who to put it on: yourself when you're alone; in a group, a healer who doesn't have one yet
  (another warlock may have put one on), else you. On at first; `/lockeye reminders soulstone off`
  turns it off.
- `/lockeye reminders check` also says your game's language, your Spellstones and your Soulstone's
  cooldown.

## v0.6.0

- **Reminders for leveling, off until you turn them on.** Under Reminders in the options, or
  `/lockeye reminders oil on` and `/lockeye reminders food on`:
  - "No oil on your weapon" while the weapon in your main hand has no wizard oil or mana oil, with
    "None in your bags" when you're out. A Firestone doesn't count as an oil.
  - "Not Well Fed" while you don't have a food buff. It stays away in fights, since you can't eat
    in one.
- `/lockeye reminders check` also says what Lockeye sees of your oils and Well Fed, and which
  reminders are turned off.
- `/lockeye test` and `/lockeye move` show only the reminders you have turned on.

## v0.5.1

- **The Firestone reminder no longer shows while a Firestone is on your weapon.** Lockeye now finds
  the Firestone where the game lists it, as an imbue on your weapon (an oil is a different kind of
  weapon buff), and on the weapon's tooltip, which writes "hours" in a way v0.5.0 didn't read. It
  works in combat too.
- `/lockeye reminders check` says when the reminders are quiet and why (in a town or inn, dead or
  flying, turned off, or in combat).

## v0.5.0

- **Armor and Firestone reminders.** A line above your character while your armor spell is off
  ("No Demon Armor on you"), and one while the weapon in your main hand has no Firestone ("No
  Firestone on your weapon", with a note when there are none left in your bags). An oil on your
  weapon doesn't count as a Firestone. Nothing about a Firestone while you hold a fishing pole, or
  before you know Create Firestone. Both stay away in towns and inns, while dead and on flights.
  Options under Reminders, or `/lockeye reminders`; `/lockeye reminders check` says what Lockeye
  sees of your weapons.

## v0.4.0

- **What your demons know, at the demon trainer.** Lockeye notes each demon's abilities and ranks
  whenever you summon it (per character). At a vendor that sells grimoires, each one is marked
  **Known**, **Upgrade** or **New** for its demon, or **?** for a demon you haven't summoned yet.
  A list of your demons and their ranks opens beside the trainer's window, and grimoire tooltips
  say what your demon has. `/lockeye demons` shows the list anywhere.
- The game can show a demon's spells a moment after it's summoned or learns a rank, so Lockeye
  looks again after 1 and 3 seconds. Before, it could keep an old rank (such as Sacrifice's) until
  you summoned that demon again.

## v0.3.0

- **Nightfall alert.** When Nightfall puts you in a Shadow Trance, a purple line with the Shadow
  Bolt icon shows above your character, draining as the trance runs out, with "Instant Shadow
  Bolt" and the seconds left. It goes away when you cast it. You can move it (`/lockeye move`),
  change its color and size, turn off the pulse, or pick a sound under Nightfall alert in the
  options.
- **The other-enemies list no longer flickers.** An enemy you've fought stays listed for the rest
  of the fight, even when the game's threat answer for it blinks, and a nameplate that comes back
  is picked up at once.
- The wand bar no longer takes tradeskill casts (Bolt of Woolen Cloth...) as the cast to fit
  between shots.

## v0.2.1

- **A log for finding problems.** Lockeye keeps a short log of what the game shows it about your
  target and what the tracker shows, saved with its settings when you `/reload` or log out.
  `/lockeye log off` turns it off.
- Lua errors in Lockeye no longer stop its frames; they go in the log, and chat says so once.
- When the game hides an enemy's ID in combat, your target is tied to its nameplate instead, so
  its DoTs are still kept when you tab away and back (with nameplates on).

## v0.2.0

- **Tab back and your DoTs are still there.** Lockeye now remembers your DoTs on each enemy. Before,
  switching targets and back could show your DoTs as missing, or as "?".
- **Other enemies list:** every enemy you're fighting, not just the ones with your DoTs. A check mark
  shows the fully dotted ones; the ones missing the most DoTs are on top. Above the list: how many
  are fully dotted.
- A cast that gets resisted turns its row back to "Missing" once the game shows your other debuffs.
- New command: `/lockeye check` says what Lockeye can see of your target.

## v0.1.0

The first version.

- **DoT tracker:** Corruption, your bane (Agony, Doom or Havoc), Immolate, Siphon Life and your
  curse on your target, with the time left. Missing ones turn red in a fight, ones about to run
  out turn orange, with an optional sound. Every rank counts.
- **Other enemies:** the enemies with your DoTs on their nameplates, a line each, the one whose DoT
  runs out first on top.
- **Wand bar:** when your next wand shot goes off, where to stand still for it, where a cast still
  fits before it, and what a cast costs. Says so when Shoot is off in a fight.
- Options window (`/lockeye`), settings from chat, `/lockeye test`, frames you can drag
  (`/lockeye move` or Edit Mode).
