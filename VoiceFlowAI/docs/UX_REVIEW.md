# VoiceFlow UX review (0.9.0)

Reviewed 2026-12-06 against the ux-design skill (skills-library, v1.3.0): named laws, feedback timing, states, destructive actions and the N1 to N12 navigation decision. Screens read in code and in widget tests; not yet checked on a real phone or PC screen.

Format: severity, screen, rule, evidence, fix. "Fixed" means changed in 0.9.0 and covered by a widget test.

## Blocking

1. **Desktop rail, Dictionary** (N: no dead destinations). The rail listed Dictionary, which opened a "Not built yet" page. Fix: a real Dictionary page (your words and word fixes, add, remove with undo, empty state that points to the voice setup). **Fixed.**
2. **Whole app, first run** (trust, legal). No terms, privacy notice or disclaimers anywhere, and no agreement before use. Fix: a one-time "Before you start" screen with four plain points, links to the three documents and an agreement box; links again in Settings > About and Privacy. **Fixed** (drafts, see docs/legal).

## Major

3. **Word fixes** (Tesler's law: absorb complexity; nothing hidden the person cannot change). Corrections and dictionary words existed in settings but no screen showed them, so a wrong fix could never be removed. Fix: the Dictionary page. **Fixed.**
4. **Settings, privacy text** (plain, true language). It said audio is "never saved"; with the voice setup, recordings are kept until deleted. Fix: reworded, and the setup screen says where recordings live and how to delete them. **Fixed.**
5. **Packs, Remove** (destructive actions need confirm or undo). Removing an imported pack deleted its file at once with no way back. Fix: a confirm dialog that says the file is deleted. **Fixed.**
6. **Onboarding, last step** (Hick's law, one job per screen). "You're set" and "Skip" did exactly the same thing. Fix: one finish button; the second choice is now the optional "Tune to my voice". **Fixed.**
7. **Accuracy for accented speech** (Peak-End: the result the person cares about most). Nothing let the person check or improve recognition. Fix: optional 2 to 3 minute voice setup with a score, ticked word fixes, and an offer of the more accurate model that switches only if it measures better. **Fixed.**

## Minor

8. **All buttons** (44 px targets). Material text buttons are 40 px tall on desktop. Fix: theme sets a 44 px minimum height for filled, outlined and text buttons. **Fixed.**
9. **Phone bottom bar** (N4: 3 to 5 slots; More reachable in 2 taps or fewer). Six pages, five slots. Dictionary is reached from Settings > Voice and accuracy in two taps; the bar keeps Home, Style, Packs, History, Settings. **Fixed** (test checks the two taps).
10. **Settings length** (Miller's law, chunks of 3 to 5). Settings now has seven cards. They are grouped by job, but a long scroll on a phone. Suggested next: collapse Backup and About into one "App" card. Not changed.
11. **Model download feedback** (progress after 400 ms). Onboarding and Settings show percent while downloading and a moving bar while unpacking. The unpacking step of the bigger model can take over a minute on a phone with no percent. Suggested next: an elapsed-time line. Not changed.
12. **Voice setup, feedback** (Doherty threshold, 100 ms). The Record button turns into a red Stop the moment it is tapped, before the microphone is ready; checking shows a moving bar and then what was heard. Checked in a widget test.

## Laws that drove the main decisions

- Hick's law: the voice setup has one job per step (agree, read, review) and at most three actions on each.
- Paradox of choice: the result screen pre-ticks only the safe fixes and leaves risky ones (everyday words like "cloud") unticked with a reason.
- Tesler's law: the person never picks a model by file name; it is "Standard" or "More accurate", and the setup measures which is better for their voice.
