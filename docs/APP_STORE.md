# Shipping Elisha to the App Store

A checklist to go from this repo to a live, free Kids-category app. Target: **January 1, 2027**.

> Apple's review and policies change. Check the current [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/) (especially section 1.3, Kids Category, and 5.1.4, Kids) before submitting.

## 1. One-time setup (about 15 minutes)

1. In Xcode, open `Elisha.xcodeproj`, select the **Elisha** target → **Signing & Capabilities**, choose your **Team**, and keep "Automatically manage signing" on.
2. Confirm the bundle ID (`com.ba5eem.elisha`). It must be unique on the App Store; change it here if needed before your first upload, because it can't be changed afterwards.
3. In [App Store Connect](https://appstoreconnect.apple.com) → **Apps** → **+** → **New App**:
   - Platform: iOS
   - Name: **Elisha: Word Adventure** (30 characters max; add a fallback like "Elisha Phonics Adventure" in case the name is taken)
   - Primary language: English (U.S.)
   - Bundle ID: the one above
   - SKU: `elisha-ios-1`

## 2. Upload a build and test with TestFlight

1. In Xcode choose the destination **Any iOS Device (arm64)**.
2. **Product → Archive**. When the Organizer opens: **Distribute App → App Store Connect → Upload**.
3. Each upload needs a higher build number: bump **CURRENT_PROJECT_VERSION** (target → General → Build).
4. In App Store Connect → **TestFlight**, add yourself and family as **internal testers** (no review needed). Install the TestFlight app on the kids' iPads and accept the invite.

The project already sets `ITSAppUsesNonExemptEncryption = NO`, so you won't be asked the export-compliance question on each upload.

## 3. App Store listing

**Category:** Primary **Education**; tick **Made for Kids** and choose the age band **Ages 5 and Under**. (The Kids category is set under **App Information**. Once you're in it, Apple is strict about leaving it, which is fine for this app.)

**Price:** Free. **In-app purchases:** none.

**Subtitle (30 chars):** `Learn to read first words`

**Promotional text (170 chars):**
> Fly Puff the balloon across 10 magical places and learn to read! 100 phonics games, no ads, no purchases, no internet needed.

**Description:**
> Elisha is a gentle, joyful reading adventure for children ages 4 to 5.
>
> Ride Puff the hot-air balloon across 10 places, from Sunny Meadow to Star Castle. Each place has 10 short games that build real reading skills, one step at a time:
>
> • Letter Twins and Bubble Pop: spot and match letters
> • Word Twins and Memory Match: match words and pictures
> • Missing Letter: finish the word under the picture
> • Word Houses: sort rhyming words like cat and hat
> • Read & Find and Picture Words: read real words
> • Word Builder: drag letters to build words
> • Treasure Hunt: show what you know and win a treasure
>
> Made by a parent, for parents:
> • 100% free. No ads. No in-app purchases. Ever.
> • Works offline, perfect for car rides and flights.
> • Collects no data. No accounts, no tracking.
> • Mistakes are okay: kids just try again, and every child finishes.
> • No sound needed: quiet enough for car rides, restaurants and bedtime.
> • Stuck? A friendly pointing hand shows the way.
> • Works on iPhone and iPad.

**Keywords (100 chars):** `phonics,reading,kids,abc,cvc,letters,preschool,kindergarten,spelling,learn to read,words,rhyme`

**Support URL:** `https://github.com/ba5eem/elisha` (or a simple page; it must be reachable)

**Privacy Policy URL (required, even though nothing is collected):** `https://github.com/ba5eem/elisha/blob/main/PRIVACY.md`. A nicer option: enable GitHub Pages for the repo and link the rendered page.

## 4. App Privacy ("nutrition label")

App Store Connect → **App Privacy** → **Get Started**:
- "Do you or your third-party partners collect data from this app?" → **No, we do not collect data from this app.**
- Result: **Data Not Collected**. This matches the bundled `PrivacyInfo.xcprivacy`.

## 5. Age rating

Answer **None** to every content question. The result is **4+**.

## 6. Screenshots

Required sizes (as of late 2026, check the current list in App Store Connect):
- **iPhone 6.9"** (e.g. iPhone 16 Pro Max / 17 Pro Max simulator), portrait
- **iPad 13"** (iPad Pro 13-inch simulator)

Suggested set of 5 (take in the simulator with **⌘S**):
1. Home screen with Puff the balloon
2. Adventure map with several places unlocked (turn on **For Grown-ups → Unlock every place** to set this up, then turn it off)
3. Blend It game mid-round
4. Build It spelling game
5. Treasure found celebration

Optional: overlay short captions ("100 phonics games", "No ads. Ever.", "Works offline").

## 7. App Review notes

Paste something like this into **App Review Information → Notes**:

> Elisha is a free phonics game for children 5 and under. It has no ads, no in-app purchases, no accounts, no network access, and no third-party SDKs. The app uses no sound, microphone or camera. The only settings area ("For Grown-ups", gear icon on the home screen) is behind a parental gate: answer the multiplication question shown. Inside, "Unlock every place and game" lets you see all 10 regions quickly.

No demo account is needed.

## 8. Submit

Pick the build under **Build**, then **Add for Review** → **Submit**. First reviews typically take one to three days; Kids-category apps sometimes take a little longer. Leave margin before January 1, and note that App Store Connect usually slows down over the holiday shutdown (late December), so aim to submit by about **December 18**.

## Kids-category compliance checklist

- [x] No third-party analytics or advertising
- [x] No external links or purchases (nothing to gate except settings, which are gated)
- [x] No data collection; "Data Not Collected" label
- [x] Privacy manifest (`PrivacyInfo.xcprivacy`) with required-reason API declared (UserDefaults, CA92.1)
- [x] Privacy policy URL
- [x] Works offline
- [x] No sound, microphone or camera
- [x] Age-appropriate content only
