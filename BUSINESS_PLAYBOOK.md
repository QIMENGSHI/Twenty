# Twenty → Product: An 8-Week Playbook

**Your inputs:** side income is the goal, 15+ hours/week available, no existing audience.

**Realistic target:** a paid Mac app doing $200–800/month within 6 months. Not a company. If it
does better than that, great, but plan for this number so you don't quit at month three feeling
like you failed.

**Total cash outlay before first revenue:** ~$110–160 (Apple $99/yr + domain ~$12/yr + optional
license server). Everything else on this list is free or free-tier.

---

## The one strategic decision you have to make first

Read this before doing anything else, because it determines everything downstream.

Your app is **manual**: the user picks a session length and presses Start. Your two biggest
competitors are **automatic**: Stretchly and LookAway run in the background, watch screen activity,
and fire breaks without being asked. LookAway's whole pitch is that it auto-pauses during meetings,
screen recordings, and games.

This means a user comparing yours to a free app sees: *"theirs works by itself, this one I have to
remember to start."* That is a losing comparison, and no amount of marketing fixes it.

You have two honest ways out:

**Option A — Go automatic.** Add idle detection and background mode so the app just works. This
puts you at parity, but then you're a worse-funded clone of a free app. Weak position. Don't pick
this alone.

**Option B — Make "manual" the point.** Lean into the fact that Twenty is session-based: it's a
*work-session tracker that happens to protect your eyes*. Your Work/Relax modes and per-mode daily
totals already point this way — you've accidentally built something closer to a Pomodoro timer with
eye care built in than to a passive break reminder. Nobody owns "focus session + eye health + daily
time log" in one small menu bar app. That's a defensible corner.

