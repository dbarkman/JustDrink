# Possible Future Features

Just Drink is about one thing: adding the water you drink, as simply as possible. No ads,
no fluff, nothing in the way. Every idea here gets measured against that. An idea earns a
place in the app only if it keeps the main screen a single tap and stays out of sight for
people who don't need it.

This file holds ideas that were considered and set aside, with the thinking behind them, so
they don't have to be worked out again.

---

## Drinks that count differently (coffee, tea, caffeine)

**Status:** considered for 1.1 on 2026-11-25. Not building it. It adds a concept most
people don't need, and the app's appeal is that there's nothing to learn.

**The idea.** Some people are told by their doctor that caffeinated drinks don't count
toward their water, or that they take water away. Bariatric programs often give this rule:
10 oz of coffee takes 10 oz off the day's total. Such a person can't log coffee in Just
Drink today without it counting as water.

**The health question.** For people who drink coffee regularly, moderate amounts hydrate
about as well as water, and US and European health guidelines count caffeinated drinks
toward daily fluids. So the app must never treat coffee as negative for everyone. It also
must never say that caffeine dehydrates. Any version is an opt-in setting on one
container, with no medical claim. Apple looks closely at health claims in review.

**If it's ever built, it has to be obvious.** The risk is confusion: a total that goes down
after a tap looks like a bug. The design that came out of the discussion:

1. **Three choices, each spelled out.** A "When you tap this" section in the container
   editor. The sentence under each choice uses that container's own name and size:

   | Choice | Sentence shown |
   |---|---|
   | Adds water (default) | "Each Coffee Mug adds 10 oz to today." |
   | Doesn't count | "Logs your Coffee Mug without changing today's total." |
   | Takes water away | "Each Coffee Mug takes 10 oz off today." |

   A "Half" option was dropped: it's too abstract to explain in one line.

2. **The main screen shows it before the tap.** When a subtracting container is selected,
   the plus on the circle becomes a minus. After the tap the circle drains, "−10 oz"
   floats up in a different color, and the log row reads "Coffee Mug −10 oz". The circle
   stops at empty and never shows a negative total.

3. **Never on by default.** Nobody meets it unless they open a container and change the
   setting. For everyone else the app works exactly as before.

4. **Test the wording before shipping.** Give a few testers one task with no explanation,
   "Make your coffee take water away," and watch where they get stuck.

**Cost.** One new field on `Container`, defaulting to "Adds water", so existing data and
sync are unaffected. CloudKit accepts new fields after the Production schema deploy. The
work also touches the totals, the circle, the drink log and the day history, so negative
entries are handled everywhere. About a day of work, including tests.

**Marketing.** At most a line in the App Store description. Never a headline, never a
medical claim.
