using System.Collections.Generic;

namespace MouseFence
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
            { "statusOff", new[] { "MouseFence is off", "MouseFence est désactivé" } },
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
            { "logs", new[] { "Open logs folder", "Ouvrir le dossier des logs" } },
            { "version", new[] { "Version {0}", "Version {0}" } },
            { "about", new[] { "Keeps your mouse on one screen until you free it.", "Garde la souris sur un seul écran jusqu'à ce que vous la libériez." } },
            { "createdBy", new[] { "Created by Luka LAURENT", "Créé par Luka LAURENT" } },
            { "osdLocked", new[] { "Locked to screen {0}", "Verrouillée sur l'écran {0}" } },
            { "osdFree", new[] { "Mouse free", "Souris libre" } },
            { "menuLock", new[] { "Lock to this screen", "Verrouiller sur cet écran" } },
            { "menuUnlock", new[] { "Free the mouse", "Libérer la souris" } },
            { "menuActive", new[] { "Active", "Actif" } },
            { "menuOpen", new[] { "Open MouseFence", "Ouvrir MouseFence" } },
            { "menuQuit", new[] { "Quit", "Quitter" } },
            { "balloonTaken", new[] { "{0} is already used by another program. Choose another shortcut.", "{0} est déjà pris par un autre programme. Choisissez un autre raccourci." } },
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
