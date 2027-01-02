-- tower_langue.luau : les textes a l'ecran, dans la langue du jeu. / On-screen texts, in the game's language.
-- Fabrique par langues.py, ne pas modifier a la main.
-- "auto" suit le jeu. Pour forcer : "fr", "en", "es", "de", "it" ou "pt". / "auto" follows the game; set one of these to force it.
local CHOIX = "auto"
local PAYS: { [string]: { string } } = {
	fr = { "fr", "fr-FR", "fr-CA", "fr-BE", "fr-CH", "fr-LU", "fr-MC" },
	es = { "es", "es-ES", "es-MX", "es-419", "es-US", "es-AR", "es-CO", "es-CL", "es-PE", "es-VE", "es-EC", "es-GT", "es-CR", "es-PA", "es-DO", "es-UY", "es-PY", "es-BO", "es-SV", "es-HN", "es-NI", "es-PR" },
	de = { "de", "de-DE", "de-AT", "de-CH", "de-LU", "de-LI" },
	it = { "it", "it-IT", "it-CH" },
	pt = { "pt", "pt-BR", "pt-PT" },
}
-- phrase du script = { en, es, de, it, pt } ; une langue inconnue est affichee en anglais
local MOTS: { [string]: { string } } = {
	["Tour"] = { "Tower", "Torre", "Turm", "Torre", "Torre" },
	["Ecarte-toi : la tour va apparaitre ici."] = { "Step back: the tower is about to appear here.", "Apartate: la torre va a aparecer aqui.", "Geh zur Seite: Hier erscheint gleich der Turm.", "Spostati: la torre sta per apparire qui.", "Afaste-se: a torre vai aparecer aqui." },
	["HAUT : dernier etage      DROITE : terrasse      BAS : accueil"] = { "UP: top floor      RIGHT: terrace      DOWN: lobby", "ARRIBA: ultimo piso      DERECHA: terraza      ABAJO: recepcion", "OBEN: oberste Etage      RECHTS: Terrasse      UNTEN: Empfang", "SU: ultimo piano      DESTRA: terrazza      GIU: ingresso", "CIMA: ultimo andar      DIREITA: terraco      BAIXO: recepcao" },
	["Lumiere : %d %%"] = { "Light: %d %%", "Luz: %d %%", "Licht: %d %%", "Luce: %d %%", "Luz: %d %%" },
	["ENTREE ou ROND : passer"] = { "ENTER or CIRCLE / B: skip", "INTRO o CIRCULO / B: saltar", "ENTER oder KREIS / B: ueberspringen", "INVIO o CERCHIO / B: salta", "ENTER ou CIRCULO / B: pular" },
	["TRIANGLE / Y (ou F) maintenu : enlever l'armure"] = { "Hold TRIANGLE / Y (or F): take the armor off", "Manten TRIANGULO / Y (o F): quitarse la armadura", "DREIECK / Y (oder F) halten: Ruestung ablegen", "Tieni TRIANGOLO / Y (o F): togliere l'armatura", "Segure TRIANGULO / Y (ou F): tirar a armadura" },
	["SUPPR : enlever l'armure"] = { "DEL: take the armor off", "SUPR: quitarse la armadura", "ENTF: Ruestung ablegen", "CANC: togliere l'armatura", "DEL: tirar a armadura" },
}
local RANG: { [string]: number } = { en = 1, es = 2, de = 3, it = 4, pt = 5 }
local codes: { [number]: string } = {}
for l, noms in PAYS do
	for _, n in noms do codes[vise.joaat(n)] = l end
end
local M: any = { langue = if CHOIX == "auto" then "en" else CHOIX, dit = "" }
local attente = 0
-- a appeler depuis on_tick : relit la langue toutes les 3 secondes, elle peut changer dans les reglages du jeu
function M.tic(dt: number)
	if CHOIX ~= "auto" then return end
	attente -= dt
	if attente > 0 then return end
	attente = 3
	local ok, v = pcall(vise.native.call, "LOCALIZATION::GET_CURRENT_LANGUAGE", "->i32")
	local quoi = "illisible"
	if ok and type(v) == "number" then
		v = v % 4294967296
		M.langue = codes[v] or "en"
		quoi = string.format("0x%08X", v)
	end
	if quoi ~= M.dit then M.dit = quoi; vise.log("tower_langue: langue du jeu " .. quoi .. ", textes en " .. M.langue) end
end
function M.t(s: string): string
	local r = RANG[M.langue]
	local m = if r then MOTS[s] else nil
	return if m and r then m[r] else s
end
return M
