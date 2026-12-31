--!strict
-- Le garage de la tour (salle, atelier, tunnel, cinq voitures du jeu). Il n'existe que quand on le demande : evenement tower_garage:demande { ouvre = "1" / "0" } ;
-- il repond tower_garage:etat { etat = "arrive" / "pret" / "refus" / "ferme" }. Pour l'enlever : supprimer ce fichier et tower_gar* dans mods\stream\addon.
type V = { number }
type Piece = { nom: string, lum: boolean, l: V, obj: string?, req: number, t: number, essais: number, niv: number }
type Auto = { nom: string, l: V, obj: string?, req: number, t: number, essais: number }
local ORIGINE: V = { -272, -391, 4.3 }
local CAP = math.rad(10)
local cc, ss = math.cos(CAP), math.sin(CAP)
local PLAFOND = 290 -- le jeu s'arrete au 401e objet cree par script : places partagees avec la tour et la scene de l'armure
local DELAI, OUBLI = 32, 300 -- secondes : au-dela le garage est refuse ; sans nouvelle de la scene il se range
local function log(m: string) vise.log("garage: " .. m) end
if not vise.native.available() then log("fonctions du jeu absentes, rien a faire"); return end
local function call(nom: string, sig: string, ...: any): (any, any, any)
	local ok, a, b, c = pcall(vise.native.call, nom, sig, ...)
	if ok then return a, b, c end
	return nil, nil, nil
