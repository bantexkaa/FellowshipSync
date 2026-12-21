local _, addonTable = ...
addonTable.L = {}
local L = addonTable.L

L["ADDON_LOADED"] = "FellowshipSync v%s loaded. Type /fsync to open the Hall of Fame."
L["CACHE_WIPED"] = "FellowshipSync: Cleared all cached network characters."
L["SYNC_SENT"] = "FellowshipSync: Broadcasted your statistics to the guild."

---------------------------------------------------------------------------
-- Interface translations (German, French, Spanish). Keyed by the English text,
-- so anything without a translation simply stays English.
---------------------------------------------------------------------------

local DE = {
    ["Hall of Fame"] = "Ruhmeshalle", ["Deathlog"] = "Todesbuch", ["Combat"] = "Kampf", ["Misc & Gear"] = "Ausrüstung & Mehr",
    ["Profiles"] = "Profile", ["Faction War"] = "Fraktionskrieg", ["Chronicle"] = "Chronik", ["Fellowship"] = "Gefährten",
    ["Records"] = "Rekorde", ["Guild"] = "Gilde", ["Options"] = "Optionen", ["My Characters"] = "Meine Charaktere",
    ["Network"] = "Netzwerk", ["Accounts"] = "Accounts", ["All-Time"] = "Gesamt", ["This Week"] = "Diese Woche",
    ["Share"] = "Teilen", ["Export"] = "Exportieren", ["Send"] = "Senden", ["Compare"] = "Vergleichen", ["Back"] = "Zurück",
    ["Next"] = "Weiter", ["Finish"] = "Fertig", ["Remove"] = "Entfernen", ["Got it"] = "Verstanden", ["Make Rival"] = "Zum Rivalen machen",
    ["Book of Deeds"] = "Buch der Taten", ["Bonds"] = "Bande", ["Guild Bounties"] = "Gildenkopfgelder", ["Deathmap"] = "Todeskarte",
    ["Memory Lane"] = "Erinnerungen", ["Wagers"] = "Wetten", ["Rivalries"] = "Rivalitäten", ["Games"] = "Spiele",
    ["My Records"] = "Meine Rekorde", ["Zones"] = "Zonen", ["Loot"] = "Beute", ["Gold Flow"] = "Goldfluss", ["Survival"] = "Überleben",
    ["Social"] = "Soziales", ["Habits"] = "Gewohnheiten", ["Roster"] = "Mitglieder", ["Notices"] = "Mitteilungen", ["Polls"] = "Umfragen",
    ["Events"] = "Termine", ["Attendance"] = "Anwesenheit", ["Awards"] = "Auszeichnungen", ["Goals"] = "Ziele", ["Seasons"] = "Saisons",
    ["Bank"] = "Bank", ["Officers"] = "Offiziere", ["Character"] = "Charakter", ["Level"] = "Stufe", ["Class"] = "Klasse",
    ["Zone"] = "Zone", ["Kills"] = "Siege", ["Deaths"] = "Tode", ["Killer"] = "Mörder", ["Date"] = "Datum", ["Player"] = "Spieler",
    ["Member"] = "Mitglied", ["Rank"] = "Rang", ["Last Seen"] = "Zuletzt gesehen", ["Time"] = "Zeit", ["Stat"] = "Wert",
    ["Leader"] = "Führend", ["Gold Donated"] = "Gespendetes Gold", ["Cosmetics & UI"] = "Aussehen", ["Notifications"] = "Benachrichtigungen",
    ["Network & Sharing"] = "Netzwerk & Teilen", ["Data Privacy"] = "Datenschutz", ["Database Tools"] = "Datenbank",
    ["Share in Chat"] = "Im Chat teilen", ["Party / Raid"] = "Gruppe / Schlachtzug", ["Say"] = "Sagen",
    ["Click again to say it"] = "Zum Senden erneut klicken", ["Export (CSV)"] = "Export (CSV)", ["Nemesis"] = "Erzfeind", ["Award"] = "Auszeichnung",
    ["Press Ctrl+C to copy, then Esc to close."] = "Strg+C zum Kopieren, dann Esc zum Schließen.",
    ["Nothing to share here."] = "Hier gibt es nichts zu teilen.", ["There is no list to export here."] = "Hier gibt es keine Liste zum Exportieren.",
    ["You are not in a guild."] = "Du bist in keiner Gilde.", ["You are not in a group."] = "Du bist in keiner Gruppe.",
    ["What's new in FellowshipSync %s"] = "Neu in FellowshipSync %s", ["Pick two characters with the arrows above."] = "Wähle oben zwei Charaktere mit den Pfeilen.",
}
local FR = {
    ["Hall of Fame"] = "Panthéon", ["Deathlog"] = "Nécrologe", ["Combat"] = "Combat", ["Misc & Gear"] = "Équipement & divers",
    ["Profiles"] = "Profils", ["Faction War"] = "Guerre des factions", ["Chronicle"] = "Chronique", ["Fellowship"] = "Communauté",
    ["Records"] = "Records", ["Guild"] = "Guilde", ["Options"] = "Options", ["My Characters"] = "Mes personnages",
    ["Network"] = "Réseau", ["Accounts"] = "Comptes", ["All-Time"] = "Depuis toujours", ["This Week"] = "Cette semaine",
    ["Share"] = "Partager", ["Export"] = "Exporter", ["Send"] = "Envoyer", ["Compare"] = "Comparer", ["Back"] = "Retour",
    ["Next"] = "Suivant", ["Finish"] = "Terminer", ["Remove"] = "Retirer", ["Got it"] = "Compris", ["Make Rival"] = "Désigner rival",
    ["Book of Deeds"] = "Livre des exploits", ["Bonds"] = "Liens", ["Guild Bounties"] = "Primes de guilde", ["Deathmap"] = "Carte des morts",
    ["Memory Lane"] = "Souvenirs", ["Wagers"] = "Paris", ["Rivalries"] = "Rivalités", ["Games"] = "Jeux",
    ["My Records"] = "Mes records", ["Zones"] = "Zones", ["Loot"] = "Butin", ["Gold Flow"] = "Flux d'or", ["Survival"] = "Survie",
    ["Social"] = "Social", ["Habits"] = "Habitudes", ["Roster"] = "Membres", ["Notices"] = "Annonces", ["Polls"] = "Sondages",
    ["Events"] = "Événements", ["Attendance"] = "Présence", ["Awards"] = "Distinctions", ["Goals"] = "Objectifs", ["Seasons"] = "Saisons",
    ["Bank"] = "Banque", ["Officers"] = "Officiers", ["Character"] = "Personnage", ["Level"] = "Niveau", ["Class"] = "Classe",
    ["Zone"] = "Zone", ["Kills"] = "Victimes", ["Deaths"] = "Morts", ["Killer"] = "Tueur", ["Date"] = "Date", ["Player"] = "Joueur",
    ["Member"] = "Membre", ["Rank"] = "Rang", ["Last Seen"] = "Vu pour la dernière fois", ["Time"] = "Temps", ["Stat"] = "Statistique",
    ["Leader"] = "En tête", ["Gold Donated"] = "Or donné", ["Cosmetics & UI"] = "Apparence", ["Notifications"] = "Notifications",
    ["Network & Sharing"] = "Réseau & partage", ["Data Privacy"] = "Confidentialité", ["Database Tools"] = "Base de données",
    ["Share in Chat"] = "Partager dans le chat", ["Party / Raid"] = "Groupe / Raid", ["Say"] = "Dire",
    ["Click again to say it"] = "Cliquez encore pour l'envoyer", ["Export (CSV)"] = "Export (CSV)", ["Nemesis"] = "Ennemi juré", ["Award"] = "Distinction",
    ["Press Ctrl+C to copy, then Esc to close."] = "Ctrl+C pour copier, puis Échap pour fermer.",
    ["Nothing to share here."] = "Rien à partager ici.", ["There is no list to export here."] = "Aucune liste à exporter ici.",
    ["You are not in a guild."] = "Vous n'êtes pas dans une guilde.", ["You are not in a group."] = "Vous n'êtes pas dans un groupe.",
    ["What's new in FellowshipSync %s"] = "Nouveautés de FellowshipSync %s", ["Pick two characters with the arrows above."] = "Choisissez deux personnages avec les flèches.",
}
local ES = {
    ["Hall of Fame"] = "Salón de la Fama", ["Deathlog"] = "Registro de muertes", ["Combat"] = "Combate", ["Misc & Gear"] = "Equipo y más",
    ["Profiles"] = "Perfiles", ["Faction War"] = "Guerra de facciones", ["Chronicle"] = "Crónica", ["Fellowship"] = "Hermandad",
    ["Records"] = "Récords", ["Guild"] = "Hermandad", ["Options"] = "Opciones", ["My Characters"] = "Mis personajes",
    ["Network"] = "Red", ["Accounts"] = "Cuentas", ["All-Time"] = "Histórico", ["This Week"] = "Esta semana",
    ["Share"] = "Compartir", ["Export"] = "Exportar", ["Send"] = "Enviar", ["Compare"] = "Comparar", ["Back"] = "Atrás",
    ["Next"] = "Siguiente", ["Finish"] = "Terminar", ["Remove"] = "Quitar", ["Got it"] = "Entendido", ["Make Rival"] = "Hacer rival",
    ["Book of Deeds"] = "Libro de hazañas", ["Bonds"] = "Vínculos", ["Guild Bounties"] = "Recompensas", ["Deathmap"] = "Mapa de muertes",
    ["Memory Lane"] = "Recuerdos", ["Wagers"] = "Apuestas", ["Rivalries"] = "Rivalidades", ["Games"] = "Juegos",
    ["My Records"] = "Mis récords", ["Zones"] = "Zonas", ["Loot"] = "Botín", ["Gold Flow"] = "Flujo de oro", ["Survival"] = "Supervivencia",
    ["Social"] = "Social", ["Habits"] = "Hábitos", ["Roster"] = "Miembros", ["Notices"] = "Avisos", ["Polls"] = "Encuestas",
    ["Events"] = "Eventos", ["Attendance"] = "Asistencia", ["Awards"] = "Distinciones", ["Goals"] = "Objetivos", ["Seasons"] = "Temporadas",
    ["Bank"] = "Banco", ["Officers"] = "Oficiales", ["Character"] = "Personaje", ["Level"] = "Nivel", ["Class"] = "Clase",
    ["Zone"] = "Zona", ["Kills"] = "Muertes causadas", ["Deaths"] = "Muertes", ["Killer"] = "Asesino", ["Date"] = "Fecha", ["Player"] = "Jugador",
    ["Member"] = "Miembro", ["Rank"] = "Rango", ["Last Seen"] = "Visto por última vez", ["Time"] = "Tiempo", ["Stat"] = "Estadística",
    ["Leader"] = "Líder", ["Gold Donated"] = "Oro donado", ["Cosmetics & UI"] = "Apariencia", ["Notifications"] = "Notificaciones",
    ["Network & Sharing"] = "Red y compartir", ["Data Privacy"] = "Privacidad", ["Database Tools"] = "Base de datos",
    ["Share in Chat"] = "Compartir en el chat", ["Party / Raid"] = "Grupo / Banda", ["Say"] = "Decir",
    ["Click again to say it"] = "Haz clic otra vez para enviarlo", ["Export (CSV)"] = "Exportar (CSV)", ["Nemesis"] = "Némesis", ["Award"] = "Distinción",
    ["Press Ctrl+C to copy, then Esc to close."] = "Pulsa Ctrl+C para copiar y Esc para cerrar.",
    ["Nothing to share here."] = "No hay nada que compartir aquí.", ["There is no list to export here."] = "No hay ninguna lista para exportar aquí.",
    ["You are not in a guild."] = "No estás en una hermandad.", ["You are not in a group."] = "No estás en un grupo.",
    ["What's new in FellowshipSync %s"] = "Novedades de FellowshipSync %s", ["Pick two characters with the arrows above."] = "Elige dos personajes con las flechas.",
}

