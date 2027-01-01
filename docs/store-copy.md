# Store copy: Gift Budget Planner

Copy is final for both stores. Nothing here is uploaded: the repo only holds the
text. Every block is generated from the app's own spec, so it cannot drift from
what the app says.

## Google Play

### Title (limit 30)

    EN  Gift Budget Planner
    AR  مخطط ميزانية الهدايا

### Short description (limit 80)

    EN  Who, what, when, and what the whole year of gifts costs.
    AR  لمن وماذا ومتى وكم تكلف هدايا العام كله، بلا مفاجآت ولا تكرار.

### Full description (limit 4000)

English:

Every gift in one list, by person and occasion: the idea, the budget, the date, whether it was bought and whether it was given, so December is not a surprise and nobody gets the same present twice.

The year totals as one figure, which is the number people avoid looking at and the reason a gift budget usually fails quietly.

Each person carries their own line, so the question "what did I spend on them" has an answer rather than a guess, and next year starts from what actually happened.

Three calculators cover the arithmetic: the year's total, what is left of a budget, and the cost per person when a list has to fit a number.

Offline, no account and no cloud: your list stays on your phone. English and Arabic. It holds 15 records as it stands; the one-time Pro unlock removes the ads and lifts that limit.

Arabic:

كل هدية في قائمة واحدة، بالشخص والمناسبة: الفكرة والميزانية والتاريخ وهل اشتُريت وهل أُهديت، فلا يكون ديسمبر مفاجأة ولا يستلم أحد الهدية نفسها مرتين.

يُجمع العام في رقم واحد، وهو الرقم الذي يتجنب الناس النظر إليه، وسبب فشل ميزانية الهدايا بهدوء.

لكل شخص سطره، فيكون لسؤال «كم أنفقت عليه» جواب لا تخمين، ويبدأ العام القادم مما حدث فعلاً.

ثلاث حاسبات تغطي الحساب: مجموع العام، وما بقي من ميزانية، وتكلفة الشخص عندما يجب أن تناسب القائمة رقماً.

يعمل دون إنترنت، بلا حساب ولا سحابة: قائمتك تبقى على هاتفك. بالعربية والإنجليزية. يحفظ 15 سجلاً كما هو، وفتح Pro لمرة واحدة يزيل الإعلانات ويرفع ذلك الحد.

## App Store

### Name (limit 30)

    EN  Gift Budget Planner
    AR  مخطط ميزانية الهدايا

### Subtitle (limit 30)

    EN  Who, what, when, and cost
    AR  لمن وماذا وكم

### Keywords (limit 100 characters, comma separated, no spaces after commas)

    EN  gifts,budget,occasions,birthdays,christmas,wedding,present ideas,spending,offline
    AR  هدايا,ميزانية,مناسبات,أعياد ميلاد,زواج,أفكار هدايا,مصروف,دون,إنترنت

### Description

The App Store description is the Google Play full description above, in the same
two blocks. No separate text is kept, so the two stores cannot drift.

## Links both stores require on the listing

Both pages answer 200 and are written in Arabic; the English listing links the
same page.

    EN  Privacy policy: https://roidnet.com/links/app-privacy.html
        Terms of use: https://roidnet.com/links/app-terms.html

    AR  سياسة الخصوصية: https://roidnet.com/links/app-privacy.html
        شروط الاستخدام: https://roidnet.com/links/app-terms.html

## Declarations on the store page

- Contains ads: yes, five formats (banner above the bottom bar, interstitial after a saved record, app-open on return from background, native in the records list labelled as an ad, rewarded for 5 extra free records). Pro removes all ads. It is non-personalised only: the request is
  built from a single constant in the app and a check fails the build if it ever
  asks for a personalised one. No tracking permission, no ATT prompt.
- In-app purchases: `pro_lifetime` one-time 6.99 USD and `pro_lifetime_discount` one-time 4.99 USD (discount offer shown when the first paywall is closed). Either removes all ads and lifts the free limit of 15 records. Prices matched across Google Play, Apple and RevenueCat; regional prices by the stores' standard conversion.
- No account, no sign-in, no server, no analytics. Works offline.

## What this copy does not claim

- No shopping and no price comparison: it plans the spend, it does not make the purchase.
- No reminders sent to other people and no shared list.
- No gift suggestions generated for you; the ideas are yours.

- Rewarded ads add 5 free records each; the free limit (15) is shown in the app before it is reached.
- Version 1.1.0+2 prepared 2026-12-31; not submitted before Muhammad's APK test.

## 2027-01-01 fix (Omar Work #96, Muse verified live)

Apple description and Arabic subtitle updated and read back 2027-01-01
(CI run 53121386515). Google Play listing text above (Arabic short 62 chars,
on-phone data line) must be applied at send time: committing it now is
blocked because Play sends draft-app changes for review automatically, and
nothing is sent before Muhammad's APK gate. Play product Arabic listings
are already applied. Apple Arabic product localizations are blocked while
product versions are READY_FOR_REVIEW (409 unmodifiable), and the Arabic
app name مخطط ميزانية الهدايا is already used on a different Apple account,
so the ar-SA name stays Giftmint: Gift Budget Planner with Arabic subtitle.
