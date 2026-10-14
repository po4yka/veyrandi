# Setup, purchase screens, and store assets

Read this reference only when the request includes setup or first-run screens, a purchase or subscription screen, or App Store screenshots and promotional images. It does not authorize a purchase, a price, or a store submission. The owner decides those. `docs/product-decisions.md` states that product IDs, prices, and offer terms need real StoreKit configuration before the app accepts a purchase.

The ideas here adapt App Designer Pro, a commercial app design skill. No text is copied. DESIGN.md wins over each rule here.

## Setup and first run

DESIGN.md section 12 decides the setup flow: currency, the first account, and its opening balance, then the dashboard. Setup stays short and has no feature tour. What's New never shows at first launch.

- Each step does one thing and moves the person to the first real result: the dashboard with their own account.
- Teach in context, at the moment a feature is used, not in a carousel before use.
- Ask for a permission at the moment the feature needs it, with one sentence that says why and where the data stays.
- Keep each step in the taste review C7 word budget. The button names the step result.

## Purchase screen

Use this section only when the owner adds a purchase. The order and limits below are proposed defaults, not DESIGN.md rules; record the owner's answer in DESIGN.md before implementation. Order the screen from top to bottom:

1. A title that states the result for the person, in their words, in up to 8 words. Not a feature name, not "Premium".
2. Up to three benefit lines of up to 6 words each.
3. The plans. The billed amount and its period are the clearest price ("€39.99 a year"). A monthly equivalent is smaller. Calculate each saving independently and show it only when it is true.
4. Trial terms in one sentence that includes the price after the trial: "Free for 7 days, then €39.99 a year. Cancel anytime in Settings."
5. One primary button that names what happens ("Start 7 free days"). "Continue" is wrong on a button that costs money.
6. Restore, Terms of Use, and Privacy Policy links, and a visible close ("Not now").

Each rule has its own Apple source. Read the current text of each before you hand off a purchase screen; they change.

- Restore of purchases: App Review Guideline 3.1.1.
- A clear description of what a subscription gives: Guideline 3.1.2(c), which points to Schedule 2 of the Apple Developer Program License Agreement for the required price, period, and trial information.
- A link to the privacy policy: Guideline 5.1.1(i).
- The billed amount as the clearest price, and the trial terms: Apple's auto-renewable subscription guidance for developers.

Sources: [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/) and [auto-renewable subscriptions](https://developer.apple.com/app-store/subscriptions/).

Refuse these patterns:

- A countdown or a deadline that is not real, and false scarcity.
- A close control that is hidden, small, or shown late.
- An exit label that shames the person ("No thanks, I like losing money").
- A large "Free" next to a small price.
- A purchase screen before the person has seen any value.
- A wall of feature ticks under a crown.

Proof is real or absent. Before launch, a purchase screen shows no rating, review, press logo, or user count.

Each promise on the screen ("We remind you 2 days before the trial ends") is a requirement. Add it to the OpenSpec change of the feature.

In a mockup, take prices from the fixtures as exact decimal strings in EN and RU, and follow [ios-amount-display](../../ios-amount-display/SKILL.md) for their format.

Native handoff: StoreKit `SubscriptionStoreView` shows the price, period, and trial terms from the store configuration. Put the title and benefit lines in its marketing content, show the restore button, and show the terms and privacy links with the policies store button or a policy destination. It does not make the screen compliant by itself: review the full screen against the sources above. A custom screen reads `Product.displayPrice`, never a fixed price, and restores with `AppStore.sync()`. Check the current StoreKit API names in the Xcode documentation before implementation.

## App Store screenshots

The composition rules below are proposed defaults, not DESIGN.md rules. Ask the owner before you treat them as decided.


- Sizes: iPhone 6.9-inch, 1320 × 2868 px portrait (1290 × 2796 is also accepted), up to 10; iPad 13-inch, 2064 × 2752 portrait (2048 × 2732 is also accepted). Check App Store Connect help before export; the sizes change.
- The first image shows the main task and its result. Each image shows one idea.
- A caption has 5 to 8 words on up to two balanced lines. Make a caption for each language; RU text is about 30 % longer.
- The UI is the main element. Guideline 2.3.3 asks that screenshots show the app in use: capture the native app in the Simulator with the fixture data. A mockup screen is a draft for planning the series only.
- Use one solid ground from the palette for the series. Do not use a gradient, a rotated or floating device, a cursor, or a caption over the UI.
- Use synthetic fixtures only. Show no real names, accounts, or amounts.
- Keep exported images in ignored local output until the owner approves them.
- The app icon follows [ios-app-icons](../../ios-app-icons/SKILL.md). Capture an App Preview video from the native app with `xcrun simctl io <device> recordVideo`. A tool to trim and encode it to the App Store sizes is not approved; ask the owner.

## Review

Run the taste review on each screen and the [independent critique](critique.md) with rubric line 12.