-- 3.8 additions
for k, v in pairs({ ["Leaderboards"] = "Bestenlisten", ["Players"] = "Spieler", ["History"] = "Geschichte", ["Pinned"] = "Angeheftet",
    ["Pin"] = "Anheften", ["Unpin"] = "Lösen", ["Basics"] = "Grundlagen", ["Search everything..."] = "Alles durchsuchen...",
    ["Nothing found."] = "Nichts gefunden.", ["Enemy"] = "Gegner", ["Boss"] = "Boss",
    ["Show all settings (Advanced)"] = "Alle Einstellungen (Erweitert)", ["Show fewer settings (Simple)"] = "Weniger Einstellungen (Einfach)" }) do DE[k] = v end
for k, v in pairs({ ["Leaderboards"] = "Classements", ["Players"] = "Joueurs", ["History"] = "Histoire", ["Pinned"] = "Épinglé",
    ["Pin"] = "Épingler", ["Unpin"] = "Désépingler", ["Basics"] = "Essentiel", ["Search everything..."] = "Tout rechercher...",
    ["Nothing found."] = "Aucun résultat.", ["Enemy"] = "Ennemi", ["Boss"] = "Boss",
    ["Show all settings (Advanced)"] = "Tous les réglages (Avancé)", ["Show fewer settings (Simple)"] = "Moins de réglages (Simple)" }) do FR[k] = v end