**Recommendation: Option B as your identity, plus one piece of A** (auto-pause when the Mac is idle,
so your daily totals aren't lies). Sell the daily total and the session flow. Position against
"another timer that nags you," not against Stretchly.

Everything below assumes you take this path. If you disagree, that's fine — but decide now, in
writing, and don't re-litigate it in week five.

---

## Phase 0 — Fix what will silently cost you customers (Week 1, ~6 hours)

These are cheap and high-leverage. Do them before anyone sees the app.

### 0.1 Lower the deployment target — do this first

You're currently at `MACOSX_DEPLOYMENT_TARGET = 15.0`. macOS 15 shipped in late 2024. Every Mac
still on 13 or 14 — a large chunk of the installed base, especially the older hardware owned by
exactly the people who worry about eye strain — literally cannot install your app.

- Change the target to **14.0**. Your code uses `MenuBarExtra` (13+), `SMAppService` (13+), and
  `@Observable` (14+). 14.0 should require **zero code changes**.
- Build and run. If it compiles, you just widened your market for free.
- Going to 13.0 additionally requires replacing `@Observable` with `ObservableObject`/`@Published`
  throughout `Prefs`, `SessionEngine`, and the views. Worth ~3 hours later, not now.

### 0.2 Rename the app

"Twenty" is unsearchable, generic, shares a name with a well-known CRM (twenty.com), and is almost
certainly taken on the Mac App Store.

Requirements for the new name: one or two words, spellable after hearing it once, `.com` or `.app`
domain available, no existing Mac App Store result, no live trademark in software.

- Brainstorm 15 candidates. Check domains at any registrar and search the Mac App Store for each.
- Check [tmsearch.uspto.gov](https://tmsearch.uspto.gov) for the top 3 (free, 10 minutes).
- Buy the domain immediately once you pick — ~$12/yr.
- Rename in Xcode: target name, `PRODUCT_NAME`, `PRODUCT_BUNDLE_IDENTIFIER`. Pick the bundle ID
  now and never change it — changing it later orphans every existing user's preferences and
  license.

### 0.3 Strip the debug path

`TwentyApp.swift` ships a `--autotest` launch argument that flips `Prefs.testMode` and prints
internal state to stdout. Ship-blocking on principle, and App Store review can flag debug scaffolding.

```swift
#if DEBUG
startAutotestIfRequested()
#endif
```

Same treatment for the Settings → Testing → Test mode toggle, or keep it but move it behind a
hidden modifier-click. Users seeing "Test mode" in a paid app read it as unfinished.

### 0.4 Add idle detection

Without it your "daily total" counts time when you walked away, which makes the number worthless —
and the daily total is the feature you're going to sell. Use `CGEventSource.secondsSinceLastEventType(.hidSystemState, eventType: .anyInputEventType)`; if it exceeds ~2 minutes,
auto-pause the same way `systemWillSleep()` already does. You have the pause/resume plumbing
already; this is maybe 30 lines.

### 0.5 Write down what v1.0 is, and stop

Open a file, list the features that ship in 1.0, and close it. Everything else goes in a
`LATER.md`. The single most common way this project dies is you spending eight weeks adding
features nobody asked for instead of finding out whether anyone wants it.

---

## Phase 1 — Validate before you spend money (Week 2, ~8 hours)

**Goal: 100 downloads and 10 pieces of real feedback, for $0.**

Do not buy the Apple Developer account yet. Do not build licensing. Find out if strangers care.

### 1.1 Ship a free build to GitHub

- Make the repo public. Add a real README with a screenshot and a GIF of the overlay firing.
- `xcodebuild -project <Name>.xcodeproj -scheme <Name> -configuration Release ...`, zip the `.app`,
  attach it to a GitHub Release tagged `v0.9.0`.
- Without a paid account you can't notarize, so users get a Gatekeeper warning. Put explicit
  instructions in the README: *right-click the app → Open → Open*. Expect to lose maybe half your
  would-be testers to this. That's the price of validating for free, and it's worth paying once.

### 1.2 Make a landing page

One page, static, free hosting (GitHub Pages, Vercel, Cloudflare Pages). Point your new domain at
it.

Above the fold: app name, one-sentence positioning, a screenshot, a download button. Below: 3
feature blurbs with images, a short FAQ, and an email field ("get notified when 1.0 ships"). Use
Buttondown or ConvertKit's free tier for the email list. **The email list is the most valuable
thing you build this week** — it's the audience you don't currently have, and you'll launch to it
in Phase 4.

### 1.3 Post it in three places

Post as a person sharing a thing they made, not as a company doing a launch. Never link-drop; write
a real post and answer every comment.

- **r/macapps** — read the sidebar rules first, they enforce them. Free app, open source, honest
  post. This subreddit is the single best signal you'll get.
- **r/SideProject** or **r/swift** — secondary.
- **Show HN** — "Show HN: <Name> – a menu bar timer that reminds you to rest your eyes." Post
  Tue–Thu, ~9am ET. Plain, technical, no adjectives. HN punishes marketing language hard.

Save Product Hunt for the real launch. You get one good shot there.

### 1.4 Read the scoreboard honestly

After 7 days:

| Signal | Meaning |
|---|---|
| <30 downloads, no comments | The positioning is wrong, or nobody wants this. Rethink before spending $99. |
| 100–300 downloads, some feedback | Normal. Proceed. |
| 500+ downloads, people asking for features | Strong. Move faster. |

Whatever happens, **write down every complaint and feature request verbatim.** That list is your
Phase 2 roadmap and it's worth more than any advice in this document.

---

## Phase 2 — Build the paid version (Weeks 3–4, ~30 hours)

Now you spend the $99.

### 2.1 Apple Developer Program

- Enrol at [developer.apple.com/programs](https://developer.apple.com/programs) — **$99/year**.
  Individual enrolment (your own name) is fine; you don't need a company or a D-U-N-S number.
- Approval takes 24–48 hours, occasionally longer. Start it Monday.
- In Xcode: Settings → Accounts → add your Apple ID → Manage Certificates → create a
  **Developer ID Application** certificate (for direct distribution) and an **Apple Distribution**
  certificate (if you also do the App Store).
- **Back up your certificates and private keys right now** (Keychain Access → export .p12, store
  somewhere safe). Losing these is a genuinely painful recovery.

### 2.2 Decide: App Store, direct, or both

| | Mac App Store | Direct download |
|---|---|---|
| Commission | 15% under $1M/yr | 0% (payment processor takes ~5%) |
| Discovery | Real — people search the store | None. All on you. |
| Trust | High, one-click install | Lower, needs notarization + good design |
| Customer emails | You get nothing | You own the list |
| Trials | Awkward (needs IAP) | Easy (time-limited, no store rules) |
| Sandbox | Required | Not required |
| Review | Days, and they can reject you | None |
| Refunds/tax/VAT | Apple handles it | Your MoR handles it |

**Recommendation: ship both, direct first.** Direct in Phase 3, App Store submitted in parallel and
whenever it clears review. The App Store gives you passive discovery you cannot otherwise buy; direct
gives you margin, email addresses, and a free trial. Your app has no sandbox-hostile behaviour, so
supporting both is cheap.

### 2.3 Pricing

The market: Fresh Eyes $3.99, Viraam $14.99 one-time, Stretchly free, LookAway free with Pro.

- **Price: $12 one-time.** Not $4.99 — at that price you need 4x the volume for the same money and
  you attract the most demanding, least satisfiable customers. Not $29 — the category won't bear it.
- **One-time, not subscription.** People will not subscribe to a timer, and trying will get you
  publicly roasted on r/macapps. If you later want recurring revenue, do "one year of updates
  included, updates after that are a paid upgrade" — the Sketch model.
- **14-day free trial, full features, no account, no email required.** Friction kills conversion in
  a $12 utility.
- Launch discount: $8 for the first two weeks. Creates urgency and rewards early adopters.

### 2.4 Licensing

Don't build a license server. Options in order of sanity:

1. **Your payment provider's built-in licensing** (Lemon Squeezy and Paddle both issue and validate
   license keys via API). Simplest, no infrastructure.
2. **Offline signed licenses** — generate an Ed25519 keypair, sign `{email, purchaseDate}` at
   purchase time, embed the public key in the app, validate locally. Works offline, no server, can't
   be revoked. Good enough at $12.

Accept that your app will be cracked. It doesn't matter at this price. Do not spend a week on
anti-piracy; spend it on marketing. A trivially bypassable check is correct here — it stops casual
non-payment, which is all you need.

### 2.5 Payments

You need a **merchant of record** — they become the legal seller and handle international VAT/sales
tax, which is otherwise a compliance nightmare you cannot manage as an individual.

- **Lemon Squeezy** — ~5% + 50¢, +1.5% international, built for software, native license key
  support. Best fit for you.
- **Paddle** — similar headline rate but adds currency conversion fees; more enterprise-oriented.
- **Gumroad** — 10%+, aimed at creators. Too expensive.
- **Stripe alone** — cheapest (2.9% + 30¢) but *you* are then liable for VAT registration in every
  jurisdiction you sell into. Do not do this.

**Pick Lemon Squeezy**, with one caveat worth knowing before you commit: Stripe acquired Lemon
Squeezy in 2024, and as of 2026 Stripe is also running its own merchant-of-record product
(**Stripe Managed Payments**). Both currently coexist and Lemon Squeezy still works fine, but
Stripe is clearly steering merchants toward the newer product. Before you integrate, spend ten
minutes checking the current state of both and pick whichever is being actively invested in.
Either way, keep your license-key logic in your own code rather than depending entirely on the
provider's licensing API — that way switching providers later is an afternoon, not a rewrite.

The extra ~2% versus raw Stripe is the cheapest tax compliance you will ever buy. Don't optimise it.

### 2.6 Auto-updates

For direct distribution, integrate **[Sparkle](https://sparkle-project.org)** (MIT licensed, the
macOS standard). Generate an EdDSA signing key with its included tools, embed the public key, host
an appcast XML feed next to your landing page. Without this you cannot ship fixes to people who've
already downloaded, and your first bug becomes permanent.

### 2.7 Notarization

Required for direct distribution — without it macOS shows a warning that kills conversion.

```bash
# One time: store credentials (App Store Connect → Users and Access → Integrations → API key)
xcrun notarytool store-credentials "notary" \
  --key AuthKey_XXXX.p8 --key-id XXXX --issuer XXXX-XXXX-XXXX

# Every release:
xcodebuild -project <Name>.xcodeproj -scheme <Name> -configuration Release archive \
  -archivePath build/<Name>.xcarchive
xcodebuild -exportArchive -archivePath build/<Name>.xcarchive \
  -exportOptionsPlist ExportOptions.plist -exportPath build/export

ditto -c -k --keepParent build/export/<Name>.app build/<Name>.zip
xcrun notarytool submit build/<Name>.zip --keychain-profile "notary" --wait
xcrun stapler staple build/export/<Name>.app
```

Notes that will save you an evening:
- **Hardened Runtime must be enabled** (`--options runtime`) or notarization fails. Turn it on in
  Signing & Capabilities.
- Set `CODE_SIGN_IDENTITY` to "Developer ID Application" for the direct build — it's currently `"-"`
  (ad-hoc), which will not notarize.
- Ship a **.dmg**, not a .zip, for the actual download — a background image with an arrow pointing
  to the Applications folder. `create-dmg` (Homebrew) does this in one command. Staple the .dmg too.
- Notarization usually takes 2–15 minutes. It has occasional multi-hour outages. Never notarize on
  launch morning.

### 2.8 Analytics and support

- **Analytics:** you need to know activations, trial→paid conversion, and crashes. Either Apple's
  built-in crash reporting, or a privacy-respecting tool like TelemetryDeck. **Disclose it and make
  it opt-out.** The Mac indie audience is exceptionally privacy-sensitive and will punish you for
  silent tracking.
- **Support email** on your own domain: `support@yourdomain.com`. Not Gmail. It's ~$6/mo or free
  with a forwarding rule.
- **Privacy policy** on the landing page. Required by the App Store; for you it's genuinely short
  because you don't collect anything.

---

## Phase 3 — Prepare the launch (Week 5, ~15 hours)

The launch is 90% of whether this works. Treat the assets as seriously as the code.

### 3.1 Visuals — this is where launches are won

Every platform judges you in two seconds on images. Budget a full day.

- **App icon at every size.** You have icon_16 through icon_1024 — check the 16pt and 32pt renders
  at actual size in the menu bar, not zoomed in. Most indie icons fall apart when small.
- **5 screenshots**, sized 1280×800, on a subtle gradient background, with a short caption on each.
  Screenshot 1 must convey the entire product with no text.
- **One 10-second GIF/MP4**: session starts → time ticks → overlay fades in → countdown → back to
  work. This single asset will do more work than any sentence you write.

### 3.2 Copy

- **One-liner** (used everywhere, ~10 words): the promise, not the mechanism.
- **Landing page**: problem → product → 3 features with images → pricing → FAQ → download.
- **App Store listing** if you're doing it: title (30 chars), subtitle (30 chars), and a keyword
  field. Keywords matter enormously — research what people actually search: "eye strain",
  "break reminder", "20-20-20", "screen time", "pomodoro".

### 3.3 Build the launch list

- Email your Phase 1 subscribers a "1.0 launches Tuesday, here's a free license for early testers"
  note. Give free licenses to everyone who gave you feedback. They become your loudest advocates,
  and it costs you nothing.
- Draft every post now: Product Hunt, Show HN, r/macapps, r/productivity, X thread. Write them all
  before launch day so you're only responding to comments, not writing under pressure.
- Email 5–10 Mac-focused writers and newsletters a week ahead with a free license and the GIF. Short
  personal emails, not a press release. Most won't reply. One might, and that changes your week.

---

## Phase 4 — Launch (Week 6, one intense day + one week of follow-through)

Modern launches are a coordinated push across many surfaces in the same week, not one Product Hunt
post. Product Hunt alone is saturated and increasingly driven by existing social capital rather than
product quality — treat it as one channel of eight.

**Launch day (Tuesday or Wednesday):**

- **12:01am PT** — Product Hunt goes live (their day starts then; posting later costs you hours of
  ranking). Schedule it in advance.
- **6am PT** — Show HN post.
- **8am PT** — email your list.
- **9am PT** — r/macapps, then r/productivity and r/MacOS spaced a few hours apart.
- **Throughout** — X thread, relevant Discord/Slack communities you're already a member of.
- **All day** — answer every single comment within an hour. Engagement is the ranking signal on
  every one of these platforms, and it's the part you fully control.

**Rules:** never ask for upvotes (bannable on PH and HN). Be visibly the maker. When someone points
out that Stretchly is free, agree cheerfully and explain who your app is for instead. Defensiveness
in public comments is the fastest way to lose the thread.

**Week after launch:** ship a 1.0.1 with the most-requested small fix. Publicly. "You asked, here it
is, two days later" builds more goodwill than the feature itself.

---

## Phase 5 — The part nobody talks about (Week 7 onward)

Launch traffic decays to near-zero in about a week. What you do for the next six months determines
whether this is a business or a spike.

**Every week, pick two:**

- Answer every support email within 24 hours. Your reputation in a small market is made here.
- Ask happy users for App Store reviews — in-app prompt after ~2 weeks of use. Reviews are the
  primary App Store ranking input.
- Write one useful article on your site: "Does the 20-20-20 rule actually work?", "Best free break
  reminders for Mac" (yes, include competitors — honest comparison pages rank and convert).
  This is slow SEO compounding, and it's the only channel that keeps working while you sleep.
- Ship a visible feature every 3–4 weeks. Post it to r/macapps each time — they tolerate updates
  from developers who are present in the community.
- Apply to bundles and sales: [Indie App Sales](https://www.indieappsales.com/), Black Friday
  promotions, seasonal Mac app bundles. Real volume for indie Mac apps.
- Reply, as a normal helpful person, to Reddit and forum threads about eye strain. Mention your app
  only when it genuinely answers the question.

**Numbers to watch monthly:** downloads, trial starts, trial→paid conversion (aim 2–5%), refund rate
(under 5%), where installs came from.

**Decision point at month 6:**

- **$500+/month** — real. Consider an LLC, invest in the SEO content engine, think about a Windows
  version or a companion iOS app.
- **$100–500/month** — a fine side income. Keep it on maintenance, spend your time on the next app.
- **Under $100/month** — the market has told you something. Keep it alive as a portfolio piece, take
  the hard-won knowledge of shipping and selling, and build the next thing. This is a successful
  outcome, not a failure. Almost nobody's first app is the one that works.

---

## Money and legal — the actual minimum

Don't over-engineer this. As a US-based individual:

- **Sole proprietorship is fine.** You do not need an LLC to sell a $12 app. Form one when there's
  revenue worth protecting or you're taking on real liability — roughly the $2k/month mark. It costs
  $50–500 plus annual filings and adds paperwork you don't need yet.
- **Separate bank account.** Open a second checking account and route all app income and expenses
  through it. Free, takes 20 minutes, saves you enormous pain at tax time.
- **Taxes:** app income is self-employment income on Schedule C. Your $99 developer fee, domain,
  hosting, and a portion of your hardware are deductible business expenses — keep the receipts.
  Once you're profitable, quarterly estimated taxes may apply. Talk to an accountant once you clear
  ~$5k/year; before that, standard tax software handles it. I'm not a tax professional and this
  isn't tax advice.
- **VAT/international sales tax:** handled entirely by Lemon Squeezy as merchant of record. This is
  the main reason to use one.
- **Health claims — be careful here.** "Reduces eye strain," "helps you take regular breaks," and
  "based on the 20-20-20 rule recommended by optometrists" are fine. "Prevents myopia," "treats dry
  eye," or anything implying medical treatment moves you toward FTC health-claim territory and
  App Store medical-app review rules. Describe behaviour, not medical outcomes.
- **Trademark:** optional. A US trademark is ~$250–350 per class plus effort. Worth it only if the
  app makes real money.

---

## The 8-week schedule

| Week | Focus | Hours | Cost |
|---|---|---|---|
| 1 | Deployment target, rename, domain, strip debug code, idle detection, scope freeze | 12 | $12 |
| 2 | Free build, landing page, email list, post to r/macapps + Show HN, **read the signal** | 15 | $0 |
| 3 | Apple enrolment, signing, notarization pipeline, Sparkle, .dmg | 15 | $99 |
| 4 | Licensing, Lemon Squeezy, trial logic, analytics, App Store submission | 15 | $0 |
| 5 | Icon polish, screenshots, GIF, all copy, draft every launch post, press outreach | 15 | $0 |
| 6 | **Launch week** — coordinated push, answer everything, ship 1.0.1 | 20 | $0 |
| 7–8 | Support, reviews, first SEO article, first update | 10/wk | $0 |

---

## The five ways this actually fails

1. **You keep building instead of shipping.** The most likely failure by a wide margin. Week 2's
   free release is the antidote — force yourself through it.
2. **You launch to nobody.** Launch day with no email list and no community presence is silence.
   Phase 1 exists specifically to prevent this.
3. **You never solve "why not Stretchly, which is free?"** If you can't answer that in one sentence,
   don't launch. Go back to the strategic decision at the top.
4. **You quit at week 9.** Traffic dies after launch, revenue is $40, it feels pointless. Everyone
   who succeeds at this passes through that exact week.
5. **You price at $2.99 to be safe.** Then you need 4x the customers, and you've told the market
   your app is worth nothing.

---

## What to do tomorrow

1. Change `MACOSX_DEPLOYMENT_TARGET` to `14.0`. Build. Confirm it still compiles.
2. Brainstorm 15 names, check domains and the Mac App Store, pick one, buy the domain.
3. Write your one-sentence answer to "why not the free one?" in a file called `POSITIONING.md`.

If step 3 is hard, that's the real work — and it's worth a full evening before you write another
line of code.