end
local PIECES: { Piece } = {}
for _, q in {
	{ nom = "tower_gar_palier_dalle_t_1", lum = false, l = { -28.6, 5.45, 13.85 } },
	{ nom = "tower_gar_palier_laque_1", lum = false, l = { -28.85, 5.38, 15.7 } },
	{ nom = "tower_gar_palier_metal_1", lum = false, l = { -28.72, 5.32, 17.5 } },
	{ nom = "tower_gar_salle_beton_1", lum = false, l = { -9.6, 3, 17 } },
	{ nom = "tower_gar_salle_dalle_t_1", lum = false, l = { -9.6, 3, 13.85 } },
	{ nom = "tower_gar_salle_laque_1", lum = false, l = { -12.3, 14.4, 14 } },
	{ nom = "tower_gar_salle_metal_1", lum = false, l = { -9.6, 3, 17.15 } },
	{ nom = "tower_gar_tunnel_beton_1", lum = false, l = { -34.72, -8, 16.5 } },
	{ nom = "tower_gar_tunnel_dalle_t_1", lum = false, l = { -34.6, -8, 13.85 } },
	{ nom = "tower_gar_tunnel_metal_1", lum = false, l = { -34.85, -8, 16.65 } },
	{ nom = "tower_gar_atelier_1", lum = false, l = { -16.36, -6.88, 15.26 } },
	{ nom = "tower_gar_atelier_2", lum = false, l = { -7.71, -8.87, 15.26 } },
	{ nom = "tower_gar_atelier_3", lum = false, l = { -2.4, 1, 15.45 } },
	{ nom = "tower_gar_atelier_4", lum = false, l = { 0.96, 1, 15.45 } },
	{ nom = "tower_gar_lum_blanc", lum = true, l = { -22.62, 2.23, 16.87 } },
	{ nom = "tower_gar_lum_chaud", lum = true, l = { -9.46, 3, 17.08 } },
	{ nom = "tower_gar_lum_bleu", lum = true, l = { -26.25, -8, 14.05 } },
} do PIECES[#PIECES + 1] = { nom = q.nom, lum = q.lum, l = q.l, obj = nil, req = 0, t = 0, essais = 0, niv = 0 } end
local AUTOS: { Auto } = {}
for _, q in { -- voitures du jeu, le nez vers la salle
	{ nom = "coquette", l = { -19.2, 14.4, 14.0 } },
	{ nom = "comet7", l = { -14.6, 14.4, 14.0 } },
	{ nom = "dominator", l = { -10, 14.4, 14.0 } },
	{ nom = "carbonizzare", l = { -5.4, 14.4, 14.0 } },
	{ nom = "cheetah2", l = { -0.8, 14.4, 14.0 } },
} do AUTOS[#AUTOS + 1] = { nom = q.nom, l = q.l, obj = nil, req = 0, t = 0, essais = 0 } end
local LAMPES: { V } = { -- x, y, z, portee, force de nuit, teinte
	{ -18.3, -8.5, 18.9, 11, 420, 255, 244, 230 },
	{ -18.3, 2.8, 18.9, 11, 420, 255, 244, 230 },
	{ -18.3, 14.4, 18.9, 11, 420, 255, 244, 230 },
	{ -9.1, -8.5, 18.9, 11, 420, 255, 244, 230 },
	{ -9.1, 2.8, 18.9, 11, 420, 255, 244, 230 },
	{ -9.1, 14.4, 18.9, 11, 420, 255, 244, 230 },
	{ -0.5, -8.5, 18.9, 11, 420, 255, 244, 230 },
	{ -0.5, 2.8, 18.9, 11, 420, 255, 244, 230 },
	{ -0.5, 14.4, 18.9, 11, 420, 255, 244, 230 },
	{ -27, -8, 18.2, 9, 300, 225, 238, 255 },
	{ -34.5, -8, 18.2, 9, 300, 225, 238, 255 },
	{ -42, -8, 18.2, 9, 300, 225, 238, 255 },
	{ -8, -8, 14.7, 4, 160, 90, 170, 255 },
}
local FORCES: V = { 1, 8, 64, 400 }
local force = 1 -- demandee par la scene : plein feu sur l'armure, presque rien autour du visage
local function monde(l: V): (number, number, number) return ORIGINE[1] + cc * l[1] - ss * l[2], ORIGINE[2] + ss * l[1] + cc * l[2], ORIGINE[3] + l[3] end
local function existe(h: string?): boolean return h ~= nil and vise.native.handle_valid(h) and call("ENTITY::DOES_ENTITY_EXIST", "h->b", h) == true end
local function palier_heure(): number
	local h, m = call("CLOCK::GET_CLOCK_HOURS", "->i32"), call("CLOCK::GET_CLOCK_MINUTES", "->i32")
	local t = (if type(h) == "number" then h else 12) + (if type(m) == "number" then m else 0) / 60
	if t < 5.8 or t >= 19 then return 1 end
	if t < 6.5 or t >= 18.3 then return 2 end
	if t < 7.8 or t >= 17.2 then return 3 end
	return 4
end
local veut, pret, depuis, nouvelles, palier, reste = false, false, 0, 0, 1, false
local places_autres: { [string]: number } = { tour = 190, armure = 0 }
vise.events.on("tower:places", function(m: any) if type(m) == "table" and (m.qui == "tour" or m.qui == "armure") then places_autres[m.qui] = tonumber(m.n) or 0 end end)
local function dire_places(n: number) pcall(vise.events.emit, "tower:places", { qui = "garage", n = tostring(n) }) end
local function dire(etat: string) pcall(vise.events.emit, "tower_garage:etat", { etat = etat }) end
local function lacher(p: any) if p.req > 0 then call("VISE::_CREATE_RELEASE", "u32->b", p.req); p.req = 0 end end
local function oter(p: any, auto: boolean)
	lacher(p)
	if existe(p.obj) then
		if auto then call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", p.obj, true, true) end
		call(if auto then "VEHICLE::DELETE_VEHICLE" else "OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(p.obj))
	end
	p.obj, p.t, p.essais, p.niv = nil, 0, 0, 0
end
local function vider()
	for _, p in PIECES do oter(p, false) end
	for _, a in AUTOS do oter(a, true) end
	reste, pret = false, false
	dire_places(0)
end
local function occupees(): number
	local n = 0
	for _, p in PIECES do if p.obj ~= nil or p.req > 0 then n += 1 end end
	return n
end
-- demande une piece, puis la pose ; renvoie vrai quand elle est la
local function piece(p: Piece): boolean
	if p.obj ~= nil then
		if not existe(p.obj) then p.obj, p.niv = nil, 0 elseif p.lum and p.niv ~= palier then oter(p, false) else return true end
	end
	if p.req > 0 then
		local etat, h = call("VISE::_CREATE_RESULT", "u32->i32,h", p.req)
		if etat == 2 and type(h) == "string" and vise.native.handle_valid(h) then
			lacher(p)
			p.obj = h
			local x, y, z = monde(p.l)
			call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", h, true)
			call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", h, x, y, z, false, false, false, 0)
			call("ENTITY::SET_ENTITY_HEADING", "h,f32->", h, CAP)
			call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", h, not p.lum, not p.lum, false)
			call("ENTITY::SET_ENTITY_LOD_DIST", "h,i32->", h, 200)
			return true
		elseif etat == 3 or p.t > 15 then lacher(p); p.t = 0 end
	elseif p.essais < 4 and occupees() + (places_autres.tour or 0) + (places_autres.armure or 0) < PLAFOND then
		p.essais += 1; p.t = 0; p.niv = palier
		local x, y, z = monde(p.l)
		local r = call("VISE::_CREATE_OBJECT_TRACKED", "u64,v3,b->u32", vise.mm3_64(if p.lum then p.nom .. "_" .. palier else p.nom), x, y, z, false)
		p.req = if type(r) == "number" then r else 0
		reste = true
		if p.essais == 4 then log(p.nom .. " : le jeu ne le cree pas") end
	end
	return false
end
local function auto(a: Auto): boolean
	if a.obj ~= nil then if existe(a.obj) then return true end; a.obj = nil end
	local x, y, z = monde(a.l)
	if a.req > 0 then
		local etat, h = call("VISE::_CREATE_RESULT", "u32->i32,h", a.req)
		if etat == 2 and type(h) == "string" and vise.native.handle_valid(h) then
			lacher(a)
			a.obj = h
			call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", h, x, y, z + 0.7, false, false, false, 0)
			call("ENTITY::SET_ENTITY_HEADING", "h,f32->", h, CAP + math.pi)
			call("VEHICLE::SET_VEHICLE_ON_GROUND_PROPERLY", "h,b,i32,b->b", h, true, 0, false)
			call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", h, true)
			call("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", h, true)
			call("VEHICLE::SET_VEHICLE_DOORS_LOCKED", "h,i32->", h, 2)
			call("VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", h, false, true, true)
			return true
		elseif etat == 3 or a.t > 15 then lacher(a); a.t = 0 end
	elseif a.essais < 2 then
		a.essais += 1; a.t = 0
		local r = call("VISE::_CREATE_VEHICLE_TRACKED", "u64,v3,f32->u32", vise.mm3_64(a.nom), x, y, z + 0.7, CAP + math.pi)
		a.req = if type(r) == "number" then r else 0
		reste = true
		if a.essais == 2 then log(a.nom .. " : cette voiture n'arrive pas") end
	end
	return a.essais >= 2 and a.req == 0 -- une voiture refusee n'empeche pas la scene
end
vise.events.on("tower_garage:la", function() dire("la") end) -- la scene demande si cette tour a le garage
vise.events.on("tower_garage:demande", function(m: any)
	if type(m) ~= "table" then return end
	nouvelles = 0
	force = math.clamp(tonumber(m.force) or 1, 0, 20)
	if m.ouvre == "1" then
		if not veut then veut, pret, depuis = true, false, 0; palier = palier_heure(); log("demande") elseif pret then dire("pret") end
	elseif veut or reste then veut = false; vider(); dire("ferme"); log("range") end
end)
local tic = 0
vise.on_tick(function(dt: number)
	if not veut then return end
	depuis += dt; nouvelles += dt; tic += dt
	if nouvelles > OUBLI then veut = false; vider(); log("oublie par la scene : range"); return end
	for _, p in PIECES do p.t += dt end
	for _, a in AUTOS do a.t += dt end
	if tic >= 0.1 then
		tic = 0
		dire_places(occupees())
		if pret then palier = palier_heure() end
		local n, sols, v = 0, 0, 0
		for _, p in PIECES do if piece(p) then n += 1; if string.find(p.nom, "dalle", 1, true) then sols += 1 end end end
		if sols >= 3 then for _, a in AUTOS do if auto(a) then v += 1 end end end -- les voitures ont besoin du sol
		if not pret then
			if n == #PIECES and v == #AUTOS then
				pret = true; dire("pret")
				local la = 0
				for _, a in AUTOS do if a.obj then la += 1 end end
				log(string.format("pret en %.1f s : %d objets, %d voitures sur %d, lampes force %d", depuis, n, la, #AUTOS, palier))
			elseif depuis > DELAI then veut = false; log(string.format("pas complet apres %d s : %d objets sur %d, %d voitures", DELAI, n, #PIECES, v)); vider(); dire("refus") end
		end
	end
	if pret then
		for _, l in LAMPES do
			local x, y, z = monde(l)
			call("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", x, y, z, l[6], l[7], l[8], l[4], l[5] * FORCES[palier] * force)
		end
	end
end)
vise.on_unload(function(raison) if raison ~= "shutdown" then vider() end end)
log("en place, " .. #PIECES .. " objets et " .. #AUTOS .. " voitures sur demande")