for k, v in pairs({ ["Leaderboards"] = "Clasificaciones", ["Players"] = "Jugadores", ["History"] = "Historia", ["Pinned"] = "Fijado",
    ["Pin"] = "Fijar", ["Unpin"] = "Soltar", ["Basics"] = "Básico", ["Search everything..."] = "Buscar en todo...",
    ["Nothing found."] = "Sin resultados.", ["Enemy"] = "Enemigo", ["Boss"] = "Jefe",
    ["Show all settings (Advanced)"] = "Todos los ajustes (Avanzado)", ["Show fewer settings (Simple)"] = "Menos ajustes (Simple)" }) do ES[k] = v end

for k, v in pairs({ ["Shame"] = "Schande", ["Luck"] = "Glück", ["Did you know?"] = "Wusstest du?", ["Hall of Shame"] = "Halle der Schande",
    ["Luck & Revenge"] = "Glück & Rache", ["Revenge!"] = "Rache!" }) do DE[k] = v end
for k, v in pairs({ ["Shame"] = "Honte", ["Luck"] = "Chance", ["Did you know?"] = "Le saviez-vous ?", ["Hall of Shame"] = "Mur de la honte",
    ["Luck & Revenge"] = "Chance & vengeance", ["Revenge!"] = "Vengeance !" }) do FR[k] = v end
