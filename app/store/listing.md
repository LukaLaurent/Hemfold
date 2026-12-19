# Hemfold on the Microsoft Store

Everything to paste into Partner Center. Images are in `data\store\listing\`.

## 1. Product identity

Reserve the name "Hemfold", then open Product management, Product identity. Copy the three values into `app\store\identity.json`:

| Partner Center | identity.json |
|---|---|
| Package/Identity/Name | `name` |
| Package/Identity/Publisher | `publisher` |
| Package/Properties/PublisherDisplayName | `publisherDisplayName` |

Then build:

```
powershell -ExecutionPolicy Bypass -File app\store\build-store.ps1
```

Upload `data\store\Hemfold-<version>.msix` in Packages. Leave it unsigned: the Store signs it.

## 2. Pricing and availability

- Price: Free
- Markets: all
- Visibility: Private audience first for a test install, then Public

## 3. Properties

- Category: Utilities & tools. Subcategory: none
- Privacy policy: https://novafox.fr/privacy/
- Website: https://novafox.fr/apps/hemfold/
- Support contact: https://novafox.fr/contact/
- System requirements: Windows 10 version 2004 or later, 64 bit, a mouse
- Product declarations: none of the boxes apply

## 4. Age ratings

Answer the questionnaire like this. Expected result: 3+ / Everyone.

- Category: Utility, productivity, communication or other
- Does the app let users interact or exchange content: No
- Does the app share the user's location: No
- Does the app allow digital purchases: No
- Is the app a web browser or search engine: No
- Does the app show unrestricted internet content: No

## 5. Store listing, English (United States)

**Description**

Playing on one screen and the mouse keeps slipping onto the other? Press a shortcut and it stays where you want it.

Hemfold keeps your mouse on one screen, or inside one window, until you press the shortcut again. Lock it to a game in your browser and it can no longer wander onto the tabs or the address bar.

It waits quietly in the tray and uses almost nothing. The lock follows the window when you move or resize it, and frees the mouse by itself if the window closes.

Free, no account, no ads. Nothing leaves your PC.

**What's new in this version**

Lock the mouse inside one window instead of a whole screen, and keep it out of the window's top bar.

**Product features**

- Lock the mouse to the screen it is on with one shortcut
- Or lock it inside the window you are using
- Keep it out of the title bar, and out of the tabs and address bar in browsers
- The same shortcut frees it again
- Follows the window when you move or resize it
- Choose your own shortcut
- Short message on screen when it locks or frees
- Starts with Windows if you want, waits quietly in the tray
- English and French, light, dark or system theme

**Screenshots**: `screenshot-1.png`, `screenshot-2.png`, `screenshot-3.png` (1600 x 900)

**Store logo (1:1)**: `store-logo-300.png`

**Short description**: Keep your mouse on one screen or in one window with a shortcut.

**Search terms**: mouse lock, cursor lock, lock mouse, multiple monitors, dual screen, games, confine cursor

**Copyright**: © 2026 NovaFox

## 6. Store listing, French (France)

**Description**

Vous jouez sur un écran et la souris glisse sans arrêt sur l'autre ? Un raccourci, et elle reste où vous voulez.

Hemfold garde la souris sur un écran, ou dans une fenêtre, jusqu'à ce que vous appuyiez de nouveau sur le raccourci. Verrouillez-la sur un jeu dans votre navigateur et elle ne peut plus filer vers les onglets ou la barre d'adresse.

Il attend discrètement dans la zone de notification et ne consomme presque rien. Le verrou suit la fenêtre quand vous la déplacez ou la redimensionnez, et libère la souris tout seul si la fenêtre se ferme.

Gratuit, sans compte, sans publicité. Rien ne quitte votre PC.

**Nouveautés de cette version**

Verrouillez la souris dans une fenêtre plutôt que sur tout un écran, et gardez-la hors de la barre du haut.

**Fonctionnalités**

- Verrouillez la souris sur son écran avec un raccourci
- Ou verrouillez-la dans la fenêtre que vous utilisez
- Gardez-la hors de la barre de titre, et des onglets et de l'adresse dans les navigateurs
- Le même raccourci la libère
- Suit la fenêtre quand vous la déplacez ou la redimensionnez
- Choisissez votre raccourci
- Court message à l'écran au verrouillage et à la libération
- Démarre avec Windows si vous voulez, attend discrètement dans la zone de notification
- Anglais et français, thème clair, sombre ou système

**Description courte** : Gardez la souris sur un écran ou dans une fenêtre avec un raccourci.

**Mots clés** : verrouiller souris, curseur, plusieurs écrans, double écran, jeux, bloquer souris

## 7. Submission options, Notes for certification

Paste this in "Notes for certification":

Hemfold is a desktop (Win32) app packaged as MSIX. It needs runFullTrust because it registers a global keyboard shortcut and limits the mouse pointer with the ClipCursor API. To test: start Hemfold, then press Ctrl+Alt+L. The mouse stays on the current screen until Ctrl+Alt+L is pressed again. In Home, set "Lock to" to Window, click any window and press Ctrl+Alt+L: the mouse stays inside that window. The tray icon menu can also lock and free the mouse. The About page has a button that opens our website, novafox.fr, in the browser; the app itself makes no network requests. Start with Windows uses the windows.startupTask extension and is off by default.

**Restricted capability justification (runFullTrust)**: Hemfold is a Win32 desktop app. It needs full trust to register a global keyboard shortcut and to confine the mouse pointer with ClipCursor, which only works from a desktop process.
