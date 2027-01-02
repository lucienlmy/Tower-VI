--!strict
-- La tour : pose l'exterieur (84 morceaux) puis, quand on approche, l'accueil et le dernier etage, fait marcher l'ascenseur, enleve les arbres et le mobilier de rue qui sont dessous,
-- previent les passants que la place est prise, et retire ceux que le jeu met quand meme dans les murs. Le journal (vise.log) dit si les murs et la terrasse sont solides.
-- Les canapes, bureaux, bars, plantes... sont ceux du jeu, demandes par leur nom. Lumiere de l'interieur : touche DEBUT pour plus, FIN pour moins (c'est garde en memoire).
-- Pour tout enlever : supprimer ce fichier, et tower_ext* et tower_int* dans mods\stream\addon.
type V = { number }
type Piece = { nom: string, l: V, vue: number, obj: string?, req: number, t: number, essais: number, fini: boolean, genre: string, demande: number, niv: number, suit: boolean, tour: number, vite: number, groupe: string }
type Salle = { nom: string, bas: number, haut: number, arret: number, petit: boolean, voulu: boolean, sans: number, dit: boolean, secours: boolean, liste: { Piece }, reserve: { Piece } }
type Arret = { nom: string, z: number, tour: number }
type Cache = { nom: string, x: number, y: number, z: number, r: number }
type Sonde = { nom: string, a: V, b: V, touche: V }
local ORIGINE: V = { -272, -391, 4.3 } -- le pied de la tour, dans le monde
local CAP = math.rad(10)               -- le jeu compte les angles en radians
local CENTRE: V = { -16.75, -1.75 }    -- milieu de l'esplanade, dans le repere de la tour
local PRES, LOIN = 2600, 3200          -- metres : on pose en arrivant, on enleve en partant
local CALME = 10                      -- secondes : au chargement le jeu donne une position provisoire, on attend qu'elle soit stable
-- Le jeu s'arrete net au 401e objet cree par des scripts (vu le 29/12 : 0x80000003, tequila.exe+0xcb5a5b), et il en cree lui-meme environ 65. La tour et la scene de l'armure se partagent PLAFOND places.
local PLACES, PLAFOND, PLACES_SCENE = "tower:places", 290, 98
local ENSEMBLE, ENSEMBLE_JEU = 4, 8    -- morceaux, puis meubles, demandes en meme temps, pour ne pas faire ramer
local COULEUR, STYLE = 0x96085F9C, 0x85C4987B
local function log(m: string) vise.log("tower: " .. m) end
if not vise.native.available() then log("fonctions du jeu absentes, rien a faire"); return end
local langue: any = { tic = function(_: number) end, t = function(s: string): string return s end }
do -- les textes suivent la langue du jeu (lib/tower_langue.luau)
	local ok, m = pcall(require, "tower_langue")
	if ok and type(m) == "table" then langue = m end
end
local function call(nom: string, sig: string, ...: any): (any, any, any)
	local ok, a, b, c = pcall(vise.native.call, nom, sig, ...)
	if ok then return a, b, c end
	log(nom .. " : " .. tostring(a))
	return nil, nil, nil
end
local cc, ss = math.cos(CAP), math.sin(CAP)
local function monde(l: V): (number, number, number)
	return ORIGINE[1] + cc * l[1] - ss * l[2], ORIGINE[2] + ss * l[1] + cc * l[2], ORIGINE[3] + l[3]