for k, v in pairs({ ["Shame"] = "Vergüenza", ["Luck"] = "Suerte", ["Did you know?"] = "¿Sabías que?", ["Hall of Shame"] = "Muro de la vergüenza",
    ["Luck & Revenge"] = "Suerte y venganza", ["Revenge!"] = "¡Venganza!" }) do ES[k] = v end

for k, v in pairs({ ["Progress"] = "Fortschritt", ["Session"] = "Sitzung", ["Goals"] = "Ziele", ["Calendar"] = "Kalender",
    ["Snapshots"] = "Momentaufnahmen", ["Titles"] = "Titel", ["This Session"] = "Diese Sitzung", ["Personal Goals"] = "Persönliche Ziele",
    ["Add Goal"] = "Ziel hinzufügen", ["Save Snapshot"] = "Momentaufnahme speichern", ["Mini Panel"] = "Mini-Anzeige",
    ["Share Session"] = "Sitzung teilen", ["Play-Time Calendar"] = "Spielzeit-Kalender" }) do DE[k] = v end
for k, v in pairs({ ["Progress"] = "Progression", ["Session"] = "Session", ["Goals"] = "Objectifs", ["Calendar"] = "Calendrier",
    ["Snapshots"] = "Instantanés", ["Titles"] = "Titres", ["This Session"] = "Cette session", ["Personal Goals"] = "Objectifs personnels",
    ["Add Goal"] = "Ajouter un objectif", ["Save Snapshot"] = "Enregistrer un instantané", ["Mini Panel"] = "Mini-panneau",
    ["Share Session"] = "Partager la session", ["Play-Time Calendar"] = "Calendrier de jeu" }) do FR[k] = v end
