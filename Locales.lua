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
    { "To track this, turn on the game's Damage Meter: Esc > Options, and search for Damage Meter.", "Schalte dafür den Schadensmesser des Spiels ein: Esc > Optionen, nach Schadensmesser suchen.", "Pour suivre ceci, activez le compteur de dégâts du jeu : Échap > Options, cherchez « dégâts ».", "Para registrarlo, activa el medidor de daño del juego: Esc > Opciones, busca «daño»." },
    -- 4.0.0: the War Hall
    { "You lead by %s", "Du führst mit %s", "Vous menez de %s", "Vas en cabeza por %s" },
    { "You are number %d, %s behind %s", "Du bist Nummer %d, %s hinter %s", "Vous êtes numéro %d, à %s de %s", "Eres el número %d, a %s de %s" },
    { "Slain by %s", "Getötet von %s", "Tué par %s", "Muerto por %s" },
    { "Killed %s times", "%s-mal getötet", "Tué %s fois", "Te mató %s veces" },
    { "Trophies", "Trophäen", "Trophées", "Trofeos" },
    { "None yet", "Noch keine", "Rien pour l'instant", "Nada todavía" },
    { "Latest deeds", "Letzte Taten", "Derniers exploits", "Últimas hazañas" },
    { "Strongest bond", "Stärkste Bindung", "Lien le plus fort", "Vínculo más fuerte" },
    { "Time Together", "Gemeinsame Zeit", "Temps ensemble", "Tiempo juntos" },
    { "Bosses", "Bosse", "Boss", "Jefes" },
    { "Rezzes", "Wiederbelebungen", "Résurrections", "Resurrecciones" },
    { "Bond", "Bindung", "Lien", "Vínculo" },
    { "Times Slain", "Mal getötet", "Fois tué", "Veces muerto" },
    { "Slayers", "Bezwinger", "Tueurs", "Cazadores" },
    { "Top Slayer", "Bester Bezwinger", "Meilleur tueur", "Mejor cazador" },
    { "Click an enemy in the list to hang its trophy here.", "Klicke in der Liste auf einen Gegner, um seine Trophäe hier aufzuhängen.", "Cliquez sur un ennemi de la liste pour accrocher son trophée ici.", "Haz clic en un enemigo de la lista para colgar aquí su trofeo." },
    { "Click to hang it in the hall. Drag onto another scoreboard to move it.", "Klicken, um sie in der Halle aufzuhängen. Auf eine andere Rangliste ziehen, um sie zu verschieben.", "Cliquez pour l'accrocher dans la salle. Glissez sur un autre tableau pour le déplacer.", "Haz clic para colgarlo en el salón. Arrástralo sobre otro marcador para moverlo." },
    { "%d online", "%d online", "%d en ligne", "%d en línea" },
    { "%d members", "%d Mitglieder", "%d membres", "%d miembros" },
    { "%d coming", "%d kommen", "%d présents", "%d asistirán" },
    { "Next event", "Nächster Termin", "Prochain événement", "Próximo evento" },
    { "Nothing planned yet.", "Noch nichts geplant.", "Rien de prévu.", "Nada planeado todavía." },
    { "Guild goal", "Gildenziel", "Objectif de guilde", "Meta de la hermandad" },
    { "No goal set yet.", "Noch kein Ziel gesetzt.", "Aucun objectif.", "Aún no hay meta." },
    { "Notice", "Aushang", "Annonce", "Aviso" },
    { "No notices yet.", "Noch keine Aushänge.", "Aucune annonce.", "Aún no hay avisos." },
    { "Look", "Aussehen", "Apparence", "Aspecto" },
    { "Flickering torches and candles", "Flackernde Fackeln und Kerzen", "Torches et bougies vacillantes", "Antorchas y velas parpadeantes" },
    { "Background Opacity", "Deckkraft des Hintergrunds", "Opacité du fond", "Opacidad del fondo" },
    -- 3.14.0: character card, backup, Questie
    { "Forget", "Vergessen", "Oublier", "Olvidar" },
    { "Forget Character", "Charakter vergessen", "Oublier le personnage", "Olvidar personaje" },
    { "Cancel", "Abbrechen", "Annuler", "Cancelar" },
    { "Forget %s?", "%s vergessen?", "Oublier %s ?", "¿Olvidar a %s?" },
    { "%s is forgotten.", "%s wurde vergessen.", "%s est oublié.", "%s ha sido olvidado." },
    { "All its stats and history are deleted here, and guildmates and friends are asked to remove it too. This can't be undone, so make a backup first if you're unsure.", "Alle Werte und die Geschichte werden hier gelöscht, und auch Gildenmitglieder und Freunde sollen ihn entfernen. Das lässt sich nicht rückgängig machen: Erstelle im Zweifel vorher eine Sicherung.", "Ses statistiques et son historique sont supprimés ici, et la guilde et vos amis sont invités à le retirer aussi. C'est irréversible : dans le doute, faites d'abord une sauvegarde.", "Sus estadísticas e historial se borran aquí, y se pide a tu hermandad y amigos que también lo quiten. No se puede deshacer: si dudas, haz antes una copia." },
    { "This player is removed and stays hidden. You can show them again under Options > Database Tools.", "Dieser Spieler wird entfernt und bleibt ausgeblendet. Unter Optionen > Datenbank kannst du ihn wieder anzeigen.", "Ce joueur est retiré et reste masqué. Vous pouvez le réafficher dans Options > Base de données.", "Este jugador se quita y queda oculto. Puedes volver a mostrarlo en Opciones > Base de datos." },
    { "Your last backup is %d days old.", "Deine letzte Sicherung ist %d Tage alt.", "Votre dernière sauvegarde date de %d jours.", "Tu última copia tiene %d días." },
    { "You haven't made a backup yet.", "Du hast noch keine Sicherung erstellt.", "Vous n'avez pas encore fait de sauvegarde.", "Aún no has hecho ninguna copia." },
    { "Type /fsync backup to make one. You can turn this reminder off under Options > Database Tools.", "Gib /fsync backup ein, um eine zu erstellen. Diese Erinnerung lässt sich unter Optionen > Datenbank abschalten.", "Tapez /fsync backup pour en faire une. Ce rappel se désactive dans Options > Base de données.", "Escribe /fsync backup para hacer una. Puedes quitar este aviso en Opciones > Base de datos." },
    { "Remind me when my last backup is more than 30 days old", "Erinnern, wenn meine letzte Sicherung älter als 30 Tage ist", "Me rappeler quand ma sauvegarde a plus de 30 jours", "Avisarme cuando mi última copia tenga más de 30 días" },
    { "Forgotten players", "Vergessene Spieler", "Joueurs oubliés", "Jugadores olvidados" },
    { "These players stay hidden. Click a name to let their next update in again.", "Diese Spieler bleiben ausgeblendet. Klicke auf einen Namen, um ihn wieder zuzulassen.", "Ces joueurs restent masqués. Cliquez sur un nom pour l'autoriser à nouveau.", "Estos jugadores siguen ocultos. Haz clic en un nombre para volver a permitirlo." },
    { "Elite", "Elite", "Élite", "Élite" },
    { "Rare elite", "Selten, Elite", "Élite rare", "Élite raro" },
    { "Boss", "Boss", "Boss", "Jefe" },
    { "Rare", "Selten", "Rare", "Raro" },
    { "Zone", "Zone", "Zone", "Zona" },
    { "Level", "Stufe", "Niveau", "Nivel" },
    { "Found in", "Zu finden in", "Se trouve dans", "Se encuentra en" },
    { "Drops used in quests", "Beute für Quests", "Butin utile aux quêtes", "Botín usado en misiones" },
    { "and %d more", "und %d weitere", "et %d de plus", "y %d más" },
    { "From Questie", "Von Questie", "Source : Questie", "De Questie" },
    { "Character Card", "Charakterkarte", "Carte de personnage", "Tarjeta de personaje" },
    { "Take Screenshot", "Screenshot machen", "Capture d'écran", "Hacer captura" },
    { "Copy as Text", "Als Text kopieren", "Copier en texte", "Copiar como texto" },
    { "Share in Chat", "Im Chat teilen", "Partager (chat)", "Compartir en chat" },
    { "The card is saved in your World of Warcraft Screenshots folder.", "Die Karte liegt im Screenshots-Ordner von World of Warcraft.", "La carte est enregistrée dans le dossier Screenshots de World of Warcraft.", "La tarjeta está en la carpeta Screenshots de World of Warcraft." },
    { "No character to show yet.", "Noch kein Charakter vorhanden.", "Aucun personnage à afficher.", "Aún no hay ningún personaje." },
    { "Favourite enemy", "Lieblingsgegner", "Ennemi préféré", "Enemigo favorito" },
    { "Favourite zone", "Lieblingszone", "Zone préférée", "Zona favorita" },
    { "Best companion", "Bester Begleiter", "Meilleur compagnon", "Mejor compañero" },
    { "Longest life", "Längstes Leben", "Plus longue vie", "Vida más larga" },
    { "Best streak", "Beste Serie", "Meilleure série", "Mejor racha" },
    { "%s days in a row", "%s Tage in Folge", "%s jours d'affilée", "%s días seguidos" },
    { "slain", "getötet", "tués", "muertos" },
    { "Backup", "Sicherung", "Sauvegarde", "Copia de seguridad" },
    { "Make a Backup", "Sicherung erstellen", "Créer une sauvegarde", "Crear una copia" },
    { "Restore a Backup", "Sicherung wiederherstellen", "Restaurer une sauvegarde", "Restaurar una copia" },
    { "Undo Last Restore (Reload)", "Wiederherstellung rückgängig (Neu laden)", "Annuler la restauration (recharger)", "Deshacer restauración (recargar)" },
    { "A backup is a block of text with all your characters, your settings and your notes. Keep it in a text file. Passwords are not included.", "Eine Sicherung ist ein Textblock mit all deinen Charakteren, Einstellungen und Notizen. Bewahre ihn in einer Textdatei auf. Passwörter sind nicht enthalten.", "Une sauvegarde est un bloc de texte avec tous vos personnages, vos réglages et vos notes. Gardez-le dans un fichier texte. Les mots de passe ne sont pas inclus.", "Una copia es un bloque de texto con todos tus personajes, ajustes y notas. Guárdalo en un archivo de texto. No incluye contraseñas." },
    { "Press Ctrl+C and paste it into a text file you keep. It holds your private notes, so don't post it.", "Drücke Strg+C und füge es in eine Textdatei ein. Es enthält deine privaten Notizen, also nicht veröffentlichen.", "Appuyez sur Ctrl+C et collez-le dans un fichier texte. Il contient vos notes privées : ne le publiez pas.", "Pulsa Ctrl+C y pégalo en un archivo de texto. Contiene tus notas privadas: no lo publiques." },
    { "Click in the box and press Ctrl+V to paste your backup.", "Klicke in das Feld und drücke Strg+V, um deine Sicherung einzufügen.", "Cliquez dans le cadre et appuyez sur Ctrl+V pour coller votre sauvegarde.", "Haz clic en el cuadro y pulsa Ctrl+V para pegar tu copia." },
    { "Also bring back my settings", "Auch meine Einstellungen wiederherstellen", "Restaurer aussi mes réglages", "Recuperar también mis ajustes" },
    { "Also replace characters that have newer data now", "Auch Charaktere mit neueren Daten ersetzen", "Remplacer aussi les personnages aux données plus récentes", "Reemplazar también personajes con datos más nuevos" },
    { "Restore and Reload", "Wiederherstellen und neu laden", "Restaurer et recharger", "Restaurar y recargar" },
    { "A safety copy is kept, so you can undo it afterwards.", "Eine Sicherheitskopie bleibt erhalten, du kannst es rückgängig machen.", "Une copie de sécurité est gardée : vous pourrez annuler.", "Se guarda una copia de seguridad: podrás deshacerlo." },
    { "Backup from %s, version %s", "Sicherung vom %s, Version %s", "Sauvegarde du %s, version %s", "Copia del %s, versión %s" },
    { "Not on this computer yet: will be added", "Noch nicht auf diesem Computer: wird hinzugefügt", "Pas encore sur cet ordinateur : sera ajouté", "Aún no está en este equipo: se añadirá" },
    { "The backup has more: will be restored", "Die Sicherung hat mehr: wird wiederhergestellt", "La sauvegarde en a plus : sera restauré", "La copia tiene más: se restaurará" },
    { "Same as now", "Wie jetzt", "Identique", "Igual que ahora" },
    { "You have newer data now: will be kept", "Du hast jetzt neuere Daten: bleiben erhalten", "Vos données actuelles sont plus récentes : conservées", "Tienes datos más nuevos: se conservarán" },
    { "You have newer data now: will be REPLACED", "Du hast jetzt neuere Daten: werden ERSETZT", "Vos données actuelles sont plus récentes : REMPLACÉES", "Tienes datos más nuevos: se REEMPLAZARÁN" },
    { "Restored %d characters.", "%d Charaktere wiederhergestellt.", "%d personnages restaurés.", "%d personajes restaurados." },
    { "Could not make a backup.", "Sicherung konnte nicht erstellt werden.", "Impossible de créer la sauvegarde.", "No se pudo crear la copia." },
    { "Could not make a safety copy first, so nothing was changed.", "Es konnte keine Sicherheitskopie erstellt werden, daher wurde nichts geändert.", "Impossible de créer une copie de sécurité : rien n'a été modifié.", "No se pudo crear una copia de seguridad: no se cambió nada." },
    { "There is no restore to undo.", "Es gibt nichts rückgängig zu machen.", "Aucune restauration à annuler.", "No hay nada que deshacer." },
    { "This is not a FellowshipSync backup.", "Das ist keine FellowshipSync-Sicherung.", "Ce n'est pas une sauvegarde FellowshipSync.", "Esto no es una copia de FellowshipSync." },
    { "This backup was made with a newer version. Update FellowshipSync first.", "Diese Sicherung stammt aus einer neueren Version. Aktualisiere zuerst FellowshipSync.", "Cette sauvegarde vient d'une version plus récente. Mettez d'abord FellowshipSync à jour.", "Esta copia es de una versión más nueva. Actualiza antes FellowshipSync." },
    { "The text is incomplete or damaged. Copy the whole backup and try again.", "Der Text ist unvollständig oder beschädigt. Kopiere die ganze Sicherung und versuche es erneut.", "Le texte est incomplet ou endommagé. Copiez toute la sauvegarde et réessayez.", "El texto está incompleto o dañado. Copia todo y vuelve a intentarlo." },
    { "This backup is from another version of World of Warcraft.", "Diese Sicherung stammt aus einer anderen Version von World of Warcraft.", "Cette sauvegarde vient d'une autre version de World of Warcraft.", "Esta copia es de otra versión de World of Warcraft." },
}) do
    DE[row[1]] = DE[row[1]] or row[2]
    FR[row[1]] = FR[row[1]] or row[3]
    ES[row[1]] = ES[row[1]] or row[4]
end

local DICTS = { deDE = DE, frFR = FR, esES = ES, esMX = ES }
local active = DICTS[(GetLocale and GetLocale()) or "enUS"]
addonTable.T = function(text) return (active and active[text]) or text end
