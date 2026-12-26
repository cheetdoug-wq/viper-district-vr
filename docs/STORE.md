# Getting Viper District VR onto the Meta Horizon Store

## Before you start

- A Meta account with developer mode, and a developer organization at https://developers.meta.com/horizon/manage. Verify it (ID or business papers, plus two-factor sign-in).
- Your own signing key. The one used for test builds is only for testing. Make one, back it up, never lose it: every later version has to be signed with it.

      keytool -genkeypair -v -keystore viper-release.keystore -alias viper -keyalg RSA -keysize 4096 -validity 10000

## 1. Create the app

Developer Dashboard > Create New App > Meta Horizon Store. Package name: `com.viperdistrict.vr`.

## 2. Build the store version

Use the `Store` export preset. It switches off the self-updater (the store updates the game for everybody), leaves out the internet permission, and adds the ownership check. Dismemberment is in it while you test. **Set `MILD` in `scripts/updater.gd` to true before you send it in for review:** Meta's content rules don't allow "excessively violent content (including cannibalism, glorification of gore, and dismemberment)", so the full-gore build would be turned down.

## 3. Upload to a private channel first

Upload the APK to the Alpha channel with Meta VR Developer Hub or the Oculus Platform Utility. Invite people by email. They install it from their library like any other game, and new uploads reach them by themselves.

## 4. Test on a real headset

- first picture within 4 seconds, steady 72 fps, no hitches in a full mission
- pauses when you take the headset off or press the Meta button
- works sitting, standing, left-handed, on Quest 2 as well as Quest 3

## 5. Fill in the store page

- cover pictures and icon in the sizes the dashboard asks for, five or more real screenshots, a trailer if you have one
- short and long description, category, comfort rating (this game: Intense, because of driving and flying)
- age rating: answer the IARC questionnaire honestly (blood, realistic violence, guns). Expect Mature 17+ / PEGI 18
- privacy policy web page (the game collects nothing, say exactly that) and the data use form
- price and countries

## 6. Submit

Copy the build to the Production channel, fill in every step until all have a green check, then press Submit for Review on the Submission tab, at least two weeks before you want it out. They check it against the technical requirements and the content rules. If something fails you get a list, fix it and submit again.

## Things to settle first

- **Names and logos.** Keep real police badges, car brands and gun brands out of the page and the pictures.
- **Credits.** The CC BY models need their makers named. They are, under Settings > Credits. Keep that page.
- **Entitlement check.** Done: `scripts/owner.gd` and `tools/store/` ask Meta whether the player owns the game (app ID 1564658256729923). It is only built in when `VIPER_STORE=1` is set while exporting the `Store` preset. For now it only writes the answer to the log. Set `CLOSE` in `scripts/owner.gd` to true before selling the game: then it closes itself when it was not installed through Meta.

Official pages: [store requirements](https://developers.meta.com/vr/resources/publish-quest-req/), [release channels](https://developers.meta.com/vr/resources/publish-release-channels/), [submitting](https://developers.meta.com/vr/resources/publish-submit/), [content rules](https://developers.meta.com/vr/policy/content-guidelines/).