for k, v in pairs({ ["Progress"] = "Progreso", ["Session"] = "Sesión", ["Goals"] = "Metas", ["Calendar"] = "Calendario",
    ["Snapshots"] = "Instantáneas", ["Titles"] = "Títulos", ["This Session"] = "Esta sesión", ["Personal Goals"] = "Metas personales",
    ["Add Goal"] = "Añadir meta", ["Save Snapshot"] = "Guardar instantánea", ["Mini Panel"] = "Minipanel",
    ["Share Session"] = "Compartir sesión", ["Play-Time Calendar"] = "Calendario de juego" }) do ES[k] = v end

DE["You're seeing the most-used settings."] = "Du siehst die meistgenutzten Einstellungen."
DE["You're seeing all settings, in tabs."] = "Du siehst alle Einstellungen, in Reitern."
FR["You're seeing the most-used settings."] = "Vous voyez les réglages les plus utilisés."
FR["You're seeing all settings, in tabs."] = "Vous voyez tous les réglages, par onglets."
ES["You're seeing the most-used settings."] = "Estás viendo los ajustes más usados."
ES["You're seeing all settings, in tabs."] = "Estás viendo todos los ajustes, en pestañas."

for k, v in pairs({ ["Last played here %s"] = "Zuletzt hier gespielt %s", ["Shared by %s"] = "Geteilt von %s",
    ["Click to open their profile."] = "Klicken, um das Profil zu öffnen.", ["Alt Map"] = "Twink-Karte" }) do DE[k] = v end
for k, v in pairs({ ["Last played here %s"] = "Joué ici pour la dernière fois %s", ["Shared by %s"] = "Partagé par %s",
    ["Click to open their profile."] = "Cliquez pour ouvrir son profil.", ["Alt Map"] = "Carte des rerolls" }) do FR[k] = v end
for k, v in pairs({ ["Last played here %s"] = "Jugado aquí por última vez %s", ["Shared by %s"] = "Compartido por %s",
    ["Click to open their profile."] = "Haz clic para abrir su perfil.", ["Alt Map"] = "Mapa de alters" }) do ES[k] = v end
for k, v in pairs({ ["You are here"] = "Du bist hier", ["You"] = "Du", ["Cursor"] = "Mauszeiger",
    ["Playing for %s this session"] = "In dieser Sitzung seit %s im Spiel", ["Click to open your profile."] = "Klicken, um dein Profil zu öffnen.", ["Live"] = "Live", ["Updated %s"] = "Aktualisiert %s" }) do DE[k] = v end
for k, v in pairs({ ["People I've Met"] = "Leute, die ich getroffen habe", ["People"] = "Leute", ["Keep"] = "Behalten", ["Stop keeping"] = "Nicht mehr behalten",
    ["Forget"] = "Vergessen", ["Crossed paths"] = "Begegnet", ["Grouped"] = "Gruppiert", ["Traded"] = "Gehandelt", ["Whispered"] = "Geflüstert",
    ["Killed you"] = "Hat dich getötet", ["Everyone"] = "Alle", ["Kept"] = "Behalten", ["Enemies"] = "Feinde", ["Enemy"] = "Feind", ["Live view and trail"] = "Live-Ansicht und Spur", ["My alts on the map"] = "Meine Twinks auf der Karte" }) do DE[k] = v end
