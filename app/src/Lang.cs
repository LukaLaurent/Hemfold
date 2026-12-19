using System.Collections.Generic;

namespace Hemfold
{
    internal static class L
    {
        public static string Lang = "en";

        private static readonly Dictionary<string, string[]> texts = new Dictionary<string, string[]>
        {
            { "tabHome", new[] { "Home", "Accueil" } },
            { "tabSettings", new[] { "Settings", "Paramètres" } },
            { "tabAbout", new[] { "About", "À propos" } },
            { "statusFree", new[] { "The mouse is free", "La souris est libre" } },
            { "statusLocked", new[] { "Locked to screen {0}", "Verrouillée sur l'écran {0}" } },
            { "statusOff", new[] { "Hemfold is off", "Hemfold est désactivé" } },
            { "hintFree", new[] { "Press {0} to keep it on this screen.", "Appuyez sur {0} pour la garder sur cet écran." } },
            { "hintLocked", new[] { "Press {0} again to free it.", "Appuyez de nouveau sur {0} pour la libérer." } },
            { "hintLockedTray", new[] { "Use the tray icon to free it.", "Libérez-la depuis l'icône de la barre des tâches." } },
            { "hintNoKey", new[] { "Choose a shortcut below to start.", "Choisissez un raccourci ci-dessous pour commencer." } },
            { "hintOff", new[] { "Turn it on below to use the shortcut.", "Activez-le ci-dessous pour utiliser le raccourci." } },
            { "active", new[] { "Active", "Actif" } },
            { "activeHint", new[] { "The shortcut only works when this is on.", "Le raccourci ne fonctionne que si c'est activé." } },
            { "shortcut", new[] { "Shortcut", "Raccourci" } },
            { "shortcutHint", new[] { "Click the box, then press keys.", "Cliquez puis tapez les touches." } },
            { "shortcutTaken", new[] { "Already used by another program.", "Déjà pris par un autre programme." } },
            { "recording", new[] { "Press keys", "Tapez les touches" } },
            { "addModifier", new[] { "Add Ctrl, Alt or Shift", "Ajoutez Ctrl, Alt ou Maj" } },
            { "none", new[] { "None", "Aucun" } },
            { "keyShift", new[] { "Shift", "Maj" } },
            { "keySpace", new[] { "Space", "Espace" } },
            { "language", new[] { "Language", "Langue" } },
            { "theme", new[] { "Theme", "Thème" } },
            { "light", new[] { "Light", "Clair" } },
            { "system", new[] { "System", "Système" } },
            { "dark", new[] { "Dark", "Sombre" } },
            { "startup", new[] { "Start with Windows", "Démarrer avec Windows" } },
            { "message", new[] { "Show a message on screen", "Afficher un message à l'écran" } },
            { "logs", new[] { "Logs folder", "Dossier des logs" } },
            { "version", new[] { "Version {0}", "Version {0}" } },
            { "about", new[] { "Keeps your mouse on one screen or in one window.", "Garde la souris sur un écran ou dans une fenêtre." } },
            { "novaSub", new[] { "More apps and games on novafox.fr", "Plus d'applis et de jeux sur novafox.fr" } },
            { "osdLocked", new[] { "Locked to screen {0}", "Verrouillée sur l'écran {0}" } },
            { "osdFree", new[] { "Mouse free", "Souris libre" } },
            { "menuLock", new[] { "Lock to this screen", "Verrouiller sur cet écran" } },
            { "menuUnlock", new[] { "Free the mouse", "Libérer la souris" } },
            { "menuActive", new[] { "Active", "Actif" } },
            { "menuOpen", new[] { "Open Hemfold", "Ouvrir Hemfold" } },
            { "menuQuit", new[] { "Quit", "Quitter" } },
            { "balloonTaken", new[] { "{0} is already used by another program. Choose another shortcut.", "{0} est déjà pris par un autre programme. Choisissez un autre raccourci." } },
            { "cancel", new[] { "Cancel", "Annuler" } },
            { "lockTo", new[] { "Lock to", "Verrouiller sur" } },
            { "lockToHint", new[] { "Where the shortcut keeps the mouse", "Où le raccourci garde la souris" } },
            { "lockScreen", new[] { "Screen", "Écran" } },
            { "lockWindow", new[] { "Window", "Fenêtre" } },
            { "noTop", new[] { "Keep out of the top bar", "Hors de la barre du haut" } },
            { "noTopHint", new[] { "Title bar, and tabs and address bar in browsers", "Barre de titre, onglets et adresse dans les navigateurs" } },
            { "statusWindow", new[] { "Locked to {0}", "Verrouillée sur {0}" } },
            { "hintFreeWindow", new[] { "Press {0} to keep it in the window you are using.", "Appuyez sur {0} pour la garder dans la fenêtre utilisée." } },
            { "osdWindow", new[] { "Locked to {0}", "Verrouillée sur {0}" } },
            { "osdNoWindow", new[] { "No window to lock to", "Aucune fenêtre à verrouiller" } },
            { "menuLockWindow", new[] { "Lock to this window", "Verrouiller sur cette fenêtre" } },
            { "change", new[] { "Change", "Changer" } },
            { "open", new[] { "Open", "Ouvrir" } },
            { "installTitle", new[] { "Install on this PC", "Installer sur ce PC" } },
            { "installHint", new[] { "Runs from this folder for now", "Lancé depuis ce dossier pour l'instant" } },
            { "install", new[] { "Install", "Installer" } },
            { "uninstallTitle", new[] { "Uninstall Hemfold", "Désinstaller Hemfold" } },
            { "uninstallHint", new[] { "Removes the app and its shortcuts", "Retire l'appli et ses raccourcis" } },
            { "uninstall", new[] { "Uninstall", "Désinstaller" } },
            { "uninstallAsk", new[] { "Remove Hemfold and its settings from this PC?", "Retirer Hemfold et ses réglages de ce PC ?" } },
            { "uninstallDone", new[] { "Hemfold was removed from this PC.", "Hemfold a été retiré de ce PC." } },
            { "versionLabel", new[] { "Version {0}", "Version {0}" } },
            { "wTitle", new[] { "Welcome to Hemfold", "Bienvenue dans Hemfold" } },
            { "wSub", new[] { "Keep your mouse on one screen or in one window.", "Gardez la souris sur un écran ou dans une fenêtre." } },
            { "wInstall", new[] { "Install on this PC", "Installer sur ce PC" } },
            { "wInstallText", new[] { "Recommended. Adds Hemfold to the Start menu and to Apps.", "Recommandé. Ajoute Hemfold au menu Démarrer et aux Applications." } },
            { "wHere", new[] { "Run from this folder", "Lancer depuis ce dossier" } },
            { "wHereText", new[] { "Nothing is copied. You can install later in Settings.", "Rien n'est copié. Vous pourrez installer plus tard dans les paramètres." } },
            { "wDesktop", new[] { "Shortcut on the desktop", "Raccourci sur le bureau" } },
            { "wStartMenu", new[] { "Shortcut in the Start menu", "Raccourci dans le menu Démarrer" } },
            { "wContinue", new[] { "Install and start", "Installer et démarrer" } },
            { "wStart", new[] { "Start Hemfold", "Démarrer Hemfold" } },
            { "wError", new[] { "Hemfold could not be installed: {0}", "Hemfold n'a pas pu être installé : {0}" } },
            { "pickInstall", new[] { "Where should Hemfold be installed?", "Où installer Hemfold ?" } },
        };
        public static string T(string key)
        {
            string[] v;
            if (!texts.TryGetValue(key, out v)) return key;
            return Lang == "fr" ? v[1] : v[0];
        }

        public static string F(string key, params object[] args)
        {
            return string.Format(T(key), args);
        }
    }
}