end
-- genre : "dur" (solide), "lum" (lampes, un modele par force de lumiere), "vitre", "cabine" (l'ascenseur), "armure", "jeu" (meuble du jeu), "secours" (mes meubles, si le jeu refuse les siens), "miroir" (les vitres du dernier etage vues de tres loin, cachees des que la piece est la)
-- tour : angle en degres ; vite : degres par seconde, pour les hologrammes
local function piece(nom: string, x: number, y: number, z: number, vue: number, genre: string?, suit: boolean?, tour: number?, vite: number?, groupe: string?): Piece
	return { nom = nom, l = { x, y, z }, vue = vue, obj = nil, req = 0, t = 0, essais = 0, fini = false, genre = genre or "dur", demande = 0, niv = 0, suit = suit == true, tour = tour or 0, vite = vite or 0, groupe = groupe or "" }
end
local function meuble(nom: string, x: number, y: number, z: number, tour: number, vue: number, groupe: string?): Piece
	return piece(nom, x, y, z, vue, "jeu", false, tour, 0, groupe)
end
local function cache(nom: string, x: number, y: number, z: number, r: number): Cache
	return { nom = nom, x = x, y = y, z = z, r = r }
end
local PIECES: { Piece } = {
	piece("tower_ext_00", -11, -7.27, 22.41, 3500),
	piece("tower_ext_01", 3.87, -20.21, 22.62, 3500),
	piece("tower_ext_02", 10, 12.49, 28.58, 3500),
	piece("tower_ext_03", -14.74, -11.05, 64.84, 3500),
	piece("tower_ext_04", -7.24, -18.24, 65.17, 3500),
	piece("tower_ext_05", -1.29, 14.38, 64.88, 3500),
	piece("tower_ext_06", -21.47, -11.36, 101.81, 3500),
	piece("tower_ext_07", -20.66, 14.38, 106.67, 3500),
	piece("tower_ext_08", -41.2, -6.45, 159.57, 3500),
	piece("tower_ext_09", -40.78, 11.34, 142.32, 3500),
	piece("tower_ext_10", -5.03, -11.95, 44.75, 3500),
	piece("tower_ext_11", -1.36, 11.65, 50.58, 3500),
	piece("tower_ext_12", -26.2, -6.93, 127.96, 3500),
	piece("tower_ext_13", -26.65, 10.68, 120.33, 3500),
	piece("tower_ext_14", -15.79, -12.2, 25.1, 3500),
	piece("tower_ext_15", -16.74, 12.4, 25.1, 3500),
	piece("tower_ext_16", -20.92, -10.06, 62.75, 3500),
	piece("tower_ext_17", -21.47, 12.4, 62.75, 3500),
	piece("tower_ext_18", -17.7, -6.37, 106.39, 3500),
	piece("tower_ext_19", -18.42, 11.37, 109.19, 3500),
	piece("tower_ext_20", -33.62, -5.51, 149.83, 3500),
	piece("tower_ext_21", -4.72, -5.51, 137.66, 3500),
	piece("tower_ext_22", -33.77, 11.37, 141.33, 3500),
	piece("tower_ext_23", -4.74, 8.76, 136.36, 3500),
	piece("tower_ext_24", -15.98, -11.79, 22.44, 3500),
	piece("tower_ext_25", -16.22, 11.4, 22.44, 3500),
	piece("tower_ext_26", -20.74, -9.79, 64.74, 3500),
	piece("tower_ext_27", -20.88, 11.4, 64.74, 3500),
	piece("tower_ext_28", -27.73, -6.81, 106.39, 3500),
	piece("tower_ext_29", -27.97, 11.39, 107.05, 3500),
	piece("tower_ext_30", -15.12, -5.67, 150.35, 3500),
	piece("tower_ext_31", -27.15, 10.68, 141.1, 3500),
	piece("tower_ext_32", -18.48, -13, -2, 3500),
	piece("tower_ext_33", -18.48, 12.75, -2, 3500),
	piece("tower_ext_34", -25.5, -13.88, 138.45, 3500),
	piece("tower_ext_35", -41.13, 18.46, 132.05, 3500),
	piece("tower_ext_miroir", -21, 0.05, 140.34, 3500, "miroir"),
	piece("tower_ext_36", -5.99, 0.17, 139.33, 700),
	piece("tower_int_coque_beton_1", 22.05, 0.45, -1.83, 3500),
	piece("tower_int_coque_beton_2", -33.15, 3.08, 6.15, 3500),
	piece("tower_int_coque_beton_3", 4, -24.67, 6.15, 3500),
	piece("tower_int_coque_laque_1", -19.67, -12.8, 6.21, 3500),
	piece("tower_int_coque_laque_2", -18.9, 10.32, 6.21, 3500),
	piece("tower_int_coque_laque_3", 4.25, -12.57, 6.28, 3500),
	piece("tower_int_coque_laque_4", 3.25, 10.32, 6.28, 3500),
	piece("tower_int_coque_marbre_blanc_1", -20.04, -12.8, 2.71, 3500),
	piece("tower_int_coque_marbre_blanc_2", -19.85, 10.18, 2.71, 3500),
	piece("tower_int_coque_marbre_blanc_3", 4.18, -12.65, 0.01, 3500),
	piece("tower_int_coque_marbre_blanc_4", 3.43, 9.9, 0.01, 3500),
	piece("tower_int_coque_marbre_noir_1", 14.48, 0.45, 0.01, 3500),
	piece("tower_int_coque_marbre_noir_2", -11.5, 20.27, 6.15, 3500),
	piece("tower_int_coque_marbre_noir_3", -5.53, 0.45, 4.32, 3500),
	piece("tower_int_coque_metal_1", -17.93, 2.33, 6.16, 3500),
	piece("tower_int_coque_metal_2", 6.48, -12.38, 6.22, 3500),
	piece("tower_int_coque_metal_3", 6.48, 10.21, 6.22, 3500),
	piece("tower_int_coque_noyer_1", -8.87, 20.28, 5.99, 3500),
	piece("tower_int_coque_noyer_2", -32.93, 3.51, 6.16, 3500),
	piece("tower_int_coque_noyer_3", -10.83, -8.09, 6.15, 3500),
	piece("tower_int_terrasse_dalle_t_1", -33.06, 0.4, 132.02, 3500),
	piece("tower_int_terrasse_dalle_t_2", 6.18, 9.02, 130.96, 3500),
	piece("tower_int_terrasse_dalle_t_3", 6.18, -8.04, 130.96, 3500),
	piece("tower_int_terrasse_laque_1", 6.06, -0.46, 133.18, 3500),
	piece("tower_int_terrasse_marbre_noir_1", -2.6, -3.17, 132.15, 3500),
	piece("tower_int_terrasse_marbre_noir_2", -2.6, 6.22, 132.38, 3500),
	piece("tower_int_terrasse_metal_1", -11.32, -10.03, 133.35, 3500),
	piece("tower_int_terrasse_metal_2", 1.17, -7.92, 132.85, 3500),
	piece("tower_int_terrasse_metal_3", -14.34, 10.23, 133.35, 3500),
	piece("tower_int_terrasse_metal_4", 1.17, 8.53, 132.85, 3500),
	piece("tower_int_terrasse_noyer_1", -10.34, 8.55, 132.2, 3500),
	piece("tower_int_terrasse_noyer_2", -2.4, 8.55, 133.68, 3500),
	piece("tower_int_terrasse_panneau_1", -30.06, 0.2, 132, 3500),
	piece("tower_int_terrasse_panneau_2", 6.19, 9.03, 131.22, 3500),
	piece("tower_int_terrasse_panneau_3", 7.21, -2.42, 131.23, 3500),
	piece("tower_int_terrasse_panneau_4", 5.98, -9.13, 132.4, 3500),
	piece("tower_int_terrasse_piste_1", 12.9, 0.4, 133, 3500),
	piece("tower_int_terrasse_tole_1", -7.92, -3.87, 132.52, 3500),
	piece("tower_int_neon_neon", -35.38, -16.49, 137.67, 3500, "lum"),
	piece("tower_int_terrasse_blanc", -4.45, 0.28, 134.43, 3500, "lum"),
	piece("tower_int_terrasse_chaud", 5.46, 0.4, 132.84, 3500, "lum"),
	piece("tower_int_terrasse_bleu", 3.18, -1.31, 133.45, 3500, "lum"),
	piece("tower_int_terrasse_braise", -2.7, 8.45, 132.63, 3500, "lum"),
	piece("tower_int_terrasse_neon", 13.38, 0.45, 133.01, 3500, "lum"),
	piece("tower_int_bureaux", -15.56, -1.86, 92.23, 3500, "lum"),
	piece("tower_int_terrasse_vitre", -4.9, 0.32, 132.73, 3500, "vitre"),
}
local DEDANS: { Piece } = { -- l'accueil, le dernier etage, leurs lampes et leurs vitres : poses seulement quand on est pres
	piece("tower_int_gaine_beton_1", -28.6, 14, 64.94, 260, "dur"),
	piece("tower_int_gaine_marbre_noir_1", -28.6, 14, 124.15, 260, "dur"),
	piece("tower_int_gaine_metal_1", -28.6, 14, 74.58, 260, "dur"),
	piece("tower_int_hall_marbre_blanc_1", -10.35, 2.82, 2.74, 750, "dur"),
	piece("tower_int_hall_marbre_noir_1", -18.48, 5.25, 1.47, 750, "dur"),
	piece("tower_int_hall_marbre_noir_2", -2.85, 0.44, 0.38, 750, "dur"),
	piece("tower_int_hall_metal_1", -4.1, -20.3, 7.5, 750, "dur"),
	piece("tower_int_hall_metal_2", 6.29, 7.74, 6.17, 750, "dur"),
	piece("tower_int_hall_metal_3", -17.91, -2.23, 6, 750, "dur"),
	piece("tower_int_hall_metal_4", -20.1, 14.98, 6.17, 750, "dur"),
	piece("tower_int_hall_noyer_1", -11.24, 0.45, 0.74, 750, "dur"),
	piece("tower_int_hall_tapis_1", 4.4, 14.4, 0.03, 750, "dur"),
	piece("tower_int_haut_beton_1", -34.97, 0, 139.55, 750, "dur"),
	piece("tower_int_haut_laque_1", -21.5, -7.85, 139.57, 750, "dur"),
	piece("tower_int_haut_laque_2", -21.5, 7.85, 139.57, 750, "dur"),
	piece("tower_int_haut_marbre_blanc_1", -26.5, 0, 136.82, 750, "dur"),
	piece("tower_int_haut_marbre_blanc_2", -14.8, 0, 136.82, 750, "dur"),
	piece("tower_int_haut_marbre_noir_1", -27.75, 0, 137.36, 750, "dur"),
	piece("tower_int_haut_metal_1", -30.87, 0, 139.55, 750, "dur"),
	piece("tower_int_haut_metal_2", -17.36, -7.87, 139.55, 750, "dur"),
	piece("tower_int_haut_metal_3", -17.45, 7.87, 139.55, 750, "dur"),
	piece("tower_int_haut_noyer_1", -22.84, 1.6, 139.25, 750, "dur"),
	piece("tower_int_haut_tapis_1", -13.6, -6.8, 136.86, 750, "dur"),
	piece("tower_int_cabine", -28.6, 14, 0.02, 200, "cabine", true),
	piece("tower_int_cabine_blanc", -28.6, 14, 0.02, 200, "lum", true),
	piece("tower_int_gaine_blanc", -28.6, 15.24, 65.38, 260, "lum"),
	piece("tower_int_gaine_bleu", -28.6, 15.17, 74.61, 260, "lum"),
	piece("tower_int_hall_blanc", -10.72, 6.38, 6.15, 750, "lum"),
	piece("tower_int_hall_chaud", -7.3, -1.55, 6.16, 750, "lum"),
	piece("tower_int_hall_bleu", -7.05, 2.84, 6.16, 750, "lum"),
	piece("tower_int_hall_neon", -1.79, 8.61, 5.23, 750, "lum"),
	piece("tower_int_haut_blanc", -22.4, 0, 139.58, 750, "lum"),
	piece("tower_int_haut_chaud", -20.61, 0, 139.83, 750, "lum"),
	piece("tower_int_haut_bleu", -25.29, 1.56, 138.08, 750, "lum"),
	piece("tower_int_hall_ecrans", -6.22, 8.65, 3.69, 250, "lum"),
	piece("tower_int_haut_ecrans", -22.55, -5.29, 138.34, 250, "lum"),
	piece("tower_int_haut_holo", -22.4, 0, 137.83, 90, "lum", false, 0, 14),
	piece("tower_int_hall_holo", 0, 0.5, 0.8, 140, "lum", false, 0, 10),
	piece("tower_int_hall_facade", 11.39, -2.57, 6.22, 750, "vitre"),
	piece("tower_int_hall_givre", -8.58, -2.57, 3.29, 750, "vitre"),
	piece("tower_int_hall_vitre", -11.65, 1.96, 6.15, 750, "vitre"),
	piece("tower_int_hall_vitrine", -7.6, 0.4, 1.7, 750, "vitre"),
	piece("tower_int_haut_facade", -17.95, 0, 139.51, 750, "vitre"),
	piece("tower_int_haut_givre", -19.05, 0, 135.66, 750, "vitre"),
	piece("tower_int_haut_vitre", -28.6, 14.18, 133.36, 750, "vitre"),
	piece("tower_int_haut_vitrine", -23.5, 0, 138.18, 750, "vitre"),
}
-- Ce qui n'est la que si on est tout pres : les armures, puis les meubles du jeu. Un etage a la fois, pour garder la memoire de la carte graphique.
local SALLES: { Salle } = {
	{ nom = "accueil", bas = -10, haut = 60, arret = 1, petit = false, voulu = false, sans = 0, dit = false, secours = false, liste = {
	piece("tower_int_armure_accueil_cuivre", -7.60119, -7.20006, 0.470108, 130, "armure", false, 93.018),
	piece("tower_int_armure_accueil_rouge", -7.60119, 8, 0.470108, 130, "armure", false, 90),
	meuble("prop_am_sofa_curved_bk04_01a", 4.25, 13, 0.03, 180, 120, "hall_salon"),
	meuble("veg_pot_bamboo_int_lrg_01", 12.2, 18.5, 0.03, 0, 120),
	meuble("veg_pot_bamboo_int_lrg_01", -31.3, 18.3, 0.03, 90, 120),
	meuble("mint_bar_shelving_01a", -6.4, -18.905, 0.03, 90, 120),
	meuble("mint_bar_shelving_01a", -6.4, -21.915, 0.03, 90, 120),
	meuble("veg_pot_snakeplant_int_07", 6.3, -6.9, 0.03, 0, 120),
	meuble("veg_pot_snakeplant_int_07", 6.3, 7.9, 0.03, 140, 120),
	meuble("veg_pot_snakeplant_int_07", -5.5, -24, 0.03, 0, 120),
	meuble("veg_pot_birdsofpara_int_05", 12.4, -13.4, 0.03, 0, 120),
	meuble("veg_pot_yucca_int_01", -14, -9.3, 0.03, 0, 120),
	meuble("veg_pot_majesty_palm_int_02", -6.1, 18.9, 0.03, 30, 120),
	meuble("mint_lobby_bench_int_01a", -8.95, 16.9, 0.03, 0, 120),
	meuble("mint_lobby_bench_int_01a", -3.6, 16.9, 0.03, 0, 120),
	meuble("mint_head_sculpture_hotel_01a", 0.6, -9.4, 0.03, 165, 120),
	meuble("mint_bar_01d", -4.15, -21.6, 0.03, 270, 120, "hall_cafe"),
	meuble("mint_bar_01d", -4.15, -19.8, 0.03, 270, 120, "hall_cafe"),
	meuble("mint_bar_01d", -4.15, -18, 0.03, 270, 120, "hall_cafe"),
	meuble("veg_pot_grass_tall_lrg_01", 17.65, -6.3, 0.12, 279, 120),
	meuble("veg_pot_grass_tall_lrg_01", 17.65, -4.9, 0.12, 17, 120),
	meuble("veg_pot_grass_tall_lrg_01", 17.65, 5.8, 0.12, 46, 120),
	meuble("veg_pot_grass_tall_lrg_01", 17.65, 7.2, 0.12, 144, 120),
	meuble("prop_am_table_coffee_35a", 4.4, 15.05, 0.03, 0, 120),
	meuble("prop_am_table_coffee_35a", 6.6, -20, 0.03, 0, 120),
	meuble("mint_bar_01c", -4.15, -23.1, 0.03, 270, 120),
	meuble("prop_am_chair_arm_19a", 10.3, -8.45, 0.03, 337, 70),
	meuble("prop_am_chair_arm_19a", 10.75, -11.7, 0.03, 215.7, 70),
	meuble("prop_am_chair_arm_19a", 7.95, -9.8, 0.03, 79.7, 70),
	meuble("prop_am_table_modern_bk04_01a", 1.6, -17.6, 0.03, 0, 70),
	meuble("prop_am_table_modern_bk04_01a", 1.6, -22.2, 0.03, 0, 70),
	meuble("prop_am_chair_office_06a", -12.157, -0.994, 0.03, 60, 70),
	meuble("prop_am_chair_office_06a", -11.85, 0.45, 0.03, 99, 70),
	meuble("prop_am_chair_office_06a", -12.157, 1.894, 0.03, 102, 70),
	meuble("prop_am_chair_modern_09a", 3, 17.2, 0.03, 31.3, 70),
	meuble("prop_am_chair_modern_09a", 5.8, 17.2, 0.03, 328.7, 70),
	meuble("prop_am_chair_modern_40a", 7.788, -19.168, 0.03, 305, 70),
	meuble("prop_am_chair_modern_40a", 5.768, -18.812, 0.03, 35, 70),
	meuble("prop_am_chair_modern_40a", 5.412, -20.832, 0.03, 125, 70),
	meuble("prop_am_chair_modern_40a", 7.432, -21.188, 0.03, 215, 70),
	meuble("prop_am_chair_modern_40a", 11.075, -22.077, 0.03, 330, 70),
	meuble("prop_am_chair_modern_40a", 9.707, -23.225, 0.03, 110, 70),
	meuble("prop_am_chair_modern_40a", 10.077, -16.525, 0.03, 60, 70),
	meuble("prop_am_chair_modern_40a", 11.225, -17.893, 0.03, 200, 70),
	meuble("prop_am_chair_stool_27a", -2.95, -22.9, 0.03, 279, 70),
	meuble("prop_am_chair_stool_27a", -2.95, -21.85, 0.03, 263, 70),
	meuble("prop_am_chair_stool_27a", -2.95, -20.8, 0.03, 270, 70),
	meuble("prop_am_chair_stool_27a", -2.95, -19.75, 0.03, 282, 70),
	meuble("prop_am_chair_stool_27a", -2.95, -18.7, 0.03, 265, 70),
	meuble("prop_am_chair_stool_27a", 2.277, -17.354, 0.03, 290, 70),
	meuble("prop_am_chair_stool_27a", 1.048, -17.137, 0.03, 50, 70),
	meuble("prop_am_chair_stool_27a", 1.475, -18.309, 0.03, 170, 70),
	meuble("prop_am_chair_stool_27a", 1.786, -21.505, 0.03, 345, 70),
	meuble("prop_am_chair_stool_27a", 0.905, -22.386, 0.03, 105, 70),
	meuble("prop_am_chair_stool_27a", 2.109, -22.709, 0.03, 225, 70),
	meuble("prop_am_coffee_machine_02a", -6.05, -20.95, 0.93, 90, 70),
	meuble("prop_am_coffee_machine_02a", -6.05, -22.4, 0.93, 90, 70),
	meuble("prop_am_table_coffee_36a", 9.6, -10.1, 0.03, 0, 70),
	meuble("prop_am_table_coffee_36a", 10.6, -22.9, 0.03, 0, 70),
	meuble("prop_am_table_coffee_36a", 10.9, -17, 0.03, 0, 70),
	meuble("veg_pot_orchid_int_01", -6.24, -18.2, 2.3, 90, 70),
	meuble("prop_am_orn_dancer_01a", 9.6, -10.1, 0.48, 40, 70),
	meuble("prop_am_pc_keyboard_01a", -11.344, -1.356, 0.76, 246, 70),
	meuble("prop_am_pc_keyboard_01a", -10.96, 0.45, 0.76, 270, 70),
	meuble("prop_am_pc_keyboard_01a", -11.344, 2.256, 0.76, 294, 70),
	meuble("prop_am_coffee_grinder_01a", -6.05, -20.35, 0.93, 90, 70),
	meuble("prop_am_cup_paper_stack_01a", -6.05, -19.7, 0.93, 180, 70),
	meuble("prop_am_cup_paper_stack_01a", -6.24, -19.6, 1.84, 90, 70),
	meuble("prop_am_cup_paper_stack_01a", -6.24, -21.5, 1.84, 90, 70),
	meuble("prop_am_cup_paper_stack_01a", -3.9, -23.2, 1.08, 0, 70),
	meuble("prop_am_orn_modern_02a", 4.6, 15.15, 0.48, 20, 70),
	meuble("veg_pot_bonsai_int_01", 4.1, 14.85, 0.48, 0, 70),
	meuble("prop_am_cake_dome_01a", -3.88, -17.75, 1.08, 0, 40),
	meuble("prop_am_cake_dome_01a", -3.88, -18.3, 1.08, 0, 40),
	meuble("prop_am_glass_stack_03a", -6.24, -18.4, 1.84, 90, 40),
	meuble("prop_am_glass_stack_03a", -6.24, -22.7, 1.84, 90, 40),
	meuble("prop_am_phone_desk_01a", -10.986, -0.946, 0.76, 246, 40),
	meuble("prop_am_phone_desk_01a", -11.409, 2.796, 0.76, 294, 40),
	meuble("prop_am_cup_mug_stack_01a", -6.05, -19.1, 0.93, 90, 40),
	meuble("prop_am_cup_mug_stack_01a", -6.05, -18.6, 0.93, 98, 40),
	meuble("prop_am_cup_mug_stack_01a", -6.24, -17.9, 1.39, 90, 40),
	meuble("prop_am_cup_mug_stack_01a", -6.24, -19, 1.39, 90, 40),
	meuble("prop_am_cup_mug_stack_01a", -6.24, -21.1, 1.39, 90, 40),
	meuble("prop_am_cup_mug_stack_01a", -6.24, -22.6, 1.39, 90, 40),
	meuble("prop_am_cup_mug_stack_01a", -3.9, -22, 1.08, 90, 40),
	meuble("prop_am_glass_stack_01a", -6.05, -18, 0.93, 90, 40),
	meuble("prop_am_glass_stack_01a", -6.24, -19.8, 1.39, 90, 40),
	meuble("prop_am_pc_mouse_01a", -11.515, -1.74, 0.76, 246, 40),
	meuble("prop_am_pc_mouse_01a", -10.96, 0.03, 0.76, 270, 40),
	meuble("prop_am_pc_mouse_01a", -11.173, 1.872, 0.76, 294, 40),
	meuble("prop_am_pen_holder_01a", -10.8, 0.97, 0.76, 270, 40),
	}, reserve = {
	piece("tower_int_secours_hall_cafe_poli", -4.9, -20.4, 1.72, 750, "secours", false, 0, 0, "hall_cafe"),
	piece("tower_int_secours_hall_cafe_metal", -6.22, -20.4, 2.44, 750, "secours", false, 0, 0, "hall_cafe"),
	piece("tower_int_secours_hall_salon_poli", -7.26, -3.09, 0.48, 750, "secours", false, 0, 0, "hall_salon"),
	piece("tower_int_secours_hall_salon_mat", -7.66, -2.78, 1.87, 750, "secours", false, 0, 0, "hall_salon"),
	piece("tower_int_secours_hall_salon_metal", -0.42, -4.23, 0.68, 750, "secours", false, 0, 0, "hall_salon"),
	} },
	{ nom = "dernier etage", bas = 60, haut = 200, arret = 3, petit = false, voulu = false, sans = 0, dit = false, secours = false, liste = {
	piece("tower_int_armure_haut_argent", -30.3589, 9.20355, 137.17, 170, "armure", false, 44.861),
	piece("tower_int_armure_haut_bleu", -32.1145, 6.5348, 137.17, 170, "armure", false, 59.09),
	piece("tower_int_armure_haut_vert", -33.2218, 3.39072, 137.17, 170, "armure", false, 74.249),
	piece("tower_int_armure_haut_rouge", -33.6, 1.55383e-15, 137.17, 170, "armure", false, 90),
	piece("tower_int_armure_haut_blanc", -33.2218, -3.39072, 137.17, 170, "armure", false, 105.751),
	piece("tower_int_armure_haut_noir", -32.1145, -6.5348, 137.17, 170, "armure", false, 120.91),
	piece("tower_int_armure_haut_violet", -30.3589, -9.20355, 137.17, 170, "armure", false, 135.139),
	piece("tower_int_casque_haut_noir", -24.3746, -6.4, 138.101, 170, "armure", false, 90),
	piece("tower_int_casque_haut_turquoise", -22.5746, -7.2, 138.101, 170, "armure", false, 90),
	piece("tower_int_casque_haut_blanc", -24.3746, 6.4, 138.101, 170, "armure", false, 90),
	piece("tower_int_casque_haut_cuivre", -22.5746, 7.2, 138.101, 170, "armure", false, 90),
	meuble("prop_am_sofa_curved_bk04_01a", -15.1, -6.65, 136.85, 90, 120, "haut_salon"),
	meuble("mint_bar_shelving_01a", -15.4, 14.75, 136.85, 0, 120),
	meuble("mint_bar_shelving_01a", -12.39, 14.75, 136.85, 0, 120),
	meuble("prop_am_light_floor_arc_01a", -17.25, -8.35, 136.85, 90, 120),
	meuble("prop_am_piano_01a", -20.4, 12.1, 136.85, 25, 120),
	meuble("veg_pot_yucca_int_01", -9.3, 8, 136.85, 120, 120),
	meuble("veg_pot_majesty_palm_int_02", -9.4, -14.3, 136.85, 0, 120),
	meuble("mint_bar_01d", -15.7, 10.95, 136.85, 180, 120, "haut_bar"),
	meuble("mint_bar_01d", -13.9, 10.95, 136.85, 180, 120, "haut_bar"),
	meuble("mint_bar_01d", -12.1, 10.95, 136.85, 180, 120, "haut_bar"),
	}, reserve = {
	piece("tower_int_secours_haut_bar_poli", -13.9, 12.43, 138.11, 750, "secours", false, 0, 0, "haut_bar"),
	piece("tower_int_secours_haut_bar_mat", -13.9, 14.43, 138.37, 750, "secours", false, 0, 0, "haut_bar"),
	piece("tower_int_secours_haut_bar_metal", -13.9, 14.53, 138.16, 750, "secours", false, 0, 0, "haut_bar"),
	piece("tower_int_secours_haut_salon_poli", -14.8, 0, 137.12, 750, "secours", false, 0, 0, "haut_salon"),
	piece("tower_int_secours_haut_salon_mat", -14.61, 0.06, 137.95, 750, "secours", false, 0, 0, "haut_salon"),
	piece("tower_int_secours_haut_salon_metal", -14.89, 2.47, 138.12, 750, "secours", false, 0, 0, "haut_salon"),
	} },
	{ nom = "terrasse", bas = 60, haut = 200, arret = 2, petit = false, voulu = false, sans = 0, dit = false, secours = false, liste = {
	piece("tower_int_armure_haut_blanc", -5.7, -8.9, 132.32, 170, "armure", false, 180),
	piece("tower_int_armure_haut_bleu", 0.3, -8.9, 132.32, 170, "armure", false, 180),
	meuble("prop_am_sofa_curved_bk04_01b", -2.7, 10.5, 132.2, 0, 120),
	meuble("mint_bar_shelving_01a", -11.6, 12.42, 132.2, 0, 120),
	meuble("veg_pot_snakeplant_int_07", -14.1, -4.6, 132.2, 0, 120),
	meuble("veg_pot_birdsofpara_int_05", -5.8, 11.9, 132.2, 80, 120),
	meuble("veg_pot_yucca_int_01", 1.15, -4.75, 132.2, 120, 120),
	meuble("veg_pot_majesty_palm_int_02", 0.3, 11.9, 132.2, 0, 120),
	meuble("veg_pot_areca_int_01", -14.05, 5.45, 132.2, 0, 120),
	meuble("mint_bar_01d", -13.4, 9.9, 132.2, 180, 120),
	meuble("mint_bar_01d", -11.6, 9.9, 132.2, 180, 120),
	meuble("mint_bar_01d", -9.8, 9.9, 132.2, 180, 120),
	meuble("veg_pot_grass_tall_lrg_01", 0.4, 5.3, 132.2, 40, 120),
	meuble("veg_pot_grass_tall_lrg_01", -7.9, 5.6, 132.2, 200, 120),
	meuble("veg_pot_grass_tall_lrg_01", -8, -4.8, 132.2, 70, 120),
	meuble("prop_am_toolbox_05a", -14, -8.2, 132.2, 90, 120),
	meuble("prop_am_chair_arm_19a", -5.45, 8.55, 132.2, 87.9, 70),
	meuble("prop_am_chair_arm_19a", 0.05, 8.55, 132.2, 272.1, 70),
	meuble("prop_am_table_modern_bk04_01a", -11.2, 6.3, 132.2, 0, 70),
	meuble("prop_am_chair_modern_09a", -3.85, 6.7, 132.2, 152.3, 70),
	meuble("prop_am_chair_modern_09a", -1.55, 6.7, 132.2, 207.7, 70),
	meuble("prop_am_bar_display_spirits_01b", -12.35, 12.12, 133.1, 0, 70),
	meuble("prop_am_toolbox_04a", -13.35, -11.1, 133.13, 180, 70),
	meuble("prop_am_bar_display_spirits_01a", -10.88, 12.27, 133.56, 90, 70),
	meuble("prop_am_bar_display_spirits_01a", -11.55, 12.27, 134.01, 90, 70),
	meuble("prop_am_chair_stool_27a", -13.2, 8.92, 132.2, 188, 70),
	meuble("prop_am_chair_stool_27a", -11.6, 8.92, 132.2, 168, 70),
	meuble("prop_am_chair_stool_27a", -10, 8.92, 132.2, 194, 70),
	meuble("prop_am_chair_stool_27a", -10.523, 6.546, 132.2, 290, 70),
	meuble("prop_am_chair_stool_27a", -11.752, 6.763, 132.2, 50, 70),
	meuble("prop_am_chair_stool_27a", -11.325, 5.591, 132.2, 170, 70),
	meuble("prop_am_table_coffee_36a", -2.7, 6.5, 132.2, 0, 70),
	meuble("prop_am_tool_bench_vice_01a", -11.8, -11.1, 133.13, 180, 70),
	meuble("prop_am_champagne_bleuterd_cooler_01a", -2.7, 6.5, 132.65, 0, 40),
	}, reserve = {} },
	{ nom = "petites choses du dernier etage", bas = 60, haut = 200, arret = 3, petit = true, voulu = false, sans = 0, dit = false, secours = false, liste = { -- seulement quand on y est
	meuble("prop_am_server_06a", -32.6, 14.9, 136.85, 0, 120),
	meuble("prop_am_cctv_wall_01a", -31.6, -15.4, 136.85, 180, 120),
	meuble("veg_pot_snakeplant_int_07", -9.2, 14.2, 136.85, 40, 120),
	meuble("veg_pot_birdsofpara_int_05", -23.6, 14.4, 136.85, 80, 120),
	meuble("prop_am_bk04_apt1b_desk_01a", -11.8, 4.6, 136.85, 90, 120),
	meuble("veg_pot_areca_int_01", -18, -14.6, 136.85, 0, 120),
	meuble("prop_am_table_coffee_35a", -12.75, -6.8, 136.85, 0, 120),
	meuble("prop_am_table_modern_02a", -31.6, -14.1, 136.85, 180, 120),
	meuble("prop_am_chair_office_10a", -10.75, 4.5, 136.85, 278, 70),
	meuble("prop_am_chair_office_06a", -31.55, -13.25, 136.85, 7, 70),
	meuble("prop_am_chair_modern_19a", -12.35, -0.55, 136.85, 66.8, 70),
	meuble("prop_am_chair_modern_19a", -11.6, -3.35, 136.85, 135.8, 70),
	meuble("prop_am_bar_display_spirits_01b", -16.15, 14.45, 137.75, 0, 70),
	meuble("prop_am_bar_display_spirits_01b", -13.14, 14.45, 137.75, 0, 70),
	meuble("prop_am_toolbox_04a", -24.35, -12.3, 136.85, 180, 70),
	meuble("prop_am_toolbox_04a", -20.65, -12.3, 136.85, 180, 70),
	meuble("prop_am_piano_bench_01a", -19.8, 10.813, 136.85, 25, 70),
	meuble("prop_am_bar_display_spirits_01a", -16.02, 14.6, 138.21, 90, 70),
	meuble("prop_am_bar_display_spirits_01a", -14.68, 14.6, 138.21, 90, 70),
	meuble("prop_am_bar_display_spirits_01a", -15.35, 14.6, 138.66, 90, 70),
	meuble("prop_am_bar_display_spirits_01a", -16.06, 14.6, 139.12, 90, 70),
	meuble("prop_am_bar_display_spirits_01a", -14.7, 14.6, 139.12, 90, 70),
	meuble("prop_am_bar_display_spirits_01a", -13.01, 14.6, 138.21, 90, 70),
	meuble("prop_am_bar_display_spirits_01a", -11.67, 14.6, 138.21, 90, 70),
	meuble("prop_am_bar_display_spirits_01a", -12.34, 14.6, 138.66, 90, 70),
	meuble("prop_am_bar_display_spirits_01a", -13.05, 14.6, 139.12, 90, 70),
	meuble("prop_am_bar_display_spirits_01a", -11.69, 14.6, 139.12, 90, 70),
	meuble("prop_am_bar_fridge_03a", -10.6, 14.75, 136.85, 0, 70),
	meuble("prop_am_chair_stool_27a", -15.9, 9.95, 136.85, 166, 70),
	meuble("prop_am_chair_stool_27a", -14.9, 9.95, 136.85, 186, 70),
	meuble("prop_am_chair_stool_27a", -13.9, 9.95, 136.85, 180, 70),
	meuble("prop_am_chair_stool_27a", -12.9, 9.95, 136.85, 191, 70),
	meuble("prop_am_chair_stool_27a", -11.9, 9.95, 136.85, 172, 70),
	meuble("mint_table_side_marble_01a", -14.1, -2.95, 136.85, 0, 70),
	meuble("veg_pot_orchid_int_01", -16.35, 11.05, 137.9, 0, 70),
	meuble("prop_am_light_table_task_swing_01a", -12.05, 5.55, 137.6, 180, 70),
	meuble("prop_am_tool_bench_vice_01a", -20.05, -12.2, 137.77, 180, 70),
	meuble("prop_am_light_table_task_swing_01a", -23.4, -12.45, 137.77, 20, 70),
	meuble("prop_am_orn_dancer_01a", -14.1, -2.95, 137.45, 70, 70),
	meuble("prop_am_pc_keyboard_01a", -11.62, 4.25, 137.6, 90, 70),
	meuble("prop_am_pc_keyboard_01a", -31.6, -13.95, 137.6, 180, 70),
	meuble("veg_pot_bonsai_int_01", -12.95, -6.95, 137.3, 30, 70),
	meuble("prop_am_orn_modern_02a", -12.45, -6.55, 137.3, 200, 70),
	meuble("prop_am_tool_drill_01a", -20.75, -12.15, 137.77, 65, 70),
	meuble("prop_am_champagne_bleuterd_cooler_01a", -11.29, 14.42, 137.75, 0, 40),
	meuble("prop_am_champagne_bleuterd_cooler_01a", -11.55, 10.75, 137.9, 0, 40),
	meuble("prop_am_laptop_01a", -11.85, 5.12, 137.6, 76, 40),
	meuble("prop_am_laptop_01a", -22.5, -12.2, 137.77, 180, 40),
	meuble("prop_am_glass_stack_03a", -14.78, 14.4, 137.75, 352, 40),
	meuble("prop_am_glass_stack_03a", -16.35, 14.6, 138.66, 0, 40),
	meuble("prop_am_glass_stack_03a", -11.77, 14.4, 137.75, 352, 40),
	meuble("prop_am_glass_stack_03a", -11.44, 14.6, 138.66, 0, 40),
	meuble("prop_am_speaker_11a", -25.2, -12.45, 137.77, 160, 40),
	meuble("prop_am_phone_desk_01a", -11.8, 3.62, 137.6, 100, 40),
	meuble("prop_am_phone_desk_01a", -32.05, -14.05, 137.6, 170, 40),
	meuble("prop_am_glass_stack_01a", -15.25, 14.42, 137.75, 12, 40),
	meuble("prop_am_glass_stack_01a", -12.24, 14.42, 137.75, 12, 40),
	meuble("prop_am_shaker_cocktail_01a", -14.3, 14.42, 137.75, 0, 40),
	meuble("prop_am_shaker_cocktail_01a", -15.5, 11.15, 137.75, 0, 40),
	meuble("prop_am_glass_tumbler_01a", -12.95, 10.7, 137.9, 40, 40),
	meuble("prop_am_pc_mouse_01a", -11.62, 4.68, 137.6, 90, 40),
	meuble("prop_am_pc_mouse_01a", -31.2, -13.95, 137.6, 180, 40),
	meuble("prop_am_pen_holder_01a", -12.05, 3.75, 137.6, 0, 40),
	meuble("prop_am_drink_whiskey_01a", -14.05, 10.72, 137.9, 0, 40),
	}, reserve = {} },
}
local CACHES: { Cache } = { -- arbres et mobilier du jeu sous la tour
	cache("veg_tree_palm_sabal_med_01_imposter", -318.35, -417.14, 2.75, 1),
	cache("veg_bush_saw_palmetto_sap_03_imposter", -318.19, -415.16, 2.66, 2.64),
	cache("veg_bush_saw_palmetto_sap_03_imposter", -317.96, -413.47, 2.58, 1),
	cache("prefab_am_reflector_yellow_05", -315.39, -425.35, 2.9, 1),
	cache("veg_bush_saw_palmetto_sap_03", -318.19, -415.16, 2.66, 2.64),
	cache("veg_bush_saw_palmetto_sap_03", -317.96, -413.47, 2.58, 1),
	cache("veg_tree_live_oak_sml_ur_01_imposter", -275.97, -389.13, 2.11, 25.69),
	cache("veg_tree_mahogany_lrg_ur_01_imposter", -308.02, -394.89, 2.57, 19.02),
	cache("prop_am_barrier_metal1a_batch_slod", -267.88, -371.07, 3.23, 2),
	cache("prop_am_bin_05a_batchlod", -290.07, -394.54, 2.87, 22.27),
	cache("veg_bush_saw_palmetto_sap_01_imposter", -318.74, -416.44, 2.72, 2.3),
	cache("prefab_am_reflector_yellow_04", -309.61, -425.92, 2.95, 1),
	cache("veg_tree_palm_royal_med_03_imposter", -319.03, -415.91, 2.52, 1),
	cache("veg_tree_live_oak_med_01_imposter", -279.58, -388.82, 2.81, 10.03),
	cache("veg_tree_palm_sabal_med_02", -315.88, -414.16, 2.8, 1),
	cache("veg_tree_palm_sabal_med_01", -318.35, -417.14, 2.75, 1),
	cache("prefab_am_sign_route_us24_07i_batchlod", -300.12, -420.22, 2.47, 1),
	cache("veg_bush_saw_palmetto_sap_01", -318.74, -416.44, 2.72, 2.3),
	cache("prop_am_bin_02a_batchlod", -294.94, -398.42, 2.81, 18.33),
	cache("veg_tree_live_oak_sml_01_imposter", -281.46, -401.61, 2.15, 1),
	cache("veg_tree_live_oak_sml_01", -281.46, -401.61, 2.15, 1),
	cache("veg_tree_palm_coconut_sml_06_imposter", -316.08, -381, 2.11, 1),
	cache("veg_tree_live_oak_med_01", -279.58, -388.82, 2.81, 10.03),
	cache("prop_am_sign_reg_wrongway_01a_batchlod", -305.2, -420.4, 3.16, 1),
	cache("veg_tree_live_oak_med_ur_01_imposter", -288.98, -404.16, 2.49, 1),
	cache("veg_tree_palm_sabal_med_02_imposter", -315.88, -414.16, 2.8, 1),
	cache("veg_tree_palm_sabal_med_bend_01", -317.79, -416.24, 2.71, 1),
	cache("veg_tree_palm_royal_med_03", -319.03, -415.91, 2.52, 1),
	cache("prop_am_streetlight_10a_batchlod", -275.87, -379.97, 3.06, 1),
	cache("veg_tree_palm_royal_med_01_imposter", -316.3, -414.64, 2.71, 1),
	cache("veg_tree_palm_coconut_sml_06", -316.08, -381, 2.11, 1),
	cache("veg_tree_pigeonplum_med_01_imposter", -310.11, -414.07, 2.67, 1),
	cache("prop_am_sign_box_duotone_batch_slod", -305.24, -420.4, 5.31, 1),
	cache("veg_tree_palm_sabal_lrg_01", -318.88, -415.23, 2.65, 1),
	cache("veg_debris_royal_palm_dead_02", -320.39, -414.78, 2.65, 1),
	cache("veg_tree_palm_sabal_med_bend_01_imposter", -317.79, -416.24, 2.71, 1),
	cache("veg_tree_live_oak_sml_ur_01", -275.97, -389.13, 2.11, 25.69),
	cache("prop_cylinder_batch_slod", -294.94, -398.42, 2.81, 18.33),
	cache("veg_tree_pigeonplum_med_01", -310.11, -414.07, 2.67, 1),
	cache("prop_am_rub_litter_10a", -276.85, -387.58, 2.55, 22.98),
	cache("veg_tree_palm_royal_med_01", -316.3, -414.64, 2.71, 1),
	cache("veg_tree_palm_sabal_lrg_01_imposter", -318.88, -415.23, 2.65, 1),
	cache("prefab_am_sign_route_06_batch_slod", -300.08, -420.23, 2.41, 1),
	cache("veg_tree_palm_coconut_med_04_imposter", -315.4, -379.05, 2.05, 2.12),
	cache("prop_am_streetlight_04a_batchlod", -306.68, -419.42, 3.02, 1),
	cache("veg_tree_mahogany_sml_ur_01_imposter", -262.08, -378.61, 2.23, 7.25),
	cache("veg_tree_mahogany_lrg_ur_01", -308.02, -394.89, 2.57, 19.02),
	cache("veg_tree_live_oak_med_ur_01", -288.98, -404.16, 2.49, 1),
	cache("prop_duotone_cylinder_batch_slod", -290.03, -394.52, 3.12, 22.24),
	cache("veg_tree_palm_coconut_med_04", -315.4, -379.05, 2.05, 2.12),
	cache("prop_am_barrier_metal_01a_batchlod", -267.88, -371.07, 3.21, 2),
	cache("prop_am_bikerack_02a_batchlod", -312.69, -411.91, 2.63, 2.59),
	cache("prop_am_rub_litter_08b", -271.79, -369.88, 3.55, 1),
	cache("prop_am_bollard_07a_batchlod", -308.21, -420.28, 3.09, 3.08),
	cache("veg_tree_mahogany_sml_ur_01", -262.08, -378.61, 2.23, 7.25),
	cache("prop_am_barrier_metal1a", -267.88, -371.07, 3.23, 2),
	cache("prop_am_bin_05a", -290.07, -394.54, 2.87, 22.27),
	cache("prefab_am_sign_route_us24_07i", -300.12, -420.22, 2.47, 1),
	cache("prop_am_bin_02a", -294.94, -398.42, 2.81, 18.33),
	cache("prop_am_sign_reg_wrongway_01a", -305.2, -420.4, 3.16, 1),
	cache("prop_am_streetlight_10a", -275.87, -379.97, 3.06, 1),
	cache("prop_am_sign_box_duotone", -305.24, -420.4, 5.31, 1),
	cache("prefab_am_sign_route_06", -300.08, -420.23, 2.41, 1),
	cache("prop_am_streetlight_04a", -306.68, -419.42, 3.02, 1),
	cache("prop_am_barrier_metal_01a", -267.88, -371.07, 3.21, 2),
	cache("prop_am_bikerack_02a", -312.69, -411.91, 2.63, 2.59),
	cache("prop_am_bollard_07a", -308.21, -420.28, 3.09, 3.08),
}
local VEGETATION: { V } = { -- ronds sans vegetation, qui couvrent l'esplanade
	{ -43.562, -19.917, -1.7, 13.3 },
	{ -43.562, -1.75, -1.7, 13.3 },
	{ -43.562, 16.417, -1.7, 13.3 },
	{ -25.688, -19.917, -1.7, 13.3 },
	{ -25.688, -1.75, -1.7, 13.3 },
	{ -25.688, 16.417, -1.7, 13.3 },
	{ -7.812, -19.917, -1.7, 13.3 },
	{ -7.812, -1.75, -1.7, 13.3 },
	{ -7.812, 16.417, -1.7, 13.3 },
	{ 10.062, -19.917, -1.7, 13.3 },
	{ 10.062, -1.75, -1.7, 13.3 },
	{ 10.062, 16.417, -1.7, 13.3 },
	{ 23.2, 0.45, -2.3, 9.5 },
}
local SONDES: { Sonde } = {
	{ nom = "esplanade", a = { -49, -26, 5 }, b = { -49, -26, -1 }, touche = { -49, -26, 0 } },
	{ nom = "facade vitree", a = { 40, -10, 40 }, b = { 0, -10, 40 }, touche = { 7.22, -10, 40 } },
	{ nom = "mur du A", a = { -20, -45, 60 }, b = { -20, 0, 60 }, touche = { -20, -14.76, 60 } },
	{ nom = "arriere", a = { -70, 2, 30 }, b = { -20, 2, 30 }, touche = { -48.058, 2, 30 } },
	{ nom = "terrasse", a = { 14, 0, 140 }, b = { 14, 0, 125 }, touche = { 14, 0, 133 } },
	{ nom = "toit", a = { -12, 0, 175 }, b = { -12, 0, 130 }, touche = { -12, 0, 142.38 } },
}
local SONDES_DEDANS: { Sonde } = {
	{ nom = "sol de l'accueil", a = { 3, -7, 3 }, b = { 3, -7, -2 }, touche = { 3, -7, 0.03 } },
	{ nom = "grand escalier", a = { 23, 0.45, 6 }, b = { 23, 0.45, -6 }, touche = { 23, 0.45, -2.06 } },
	{ nom = "mezzanine", a = { -31, -5, 9 }, b = { -31, -5, 2 }, touche = { -31, -5, 5.42 } },
	{ nom = "vitre de l'accueil", a = { 25, -14, 3 }, b = { 5, -14, 3 }, touche = { 15.483, -14, 3 } },
	{ nom = "sol du dernier etage", a = { -20, -4, 140 }, b = { -20, -4, 134 }, touche = { -20, -4, 136.85 } },
}
local LAMPES: { V } = { -- vraies lumieres : place (x, y, z), portee, force de nuit, teinte
	{ -29.215, 7.877, 139.45, 5, 800, 255, 240, 219 },
	{ -30.658, 5.553, 139.45, 5, 800, 255, 240, 219 },
	{ -31.55, 2.867, 139.45, 5, 800, 255, 240, 219 },
	{ -31.85, 0, 139.45, 5, 800, 255, 240, 219 },
	{ -31.55, -2.867, 139.45, 5, 800, 255, 240, 219 },
	{ -30.658, -5.553, 139.45, 5, 800, 255, 240, 219 },
	{ -29.215, -7.877, 139.45, 5, 800, 255, 240, 219 },
	{ -23.85, -5.65, 139.1, 2.6, 260, 255, 240, 219 },
	{ -23.85, 5.65, 139.1, 2.6, 260, 255, 240, 219 },
	{ -22.05, -6.45, 139.1, 2.6, 260, 255, 240, 219 },
	{ -22.05, 6.45, 139.1, 2.6, 260, 255, 240, 219 },
	{ -26.5, 0, 141.4, 11, 1500, 255, 240, 219 },
	{ -18, -1, 141.4, 11, 1500, 255, 240, 219 },
	{ -26, -9.6, 141.4, 11, 1500, 255, 240, 219 },
	{ -26, 9.6, 141.4, 11, 1500, 255, 240, 219 },
	{ -13.4, -6.8, 140.6, 9, 1300, 255, 199, 140 },
	{ -13.9, 12.4, 140, 7, 1100, 255, 199, 140 },
	{ -12, 4.6, 140.4, 7, 1000, 255, 199, 140 },
	{ -22.5, -11.4, 139.9, 6, 900, 204, 230, 255 },
	{ -31.6, -13, 140, 6, 700, 204, 230, 255 },
	{ -31.4, 12.4, 140, 6, 600, 204, 230, 255 },
	{ 4.8, 0.45, 6.8, 14, 2600, 255, 240, 219 },
	{ -3.2, 0.45, 6.8, 14, 2600, 255, 240, 219 },
	{ -10.6, 0.45, 4.2, 8, 1500, 255, 199, 140 },
	{ -12.6, -6, 5.2, 8, 1200, 255, 240, 219 },
	{ -5.75, 8, 3, 5, 700, 255, 240, 219 },
	{ -5.75, -7.2, 3, 5, 700, 255, 240, 219 },
	{ 4.4, 14.6, 5, 11, 1900, 255, 199, 140 },
	{ -6, 15.6, 5.4, 11, 1700, 255, 240, 219 },
	{ -22, 14, 4.6, 11, 1700, 255, 240, 219 },
	{ -22, -4, 3.9, 10, 1300, 255, 199, 140 },
	{ -5, -20.4, 3.4, 7, 1100, 255, 199, 140 },
	{ 4.6, -20, 4.4, 10, 1700, 255, 199, 140 },
	{ 9.4, -10, 4.4, 8, 1200, 255, 199, 140 },
	{ -12.5, -6.4, 134.55, 9, 900, 204, 230, 255 },
	{ -12.5, 7.2, 134.55, 9, 900, 204, 230, 255 },
	{ -23.5, 0.4, 134.55, 9, 1500, 255, 199, 140 },
	{ -33, -6, 134.55, 9, 1000, 204, 230, 255 },
	{ -34, 7.5, 134.55, 9, 1000, 204, 230, 255 },
	{ -3, -2.8, 134.7, 6, 300, 255, 199, 140 },
	{ 2, -2.4, 134.1, 5, 230, 255, 199, 140 },
	{ -3, 3.6, 134.7, 6, 300, 255, 199, 140 },
	{ 2, 3.2, 134.1, 5, 230, 255, 199, 140 },
	{ 12.9, -9.9, 133.2, 6, 420, 26, 122, 255 },
	{ 12.9, 10.7, 133.2, 6, 420, 26, 122, 255 },
	{ 22.9, 0.4, 133.2, 6, 420, 26, 122, 255 },
	{ -2.7, 8.45, 133.15, 5, 420, 255, 128, 46 },
	{ -2.7, 8.6, 134.5, 6.5, 520, 255, 184, 115 },
	{ -13, 9.6, 134.2, 5.5, 420, 255, 184, 115 },
	{ -10.2, 9.6, 134.2, 5.5, 420, 255, 184, 115 },
	{ -5.7, -8.15, 134.75, 4.4, 380, 204, 230, 255 },
	{ -2.7, -8.15, 134.75, 4.4, 380, 204, 230, 255 },
	{ 0.3, -8.15, 134.75, 4.4, 380, 204, 230, 255 },
	{ -12.2, -9.9, 134.2, 5.5, 420, 204, 230, 255 },
	{ -18.5, -1.4, 134.5, 8.5, 1500, 255, 230, 199 },
	{ -18.5, 2.2, 134.5, 8.5, 1500, 255, 230, 199 },
	{ -26, 0.4, 134.5, 8.5, 1500, 255, 230, 199 },
	{ -18, 9, 135.4, 8.5, 1900, 255, 230, 199 },
	{ -24, 8.6, 135.4, 8.5, 1900, 255, 230, 199 },
	{ -30.4, 8.2, 135.4, 8.5, 1700, 255, 230, 199 },
	{ -20, -7.5, 135.4, 8.5, 1500, 255, 230, 199 },
	{ -13.9, 0.45, 6.8, 5, 420, 26, 122, 255 },
	{ 16.9, 0.45, 5.2, 4, 260, 26, 122, 255 },
}
local LX, LY = -28.6, 14 -- axe de l'ascenseur
local ARRETS: { Arret } = { -- hauteur du pied de la cabine, et vers ou elle s'ouvre (en degres)
	{ nom = "accueil", z = 0.02, tour = 90 },
	{ nom = "terrasse", z = 131.79, tour = 0 },
	{ nom = "dernier etage", z = 136.8, tour = 0 },
}
local MURS: { V } = { -- contour du bas de la tour, dans son repere ; le creux est l'entree
	{ -48.41, 20.9 },
	{ -48.41, 4.6 },
	{ -47.95, 1.2 },
	{ -47.02, -2.8 },
	{ -44.44, -8.9 },
	{ -42.49, -12 },
	{ -39.93, -14.05 },
	{ -35.6, -15.6 },
	{ -27, -15.93 },
	{ -8.12, -15.93 },
	{ -8.12, -26.03 },
	{ 16.17, -26.03 },
	{ 16.17, -6.4 },
	{ 13.827, -5.987 },
	{ 11.767, -4.797 },
	{ 10.238, -2.975 },
	{ 9.424, -0.739 },
	{ 9.424, 1.639 },
	{ 10.238, 3.875 },
	{ 11.767, 5.697 },
	{ 13.827, 6.887 },
	{ 16.17, 7.3 },
	{ 16.17, 20.9 },
}
local actif, bilan, dit, verifie = false, false, false, false
local int_actif, int_dit, int_verifie, int_depuis = false, false, false, 0
local palier, palier_t, palier_vu = 1, 0, 1
local attente, repere, depuis = 0, 0, 0
local passants: { number } = {}
local calme, parti = 0, 0
local avant: V? = nil
local ronds: { number } = {}
-- Les passants. Le jeu ne connait pas la tour : il en fait naitre et marcher la ou sont maintenant les murs.
local HEROS = { [string.upper(vise.mm3_64("player_jason"))] = true, [string.upper(vise.mm3_64("player_lucia"))] = true, ["0xFBF1DAE41545B75D"] = true } -- vise-validate: model-hash
local INT_PRES, INT_LOIN = 520, 660     -- metres : l'interieur arrive et repart
local PNJ_LOIN = 350                   -- metres : au-dela on ne s'en occupe pas
local pnj_marche, pnj_t, pnj_dit = true, 0, 0
local pnj_partis, pnj_gardes = 0, 0
local pnj_vus: { [string]: number } = {}
local function existe(h: string?): boolean
	return h ~= nil and vise.native.handle_valid(h) and call("ENTITY::DOES_ENTITY_EXIST", "h->b", h) == true
end
local function local_tour(x: number, y: number): (number, number)
	local dx, dy = x - ORIGINE[1], y - ORIGINE[2]
	return cc * dx + ss * dy, -ss * dx + cc * dy
end
-- Vrai si ce point est dans les murs ou dans l'epaisseur de l'esplanade, a plus de 50 cm du bord :
-- de dehors on ne le voit deja plus. Au-dessus de l'esplanade, devant les murs, les passants restent.
local function dans_les_murs(x: number, y: number, z: number): boolean
	local lx, ly = local_tour(x, y)
	local lz = z - ORIGINE[3]
	if lx >= 18.5 and lx < 26.5 and ly > -6.3 and ly < 7.2 then return lz > -6 and lz < -0.5 * (lx - 19) - 0.4 end -- sous le grand escalier
	if lx < -52 or lx > 18.5 or ly < -28.5 or ly > 25 or lz < -6 or lz > 11 then return false end
	if lz < 0.2 then return true end
	local dans, j = false, #MURS
	for i = 1, #MURS do
		local a, b = MURS[i], MURS[j]
		if (a[2] > ly) ~= (b[2] > ly) and lx < (b[1] - a[1]) * (ly - a[2]) / (b[2] - a[2]) + a[1] then dans = not dans end
		local ux, uy = b[1] - a[1], b[2] - a[2]
		local k = math.max(0, math.min(1, ((lx - a[1]) * ux + (ly - a[2]) * uy) / (ux * ux + uy * uy)))
		if (a[1] + ux * k - lx) ^ 2 + (a[2] + uy * k - ly) ^ 2 < 0.25 then return false end
		j = i
	end
	return dans
end
-- Vrai si on a le droit de le retirer : ni le joueur, ni un heros, ni son double cache, ni un personnage cree par une mission ou un mod.
local function simple_passant(h: string, d: number): boolean
	if d < 1.5 or call("PED::IS_PED_A_PLAYER", "h->b", h) ~= false then return false end
	if call("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", h) ~= false or call("ENTITY::IS_ENTITY_VISIBLE", "h->b", h) ~= true then return false end
	local m = call("ENTITY::GET_ENTITY_MODEL", "h->u64", h)
	if type(m) ~= "string" or HEROS[string.upper(m)] then return false end
	return call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", h, true, false, false) == false
end
local function chasser_passants(joueur: string, x: number, y: number, z: number)
	local n = call("VISE::_POOL_SNAPSHOT", "i32->i32", 0)
	if type(n) ~= "number" then pnj_marche = false; log("PNJ : le moteur ne donne pas leur liste, on laisse faire"); return end
	local gardes, vus = 0, {} :: { [string]: number }
	for i = 0, math.min(n, 512) - 1 do
		local h = call("VISE::_POOL_SNAPSHOT_AT", "i32,i32->h", 0, i)
		if type(h) == "string" and h ~= joueur and existe(h) then
			local px, py, pz = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
			if type(px) == "number" and dans_les_murs(px, py, pz) then
				local essais = pnj_vus[h] or 0
				if (essais > 0 and essais < 3) or (essais == 0 and simple_passant(h, math.sqrt((px - x) ^ 2 + (py - y) ^ 2 + (pz - z) ^ 2))) then
					call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
					call("PED::DELETE_PED", "buf->", buffer.fromstring(h))
					if existe(h) then essais += 1 else pnj_partis += 1 end
				else
					gardes += 1
				end
				if existe(h) then vus[h] = essais end
			end
		end
	end
	pnj_vus, pnj_gardes = vus, math.max(pnj_gardes, gardes)
end
local function lacher(p: Piece)
	if p.req > 0 then call("VISE::_CREATE_RELEASE", "u32->b", p.req); p.req = 0 end
end
local function poser(p: Piece, h: string)
	local x, y, z = monde(p.l)
	call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", h, true)
	call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", h, x, y, z, false, false, false, 0)
	call("ENTITY::SET_ENTITY_HEADING", "h,f32->", h, CAP + math.rad(p.tour))
	local dur = p.genre == "dur" or p.genre == "jeu" -- les lampes, les vitres et la cabine ne sont pas solides : leurs murs sont dans les autres morceaux
	call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", h, dur, dur, false)
	call("ENTITY::SET_ENTITY_LOD_DIST", "h,i32->", h, p.vue)
end
-- Un nombre range dans un tampon : ces fonctions du jeu attendent l'adresse du numero, pas le numero.
local function adresse(n: number): buffer
	local b = buffer.create(8)
	buffer.writei32(b, 0, n)
	return b
end
local function preparer()
	for _, v in VEGETATION do
		local x, y, z = monde(v)
		local id = call("GRAPHICS::ADD_VEG_MODIFIER_SPHERE", "v3,f32,i32,i32,v3->i32", x, y, z, v[4], 1, 511, 0, 0, 0)
		if type(id) == "number" and id > 0 then ronds[#ronds + 1] = id end
	end
	local n = 0
	for _, c in CACHES do
		local modele = vise.mm3_64(c.nom)
		if call("STREAMING::IS_MODEL_VALID", "u64->b", modele) == true then
			n += 1
			call("ENTITY::CREATE_MODEL_HIDE", "v3,f32,u64,b,b->", c.x, c.y, c.z, c.r, modele, true, false)
		end
	end
	for _, q in { { CENTRE[1], CENTRE[2], 1, 73.5, 56.5, 12 }, { 23, 0.45, -2, 9, 14.6, 5 } } do -- la tour, puis le grand escalier
		local x, y, z = monde(q)
		local id = call("PATH::ADD_NAVMESH_BLOCKING_OBJECT", "v3,v3,f32,u64,i32->i32", x, y, z, q[4], q[5], q[6], CAP, "0x0000000000000000", 7)
		if type(id) == "number" and id >= 0 then passants[#passants + 1] = id end
	end
	log(string.format("terrain : %d ronds sans arbres sur %d, %d masques sur %d, passants %s", #ronds, #VEGETATION, n, #CACHES, if #passants > 0 then "prevenus" else "non prevenus"))
end
local function ranger()
	for _, id in ronds do call("GRAPHICS::REMOVE_VEG_MODIFIER_SPHERE", "buf,b->", adresse(id), false) end
	ronds = {}
	for _, c in CACHES do call("ENTITY::REMOVE_MODEL_HIDE", "v3,f32,u64,b->", c.x, c.y, c.z, c.r, vise.mm3_64(c.nom), false) end
	for _, id in passants do call("PATH::REMOVE_NAVMESH_BLOCKING_OBJECT", "buf->", adresse(id)) end
	passants = {}
end
local function message(m: string)
	local titre = langue.t("Tour")
	m = langue.t(m)
	local a, b = buffer.create(#titre + 1), buffer.create(#m + 1)
	buffer.writestring(a, 0, titre); buffer.writestring(b, 0, m)
	call("VISE::_SHOW_HINT", "buf,buf,f32,u32,u32,u32,u32->i32", a, b, 8, 0, 0, 0, 0)
end
local function oter(p: Piece)
	lacher(p)
	if existe(p.obj) then call("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(p.obj :: string)) end
	p.obj, p.essais, p.t, p.fini, p.niv = nil, 0, 0, false, 0
end
-- ===== l'ascenseur, les lampes =====
type Trajet = { de: number, a: number, t: number, plan: number, h: number, ped: string, accroche: boolean, rate: number }
local trajet: Trajet? = nil
local cabine_a = 0          -- arret ou se trouve la cabine (0 : pas encore placee)
local aide, touche_avant = false, { haut = false, bas = false, droite = false }
local CABINE: Piece? = nil
local MOBILES: { Piece } = {} -- la cabine et sa lampe : elles bougent ensemble
for _, p in DEDANS do
	if p.genre == "cabine" then CABINE = p end
	if p.suit then MOBILES[#MOBILES + 1] = p end
end
local PLANCHER, PIED = 0.15, 1.0      -- du pied de la cabine a son plancher ; du sol au milieu du personnage
-- Force des lampes selon l'heure (1 la nuit, 4 en plein jour) : l'oeil du jeu se ferme le jour, une lampe de nuit y serait eteinte.
-- la scene du premier vol : elle commence dans le garage, sous la tour. On pose tout pendant ce temps, pour la sortie du tunnel
local film = { t = 0, heure = nil :: number?, garage = 0, garage_t = 0 }
pcall(vise.events.on, "voltage_film:etat", function(m: any)
	if type(m) == "table" then film.t = if m.en_cours == "1" then 300 else 0; film.heure = if m.en_cours == "1" then tonumber(m.heure) else nil end
end)
local function palier_heure(): number
	local h, m = call("CLOCK::GET_CLOCK_HOURS", "->i32"), call("CLOCK::GET_CLOCK_MINUTES", "->i32")
	local t = (if type(h) == "number" then h else 12) + (if type(m) == "number" then m else 0) / 60
	if film.t > 0 and film.heure then t = film.heure end -- dans le garage la pendule est a 23 h 40 : les lampes de la tour sont deja a l'heure de la sortie
	if t < 5.8 or t >= 19 then return 1 end
	if t < 6.5 or t >= 18.3 then return 2 end
	if t < 7.8 or t >= 17.2 then return 3 end
	return 4
end
-- Les vraies lampes suivent la meme regle que les modeles de lampes ; DEBUT et FIN reglent le tout, et le reglage reste.
local FORCES: V = { 1, 8, 64, 400 }
local NEON: { V } = { { -38.6, -18.7, 134.6 }, { -35.2, -18.7, 137.6 }, { -33.2, -18.7, 141.6 } } -- la lueur bleue du grand A sur la facade, la nuit et le soir
local reglage = math.clamp(tonumber(vise.storage.get("tower_lumiere") or 1) or 1, 0.05, 20)
local lum_t, touche_lum = 0, false
local function regler_lumiere(dt: number)
	lum_t = math.max(0, lum_t - dt)
	local plus, moins = vise.input.is_key_down(0x24) == true, vise.input.is_key_down(0x23) == true
	if (plus or moins) and not touche_lum then
		reglage = math.clamp(if plus then reglage * 1.4 else reglage / 1.4, 0.05, 20)
		lum_t = 2.5
		vise.storage.set("tower_lumiere", reglage)
		log(string.format("lumiere de l'interieur : %.2f (force %d sur 4)", reglage, palier))
	end
	touche_lum = plus or moins
end
local function surveiller_lampes(pas: number)
	palier_t += pas
	if palier_t < 2 then return end
	palier_t = 0
	local n = palier_heure()
	if n == palier or n ~= palier_vu then palier_vu = n; return end
	palier = n
	log(string.format("lampes : force %d sur 4", n))
	for _, l in { PIECES, DEDANS } do -- la lampe reste allumee jusqu'a l'arrivee de la nouvelle
		for _, p in l do
			if p.genre == "lum" and p.fini and p.niv ~= n then p.fini, p.essais, p.t = false, 0, 0 end
		end
	end
end
local function mettre_cabine(z: number, tour: number)
	local x, y, w = monde({ LX, LY, z })
	for _, c in MOBILES do
		c.l[3], c.tour = z, tour
		if c.obj ~= nil and existe(c.obj) then
			call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", c.obj, x, y, w, false, false, false, 0)
			call("ENTITY::SET_ENTITY_HEADING", "h,f32->", c.obj, CAP + math.rad(tour))
		end
	end
end
local function mettre_joueur(ped: string, z: number)
	local x, y, w = monde({ LX, LY, z + PLANCHER + PIED })
	call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", ped, x, y, w, false, false, false, 0)
	call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", ped, 0, 0, 0)
end
-- Le trajet est filme en plans separes, comme au cinema : l'accueil, le puits, puis l'etage. La camera reste dans sa piece et la cabine en sort par le plafond :
-- aucun sol n'est jamais traverse a l'ecran. Entre 117 m et l'etage, la cabine est cachee : on passe directement au plan suivant.
type Plan = { lieu: string, a: number, b: number, duree: number, allure: string }
local MONTEES: { [string]: { Plan } } = { -- hauteurs du pied de la cabine, pour monter ; pour descendre on joue tout a l'envers
	["1-3"] = { { lieu = "accueil", a = ARRETS[1].z, b = 11.2, duree = 2.6, allure = "depart" }, { lieu = "puits", a = 11.2, b = 116.5, duree = 4.8, allure = "file" }, { lieu = "haut", a = 133.0, b = ARRETS[3].z, duree = 2.7, allure = "arrivee" } },
	["1-2"] = { { lieu = "accueil", a = ARRETS[1].z, b = 11.2, duree = 2.6, allure = "depart" }, { lieu = "puits", a = 11.2, b = 116.5, duree = 4.8, allure = "file" }, { lieu = "terrasse", a = 127.4, b = ARRETS[2].z, duree = 2.7, allure = "arrivee" } },
	["2-3"] = { { lieu = "terrasse", a = ARRETS[2].z, b = 134.7, duree = 2.0, allure = "depart" }, { lieu = "haut", a = 133.0, b = ARRETS[3].z, duree = 2.5, allure = "arrivee" } },
}
local CADRES: { [string]: V } = { -- hauteurs permises : camera (bas, haut), puis point regarde (bas, haut) ; angle au debut et a la fin du plan (degres), distance a l'axe
	accueil = { 1.9, 10.4, 1.2, 11.9, -106, -76, 3.15 }, puits = { 14.7, 115.0, 13.7, 116.2, -72, -108, 3.3 }, terrasse = { 133.35, 133.9, 132.3, 134.2, -106, -78, 3.2 }, haut = { 138.45, 139.1, 137.2, 138.4, -114, -97, 3.3 },
}
local HAUTEUR, CHAMP = 2.05, 56 -- metres au-dessus du pied de la cabine, angle de vue
local cam: number? = nil
local cam_ok = true
local function rendre_camera()
	local c = cam
	if c == nil then return end
	cam = nil
	call("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", false, false, 0, true, false, 0)
	call("CAMERA::SET_CAM_ACTIVE", "i32,b->", c, false)
	call("CAMERA::DESTROY_CAM", "i32,b->", c, false)
end
-- lieu : la piece ou se tient la camera ; h : pied de la cabine ; u : avancee du plan (0 a 1) ; coupe : vrai a la premiere image du plan
local function filmer(lieu: string, h: number, u: number, coupe: boolean)
	if not cam_ok then return end
	local k = CADRES[lieu]
	local a = math.rad(k[5] + (k[6] - k[5]) * u) -- cote salle, jamais cote ville
	local px, py, pz = monde({ LX + k[7] * math.cos(a), LY + k[7] * math.sin(a), math.clamp(h + HAUTEUR, k[1], k[2]) })
	local bx, by, bz = monde({ LX, LY, math.clamp(h + PLANCHER + 1.05, k[3], k[4]) })
	local wx, wy, wz = bx - px, by - py, bz - pz
	local rx, rz = math.asin(wz / math.sqrt(wx * wx + wy * wy + wz * wz)), math.atan2(-wx, wy)
	local c = cam
	if c == nil or coupe then -- une camera neuve par plan : le jeu coupe net, sans glisser d'un plan a l'autre
		local n = call("CAMERA::CREATE_CAMERA_WITH_PARAMS", "u32,v3,v3,f32,b,i32->i32", vise.joaat("DEFAULT_SCRIPTED_CAMERA"), px, py, pz, rx, 0, rz, CHAMP, true, 2)
		if type(n) ~= "number" or n == 0 then
			rendre_camera()
			cam_ok = false
			log("ascenseur : camera refusee, on garde celle du jeu")
			return
		end
		cam = n
		call("CAMERA::SET_CAM_ACTIVE", "i32,b->", n, true)
		if c ~= nil then
			call("CAMERA::SET_CAM_ACTIVE", "i32,b->", c, false)
			call("CAMERA::DESTROY_CAM", "i32,b->", c, false)
		end
		call("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", true, false, 0, true, false, 0)
		return
	end
	call("CAMERA::SET_CAM_COORD", "i32,v3,b->", c, px, py, pz, false)
	call("CAMERA::SET_CAM_ROT", "i32,v3,i32,b->", c, rx, 0, rz, 2, false)
end
-- Ou en est la cabine : hauteur, lieu du plan, avancee du plan, numero du plan, trajet fini ou non.
local function etape(q: Trajet): (number, string, number, number, boolean)
	local monte = q.a > q.de
	local L = MONTEES[string.format("%d-%d", math.min(q.a, q.de), math.max(q.a, q.de))]
	local t = q.t
	for i = 1, #L do
		local p = L[if monte then i else #L + 1 - i]
		if t < p.duree or i == #L then
			local u = math.min(t / p.duree, 1)
			local v = if monte then u else 1 - u
			local k = if p.allure == "depart" then v * v elseif p.allure == "arrivee" then 1 - (1 - v) * (1 - v) else 0.45 * v + 0.55 * v * v * (3 - 2 * v)
			return p.a + (p.b - p.a) * k, p.lieu, u, i, i == #L and t >= p.duree
		end
		t -= p.duree
	end
	return ARRETS[q.a].z, "haut", 1, #L, true
end
local function finir_trajet()
	local q = trajet
	rendre_camera()
	if q == nil then return end
	trajet = nil
	if q.accroche then call("ENTITY::DETACH_ENTITY", "h,b,b->", q.ped, true, true) end
	local a = ARRETS[q.a]
	mettre_cabine(a.z, a.tour)
	-- partie rechargee ou voyage rapide en route : le joueur est ailleurs, on ne le touche pas
	local x, y = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", q.ped, true)
	if type(x) == "number" then
		local lx, ly = local_tour(x, y)
		if math.sqrt((lx - LX) ^ 2 + (ly - LY) ^ 2) < 30 then mettre_joueur(q.ped, a.z) end
	end
	cabine_a = q.a
	log(string.format("ascenseur : arrive (%s)%s", a.nom, if q.rate > 0 then string.format(", %d images rattrapees", q.rate) else ""))
end
local function vider_salle(s: Salle)
	for _, p in s.liste do oter(p) end
	for _, p in s.reserve do oter(p) end
	s.voulu, s.sans, s.dit, s.secours = false, 0, false, false
end
local function vider_dedans()
	finir_trajet()
	for _, p in DEDANS do oter(p) end
	for _, s in SALLES do vider_salle(s) end
	int_actif, int_dit, int_verifie, int_depuis, cabine_a = false, false, false, 0, 0
end
-- De loin, le dernier etage n'est pas charge : ses vitres sont des miroirs. Des que la piece est la, on les cache et on voit dedans a travers le vrai verre.
local function miroirs()
	for _, p in PIECES do
		if p.genre == "miroir" and p.fini and existe(p.obj) then
			local voulu = if int_dit then 1 else 0
			if p.niv ~= voulu then
				call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", p.obj, voulu == 0)
				p.niv = voulu
			end
		end
	end
end
local function presse(nom: string, vk: number, croix: string): boolean
	local ok, v = pcall(vise.input.pad_is_down, croix)
	local d = vise.input.is_key_down(vk) == true or (ok and v == true)
	local neuf = d and not touche_avant[nom]
	touche_avant[nom] = d
	return neuf
end
local TELEPHONE = vise.joaat("INPUT_PHONE")
local function monter(ped: string, a: number)
	local de = cabine_a
	local c = CABINE
	if de == a or c == nil or not existe(c.obj) then return end
	local q: Trajet = { de = de, a = a, t = 0, plan = 0, h = ARRETS[de].z, ped = ped, accroche = false, rate = 0 }
	mettre_joueur(ped, ARRETS[de].z)
	call("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", ped, c.obj, -1, 0, 0, PLANCHER + PIED, 0, 0, 0, false, false, false, false, 2)
	q.accroche = call("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY", "h,h->b", ped, c.obj) == true
	trajet = q
	log(string.format("ascenseur : de %s a %s%s", ARRETS[de].nom, ARRETS[a].nom, if q.accroche then "" else " (joueur porte image par image)"))
end
-- Les lampes du passage terrasse - ascenseur (portee 8.5) s'eteignent pendant la scene de l'armure : elle a son propre eclairage. 40 s au plus.
local scene_t = 0
vise.events.on("tower_armure:scene", function(m: any)
	if type(m) == "table" then scene_t = if m.on == "1" then 40 else 0 end
end)
-- A chaque image : les vraies lumieres, l'ascenseur.
local function chaque_image(dt: number)
	scene_t = math.max(0, scene_t - dt)
	if bilan and palier <= 2 and avant ~= nil and (avant[1] - ORIGINE[1]) ^ 2 + (avant[2] - ORIGINE[2]) ^ 2 < 160000 then
		for _, l in NEON do
			local px, py, pz = monde(l)
			call("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", px, py, pz, 20, 120, 255, 8, 520 * FORCES[palier])
		end
	end
	if trajet ~= nil and (CABINE == nil or not existe(CABINE.obj)) then finir_trajet() end -- cabine disparue en route : le joueur est depose a l'etage demande
	aide = false
	if not int_dit or avant == nil then return end
	local ped = call("PLAYER::PLAYER_PED_ID", "->h")
	if not vise.native.handle_valid(ped) then return end
	local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
	if type(x) ~= "number" then return end
	local lx, ly = local_tour(x, y)
	local lz = z - ORIGINE[3]
	if lx * lx + ly * ly < 122500 then
		if math.abs(lx) < 45 and math.abs(ly) < 45 then regler_lumiere(dt) end
		local k = FORCES[palier] * reglage
		local dehors = not (lx > -45 and lx < 17 and math.abs(ly) < 26 and (lz < 13 or lz > 136 and lz < 143)) -- de dehors, les grandes lampes restent allumees : on voit les pieces eclairees
		for _, l in LAMPES do
			if (dehors and l[4] >= 9) or (not (scene_t > 0 and l[4] == 8.5) and math.abs(l[3] - lz) < 25 and math.abs(l[1] - lx) < 45 and math.abs(l[2] - ly) < 45) then
				local px, py, pz = monde(l)
				call("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", px, py, pz, l[6], l[7], l[8], l[4], l[5] * k)
			end
		end
	end
	for _, p in DEDANS do -- les hologrammes tournent
		if p.vite ~= 0 and p.obj ~= nil and math.abs(p.l[3] - lz) < 25 and math.abs(lx) < 60 and math.abs(ly) < 60 and existe(p.obj) then
			p.tour = (p.tour + p.vite * dt) % 360
			call("ENTITY::SET_ENTITY_HEADING", "h,f32->", p.obj, CAP + math.rad(p.tour))
		end
	end
	local q = trajet
	if q ~= nil then
		if q.ped ~= ped then finir_trajet(); return end -- on a change de personnage en route
		local ecart = math.sqrt((lx - LX) ^ 2 + (ly - LY) ^ 2 + (lz - (q.h + PLANCHER + PIED)) ^ 2) -- par rapport a l'image d'avant : la cabine saute d'un plan a l'autre
		q.t += dt
		local h, lieu, u, n, fini = etape(q)
		local a, b = ARRETS[q.de], ARRETS[q.a]
		local tour = if lieu == "puits" then a.tour + (b.tour - a.tour) * u elseif n == 1 then a.tour else b.tour -- elle se tourne vers sa sortie dans le puits
		mettre_cabine(h, tour)
		q.h = h
		filmer(lieu, h, u, n ~= q.plan)
		q.plan = n
		for _, l in { { LX, LY - 2.4, h + 3.0, 11, 700 }, { LX, LY + 2.6, h + 1.2, 9, 500 } } do -- la cabine et le puits restent eclaires en route
			local px, py, pz = monde(l)
			call("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", px, py, pz, 255, 244, 232, l[4], l[5] * FORCES[palier] * reglage)
		end
		if q.accroche and ecart > 6 then -- il n'a pas suivi : on le porte nous-memes
			call("ENTITY::DETACH_ENTITY", "h,b,b->", ped, true, true)
			q.accroche = false
		end
		if not q.accroche then q.rate += 1; mettre_joueur(ped, h) end
		if fini then finir_trajet() end
		return
	end
	local r = math.sqrt((lx - LX) ^ 2 + (ly - LY) ^ 2)
	-- la cabine attend toujours a l'etage du joueur
	if r < 45 then
		for i, a in ARRETS do
			if math.abs(lz - PIED - a.z) < 2.5 and cabine_a ~= i then
				cabine_a = i
				mettre_cabine(a.z, a.tour)
			end
		end
	end
	local a = ARRETS[cabine_a]
	local dans = a ~= nil and r < 1.25 and math.abs(lz - PIED - PLANCHER - a.z) < 0.7
	if not dans then touche_avant.haut, touche_avant.bas, touche_avant.droite = true, true, true; return end
	call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, TELEPHONE, true)
	aide = true
	local haut, bas, droite = presse("haut", 0x26, "DPAD_UP"), presse("bas", 0x28, "DPAD_DOWN"), presse("droite", 0x27, "DPAD_RIGHT")
	if call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", ped, true, false, false) == true then return end
	if not (haut or bas or droite) then return end
	local v = call("ENTITY::GET_ENTITY_SPEED", "h->f32", ped)
	if type(v) == "number" and v > 4 then return end -- pas en plein vol
	if haut then monter(ped, 3) elseif bas then monter(ped, 1) elseif droite then monter(ped, 2) end
end
-- Petites phrases en bas de l'ecran (rien qui assombrisse l'image).
local function ligne(w: number, h: number, y: number, t: string, px: number, a: number)
	vise.ui.draw_text_px(w / 2 + px * 0.07, y + px * 0.07, t, px, 0, 0, 0, a * 0.7, 1, 1)
	vise.ui.draw_text_px(w / 2, y, t, px, 0.93, 0.97, 1, a, 1, 1)
end
vise.ui.on_hud(function()
	local q = trajet
	if q == nil and not aide and lum_t <= 0 then return end
	local w, h = vise.ui.viewport_size()
	local u = h / 1080
	if q ~= nil then
		local z = MOBILES[1].l[3]
		ligne(w, h, 900 * u, string.format("%s   %d m", ARRETS[q.a].nom, math.floor(z + 0.5)), 30 * u, 0.95)
	elseif aide then
		ligne(w, h, 905 * u, langue.t("HAUT : dernier etage      DROITE : terrasse      BAS : accueil"), 24 * u, 0.92)
	end
	if lum_t > 0 then ligne(w, h, 850 * u, string.format(langue.t("Lumiere : %d %%"), math.floor(reglage * 100 + 0.5)), 26 * u, math.min(1, lum_t)) end
end)
local function enlever()
	vider_dedans()
	for _, p in PIECES do oter(p) end
	if actif then ranger() end
	actif, bilan, verifie, depuis, calme, parti = false, false, false, 0, 0, 0
end
local touche_b, fin_b, normale_b, objet_b = buffer.create(64), buffer.create(64), buffer.create(64), buffer.create(64)
local function solide(s: Sonde, ped: string): boolean
	local ax, ay, az = monde(s.a)
	local bx, by, bz = monde(s.b)
	buffer.fill(touche_b, 0, 0)
	local r = call("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", ax, ay, az, bx, by, bz, 511, ped, 7)
	local etat = if type(r) == "number" and r ~= 0 then call("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->i32", r, touche_b, fin_b, normale_b, objet_b, false) else nil
	if etat ~= 2 then log(s.nom .. " : mesure impossible (" .. tostring(etat) .. ")"); return false end
	if buffer.readu8(touche_b, 0) == 0 then log(s.nom .. " : PAS solide, le rayon passe a travers"); return false end
	local tx, ty, tz = monde(s.touche)
	local d = math.sqrt((buffer.readf32(fin_b, 0) - tx) ^ 2 + (buffer.readf32(fin_b, 4) - ty) ^ 2 + (buffer.readf32(fin_b, 8) - tz) ^ 2)
	log(string.format("%s : %s (touche a %.2f m de l'endroit prevu)", s.nom, if d < 0.2 then "SOLIDE" else "le rayon touche autre chose", d))
	return d < 0.2
end
-- Vrai si le joueur est dans la place de la tour : on ne la pose pas sur lui.
local function dedans(x: number, y: number, z: number): boolean
	local dx, dy = x - ORIGINE[1], y - ORIGINE[2]
	local lx, ly = cc * dx + ss * dy, -ss * dx + cc * dy
	return lx > -58 and lx < 34 and ly > -32 and ly < 29 and z < ORIGINE[3] + 180
end
-- Combien d'objets sont a la tour, demandes compris ; la scene de l'armure dit les siens, et si elle a besoin de ses places.
local scene_n, scene_veut, scene_t = 0, false, 0
local function compter(): number
	local n = 0
	local function ajoute(l: { Piece })
		for _, p in l do
			if p.obj ~= nil then n += 1 end
			if p.req > 0 then n += 1 end
		end
	end
	ajoute(PIECES)
	ajoute(DEDANS)
	for _, s in SALLES do
		ajoute(s.liste)
		ajoute(s.reserve)
	end
	return n
end
local function dire_places(n: number) pcall(vise.events.emit, PLACES, { qui = "tour", n = tostring(n) }) end
pcall(vise.events.on, PLACES, function(m: any)
	if type(m) == "table" and m.qui == "entree" then film.entree, film.entree_t = tonumber(m.n) or 0, 0 end -- l'armure qui tombe du ciel
	if type(m) == "table" and m.qui == "garage" then film.garage, film.garage_t = tonumber(m.n) or 0, 0 end
	if type(m) == "table" and m.qui == "armure" then scene_n, scene_veut, scene_t = tonumber(m.n) or 0, m.veut == "1", 0 end
end)
local places = 0 -- encore permises pendant ce passage
-- Depuis Tequila 1.0 (vu le 30/12), une lampe deplacee juste apres sa creation peut rester affichee la ou elle est nee : une demi-hauteur trop haut, et pas tournee comme la tour.
-- On la fait donc naitre a la bonne hauteur (metres entre son milieu et son pied), puis on la bouge de 3 cm et on la remet, deux fois, pour que l'image suive.
local PIEDS: { [string]: number } = { tower_int_gaine_blanc = 51.21, tower_int_gaine_bleu = 61.64, tower_int_hall_blanc = 5.95, tower_int_hall_chaud = 6.13, tower_int_hall_bleu = 6.14, tower_int_hall_neon = 2.95, tower_int_hall_ecrans = 2.81, tower_int_haut_blanc = 2.52, tower_int_haut_chaud = 2.36, tower_int_haut_bleu = 1.23, tower_int_haut_ecrans = 0.98 }
local function recaler(p: Piece, pas: number)
	local h = p.obj
	if h == nil or p.t > 8 or (p.suit and trajet ~= nil) then return end
	local a = p.t
	p.t += math.min(pas, 0.25)
	local function passe(s: number): boolean return a < s and p.t >= s end
	local bouge = passe(2) or passe(6)
	if not bouge and not passe(2.5) and not passe(6.5) then return end
	local x, y, z = monde(p.l)
	call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", h, x, y, if bouge then z - 0.03 else z, false, false, false, 0)
	call("ENTITY::SET_ENTITY_HEADING", "h,f32->", h, CAP + math.rad(p.tour + (if bouge then 0.3 else 0)))
end
-- Fait avancer la pose d'une liste de morceaux ; renvoie combien sont finis, poses, perdus, et le nombre de demandes en cours.
local function avancer(liste: { Piece }, pas: number, libre: boolean, demandes: number, au_plus: number): (number, number, number, number)
	local finis, poses, perdus = 0, 0, 0
	for _, p in liste do
		if p.obj ~= nil and not existe(p.obj) then
			p.obj, p.niv, perdus = nil, 0, perdus + 1
			if p.req == 0 then p.fini, p.t, p.essais = false, 0, 0 end
		elseif p.fini then
			finis += 1
			if p.obj ~= nil then poses += 1 end
			if p.genre == "lum" then recaler(p, pas) end
		elseif p.req > 0 then
			p.t += pas
			local etat, h = call("VISE::_CREATE_RESULT", "u32->i32,h", p.req)
			if etat == 2 and vise.native.handle_valid(h) then
				lacher(p)
				local vieux = p.obj
				p.obj, p.t, p.fini, p.niv = h, 0, p.genre ~= "lum" or p.demande == palier, p.demande
				if not p.fini then p.essais = 0 end -- l'heure a tourne pendant la demande : on reprend la bonne force
				poser(p, h)
				if vieux ~= nil and vieux ~= h and existe(vieux) then call("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(vieux)) end -- la lampe d'avant s'en va quand la nouvelle est la
			elseif etat ~= 1 or p.t > (if p.genre == "jeu" then 12 else 60) then
				log(p.nom .. " : refuse (etat " .. tostring(etat) .. ")")
				lacher(p)
				p.t = 0
			end
		elseif p.essais >= (if p.genre == "jeu" then 2 else 5) then
			p.fini = true
			if p.genre ~= "jeu" then log(p.nom .. " : abandon apres 5 essais") end
		elseif p.genre == "jeu" and p.essais == 0 and call("STREAMING::IS_MODEL_VALID", "u64->b", vise.mm3_64(p.nom)) ~= true then
			p.fini = true -- le jeu ne connait pas ce meuble
		elseif demandes < au_plus and libre and places > 0 then
			places -= 1
			p.essais += 1
			demandes += 1
			p.demande = if p.genre == "lum" then palier else 0
			local mx, my, mz = monde(p.l)
			local req = call("VISE::_CREATE_OBJECT_TRACKED", "u64,v3,b->u32", vise.mm3_64(if p.genre == "lum" then p.nom .. "_" .. palier else p.nom), mx, my, mz - (PIEDS[p.nom] or 0), false)
			p.req, p.t = if type(req) == "number" then req else 0, 0
			if p.req == 0 then log(p.nom .. " : le jeu refuse de le creer") end
		end
	end
	return finis, poses, perdus, demandes
end
-- Une salle : ses armures et les meubles du jeu quand on y est, ou quand l'ascenseur y va ; mes meubles a moi si le jeu refuse les siens.
local function meubler(s: Salle, pas: number, ici: boolean, lx: number, ly: number, lz: number)
	local q = trajet
	local dans = lz > s.bas and lz < s.haut
	if s.petit then dans = lz > 135.5 and lz < 144 and lx > -40 and lx < 0 and math.abs(ly) < 20 end -- meme boite que dans tower_armure
	if film.t > 0 then ici, dans = true, s.bas > 0 and not s.petit end -- pendant le film : la terrasse et le dernier etage, qu'on voit de dehors ; pas l'accueil
	local vrai = ici and (dans or (q ~= nil and q.a == s.arret))
	if vrai then s.voulu, s.sans = true, 0 elseif s.voulu then s.sans += pas end
	if not s.voulu then return end
	if s.sans > 5 then
		for _, p in s.liste do
			if p.req > 0 and s.sans < 40 then return end -- on laisse finir les demandes en cours
		end
		vider_salle(s)
		return
	end
	local demandes = 0 -- toutes salles comprises : en ascenseur, celle qu'on quitte et celle ou l'on va ne chargent pas chacune de leur cote
	for _, autre in SALLES do
		for _, p in autre.liste do
			if p.req > 0 then demandes += 1 end
		end
	end
	local f, n, perdu = avancer(s.liste, pas, vrai, demandes, ENSEMBLE_JEU)
	if perdu > 0 then s.dit = false end
	if s.secours then avancer(s.reserve, pas, true, 0, ENSEMBLE) end
	if f < #s.liste or s.dit then return end
	s.dit = true
	local manque: { string }, vus = {}, {} :: { [string]: boolean }
	local bons = {} :: { [string]: boolean }
	for _, p in s.liste do
		if p.groupe ~= "" and p.obj ~= nil then bons[p.groupe] = true end
		if p.obj == nil and not vus[p.nom] then vus[p.nom] = true; manque[#manque + 1] = p.nom end
	end
	for _, p in s.reserve do
		if bons[p.groupe] then p.fini = true elseif not s.secours then s.secours = true end
	end
	log(string.format("%s : %d armures et meubles poses sur %d%s%s", s.nom, n, #s.liste, if #manque > 0 then ", refuses : " .. table.concat(manque, " ") else "", if s.secours then " ; mes meubles en secours" else "" ))
end
vise.on_tick(function(dt: number)
	langue.tic(dt)
	chaque_image(dt)
	attente -= dt
	if attente > 0 then return end
	local pas = 0.25 - attente
	attente = 0.25
	film.t = math.max(film.t - pas, 0)
	local ped = call("PLAYER::PLAYER_PED_ID", "->h")
	if not vise.native.handle_valid(ped) then calme = 0; return end
	local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
	if type(x) ~= "number" or (x == 0 and y == 0) then calme = 0; return end
	-- un saut (chargement, voyage rapide, teleportation) remet le compte a zero
	if avant ~= nil and math.sqrt((x - avant[1]) ^ 2 + (y - avant[2]) ^ 2) < 200 then calme += pas else calme = 0 end
	avant = { x, y, z }
	local cx, cy, cz = monde({ CENTRE[1], CENTRE[2], 0 })
	if repere == 0 then -- un point jaune sur la carte
		local id = call("MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32", STYLE, cx, cy, cz)
		repere = if type(id) == "number" and id ~= 0 then id else -1
		if repere > 0 then call("MAP::_BLIP_OVERRIDE_COLOUR", "i32,b,u32->b", repere, true, COULEUR) else log("pas de point sur la carte") end
	end
	local d = math.sqrt((x - cx) ^ 2 + (y - cy) ^ 2)
	if actif and d > LOIN then
		-- on laisse finir les morceaux deja demandes avant de tout enlever
		local reste = 0
		for _, p in PIECES do
			if p.req > 0 then reste += 1 end
		end
		parti += pas
		if parti > 5 and (reste == 0 or parti > 30) then
			enlever()
			log("trop loin : tour enlevee")
		end
	else
		parti = 0
	end
	if not actif then
		if d > PRES then return end
		if film.t <= 0 and dedans(x, y, z) then
			if not dit then dit = true; message("Ecarte-toi : la tour va apparaitre ici.") end
			return
		end
		if call("STREAMING::IS_MODEL_VALID", "u64->b", vise.mm3_64(PIECES[1].nom)) ~= true then
			if not dit then dit = true; log("morceaux inconnus du jeu : il faut relancer Tequila") end
			attente = 5
			return
		end
		if film.t <= 0 and calme < CALME then return end
		actif, dit = true, false
		palier = palier_heure()
		log(string.format("le joueur est a %.0f m : on pose la tour", d))
		preparer()
	end
	if pnj_marche and d < PNJ_LOIN then
		pnj_t += pas
		if pnj_t >= 0.5 then pnj_t = 0; chasser_passants(ped, x, y, z) end
		pnj_dit += pas
		if pnj_dit >= 60 then
			pnj_dit = 0
			if pnj_partis + pnj_gardes > 0 then log(string.format("PNJ dans les murs : %d retires, %d laisses en meme temps (mission, mod ou heros)", pnj_partis, pnj_gardes)) end
			pnj_partis, pnj_gardes = 0, 0
		end
	end
	depuis += pas
	surveiller_lampes(pas)
	scene_t += pas
	if scene_t > 3 then scene_n, scene_veut = 0, false end
	local a_moi = compter()
	dire_places(a_moi)
	film.entree_t = (film.entree_t or 0) + pas
	if film.entree_t > 3 then film.entree = 0 end
	film.garage_t += pas
	if film.garage_t > 3 then film.garage = 0 end
	places = PLAFOND - a_moi - scene_n - film.garage - (film.entree or 0)
	local demandes = 0
	for _, l in { PIECES, DEDANS } do
		for _, p in l do
			if p.req > 0 then demandes += 1 end
		end
	end
	local libre = d <= LOIN and (film.t > 0 or not dedans(x, y, z))
	local finis, poses, perdus
	finis, poses, perdus, demandes = avancer(PIECES, pas, libre, demandes, ENSEMBLE)
	if perdus > 0 then
		bilan, verifie = false, false
		log(string.format("%d morceaux disparus, on les repose", perdus))
		if perdus == #PIECES then enlever(); return end -- le jeu a tout vide (partie rechargee) : on refait aussi le terrain
	end
	if finis == #PIECES and not bilan then
		bilan = true
		log(string.format("bilan : %d morceaux poses sur %d en %.0f s", poses, #PIECES, depuis))
		depuis = 0
	elseif bilan and not verifie and d < 250 and depuis > 3 then
		verifie = true
		local n = 0
		for _, s in SONDES do
			if solide(s, ped) then n += 1 end
		end
		log(string.format("bilan : %d points solides sur %d", n, #SONDES))
	end
	miroirs()
	-- l'interieur
	if bilan and not int_actif and d < INT_PRES then
		int_actif, int_depuis = true, 0
	elseif int_actif and d > INT_LOIN and trajet == nil and film.t <= 0 then -- pendant le film il reste : le reposer au retour (101 objets) tombait en meme temps que la ville a charger
		vider_dedans()
		log("trop loin : interieur enleve")
	end
	if int_actif then
		int_depuis += pas
		local f, n, perdu = avancer(DEDANS, pas, true, demandes, ENSEMBLE)
		if perdu > 0 then
			int_dit, int_verifie = false, false
			log(string.format("interieur : %d objets disparus, on les repose", perdu))
		end
		if f == #DEDANS and not int_dit then
			int_dit = true
			log(string.format("interieur : %d objets poses sur %d en %.0f s, lampes force %d", n, #DEDANS, int_depuis, palier))
			int_depuis = 0
		elseif int_dit and not int_verifie and d < 150 and int_depuis > 3 then
			int_verifie = true
			local bons = 0
			for _, q in SONDES_DEDANS do
				if solide(q, ped) then bons += 1 end
			end
			log(string.format("interieur : %d points solides sur %d", bons, #SONDES_DEDANS))
		end
		if int_dit then
			local lx, ly = local_tour(x, y)
			local ici = math.abs(lx) < 130 and math.abs(ly) < 130
			if scene_veut then places -= math.max(0, PLACES_SCENE - scene_n) end -- la scene passe avant les meubles
			for _, s in SALLES do meubler(s, pas, ici, lx, ly, z - ORIGINE[3]) end
		end
	end
end)
vise.on_unload(function(raison)
	if raison == "shutdown" then return end
	finir_trajet()
	enlever()
	dire_places(0)
	if repere > 0 then call("MAP::REMOVE_BLIP", "buf->", adresse(repere)) end
end)
log("pret : la tour est pres de Shoreline Park (point jaune sur la carte)")