for k, v in pairs({ ["People I've Met"] = "Mes rencontres", ["People"] = "Rencontres", ["Keep"] = "Garder", ["Stop keeping"] = "Ne plus garder",
    ["Forget"] = "Oublier", ["Crossed paths"] = "Croisé", ["Grouped"] = "Groupé", ["Traded"] = "Échangé", ["Whispered"] = "Chuchoté",
    ["Killed you"] = "Vous a tué", ["Everyone"] = "Tout le monde", ["Kept"] = "Gardés", ["Enemies"] = "Ennemis", ["Enemy"] = "Ennemi", ["Live view and trail"] = "Vue en direct et trace", ["My alts on the map"] = "Mes rerolls sur la carte" }) do FR[k] = v end
for k, v in pairs({ ["People I've Met"] = "Gente que he conocido", ["People"] = "Gente", ["Keep"] = "Guardar", ["Stop keeping"] = "Dejar de guardar",
    ["Forget"] = "Olvidar", ["Crossed paths"] = "Cruzado", ["Grouped"] = "En grupo", ["Traded"] = "Comerciado", ["Whispered"] = "Susurrado",
    ["Killed you"] = "Te mató", ["Everyone"] = "Todos", ["Kept"] = "Guardados", ["Enemies"] = "Enemigos", ["Enemy"] = "Enemigo", ["Live view and trail"] = "Vista en directo y rastro", ["My alts on the map"] = "Mis alters en el mapa" }) do ES[k] = v end
for k, v in pairs({ ["You are here"] = "Vous êtes ici", ["You"] = "Vous", ["Cursor"] = "Curseur",
    ["Playing for %s this session"] = "En jeu depuis %s cette session", ["Click to open your profile."] = "Cliquez pour ouvrir votre profil.", ["Live"] = "En direct", ["Updated %s"] = "Mis à jour %s" }) do FR[k] = v end
for k, v in pairs({ ["You are here"] = "Estás aquí", ["You"] = "Tú", ["Cursor"] = "Cursor",
    ["Playing for %s this session"] = "Jugando desde hace %s en esta sesión", ["Click to open your profile."] = "Haz clic para abrir tu perfil.", ["Live"] = "En directo", ["Updated %s"] = "Actualizado %s" }) do ES[k] = v end

-- 3.13.10: the tooltip designer. Words that already had a translation keep it.
for _, row in ipairs({
    { "Tooltip", "Tooltip", "Infobulle", "Tooltip" },
    { "Game Tooltip", "Spiel-Tooltip", "Infobulle du jeu", "Tooltip del juego" },
    { "Choose what FellowshipSync adds when you hover a player. Nothing is added until you turn it on.", "Wähle, was FellowshipSync hinzufügt, wenn du mit der Maus auf einen Spieler zeigst. Nichts wird hinzugefügt, bis du es einschaltest.", "Choisissez ce que FellowshipSync ajoute quand vous survolez un joueur. Rien n'est ajouté tant que vous ne l'activez pas.", "Elige qué añade FellowshipSync al pasar el ratón sobre un jugador. No se añade nada hasta que lo actives." },
    { "Add FellowshipSync lines to the game tooltip", "FellowshipSync-Zeilen im Spiel-Tooltip anzeigen", "Ajouter les lignes de FellowshipSync à l'infobulle du jeu", "Añadir líneas de FellowshipSync al tooltip del juego" },
    { "Add FellowshipSync lines to the game tooltip (design them under Advanced > Tooltip)", "FellowshipSync-Zeilen im Spiel-Tooltip anzeigen (gestalten unter Erweitert > Tooltip)", "Ajouter les lignes de FellowshipSync à l'infobulle du jeu (à personnaliser dans Avancé > Infobulle)", "Añadir líneas de FellowshipSync al tooltip del juego (diséñalas en Avanzado > Tooltip)" },
    { "Also in combat", "Auch im Kampf", "Aussi en combat", "También en combate" },
    { "Show for", "Anzeigen für", "Afficher pour", "Mostrar para" },
    { "Everyone I sync with", "Alle, mit denen ich synchronisiere", "Tous ceux avec qui je synchronise", "Todos con los que sincronizo" },
    { "Guildmates only", "Nur Gildenmitglieder", "Membres de la guilde uniquement", "Solo miembros de la hermandad" },
    { "Layout", "Anordnung", "Disposition", "Disposición" },
    { "Two columns (label | value)", "Zwei Spalten (Name | Wert)", "Deux colonnes (nom | valeur)", "Dos columnas (nombre | valor)" },
    { "One line each (Label: value)", "Je eine Zeile (Name: Wert)", "Une ligne chacun (Nom : valeur)", "Una línea cada uno (Nombre: valor)" },
    { "Titles shown", "Angezeigte Titel", "Titres affichés", "Títulos mostrados" },
    { "All", "Alle", "Tous", "Todos" },
    { "\"FellowshipSync\" heading", "Überschrift \"FellowshipSync\"", "Titre \"FellowshipSync\"", "Encabezado \"FellowshipSync\"" },
    { "Empty line above", "Leerzeile darüber", "Ligne vide au-dessus", "Línea vacía encima" },
    { "Lines (top to bottom)", "Zeilen (von oben nach unten)", "Lignes (de haut en bas)", "Líneas (de arriba abajo)" },
    { "Up", "Hoch", "Monter", "Subir" },
    { "Down", "Runter", "Descendre", "Bajar" },
    { "Remove", "Entfernen", "Retirer", "Quitar" },
    { "Add a stat line", "Statistikzeile hinzufügen", "Ajouter une ligne de statistique", "Añadir una línea de estadística" },
    { "Preview", "Vorschau", "Aperçu", "Vista previa" },
    { "(No lines to show for this player.)", "(Keine Zeilen für diesen Spieler.)", "(Aucune ligne pour ce joueur.)", "(No hay líneas para este jugador.)" },
    { "Nemesis (what kills them most)", "Erzfeind (woran sie am meisten sterben)", "Némésis (ce qui les tue le plus)", "Némesis (lo que más los mata)" },
    { "Nemesis", "Erzfeind", "Némésis", "Némesis" },
    { "Guild award", "Gildenauszeichnung", "Récompense de guilde", "Premio de la hermandad" },
    { "Award", "Auszeichnung", "Récompense", "Premio" },
    { "Title", "Titel", "Titre", "Título" },
    { "Legacy / achievement points", "Legacy- / Erfolgspunkte", "Points de Legacy / haut fait", "Puntos de Legacy / logro" },
    { "Player (account name)", "Spieler (Accountname)", "Joueur (nom du compte)", "Jugador (nombre de la cuenta)" },
    { "Player", "Spieler", "Joueur", "Jugador" },
    { "Last synced", "Zuletzt synchronisiert", "Dernière synchronisation", "Última sincronización" },
    { "Synced", "Synchronisiert", "Synchronisé", "Sincronizado" },
    { "People I've Met: how often and where", "Leute, die ich getroffen habe: wie oft und wo", "Mes rencontres : combien de fois et où", "Gente que he conocido: cuántas veces y dónde" },
    { "People I've Met: your note", "Leute, die ich getroffen habe: deine Notiz", "Mes rencontres : votre note", "Gente que he conocido: tu nota" },
    { "Met", "Getroffen", "Rencontré", "Encuentros" },
    { "Note", "Notiz", "Note", "Nota" },
    { "Kills", "Tötungen", "Victimes", "Muertes causadas" },
    { "Deaths", "Tode", "Morts", "Muertes" },
}) do
    DE[row[1]] = DE[row[1]] or row[2]
    FR[row[1]] = FR[row[1]] or row[3]
    ES[row[1]] = ES[row[1]] or row[4]
end

local DICTS = { deDE = DE, frFR = FR, esES = ES, esMX = ES }
local active = DICTS[(GetLocale and GetLocale()) or "enUS"]
addonTable.T = function(text) return (active and active[text]) or text end
