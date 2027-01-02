--!strict
-- La scene « j'enleve l'armure ». Le robot se pose sur la piste de la tour, on appuie sur SUPPR (la touche qui redonne Jason) : ecran noir une seconde,
-- puis Jason, encore dans l'armure, descend les marches pendant que l'anneau et ses six bras la lui retirent piece par piece.
-- Tout est calcule d'avance (scene_terrasse.py, choregraphie.py) : ce script ne fait que rejouer. ENTREE ou ROND pour passer.
-- Loin de la terrasse il ne coute rien. Pour tout enlever : supprimer ce fichier, tower_arm* et tower_mac* dans mods\stream\addon.
type V = { number }
type M = { number } -- 3 x 3, ligne par ligne
type Objet = { cle: string, nom: string, lum: boolean, obj: string?, req: number, t: number, essais: number, niv: number, vu: boolean, os: string?, colle: boolean, libre: boolean }
type Plaque = { nom: string, os: string, to: number, tf: number, bras: number, d: V, r: M, o: Objet }
type Colonne = { lo: number, pas: number, v: { number }, s: string, l: number }
type Plan = { a: number, z: number, n: number, c: { Colonne } }
local ORIGINE: V = { -272, -391, 4.3 }
local CAP = math.rad(10)
local CY, ZA, ZP = 0.4, 132.2, 133
local PISTE: V = { 12.9, 0.4, 9.1 } -- centre et rayon
local HA, RB, XBR, L1, L2 = 1.1, 2.05, -0.27, 1, 0.96
local COUPES: V = { 0, 6, 9.6, 12.4, 14.7, 18, 19.7, 22, 23.7, 26.4 }
local FIN = COUPES[#COUPES]
local TRAPPE_X = -14.6
local JASON = "0XFBF1DAE41545B75D" -- vise-validate: model-hash
local HEROS = { [JASON] = true, [string.upper(vise.mm3_64("player_jason"))] = true, [string.upper(vise.mm3_64("player_lucia"))] = true }
local ROBOT = "0XD7F740ED3936A8F6" -- vise-validate: model-hash
local EMO, SON, SON_PERSO = "voltage:pose", "voltage_sons/voltage_terrasse.wav", "voltage_sons/perso/terrasse.wav" -- le fichier du joueur passe avant
local PRES, LOIN = 70, 110 -- metres autour de la terrasse : les pieces arrivent et repartent
local SUPPR, ENTREE = 0x2E, 0x0D
local function log(m: string) vise.log("armure: " .. m) end
if not vise.native.available() then log("fonctions du jeu absentes, rien a faire"); return end
local langue: any = { tic = function(_: number) end, t = function(s: string): string return s end }
do -- les textes suivent la langue du jeu (lib/tower_langue.luau)
	local ok, m = pcall(require, "tower_langue")
	if ok and type(m) == "table" then langue = m end
end
local muet: { [string]: boolean } = {}
local function call(nom: string, sig: string, ...: any): (any, any, any)
	local ok, a, b, c = pcall(vise.native.call, nom, sig, ...)
	if ok then return a, b, c end
	if not muet[nom] then muet[nom] = true; log(nom .. " : " .. tostring(a)) end
	return nil, nil, nil
end
local cc, ss = math.cos(CAP), math.sin(CAP)
local function monde(l: V): (number, number, number)
	return ORIGINE[1] + cc * l[1] - ss * l[2], ORIGINE[2] + ss * l[1] + cc * l[2], ORIGINE[3] + l[3]
end
local function local_tour(x: number, y: number, z: number): (number, number, number)
	local dx, dy = x - ORIGINE[1], y - ORIGINE[2]
	return cc * dx + ss * dy, -ss * dx + cc * dy, z - ORIGINE[3]
end
local function existe(h: string?): boolean
	return h ~= nil and vise.native.handle_valid(h) and call("ENTITY::DOES_ENTITY_EXIST", "h->b", h) == true
end
-- ===== petits calculs
local function mul(a: M, b: M): M
	return {
		a[1] * b[1] + a[2] * b[4] + a[3] * b[7], a[1] * b[2] + a[2] * b[5] + a[3] * b[8], a[1] * b[3] + a[2] * b[6] + a[3] * b[9],
		a[4] * b[1] + a[5] * b[4] + a[6] * b[7], a[4] * b[2] + a[5] * b[5] + a[6] * b[8], a[4] * b[3] + a[5] * b[6] + a[6] * b[9],
		a[7] * b[1] + a[8] * b[4] + a[9] * b[7], a[7] * b[2] + a[8] * b[5] + a[9] * b[8], a[7] * b[3] + a[8] * b[6] + a[9] * b[9],
	}
end
local function plus(p: V, m: M, d: V): V -- p + m.d
	return { p[1] + m[1] * d[1] + m[2] * d[2] + m[3] * d[3], p[2] + m[4] * d[1] + m[5] * d[2] + m[6] * d[3], p[3] + m[7] * d[1] + m[8] * d[2] + m[9] * d[3] }
end
local UN: M = { 1, 0, 0, 0, 1, 0, 0, 0, 1 }
local DEMI: M = { -1, 0, 0, 0, -1, 0, 0, 0, 1 } -- demi-tour a plat
local function rx(a: number): M
	local c, s = math.cos(a), math.sin(a)
	return { 1, 0, 0, 0, c, -s, 0, s, c }
end
local function tourne(x: number, y: number, z: number, w: number): M
	local n = 1 / math.sqrt(x * x + y * y + z * z + w * w)
	x, y, z, w = x * n, y * n, z * n, w * n
	return { 1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w), 2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w), 2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y) }
end
-- Les trois angles que le jeu attend (ordre 2, en radians) : m = Rz . Rx . Ry
local function angles(m: M): (number, number, number)
	local s = math.clamp(m[8], -1, 1)
	if math.abs(s) > 0.999999 then return math.asin(s), 0, math.atan2(m[4], m[1]) end
	return math.asin(s), math.atan2(-m[7], m[9]), math.atan2(-m[2], m[5])
end
-- ===== les pistes : 15 mesures par seconde, ecrites en lettres
local A_LIRE: { Colonne } = {}
local lue, place, tout_lu = 1, 1, false
local function lettres(lo: number, pas: number, n: number, s: string): Colonne
	local c: Colonne = { lo = lo, pas = pas, v = {}, s = s, l = n }
	A_LIRE[#A_LIRE + 1] = c
	return c
end
-- VISE refuse un script qui fait plus de 120000 pas d'un coup : les lettres sont lues petit a petit, en une seconde, bien avant la scene.
local function decoder(): boolean -- vrai quand tout est lu
	local reste = 3000
	while lue <= #A_LIRE do
		local c = A_LIRE[lue]
		local s, v = c.s, c.v
		while place <= #s do
			if reste <= 0 then return false end
			reste -= 1
			local b1, b2, b3 = string.byte(s, place, place + c.l - 1)
			local k = (if b1 > 92 then b1 - 36 else b1 - 35) * 91 + (if b2 > 92 then b2 - 36 else b2 - 35)
			if b3 ~= nil then k = k * 91 + (if b3 > 92 then b3 - 36 else b3 - 35) end
			v[#v + 1] = c.lo + k * c.pas
			place += c.l
		end
		c.s = ""
		lue += 1
		place = 1
	end
	A_LIRE, lue = {}, 1
	return true
end
local function fixe(x: number): Colonne return { lo = x, pas = 0, v = {}, s = "", l = 0 } end
local PLANS: { Plan } = {
	{ a = 0, z = 6, n = 91, c = {
		lettres(-0.7487774193548385, 7.0842684e-06, 3, "~~~}^=|7gzp%ySjxG7w@Pv9Uu2Ht++s#[qw~pp9ohFn`KmVLlKZk?qj4.i)Ig|bfvset{dw8c|Rc(<b2%a=;`IO_V6^cy]q4]#][2|ZByYS8XdYWtfW(GV8WUIKTZPSl;R|9R.{Q;wPF`OOBNV<M[gL`~Kd>Jf{Ii6Hk?GltFmlEn'DmdCljBk>Ai>@fm?cq>`1=ZT<U2;O7:Hu9BC8;j75A6/65)K4#d2y|1t70nO/hg.c#-];,VR+Pk*K')E>(?V'9n&4*%.B$(Y###"),
		lettres(133.2, 1.06161339e-06, 3, "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~n~},~t0~S]}a]|.Ry{QwL7tpIr7}o^zm*|jTah%5eRuc'h`Y>^0sZdnX;iUonSGCP|QNTfL,|I^tG01DXaA|k?>G<V{9l16|j4.Y1:B.E$+QE(ib&DX$Yy#XP#1A#%^##<#######################################################################################"),
		lettres(-0.5987774193548389, 2.2808464e-06, 3, "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~s~}L~uG~V&}b&{~oyS%vTHs@tp&HlejiGHf)vbhc_K'[.zWo8TRbQ75MweJ[9G?jD$>@do=HB:,s6mG3Px05L,u})YP&>%###"),
		lettres(84.0, 0.00483091787, 2, "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~={?v=oRg@]}RnH.=72G'|##########################################################################################################"),
		lettres(42.0, 0.00990338164, 2, "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~_}5zhwKsKnuixde_GY-T&O1InD%=u7X15*u$k##########################################################################################"),
		lettres(0.0, 0.0149758454, 2, "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~i}m|3z#wCtBq)m[j,fZc9`$[OW_SZOJK6G&B~>v:55302+R'W$a#0##########################################################################"),
		lettres(-0.10678500498241342, 9.82920759e-05, 2, "W/W/W/W/W/W/W/W/W/W/W/W/W/W/W/W/W/W/W/W/W/W/W/W/W/W/W/W@X+YF[,^0`Hbme9g^ixl%mzo{r#t$uxwby9zX{i|u}p~P~s~~~|~x~w~w~w~w~w~w~w}`bxG]:H1},4(7%R#k###A$z'V)])e)f)f)])O)E)>)<)?)E)Q)a)u*2*M*l"),
		lettres(0.40111601130659585, 6.13983868e-05, 2, "XyXyXyXyXyXyXyXyXyXyXyXyXyXyXyXyXyXyXyXyXyXyXyXyXyXyXyX}Y/YCYWYfYiYZY8X]WoVpUeT;RMP=MhJwGnDWA&<b7b2E-3(V%(#3##############$;:DP,]``z_T]F[:[d^wbxhRnoszvhxrz4zYzRzTz_zr{2{U|$|T}.}g~D~~"),
		lettres(-0.0807779619283492, 9.552626e-05, 2, "#######################################################7$0%d'n*D-=0L3k72:P=c@fD$GSK4NuRTV'YC]Ya3doh;k<maoCp5p=p=p=p=p=p=p=q:~~~ev=o>j`gSe9cGaa_s]qZXXAVLTrSfS8S,RyRhRSR=R%QgQLQ1PrPWP>"),
		lettres(-0.5034100081855329, 0.000134335744, 2, "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~w~W}}}1|.ztyMwuv8tPrjq(o.l{jYh*eNbq`9]VYKV(R^OMLhJhIcIYIYIYIYIYIYIYIPFH?Y7S/p)o%t#g###L%#'`+4.H0*1D212>2.2&2'212C2_3&3Q4(4a5@6$"),
		lettres(-0.6254024720596473, 0.000137511548, 2, "#######################################################*#E#w$_%Y&g(&)N+%,].9/q1a3e5{8B:n=A?oBGEHHbK~O*QfSaTdTlTlTlTlTlTlTlTyXuaFiZqFwU{c~)~~~a},z9vArlq0ouo.o#o5o?o?o7o%nfnAmqm<l^k{k8"),
		lettres(-0.7393877138744206, 9.49812204e-05, 2, "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~j}p|;z0wVt^qLn.jhgId9a8]}YPUuR:NaK8H$DsAH=v:Z7h5N3v3,3%3%3%3%3%3%3%2$#W##*-/:1k2g2n2L1r150U0'/l/j/q/|0/0=0J0U0_0e0i0j0i0f0`0X0O"),
		lettres(0.37277930306223217, 4.34995046e-05, 2, "x)x)x)x)x)x)x)x)x)x)x)x)x)x)x)x)x)x)x)x)x)x)x)x)x)x)x)x,x6xDxLxHx/wXveuRt%r>pFn$k+g^cb_=YVT^O@HlAD9S1s+-%~#;##############$bBUafr@tMo*h4b[_G^{aNfdmKr}uYw^y$yQyTybyvz8z_{0{d|A|~}`~A~~"),
		lettres(0.002364904327362686, 8.51133117e-05, 2, "M>M>M>M>M>M>M>M>M>M>M>M>M>M>M>M>M>M>M>M>M>M>M>M>M>M>M>MRNJO|R$TKW1Z%]{`qcZf2hRj|mPp#rGt[v[xCyw{L|m}o~P~p~|~~~~~~~~~~~~~~~~}U^y@21x)w%V#X###8$'%M'S){+W+R+F+<+4+.+(+#*z*v*t*r*r*s*v*y*~"),
		lettres(0.0, 0.000120743163, 2, "pApApApApApApApApApApApApApApApApApApApApApApApApApApApMq%qzs/tQu}wMxtz3{@|<}(}j~C~k~~~}~g#################################)$[(&-)3L:rBxK<SQ[7c-hzm[q,sPt~uhuxupugu]uSuKuCu;u5u/u*u&t~"),
		lettres(0.0, 0.00011982054, 2, "##########################################################################################~~~@}>{tz2x>vRu*t=t6t6t6t6t6t6t6t7t8t4sus+qVo-kZg%aLZ-S>LFEm?|;?836v6c6U6M6K6O6W6e6u7-7C7]7v"),
		lettres(0.0, 5.85518865e-05, 2, "##########################################################################################:SCUMoX`d<mwuy{e~d~~~~~~~~~~~~~~~}~p~G}N{qy=u^pnjqct[5S0K2Cc=58+4k3Z3]3b3j3t4%444E4W4j4}555H"),
		lettres(-0.07752656365802613, 7.51407728e-05, 2, "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~`}:zqwWsTnriad/^EWYQzLOFL?q8q1X*:##.B.B.B.B.B.B.B.B.B.B.B.B.B.B.B.B.F/A1H4J88<]AIFIKHP3TWXM[i_JaSc-d:e%eXf+fTfxg7gKgXg_g_gXgNg@"),
		lettres(0.4011160113065959, 6.22139339e-05, 2, "X8X8X8X8X8X8X8X8X8X8X8X8X8X8X8X8X8X8X8X8X8X8X8X8X8X8X8X;XIX^XrY$Y'XtXRWxW/V1U'S]QpOcM4JFGBD/@_<B7I23-'(O%%#3#################(4fL-Z__t^FZgY(Y'Zx_keQlNrqveyV{U|Z||}>}Y}t~/~D~U~e~q~y~~"),
		lettres(-0.0986425651655111, 9.73086895e-05, 2, "VgVgVgVgVgVgVgVgVgVgVgVgVgVgVgVgVgVgVgVgVgVgVgVgVgVgVgVxWdY$Zh]n`,bSd~gHidkpmkomqssvupwZy4zS{f|s}o~P~s~~~|~x~w~w~w~w~w~w~w~w~sjtNI?~6m0:+Q'|%B#[###m&-(l)Y*0*d+-+B+V+h+v,&,/,5,7,6,2,*"),
		lettres(-0.5180174059849786, 0.000136099923, 2, "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~w~W}~}3|1zyySw~vBt^ryq9oAm4jrhEenc6`^^#YwVWS6P(MFKHJEJ<J<J<J<J<J<J<J<J<GwA:8x0r*N&8#s###C$q'T+I/]2H4^6F7J7t8>8b9$9?9T9e9p9u9u9o"),
		lettres(-0.08077796192834923, 9.48092227e-05, 2, "#######################################################7$1%f'q*J-D0U3v7?:a=u@zD;GmKPO7RuVKYj^&a^e@hkknn8oxpkprprprprprprprprpv|G~~vloWk'h2f-dIbj`{^s[PY(W%UAT-SQSHS>S3S'RuRgRXRHR8R(Qt"),
		lettres(-0.7338485402991166, 9.43122381e-05, 2, "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~j}o|9z,wQtVqDn#jZg:d(a%]gY8UZQyNBJtG^DM@}=K:/7:4{3E2W2P2P2P2P2P2P2P2P2L&G##)}/G1o2V2N2#1H0i0*/G.o.J.,-p-a-Z-W-X-^-f-r.%.6.J.a.y"),
		lettres(-0.6254024720596474, 0.000138721498, 2, "#######################################################)#E#v$^%W&d'~)I*z,T.0/g1T3W5l81:Z=,?WB.E-HCK]NcQ@S:T;TDTDTDTDTDTDTDTDTEWG_lh?pIvv{?}t~~~r}OzevSqwo(ljj|itiGh{hVh6gwgbgQgGgCgEgM"),
		lettres(0.024628001850425827, 8.24245318e-05, 2, "KdKdKdKdKdKdKdKdKdKdKdKdKdKdKdKdKdKdKdKdKdKdKdKdKdKdKdKyLtNMPWS+UuXr[t_rbeeCgkj@lxoQq}t<vBx/yh{B|f}l~N~p~|~~~~~~~~~~~~~~~~~~~ygUFd6`-S(6%A#q#0###O$l&v(s)/)0)3)6)7)7)6)4)1)-)'(}(v(n(f"),
		lettres(0.37277930306223217, 4.41839515e-05, 2, "vivivivivivivivivivivivivivivivivivivivivivivivivivivivlvww(w0w,vpv=uJt:rkq+o5lri~fYbc^DXeSsN]H6@v931_*~%z#:#################):w[Co~san9f``=[GZO]fc#jEq;tswDy,z%zJzq{={h|8|e}5}b~1~X~~"),
		lettres(0.0, 0.000120743163, 2, "################################################################################~C~k~~~}~g~>}^|[{6yQw`uttMsbsZsZsZsZsZsZsZsZsZsZsUs8rJpunIjwfD`vYhS8LgF`AF=;:[9c:*:O:s;6;R;j;{<,<3<5<1"),
		lettres(0.0, 0.000119120546, 2, "qEqEqEqEqEqEqEqEqEqEqEqEqEqEqEqEqEqEqEqEqEqEqEqEqEqEqEqQr)s#t6uZw,xYz&{C|Q}N~<~~##############################################$5'F,@2d:5BKJ~SI[CcKiMn@r#t[v@w<wYwOwBw3v~vkvWvCv.uvuauM"),
		lettres(0.0, 6.57776612e-05, 2, "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~[}#z;vRqvlVf^`?XgR.KbEJ>T###############################################{&M*=//4d:^@ZF<KGOiS;UwWjX|Y`Y}Z%YzY~Z3ZOZx[N].]s^b_U`M"),
		lettres(-0.11974449176284721, 7.30137816e-05, 2, "5%5%5%5%5%5%5%5%5%5%5%5%5%5%5%5%5%5%5%5%5%5%5%5%5%5%5%5%5%5%5%5%5%5%5%5%5%5%5%5%##*61b98@cGuO.WDa(iVq>wf|D~i~~~~~~~~~~~~~~~~~~~y~g~5}.{=xStho|j@d']MUzOrJXFKCfBbBuC3COCmD0DODpE3EPEmF*"),
		lettres(-0.34604725469071884, 0.000123266658, 2, "cqcqcqcqcqcqcqcqcqcqcqcqcqcqcqcqcqcqcqcqcqcqcqcqcqcqcqc~dYe[f|hXjDl:n2p'qosNt|vSx.yb{1|Q}d~e~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~o/YDP<JhFRBp?.:x6$0M+)')$u$*#]#H#D#K#P#S#S#Q#L#D#;#0##"),
		lettres(0.09752684718209442, 9.76822229e-05, 2, "h5h5h5h5h5h5h5h5h5h5h5h5h5h5h5h5h5h5h5h5h5h5h5h5h5h5h5h7h?hIhRhWhThFh,gag,fJeaddcQb*`I^W[WYNXpXpXpXpXpXpXpXpXpXpXpXpXpXpXpXpXpXpiZyZ~~|tvtp*iQbVX}MN?I26)a&j%)#s#<#1#+#&#####%#)#/#7#@"),
		lettres(-0.06850573269674085, 6.56932512e-05, 2, "#######################################################@$`&y*#-f1|6W;G@?E0IjN2RwX#^=c]htmzrct't't't't't't't't't't't't't't't't't'~~xPfQZWUWS&QFP)NqMRKjICFKC@@i?$>3>(=|=w=s=r=r=u=z>%>-"),
		lettres(-0.9307545187750385, 0.000185178416, 2, "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~y~a~8}]|q{yztyfxPw7uztbs;qaoyn,l5j;hDgngngngngngngngngngngngngngngngngngnb@W'MkD]<i6|2d/3+o(R%k$3#T#B#6#.#)#&#$#####$#%#'#*#-#1"),
		lettres(-0.6195486732284142, 0.000194216009, 2, "#######################################################(#<#`$6$u%e&`'d(o)}+0,>-Z/*0a2F415z7f8:8:8:8:8:8:8:8:8:8:8:8:8:8:8:8:8:8:=~HDQBZ*bXh1lCp#sewZ{)}>~?~^~m~v~z~{~|~|~}~~~~~~~~~~~~"),
		lettres(-0.5085681394661248, 6.56164741e-05, 2, "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~a}@{&w|t9p#kHfYaf[xWCS$N@I@D0>x9l4t0<.|.|.|.|.|.|.|.|.|.|.|.|.|.|.|.|.|.|##(*7_?#@6?E>B>'?@C'IWQMX6]L`[bocwd-d9dAdGdIdHdDd<d0c~"),
		lettres(0.05120327623078094, 0.000100569703, 2, "kWkWkWkWkWkWkWkWkWkWkWkWkWkWkWkWkWkWkWkWkWkWkWkWkWkWkWkXk]k`kakZkKk0jej0iKh^gjfbeDcnb'`*]}ZmZ/Z/Z/Z/Z/Z/Z/Z/Z/Z/Z/Z/Z/Z/Z/Z/Z/Z/j/yh~~|Luhn)fV^kT^I';Q/7'Z%D$7#L#+#&#$#####$#&#)#-#2#8"),
		lettres(0.03212334813423152, 7.62751892e-05, 2, "ONONONONONONONONONONONONONONONONONONONONONONONONONONONOePfRJTbWDZC^Rahdxgzjhm@p$riuOx*zN|]~P~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~f(De7T1C.[-Y,w+h)g'$$C###P%@'.(L)()$(x(m(a(R(B(2'}'l'Z"),
		lettres(0.0, 0.000120771581, 2, "q2q2q2q2q2q2q2q2q2q2q2q2q2q2q2q2q2q2q2q2q2q2q2q2q2q2q2q>qprfsuu7v^x(yIz_{f|]}C}~~R~r~~~v~X#######################################|&e*~0Q6w=qDxKfQyW<[Z_sb/cVd@d[dYdId<d5d4d8dBdRdge$e@"),
		lettres(0.0, 0.000119538106, 2, "##########################################################################################~~~m~m~m~m~m~m~m~m~m~m~m~m~m~m~m~m~m~m~j~Z~(|nzWw+r7l$d^[HRgJ/B*;(5O1h040B0V0i0x1)131:1>1>1;"),
		lettres(0.0, 2.12005184e-05, 2, "##########################################################################################myu+u+u+u+u+u+u+u+u+u+u+u+u+u+u+u+u+u+uZw$x|{-}'~I~~~X}1zmwgt:phmZk:j*jJk|mDnQoEozp7p5oro8nA"),
		lettres(-0.09491463568572606, 9.33044624e-05, 2, "mYmYmYmYmYmYmYmYmYmYmYmYmYmYmYmYmYmYmYmYmYmYmYmYmYmYmYm@l3j7gVd<`N[;VjR-MJHrDK?V:94X.g(p##.3.3.3.3.3.3.3.3.3.3.3.3.3.3.3.3.3.3.3/:2?7)=7DLLDTV][e1krqRv&yJ{o}G~A~l~x~~~~~w~k~X~A~&}b}?"),
		lettres(0.09354245162294687, 9.82051449e-05, 2, "h=h=h=h=h=h=h=h=h=h=h=h=h=h=h=h=h=h=h=h=h=h=h=h=h=h=h=h?hFhPhZh`h]hNh4ghg4fReidmc[b5`U^d[eY]Y#Y#Y#Y#Y#Y#Y#Y#Y#Y#Y#Y#Y#Y#Y#Y#Y#Y#Y#e'wU~~~.xVqgk*d6ZsO^AJ3E)`&-$U#O###(#6#E#V#j#}$5$I$]"),
		lettres(-0.36609513888605044, 0.0001256879, 2, "dDdDdDdDdDdDdDdDdDdDdDdDdDdDdDdDdDdDdDdDdDdDdDdDdDdDdDdQe-f-gJi$jilZnOpAr*scu2vcx:yk{8|V}f~f~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~te^7RpM$HaDxA2<|8*2Q,v(P%q$Z#q#A#(#####'#-#7#C#R#d#v"),
		lettres(-0.9230579663944016, 0.000184248881, 2, "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~y~a~8}[|p{wzrycxMw3uvt]s5qZorn$l,j2h:gcgcgcgcgcgcgcgcgcgcgcgcgcgcgcgcgcgcgcd-XgO;E{=`7H2r/4+j(F%M#g#-#$#$#%#'#)#*#+#+#*#)#'#%##"),
		lettres(-0.06850573269674085, 6.37683776e-05, 2, "#######################################################A$e'(*7.'2I72</A4F3JyOMTDYZ`'eTj{p3u)vMvMvMvMvMvMvMvMvMvMvMvMvMvMvMvMvMvMvM~~}WiYZmTTQVOfN@M'KhJ.GtE/B1?`=~=8===P=g>%>A>a?&?H?l"),
		lettres(-0.4907231653218906, 6.3461284e-05, 2, "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~`};zvwfssoPjgej`fZjV&QULdGSB3<k7N2G-],=,=,=,=,=,=,=,=,=,=,=,=,=,=,=,=,=,=,=###)5$?>AV@r?_?'?xC;I`QvY<^oasczdvdndTd7crcLc%bWb-a^"),
		lettres(-0.6195486732284142, 0.000194353049, 2, "#######################################################(#<#`$6$u%e&`'d(n)}+/,=-Y/)0`2E405y7e88888888888888888888888888888888888888;}FOO`XPaDg@khoPs8w4zp}<~F~g~t~{~~~~~}~|~{~y~x~v~s~q"),
		lettres(0.03266096309549185, 7.62102598e-05, 2, "OKOKOKOKOKOKOKOKOKOKOKOKOKOKOKOKOKOKOKOKOKOKOKOKOKOKOKObPcRFT_WAZA^Paedvgxjgm?o~rhuNx)zN|]~O~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~nQI[9p2b/F.(-6+~*$'@$Z###1$e&G'_(8(+'t'd'V'M'H'F'G'L"),
		lettres(0.048196832176261445, 0.000101182346, 2, "kNkNkNkNkNkNkNkNkNkNkNkNkNkNkNkNkNkNkNkNkNkNkNkNkNkNkNkOkRkUkVkPkAk'j[j'iBhUgbfZe>cha~`']{ZlZ/Z/Z/Z/Z/Z/Z/Z/Z/Z/Z/Z/Z/Z/Z/Z/Z/Z/Z/e^w[~~}pwcp+hW`uV|KY=o0c'{%($$#?###'#/#8#B#M#X#d#o#z"),
		lettres(0.0, 0.000120771581, 2, "################################################################################~R~r~~~v~X~(}s}s}s}s}s}s}s}s}s}s}s}s}s}s}s}s}s}s}s}r}f}<|6z7w*r]lsex^)TcL8D4=#7-2w0h0S0S0P0I0?01/}/k/U"),
		lettres(0.0, 0.000119449877, 2, "r%r%r%r%r%r%r%r%r%r%r%r%r%r%r%r%r%r%r%r%r%r%r%r%r%r%r%r1rdsZtjv.wUx~zD{[|d}Z~B~~###################################################Y%u)a.e4e;DB@I8OkUbZf_nbze5fdg]h.h>hHhNhQhOhJhAh4h#"),
		lettres(0.0, 7.82620112e-05, 2, "nHnHnHnHnHnHnHnHnHnHnHnHnHnHnHnHnHnHnHnHnHnHnHnHnHnHnHn+lejGg6c>^jXiSGMpH:Bm=T7f###################################################t'9,m41<pFAP.Y`cNk2qRvIyx|5}O~)~1}y}i}a}a}j}z~7~W~~"),
		lettres(-0.10239942221811793, 3.4781974e-05, 2, "CCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCC##22AqQcbBqIukukukukukukukukukukukukukukukukukukukv&v~xOz<|*}]~`~~~Q}5{2xWubrkp5n6m,ltlglTl>l%kdkCj|jV"),
		lettres(-0.23733660427277045, 0.000102291502, 2, "mtmtmtmtmtmtmtmtmtmtmtmtmtmtmtmtmtmtmtmtmtmtmtmtmtmtmtn&ndomq;r~tuvsxszl|Z~9~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~wvQ,9x3E1`1_1h1./K,o*$'i&.$z$$#A###'#.#2#4#4#0#+##"),
		lettres(0.04864847772487557, 0.000107391529, 2, "g?g?g?g?g?g?g?g?g?g?g?g?g?g?g?g?g?g?g?g?g?g?g?g?g?g?g?g?g;g2g#fgfBene0dAcIbIavavavavavavavavavavavavavavavavavavavavavavavavavavavavhg|H~~}+xNr?kLcPWxIJ9%+w$c#&###%#-#9#H#W#h#w$+$;$J"),
		lettres(0.0013526244610583265, 4.33081774e-05, 2, "*>*>*>*>*>*>*>*>*>*>*>*>*>*>*>*>*>*>*>*>*>*>*>*>*>*>*>*k,o0<4w:S@tGhNwV1^8d|h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0h0n}~~kWP<<>/](-$+##$n(`,G.Y.o.S.J.U.u/</b0+0P0u1;1]"),
		lettres(-0.9747546529043895, 0.000183563671, 2, "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~w~Z~)}A|H{@z,xiwCuwtPsmsmsmsmsmsmsmsmsmsmsmsmsmsmsmsmsmsmsmsmsmsmsmsmsmsmsmsmq&_|QLI%AW;86%1@,T'r$U#7###+#6#>#B#B#B#C#C#E#F#H#J"),
		lettres(-0.5660860531607969, 0.00018789018, 2, "#######################################################)#C#q$S%F&G'T(l*-+N,n-N-N-N-N-N-N-N-N-N-N-N-N-N-N-N-N-N-N-N-N-N-N-N-N-N-N-N-N0EB#OlX8`[frk{pWu=y|}A~f~~~u~g~[~T~R~Q~P~P~P~P~Q~R"),
		lettres(-0.4025885742829766, 4.11667842e-05, 2, "~H~H~H~H~H~H~H~H~H~H~H~H~H~H~H~H~H~H~H~H~H~H~H~H~H~H~H}v{ix0s=mJfm__W6OdHEAI>0>0>0>0>0>0>0>0>0>0>0>0>0>0>0>0>0>0>0>0>0>0>0>0>0>0>0>062##6NP8c7lxq4rSrxt6w?{.}z~s~~~x~_~2}]})|Q{y{FzqzB"),
		lettres(0.02637535861477474, 0.000108242118, 2, "hnhnhnhnhnhnhnhnhnhnhnhnhnhnhnhnhnhnhnhnhnhnhnhnhnhnhnhmhehVh?gygJfje|e%c}brb=b=b=b=b=b=b=b=b=b=b=b=b=b=b=b=b=b=b=b=b=b=b=b=b=b=b=b=hz|1~~}Jy)s)l?dDXgJ/9Y,E%&#:#,#$###)#0#9#A#J#T#^#g"),
		lettres(-0.06607157828851203, 7.94516637e-05, 2, "ghghghghghghghghghghghghghghghghghghghghghghghghghghghg{hqjAl=nZq2srvVy5{b}{~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~v5FL*5#1##%q)Z->0a3l6k9d<X?HAmCVDUDjDmDkDcDTDAD)Ch"),
		lettres(0.6437357168217278, 4.27328905e-05, 2, "iFiFiFiFiFiFiFiFiFiFiFiFiFiFiFiFiFiFiFiFiFiFiFiFiFiFiFiajplho3qvtewIyq{u}O~Z~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~w~U}i|Az$vZqxkvdV[(QbGr>*4z-.'7#s#3#%###.#G#m$B$}"),
		lettres(0.0, 1.36931466e-05, 2, "#####################################################################################################################################`&M+91b9KB.K?TX^Ufqn3t>y*|L~H~~~8|CzGxWvxuNt:s<rW"),
		lettres(0.0, 1.56951254e-05, 2, "#####################################################################################################################################Y&0*O0E7S?]HBQ>Z1cTk2qjw1{4}m~~~g}6{Nygx&vGtssPr="),
		lettres(0.06975647374412526, 8.19450088e-05, 2, "P4P4P4P4P4P4P4P4P4P4P4P4P4P4P4P4P4P4P4P4P4P4P4P4P4P4P4OrNLL)HoDr@<;95u0F*t%U#########################################################T%l)Y.f4z<%CcKcSj[_d,jwpuuwyt|b~;~a~q~{~~~{~q~`~I"),
		lettres(0.06566837201832475, 0.000107680081, 2, "eGeGeGeGeGeGeGeGeGeGeGeGeGeGeGeGeGeGeGeGeGeGeGeGeGeGeGeFeBe:e+dodJcvc8bJaQ`Q`#`#`#`#`#`#`#`#`#`#`#`#`#`#`#`#`#`#`#`#`#`#`#`#`#`#`#`#`#eBxl~~}bx'prijb^Y@NQA03x*E&2$g#f#2#,#/#1#1#.#*##"),
		lettres(-0.2563764772537204, 0.000104591003, 2, "n:n:n:n:n:n:n:n:n:n:n:n:n:n:n:n:n:n:n:n:n:n:n:n:n:n:n:nHo(p0qWs:u-w'y#zu|`~;~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~yz^kNNH`EUC/@F<n892l-5(g&$$f$)#Y#=#/#(#$###&#,#5"),
		lettres(-0.9630156899235736, 0.000182145922, 2, "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~w~Z~)}@|F{>z(xew>uqtHseseseseseseseseseseseseseseseseseseseseseseseseseseseseseqUcvVbL5BV;'5W17-8)D&*$*#=#*#%#####%#&#'#'#&#%##"),
		lettres(0.030108272236672444, 3.36027706e-05, 2, "#######################################################]&;*d0c7w@,H{R5[Re_nArJrJrJrJrJrJrJrJrJrJrJrJrJrJrJrJrJrJrJrJrJrJrJrJrJrJrJrJrJwy~~aMFA:j7O7G8N:/<)=V=I;(6e22.{-6,y-%-)-',},r,c"),
		lettres(-0.3513148005315931, 3.4712752e-05, 2, "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~F{qwVqmjrb~YQPbGk?+6q2{2{2{2{2{2{2{2{2{2{2{2{2{2{2{2{2{2{2{2{2{2{2{2{2{2{2{2{2{,s##<IPQUKRdMxIaGXI:OnZ/efmZr}voxxy6y)y#y$y+y:yO"),
		lettres(-0.5660860531607969, 0.000187324315, 2, "#######################################################)#C#q$S%G&H'U(m*/+P,q-Q-Q-Q-Q-Q-Q-Q-Q-Q-Q-Q-Q-Q-Q-Q-Q-Q-Q-Q-Q-Q-Q-Q-Q-Q-Q-Q-Q-Q/h=eIxT1^Le_juo0s8wH{1}Y~a~{~~~}~{~z~y~x~x~w~v~u"),
		lettres(0.10115050329599495, 5.92557601e-05, 2, "_o_o_o_o_o_o_o_o_o_o_o_o_o_o_o_o_o_o_o_o_o_o_o_o_o_o_o`-a>c=ewi%lLp(scw8zV}Z~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~vJGS.P&{%q'7(d)2(A&H$5###]%r(T*j,4,U,^,k,{-2-H-b"),
		lettres(0.03573088693323693, 0.000109649812, 2, "g#g#g#g#g#g#g#g#g#g#g#g#g#g#g#g#g#g#g#g#g#g#g#g#g#g#g#f}fvfgfPf.e[d}d3c:b7a-`U`U`U`U`U`U`U`U`U`U`U`U`U`U`U`U`U`U`U`U`U`U`U`U`U`U`U`U`Ueexa~~}lx'pRhya9WHL<>w2&(~%;$:#T#2#,#-#.#-#+#'##"),
		lettres(0.0, 0.000120483902, 2, "##########################################################################~q~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~|~h~$|JycuYp%i)`yW%MlDj<P5O05-&,7,*+|+u+q+o+q"),
		lettres(0.0, 0.000119771225, 2, "wnwnwnwnwnwnwnwnwnwnwnwnwnwnwnwnwnwnwnwnwnwnwnwnwnwnwnwxxBy%ytzr{r|o}c~I~~#############################################################:$x($,>1V7V=|DNJiPQUPYV]a_uaAb4b_bqbzb|bybqbcbO"),
		lettres(0.0, 8.67799614e-05, 2, "VQVQVQVQVQVQVQVQVQVQVQVQVQVQVQVQVQVQVQVQVQVQVQVQVQVQVQV5TsR[OUKmGOBf=a8N3<#############################################################H&/+-2#:ECiM]WJa^inp^u{yj|9}^~;~L~F~@~A~H~T~g~~"),
		lettres(-0.0887672213983914, 2.36522691e-05, 2, "L9L9L9L9L9L9L9L9L9L9L9L9L9L9L9L9L9L9L9L9L9L9L9L9L9L9L9L9L9L9L9L9L9L9L9L9L9##+p+p+p+p+p+p+p+p+p+p+p+p+p+p+p+p+p+p+p+p+p+p+p+p+p+p+p+p+p,3.M2_8L?TGTP'XZani?oou3y?|:~-~~~~~4}B|g|E|;|G|i"),
		fixe(-0),
		fixe(0),
		fixe(0),
		fixe(0),
		lettres(-4.499999999083343, 1.45971841e-06, 3, "~~~~{z~rv~d#~NE~41}pO}JP||A|L.{t#{:.zWYyqWy*4x:XwFuvO8uSjtT[sQxrKoqBLp5zo&Kmp*lY}kB>j(1hgdgH)f'Fd`lc;KaqK`Hz^|*]P~[%nYTbX'gVU-U&ySSBR$OPPPN}QMM_K{(JKtHz:GL?E|3DP#C%wAX'@0U>fU=A5;zZ:Xx9:=7yp6_c5G$41w2{U1l'0_T/U2.O)-LE,M7+Qi*Z,)gH(wm(0I'IG&gs&-~%Ts%%`$VP$1Q#mp#R[#=~#/+#&'###"),
		lettres(0.7000000000999989, 1.59242008e-07, 3, "~~~~{z~rv~d#~NE~41}pO}JP||A|L.{t#{:.zWYyqWy*4x:XwFuvO8uSjtT[sQxrKoqBLp5zo&Kmp*lY}kB>j(1hgdgH)f'Fd`lc;KaqK`Hz^|*]P~[%nYTbX'gVU-U&ySSBR$OPPPN}QMM_K{(JKtHz:GL?E|3DP#C%wAX'@0U>fU=A5;zZ:Xx9:=7yp6_c5G$41w2{U1l'0_T/U2.O)-LE,M7+Qi*Z,)gH(wm(0I'IG&gs&-~%Ts%%`$VP$1Q#mp#R[#=~#/+#&'###"),
		lettres(132.54, 3.71564685e-07, 3, "####&'#/+#=~#R[#mp$1Q$VP%%`%Ts&-~&gs'IG(0I(wm)gH*Z,+Qi,M7-LE.O)/U20_T1l'2{U41w5G$6_c7yp9:=:Xx;zZ=A5>fU@0UAX'C%wDP#E|3GL?Hz:JKtK{(MM_N}QPPPR$OSSBU&yVU-X'gYTb[%n]P~^|*`HzaqKc;Kd`lf'FgH)hgdj(1kB>lY}mp*o&Kp5zqBLrKosQxtT[uSjvO8wFux:Xy*4yqWzWY{:.{t#|L.||A}JP}pO~41~NE~d#~rv~{z~~~"),
		lettres(-0.5999999973333628, 4.24645354e-06, 3, "~~~~{z~rv~d#~NE~41}pO}JP||A|L.{t#{:.zWYyqWy*4x:XwFuvO8uSjtT[sQxrKoqBLp5zo&Kmp*lY}kB>j(1hgdgH)f'Fd`lc;KaqK`Hz^|*]P~[%nYTbX'gVU-U&ySSBR$OPPPN}QMM_K{(JKtHz:GL?E|3DP#C%wAX'@0U>fU=A5;zZ:Xx9:=7yp6_c5G$41w2{U1l'0_T/U2.O)-LE,M7+Qi*Z,)gH(wm(0I'IG&gs&-~%Ts%%`$VP$1Q#mp#R[#=~#/+#&'###"),
		fixe(0.38),
		lettres(133.58000000014164, 2.25592845e-07, 3, "~~~~{z~rv~d#~NE~41}pO}JP||A|L.{t#{:.zWYyqWy*4x:XwFuvO8uSjtT[sQxrKoqBLp5zo&Kmp*lY}kB>j(1hgdgH)f'Fd`lc;KaqK`Hz^|*]P~[%nYTbX'gVU-U&ySSBR$OPPPN}QMM_K{(JKtHz:GL?E|3DP#C%wAX'@0U>fU=A5;zZ:Xx9:=7yp6_c5G$41w2{U1l'0_T/U2.O)-LE,M7+Qi*Z,)gH(wm(0I'IG&gs&-~%Ts%%`$VP$1Q#mp#R[#=~#/+#&'###"),
		fixe(31),
		lettres(-0.10606740839010037, 1.99855592e-07, 3, "~~~}6l{GMyKyv|St.zr66r2itLLxC]zykz}&y*9va(uPBubQv`7v_`o-$Wcu:{4(`Z####_}(jr2IO<}o?~e7Qz-H?)bx+]42v>>2{GnaGCH<m?3{i1^l3rE:lpEDtMNoJTp>f.6Cj5/#9V(CWAPgAZrIY6<M:2D2xBcnGW;RsWbOao'&v(vx*mw]wv7|tFrrnJrM#t(xwF$ya)yi2y(mwoLuXbs3}r3zs6ivA}y8sydwxqawQruNxrxGq9?qWutJQx6%yi9yD2xCuvfH"),
		lettres(-0.7368146442419349, 7.08439254e-06, 3, "~~~}^=|7hzp%ySkxG8w@Qv9Vu2Jt+-s#]qx$pp;ohHn`MmVOlK^k?sj41i)Lg|efvwet~dw<c|Vc(@b2)a=?`IT_V;^c~]q9]#a[3%ZB~YS>Xd`WtlW(MV8^UIQTZVSlAR|@R/&Q;}PFfOOINVCM[nLa)KdFJg&Ii>HkGGl|FmtEn0DmlClsBkFAiF@fv?cz>`:=Z^<U;;OA:I#9BM8;t75K6/@5)V4#o2z+1tB0nZ/hs.c/-]F,V_+Pw*K3)EJ(?c'9{&47%.N$(g###"),
		lettres(0.38200256747392525, 4.77657883e-08, 3, "2r-)+6#jb#R2(BA1dS>UJMIy]_&kP2vGv}0'~z;{[$sRWgX3X0[HqE:Hn.NI&E}#'f$qz+Y+6PoDB{SW(cKVp=My_`~No~7?xvko/tb%,R&CBsm5:F*e3$KZ#12&~//R);j:JD_Y`+hw?tRb|2m~~~|b2uO2j7%[1[KuU=0p0Y0'^Z#?@$*p)t44&jAI)PPP`Wxm{7x-m}w1~bazCFqGqdq1U,KEpE7j|,Qo%?o###%o4-N?9*bGAvV]Bf7grNx{#r~po}UFw<nlgZ_.4"),
		lettres(-95.72630917511806, 0.00138356125, 2, "-{9fH*WEfur~{>~u}Bvpl-^EN3?92;(c#]#](c2;?9N3^El-vp}B~u{>r~fuWEH*9f-{&*##%),&7.E*T@d/ppy~~W~(xQnTa=Q:B/4]*<$9#6'>0&<KK-ZGiUt~|I~~|It~iUZGK-<K0&'>#6$9*<4]B/Q:a=nTxQ~(~Wy~ppd/T@E*7.,&%)"),
	} },
	{ a = 6, z = 9.6, n = 55, c = {
		lettres(-4.116519354838708, 4.46892576e-06, 3, "~~~}?^{]<yyxx:VvW6ttrs5PqR0ooln0JlM*jjei+DgH$ee_d&>bBy``X^}8]=sZZRXx1W8mUULSs+R3gPPFNn%M.aKK?Ih{H)ZFF9DcuC$SAA3?^o={M<<-:Xh8vG77'5Sb3qA21}0N[.l;-,v+IU)g5('p&DO$b.###"),
		fixe(133.2),
		lettres(-3.966519354838709, 4.46892576e-06, 3, "~~~}?^{]<yyxx:VvW6ttrs5PqR0ooln0JlM*jjei+DgH$ee_d&>bBy``X^}8]=sZZRXx1W8mUULSs+R3gPPFNn%M.aKK?Ih{H)ZFF9DcuC$SAA3?^o={M<<-:Xh8vG77'5Sb3qA21}0N[.l;-,v+IU)g5('p&DO$b.###"),
		fixe(84),
		fixe(42),
		fixe(0),
		lettres(-0.03705793145940219, 5.48164523e-05, 2, "###^$=$y%U&.&^/qPUiUrVx>z>|A~8~M~[~j~v~}~~~w~i~R}z|]{+yoy2xbvMr]mMg8`3WUO`Gt@_:K5b2g1v1v1v1v1v1v1v1v1v1v1v1v1v"),
		lettres(0.5867510640751987, 4.43801593e-05, 2, "swtiuUv=vywPw{~~zJYLE@<2:#=xBCBPB?B/A}AvAwB&B:BWBPA8?I=e<b<[<h<o<^;{:X8F5B1X-J)C%x#`##########################"),
		lettres(0.05666706738088107, 5.02270161e-05, 2, "[+ZZZ1YiYIY0XxRRCz9P2[,j*_'Q#s#S#E#7#+#$###)#6#I$7&A(h*`+^,9.x3V9lA@ImRw]9f>nXuWzq~*~~~~~~~~~~~~~~~~~~~~~~~~~~"),
		lettres(-0.27102204539571056, 0.000112315802, 2, "###p$a%N&8&w'Q2'R@m7vryyzIx4uXuLuPuTuWuXuWuTuOuGuZvXwoxwyRy_z)zg{U|H}8}z~O~p~~~}~u~l~h~h~h~h~h~h~h~h~h~h~h~h~h"),
		lettres(-0.7161478410797915, 0.00011860449, 2, "~~~/};|K{`zzzAoHL)0e&q#Z##$+%L%P%I%C%>%;%;%?%F%P%T%C%/$}$w$y%,%G%o&G','x(t)z+(,0-)-c-t-t-t-t-t-t-t-t-t-t-t-t-t"),
		lettres(-0.6910069763101985, 1.97488669e-05, 2, "HxHFGoG9FaF0EaJ-`5yp~~~.}Extr}rqs2sPsisys|sqsWs1r0o_lGiLgqg[f}eZc8_UYARNJ3@z7[/0(J$6##########################"),
		lettres(0.3001443164542503, 5.73182115e-05, 2, "v}wLwtx<xZxuy.~~|BatL$@,<m?0ATA[ARAHAAA>A@AIAYAoAH?,;k8X6_6X7(7e8<8M8#6b4H1:-M)S&(#d##########################"),
		lettres(-0.2719267898887413, 4.28248747e-05, 2, "z:zEzPz[zhzrz{{l~~rP]ILGGRJ>LxM#LvLmLfLcLgLrM(MAL]I-D(?.<.<$<a=V>9>?=H;A8)3o/'*A&D#i##########################"),
		lettres(0.762579800058279, 1.9553781e-05, 2, "kTk?k+jujdjRjAs8~~wFVQ0j###v$m%d&Y'O(C)7*)*u+c,M-3-Q-C,},b,y.B0h3x7^;`?mCrG_K%MqO}Q>QaQaQaQaQaQaQaQaQaQaQaQaQa"),
		lettres(-0.5393179118711251, 9.484693e-05, 2, "|v};}^~#~C~b~~wweTLh6I'A###;#S#l$)$A$Y$r%-%D%[%r&*&8&8&,%y%~&H'.(+)9*S+u-<.[/r0w1g2:2G2G2G2G2G2G2G2G2G2G2G2G2G"),
		lettres(-0.2062663700761304, 3.74619988e-05, 2, "}<}Y}v~5~O~h~~wye^Lw6U'E###:#R#j$&$=$T$l%'%=%S%j%}%|%k%e%m%w&D'1(7)O*v,H-y/H0i1w2n3E3T3T3T3T3T3T3T3T3T3T3T3T3T"),
		lettres(0.29165462974837425, 1.1008118e-05, 2, "~~}k|K{)ycxFw4z@|,nINq.P###[$7$p%K&'&^'7'm(D(v)J)w*T*x*P)a)a*8+3,I-q/E0x2G3i4y5v6]7)74747474747474747474747474"),
		lettres(-0.7382968043285859, 0.000208106838, 2, "{D{E{E{C{w},~~`/]O]EcVi{jJj^jyk?kdl-lNlkldj6`XF}9y8+5M0r+s's%5#a#####W$]&$'P(l)X)f)f)f)f)f)f)f)f)f)f)f)f)f)f)f"),
		lettres(-0.05315587761511108, 8.34591932e-05, 2, "'Y'L';''%s$'*DuAvvw;uhqyqQq:ptpJoxoHnxnRnar5zy~~xEvns|n-f.]]TdMWF}@`:K4>.O)H%V#E##############################"),
		lettres(-0.24209261870031779, 0.000121543785, 2, "#Z#N#;###%$1-D{)|R|Hw3pMozogoKo+nbn;mumVmYosw8~~}?|k|%z3wBtBqsp/o%nBmumRm+lYl.knkhkhkhkhkhkhkhkhkhkhkhkhkhkhkh"),
		lettres(-0.5655493491661384, 0.00010739418, 2, "~~~p~b~S{2sNiwY4XMX@XhY'Y+Y2Y<YGYTYbYoYzYrXcV[U/TsTkTNS`R+O^L@H<CY>E8j3%-T(n%>#B##############################"),
		lettres(-0.631433730588174, 0.00016093176, 2, "###1#@#N$S&='2AEB:Ay<$5Q5&4q4Y4=3{3[3?3'366#?5TW`^b6d?guk[nPpNqvs3tWv:x9zE|D}y~p~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~"),
		lettres(-0.9954687875130444, 0.000148766889, 2, "~9~F~X~p~~~Cuf)4'L'E+80j191N1k232[3(3N3o3h1()>##&L'B(m+{0G5$8z;~>;@#AFBVC_D_EOF#F,F,F,F,F,F,F,F,F,F,F,F,F,F,F,"),
		lettres(-0.19023817657167563, 3.31375073e-05, 2, "yPy:y#xgw.tiww~~kGe7e6dCdJdie8emfJg&gWh#h^jejX`.V?T}UqW.X3XdXRW@ThPKJ3B)8o/c(7#k##############################"),
		lettres(-0.576940711340035, 0.000167674753, 2, "z7z?zGzL{;|l~~a1]z]]c%h8h[hni+iJimj3jRjljmi#`oI3<{;78V3k.I)r&X$N#@###L$Z&@(=*)+4+G+G+G+G+G+G+G+G+G+G+G+G+G+G+G"),
		lettres(0.2714376197217935, 7.67882102e-06, 2, "*1([&6##(b;pTdm&|[~~{6wCsLoPkRgRcS_UZYVbRuP9OxQfT.TjTzU=UgV:VkW>WiX0XKX_XlXsXvXwXwXwXwXwXwXwXwXwXwXwXwXwXwXwXw"),
		lettres(0.8771500659141277, 7.16047465e-06, 2, ",'(f%b##)&:}Oja8jan)oSq#rOs|uLvxxFyo{9|]}{~t~~~D}S}7|?zNwmtEp;kYfPa/ZeUMP`LXIRGjGMGMGMGMGMGMGMGMGMGMGMGMGMGMGM"),
		lettres(0.16656002249929777, 2.55890556e-05, 2, "wuz<|`~~z7j3RT:y(q###*#0#7#>#E#L#R#Y#`#g#m#q#r#o#k#t%''C*Y.X308*=5B?G:KoOsS4U[V~W7W7W7W7W7W7W7W7W7W7W7W7W7W7W7"),
		lettres(0.054504340297491675, 7.56094659e-06, 2, "yK{g}Z~~ywk$UX@d0v+I*f*%)?(Y'r'/&G%a${$9#T#(###A#j$%%M(?,?196s<|C=I[OfUFZE_ObPd4dOdOdOdOdOdOdOdOdOdOdOdOdOdOdO"),
		lettres(0.0712220870721354, 4.88691846e-05, 2, "amb3bWb|cDcgd*dFd_dqd~e)e+e'dydjdVd>d$cccDc&bebHb/axbZdYh>m>qOs5yq~M~T~`~n~|~~{{v+oNj3h:fnc<^)VYO2G,>c6=.D']##"),
		lettres(-0.11530617274974607, 2.0137499e-05, 2, "+0*U)u)3(J'b&x&5%Q$t$@#q#M#5#'###*#<#Y$$$S%/%m&T'A(r85P;gRw5~~~e|5ymw@u#s-qqq@pwp3nom(l2lAlimIn<o@pQqls)t:u5um"),
		lettres(-0.10430217428256766, 1.96473344e-05, 2, ")#(^(6'i'<&j&:%h%;$l$D#}#_#E#3#'###&#1#D#`$&$O%$%Y&x5`LnbPokuNtrqNnpm'kCi|i'hahehkhDgAfcf|gahljDlHnzq~uLy,|Q~~"),
		lettres(0.878931339477665, 1.40359733e-05, 2, "IRHtH5GPFkF+EIDnD<CnCLC5C(C&C.C?CZD#DMD~EWF2FkGGG|HcKnLzH[@F9%6@+G#<#F#C#5####(^2z=fEgHQJRO:Uk^5eilss)x({`}v~~"),
		lettres(0.927027907360538, 7.41970906e-06, 2, "~~~q~_~I~0}p}P}/|j|F|${^{=zzz^zEz0yzymydy`y`yfypz$zM}Jy2gUM,823;+p%U%:$d$##A##'8.d5e:7;Z=qC%IrQ1Wy^PbIdRdud#bh"),
		lettres(-0.14369789208783557, 2.53445111e-05, 2, "*N*#)N(u(<'^&~&C%g%1$[$0#g#H#3#'###)#8#P#r$@$r%M&/'W6fO.g'w'~d~;{1xLv'slq{pgp8o|oSnMlsl$l:lqmlo*pgrhu.wkzV}.~~"),
		lettres(-0.015134318354453977, 9.04868312e-06, 2, "w-wuxeyWzK{=|,|q}Q~)~Q~n~}~~~r~W~0}W|u|+{5z9y8x4w/u,a*Dh2<+T+B,>.H/{0[191h2+282#1X1J1b1v1c100;/(-S+d)a'V%Y$###"),
		lettres(0.05955594366245035, 3.79287252e-05, 2, "$@#|#`#G#5#(###%#/#@#Z#|$G$w%O&-&j'M(2(s)U*6*n+D+p,W46BvT}g+r_uGya}.}N}x~G~m~~|xy2uSs0rIq0n.iye4`L[8W|UxU3UKV,"),
		lettres(0.717813467321696, 1.68360855e-05, 2, "##%I'{*T-,/U1n3q5V6z7y8S8e8N7q6p5O3p1z/s-`+G)0&{$w#[-wBRYonPzQ}(}X~,~R~l~x~}~~~~~|~{~}~}~I}&z~xHuMr@o0l.iKg?ey"),
		lettres(-0.0056721329201726125, 1.94248845e-05, 2, "~~~R}m|p{^z8x]vrt|r}p{nyl{k(i=gaf9e%d&c=bmbVbXbqcBcm^-OX=V,]##$l*U1N8k?_E>I*JUIbGsGII'JFJfKWLoNDP+QwSeUHVtX'Xk"),
		lettres(-0.0029867951601740697, 1.76800646e-05, 2, "~~}[{}z.x+uxscqJo4l~jvhzg1eUd2c$b-aMa)`ya)aLb*bxc}dw_9Pa>`-M###M'D,&0w5M92;]<Y<%:q:T;Z<O<p=c>{@SB=D/E}GcI5JEK/"),
		lettres(0.5095050994228687, 2.05217928e-05, 2, "vHt[rkp}o9m^l8k(j2iXiBiLivjbklm3nmp]rYt_vexhzb|M~(~~wFg$P];/+y(T'm&r%n$j#s#:###0#L#S#:#&#h%O(%+1.`2A5z9@<:>T@$"),
		lettres(-0.11995161174696388, 1.87080326e-05, 2, ")|(s'o&r%}%5$T#}#U#9#(###)#:#V#}$R%1%u']9pT=jww{|r{(ypy1x'wjxDyj{n}3|Zz0w-ukuyvBv{wjxhys{)|<}E~:~n~~~~~~~~~~~~"),
		lettres(0.06451208827548435, 4.98733059e-05, 2, "d3c]c)bQa|aK`|`T`4_v_c_X_U_[_j`$`A`fa4afb{d~hQm>qEs6y|~b~p~z~~~|~m{duzoTjJhYg3cd^YW7OyH#?g7N/b)'$O############"),
		lettres(0.8781213660138097, 1.41768419e-05, 2, "EpF6F[G%GJGoH4HSHnI'I8IBIGIFI>I1HzHaHCH6K?LaHjAA:_7l,:#X#C#1#'###4(u3,=gE_HEJEO*UW]|ePlWriwh{C}Z~d~~~~~~~~~~~~"),
		lettres(-0.11416051237893061, 2.10189593e-05, 2, "+1*#(t'm&l%s%($D#m#F#.###&#8#W$($b%J&>(#7JMR`&ijltkDiihph/g{h@i5jOkfl,k0iIhUhmiLjNkvmgp%rgumy'|(~:~~~~~~~~~~~~"),
		lettres(-0.15318175340035184, 2.66646342e-05, 2, "*Y)O(I'H&M%[$s$8#f#B#,###&#6#S#|$T%8&%'b7UN|cTo?sWqtpMoanenOn~p4qys;s,q<njm]mpnDo4pAqlsXubx&zP|j~J~~~~~~~~~~~~"),
		lettres(0.9267093170570286, 7.496121e-06, 2, "|b|#{@z^y}yExnx@wwwYwDw9w8w?wQwlx2x]y2z,~~{diwO39l3w+?$3#O#)###9#p(Z0&6f:v<2>ECMJ5QEX&^ObAdEdfcobWb(b(b(b(b(b("),
		lettres(0.06350891490374136, 3.75796329e-05, 2, "###2#E#]#v$6$Q$n%,%C%W%i%u%}&$&#%y%p%e%x-o>*R2e{r_v'ze~D~j~}~~~m~G{vx&tUrEqfpKmGi4dH_^ZHW0U.THTeUIUfUfUfUfUfUf"),
		lettres(-0.01538847800683753, 9.45643674e-06, 2, "w~y4z?{B|:}'}d~8~[~s~~~}~p~W~4}c}*|C{SyNcGE~4Z.}/*051>1~2:2A271x1N0h00030g1*0r0?/K.<,n+-)8'@%U$0#;############"),
		lettres(0.04446785253353042, 1.12923626e-05, 2, "~~|Hydvzt7qXo,lqjti8g|g,f`f_g(gsi(jYlJmxc[MT6^&S##,n8-@zF?GXD]=k3o)q%w)z1~5z6T8#:0<l?jBvF$HwKLMLNfO.O.O.O.O.O."),
		lettres(0.7131219575230814, 1.74034741e-05, 2, "3M2$0F.],k*y)0'N&#$j#p#8###/#]$L%X&|(U*l70K=aBrS|u~x~~~|~y~w~z~~~}~u~p~u~|~}~K},{-x[ujrfo`lgj0h*fhfAfAfAfAfAfA"),
		lettres(0.5062114303244515, 2.1394378e-05, 2, "lpnYpQrRtWvZxSz>{q}/~,~f~~~u~I}[|P{,yOwBm~]^Hs5~({%V$R#`#/###>#|$x%p&3%o%+$f%H'))Q,R/t3G6s:,<w?-@R@{@{@{@{@{@{"),
		lettres(0.02736532149567774, 1.13024421e-05, 2, "~~}c|D{$ybxEw0v#t~t.sJryr_rWrds&sVt:u,uQjhTi=<*m##'r._3w7+7q6+2%,*&)#_&(*y-C-v/9173a6J9@<5>uA9C+D<D_D_D_D_D_D_"),
		lettres(0.22985659046895085, 3.33468918e-06, 2, ";^>oBPFPJbNwS$VpZ9^-`>agbBb)`u^pZyW:RuM}H`C+=M7z2f.$)z&d$G#0##$$&1)I-e2y8{?]FiN1U^]}e#kQq?v9z3}#~[~~~,{{x]t5nk"),
		lettres(-0.07010901418819523, 2.84928419e-06, 2, "@$:04f/r+_(4%U#m###2$@&J)N-E2*7M=ICmJPQ@X._hf(kuq.u_yC|3~)~~~z}{|'y=uhqRldgJamZ{U&O1IND,?1:h6~3{1d0>/h0*1:3;6'"),
		lettres(-0.06480852689695815, 2.44428596e-06, 2, "=+761x-A)Q&R$I#9###d%A'q+6/A419V?MEgL9RrYK`qfylWq^v#yX|?~.~~~x}z|+yKv*r,mZhgcZ^AX&RpMpI/Do@}=a:z8s7L6f6c7D8f:h"),
		lettres(0.9620993863173808, 1.08566883e-06, 2, "ZmVWR+MPH{DZ@[=.:;816t6R7-8_;.>NB[GILkRRXO_QeHk%p5tkx^{a}k~v~~~&|%y#u%p0jPd3]BU2MnFO?E8b2Z-A)$%l#i###S%B(E,S1b"),
		lettres(0.9815634127490876, 6.27537264e-07, 2, "##'`-+309^@KGGNDU9[uc6i-nOs8w=zU|{~L~~~U}1zow_sfo4j6d{_[YFTJOvKwHUEqCoBJA^ABALAuBUCAD4E%EnFSG.GZG|H6HAHCH;H,Gs"),
		lettres(-0.08696120820433136, 3.36504307e-06, 2, "<P6i1Y-,)C&I$C#6###g%G'{+D/U4J9v?sF4LhSGZ#aGgNm)r*vEyt|R~7~~~m}c{cxsu>q,lCg4ag[-ULOsJPEJ@l<`9.6:4,2d2*2:364w7B"),
		lettres(0.0255592649235455, 1.6921883e-06, 2, "W^_,e=k+pEu#xt{u}z~~~|}t{gxWtMoQiocU[qTuMqFu@49w44/1*w'S%)#U###F$b&p)i-G1]6D;M@oF?KkQ/V7Zx`1clfji$jNk/j{i}h7eg"),
		lettres(0.13795527724881954, 3.95327369e-06, 2, "~~wpp'gm_>UhMBE<=g6t0s+o'q%%#G###o%o(z-+2.7v>;E$K{RvY]`}fjksp0sTu~wPx)wjvbturSoelYi=exb^_S[dY:W8UcTbT7T>TvV#WU"),
		lettres(0.6361600302600077, 6.104909e-06, 2, ">SChIOOVUm[~byhIm:q<t?v:w%vVttr#n#i#c0[]T_MHF1?,8M2K-7(|%k#k###N%4(+,+1,6{=RDXK|SMZsb}i[oYtix||/~1~~~Z}$z8vAqH"),
		lettres(0.09683533304792738, 5.10270877e-06, 2, "%>$3#s$H%l(%+,.{3V8m>YDnK?QzXV`#f-kipou5xm{Z}V~c~~~Q}<{Dxnuer-n)i_dw_xYgTIO%I]D=?+:-5J1--9)w'2%)#a###*#w%P'k*g"),
		lettres(0.10059862855371154, 7.04172388e-06, 2, "4P2<0W/M.{/-/x1H3U6B9f=bB/G#L6QaW;]ucJhhmgr=v<yZ|5}~~y~~~1|LyvvUrOmjhQbn[lUWO;I$Bw=+7_2c.>*T'O%4#b###1$0%|(Y+~"),
		lettres(0.7107541004269786, 4.07728127e-06, 2, "}XwNpChH_tV%M,DI<94r.Q)H%e#V##$%&X*U/j6&=-DhLdTd]Rdvkaq]v]zU}=~k~~}x{Yx*sNmugR`SX1PZI1B%;M5d0z-B+'*.*],T/n4A9x"),
		lettres(-0.07018714552315584, 2.909961e-06, 2, "4)7O;X@:EGJxPbVW]Mc6hdmorLvOyo|G~0~~~x}w{}y/uKp{kkf$_kX7QOJfD+=g7n2K-h)o&h$W#@###Z%+'H*P.;2_7U<uBVHNNUTcZnapg_"),
		lettres(0.2322738039269763, 2.67711981e-06, 2, "~~yjsRlHd`[QS2JuBv;K4b.p*&&I$(###:$j'M+8/u5<;2ABGVMZS:X>]W`xc9dMdUcRaI^AYFTeOOIuD.>F8t3m/C+b({'=&j'N)G,U0r6:<Y"),
		lettres(0.9630051539083401, 9.0860009e-07, 2, "##(=.X5a=CEFMUU[^Ee]l5q{vizR}1~_~~~4|=yEuSpvk[ep_hXSRELMF|B*=v:X856m6I7%8Y;&>9B+FKK.O|ToYQ^sbif(h^jJkDkHjVhof;"),
		lettres(-0.06558181039707665, 2.62244276e-06, 2, ";N>:AZENIkNLSHXU^icyh|mfr-v#y>{x}k~n~~~<|bz6vwrrn,hibx[gU>NjH<Az;w6?19,p)1&=$<#3###h%G'w+;/D419T?JEgLCS2Z)azhb"),
		lettres(-0.08755889429040999, 3.52372495e-06, 2, "6[9]=<ANF2K9PZV0[hb=g^lcqAuKxw{a}^~i~~~?|fz9vyron&h]bg[OU#NIGtAS;P5v0s,Q(u&+$1#.###k%L'|+;/=3|96>xE&KHQ|XZ`6fa"),
		lettres(0.9811058627921782, 7.38413231e-07, 2, "CuAR?4<|:v9*7V6L5p5k6G7e9l<_@;DXISN}TlZnapgcm5r4vPz$|^~?~~~a}F{2x+t6o]jKdh^_W;PeJ-CY==7B1w-/)/&'#}###1$M&t*D.k"),
		lettres(0.13613942613344046, 4.85629657e-06, 2, "V7Yp^]bPfAj%mLpPs(u$v<vjvIu5s+p,l;gabH[YUDNtH?An;X5j0S,#(>%R#g###@$d'-*P.j3p9Y?uFXMRTS[Kc*i?n{sux%{9}P~h~~~:|X"),
		lettres(0.025208634069059238, 1.74632137e-06, 2, "f6bW^CX_SXN:HjC<=t8d3r/K+W(@%k$$#)###p%W(6+e0&5,:mA'GaNTUP]Cczj-octVxY{d}o~x~~~(|3yIusq_lqgYb#[3U6O6I:CI=j8D3="),
		lettres(0.09694731359747026, 5.23739802e-06, 2, "##$+%s(>+@.t2w7D<2A9FSK|QOW#]Mbkgtlcq.u+xP{;}@~X~~~P}*zgwNsEnOhwbm[=TSMbFx@I:?4f/l+Y(5%a$$#:#E$C&0(d+{/p4<92>J"),
		lettres(0.6388071372535888, 5.10255927e-06, 2, "~~y-r>jgb_Y;PlHN@S942_-*(]%H#S###r&()S.33s:IA_I@Q7Y+achlo1tXxv{{}a}||rzDvYqckne4^(U`N;G-@M:R5M1L.X,z,U-H/L2Z6i"),
		lettres(0.709147428646063, 4.93996944e-06, 2, "7v=)BpI$OGUj[ybcgtlAoxrSt,tWsyr5oGkZfwaJZ?SdLlEl>v8B2@-)(h%U#Z###l%})Q.;4-:qB;J+R,Z$bZi^ovu9yQ|Y~K~~~:|:y'teoF"),
		lettres(0.10228324472665684, 6.4740205e-06, 2, "##%5(6+z0E5F:u@mG#MDSjZ,a9g(lKq>uRy%{j}c~j~~~D|xzdwkt8p/kWfbaT[:UzPeK^FoBC>>:f7c5:3I281b1j2O3j5Y7u:Y=]@xDFGzKS"),
		fixe(-0),
		fixe(0),
		fixe(0),
		fixe(0),
		lettres(-5.436522132616486, 4.33622778e-06, 3, "~~~}?^{]<yyxx:VvW6ttrs5PqR0ooln0JlM*jjei+DgH$ee_d&>bBy``X^}8]=sZZRXx1W8mUULSs+R3gPPFNn%M.aKK?Ih{H)ZFF9DcuC$SAA3?^o={M<<-:Xh8vG77'5Sb3qA21}0N[.l;-,v+IU)g5('p&DO$b.###"),
		lettres(-0.21999999999999997, 2.1231678e-07, 3, "###$bC&De(())gJ+Ik--/.lP0Nq2253qV5Sw77<8v]:X}<<B={c?_(AAHC$iDd.FFNH)pIi4KKTM.vNn:PPZR3|Ss@UUbW9&XxFZZh]>,^}M``nbC2d&SeetgH9i+YjjzlM?n0`op$qREs5ftu+vWKx:lyz1{]Q}?s~~~"),
		fixe(133.94),
		lettres(-4.136519354838708, 4.46892576e-06, 3, "~~~}?^{]<yyxx:VvW6ttrs5PqR0ooln0JlM*jjei+DgH$ee_d&>bBy``X^}8]=sZZRXx1W8mUULSs+R3gPPFNn%M.aKK?Ih{H)ZFF9DcuC$SAA3?^o={M<<-:Xh8vG77'5Sb3qA21}0N[.l;-,v+IU)g5('p&DO$b.###"),
		fixe(0.42),
		fixe(133.9),
		fixe(23),
		lettres(0.020857569542246684, 1.9926527e-08, 3, "`UyJbz;Y*9w~JDHjGe}VY|9rso'e??I{&-hN###2#TXtjz('~.0tDee1AP,w;/z/3V4LeP$grgF~~~{.NrQAaKKG-E4cn4@BJ,5mc0~wezukole_<PF6S.ym';b76O]^#zfj~5%vVGi^2U2}Ag=8ql?U4YInv}5~XsxM7"),
		lettres(-4.104556579725804, 4.4690499e-06, 3, "~~~}?^{]=yyyx:XvW8ttts5SqR3ooon0NlM.jjji+IgH)eeed&DbC$```^}?]={ZZZXx:W8vUUUSs5R3qPPPNn0M.lKKKIi+H)gFFFDd&C$bAAA?^}={]<<<:Xx8vW7775Ss3qR2220Nn.lM---+Ii)gH(((&Dd$bC###"),
		lettres(0.38202310287092106, 4.77385374e-08, 3, "_,SNy4?ya2n5)&m#e~#MM(=t1`V>R0MGH]]>kO1vGM}/z~z;{ZpsQ}gV{X._Hn[:E?.J=&AI###$m@+Tm6M-D?|STrcJ.p<dy_F~Nm~7<xvMo/(b#YR$*Bpg56Z*`q$F{#,L&y[/M~;fnJA{Y^5hv2tR0|2`~~~|b'uNa"),
		lettres(-95.7263091751181, 0.00138198258, 2, "%)##&+-|9iH.WJf|s*{G~~}Kvxl4^KN8?<2<(d#]#](d2<?<N8^Kl4vx}K~~{Gs*f|WJH.9i-|&+##%),'70E-TEd6pxz+~b~2xYn]aCQ?B24_"),
	} },
	{ a = 9.6, z = 12.4, n = 43, c = {
		lettres(-6.735874193548387, 3.47580356e-06, 3, "~~~|onz`^xPNvA>t2.q~zookm`ZkPJiA:g2*d~wbog``V^PF[A6Y2'V~sTocR`RPPCNA3L2#I~oGo_E`OCP?AA/?1{<~k:o[8`K6P;4A+21x/~h-oW+`G)P7'A(%1t###"),
		fixe(133.2),
		lettres(-6.5858741935483875, 3.47580356e-06, 3, "~~~|onz`^xPNvA>t2.q~zookm`ZkPJiA:g2*d~wbog``V^PF[A6Y2'V~sTocR`RPPCNA3L2#I~oGo_E`OCP?AA/?1{<~k:o[8`K6P;4A+21x/~h-oW+`G)P7'A(%1t###"),
		fixe(84),
		fixe(42),
		fixe(0),
		lettres(-0.03369463554987527, 5.50914599e-05, 2, "%Z%=$v$M#~#P###O9)Qua3nu{V~~|o{6znzJz+yoybyaykz$zB{4|N}a~U~z~2{yxtuCqSmViWefb2_([SYcXa"),
		lettres(0.7811809465619864, 2.14835598e-05, 2, "k{kikHjwj=iThdis~~i^SnJIBa@3EEI7InJFJuK;KOKQKAJ~JQHRDpA%>+<l=2=y>9=c<29b6G2W.Q*W'/$Q##"),
		lettres(-0.10730332041279174, 5.03406719e-05, 2, "~~~g~T~F~=~9~:}yvrm1^*F8,M#W#I###a$@$u%@%V%X%H%%$P$c%}'K(H(f*m0W81@RI/Q^Yjb<hynWs%v3ww"),
		lettres(-0.25888569106016557, 9.25621377e-05, 2, "&1%n%E$r$<#_###g@<a:mpogl$igh7f{g$g(g,g.g/g0g/g-g*ggi:jql#lNm(napfrxu+w1y&zb|+}7~*~a~~"),
		lettres(-0.4926819845242937, 9.01489663e-05, 2, "{A{h|;|r}S~9~~~3]_7V(##J$L%g&M';'A'G'L'Q'S'S'Q'L'F&y&1%X%G%H%1$U#x#K#.###)#>#`$-$V${%5"),
		lettres(-0.8155829359350011, 2.43396585e-05, 2, "z({'{~|u}d~H~~~suMfoPL;h*b%N$>#)#'#&#$#####$#'#*#-#k%&%}&E&J'0(~+(,i-r.8-w-&+l*I)0(0'V"),
		lettres(0.1954690033895909, 6.92013139e-05, 2, "{;{H{O{R{O{F{9{V~~o7XEC]0*)}.+0^0~1A1^1t2$2'1{1j1O09-^*D'?%i&[(f*r,I-7-9,R+3)G'I%Q#z##"),
		lettres(-0.29605455369841244, 4.48569796e-05, 2, "|[|J|9|){t{e{V{^~~vG`YGt2^,w2o6i787d8-8J8[8_8R8:7r5w1v-3)''&'k)^+Q,p-M-@,N+()9'<%G#v##"),
		lettres(0.5636556065194085, 3.87237271e-05, 2, "~#}O}&|_|C|0|(|<~~zsfHD](b###R$F%Q&h'|)&)p*<*?)y)5(;'f'w(_)4)D)w*i+r-..O/u1;2V3e4a5E5j"),
		lettres(-0.5273439335832939, 9.49388919e-05, 2, "~~~n~Y~B~(}g}G|Vr)]tE10u%%###7#Z$+$^%3%_&$&5&6&%%b%:%$%,%J%a%h%}&B&n'E'}(]);)t*J*v+9+K"),
		lettres(-0.4249270616485511, 6.50972248e-05, 2, "~Y~j~u~|~~~{~r~5s%]iDE06$o###=#`$,$U$|%=%N%R%H%2$m$I$7$@$Z$m$v%6%c&A')'u(h)Z*I+1+k,9,Q"),
		lettres(0.38043982842551194, 1.57551796e-05, 2, "##&H)_,`/D1c3W6.M<mJ}$vBgXdPeSfthFitk3l1lclgl>kGj1hqh5hViRj0jKkCljnYpdr}u?wXyf{[}4~B~~"),
		lettres(0.8977368426435451, 2.29732986e-06, 2, "_GbMe*g4hdiVifi/glebbn_8Y}U/OlJ*D0>18=2h-h)P&3#{###F%3(B,n2M9,@PHEPNXPa4h@nat.xS{p~#~~"),
		lettres(-0.05059929782468999, 4.66325193e-06, 2, "aXa:`V_N]}['XbUwRiO9KKGGC3>t:V6A2=.Q+-(5%p$0#3###b%8'b+$/5439r@/FrMuU&].c{jEp4u<yP|i~~"),
		lettres(-0.3030916415350744, 9.48115095e-06, 2, "^q_R_l_[^}]p[5Y'VJSCOtL(GzC^?6:h6D22.:*i'j%I#m###+$/&1)2-/2#7b>(D|L9Sc[,c;i}p'u@y]|t~~"),
		lettres(0.3124360774032703, 2.13406883e-06, 2, "rAkGd@]4U+N/GJA(;.5d0u,f)<&W$]#K###;$5%h'p*G-E0b4:8&;|@#D-H;LLPaTvY2^Jbeg#k:oLsVwU{E~~"),
		lettres(-0.6379937269126837, 2.61692013e-06, 2, "O)JkFBAy=g9x6^4(2<1I1U2d4u8)<3A.FiLySMZ2anh6n1sLww{H}l~~~y}Yz}w/r0l-e2]OT9K^Bw::1w*+##"),
		lettres(0.21384635256031992, 1.05048449e-05, 2, "CAB[B>BGB|D'E[GcJ:M<PeTQXZ]wbDfqk;oRsNw%z(|M~/~~~z}||#y'u/p@jbdD]OU8MlFF?58L2A,~(X%7##"),
		lettres(0.0615380515124636, 9.81400551e-07, 2, "UfYZ^UbJf-iLlBn_p=q2q4p@nQkhh)cQ^1W/PZIjBn<#5V/g*k&u$:###8$|(4,k2[9OA1IDQpZ@cYkKrdy:~~"),
		lettres(0.7205976402351085, 2.20267392e-06, 2, "qmnHj;eK`+YAS?M3G*A0;P6:1Q-A)l&z$q#R###A$T&^)`-X2F8%>HEGLqTS]7dakZqjvzzz}_~~~|}_{0wYs2"),
		lettres(0.19011447553162272, 1.23883949e-05, 2, "o:jney`bZ/TFNUHeB~=N8<3O/4+K(B%w$5#7###S$l&i)H,b0S4t9b>pD=IyObUM[3afg%k}pQtUx$zp||~D~~"),
		lettres(0.8778560275862204, 3.57738967e-06, 2, "*_3;<;EGNIW,`9g`n6slx>{b}x~~~w}f{Ox;t0o8i^cR]#U9NGG]A-:{5A0A,((V%v$+#.###b%/'@*2-^1a64"),
		lettres(0.3458139393911938, 6.0506877e-06, 2, "L~I:EOAq>Q;[9=7]6e6[7C8z;E>YBTG1L?QuWi^jdgjPostaxf{t~$~~~i};zSvXqRkJdO[pSbK6B]:/1v*/##"),
		lettres(0.07785644825854567, 4.80729707e-06, 2, "yJrEjvc3ZFRaK5D+=M7I2'-G)V&W$M#;###`%:'f+)/64*9V?XE}L]SEZ'aQgYm4r0vEym|G~.~|~~~6|czQwf"),
		lettres(0.3370399817113589, 3.86414216e-06, 2, "N)G}Ar;u691*,T(i%r#w###1$H&f**.F3W9Q@'G%N<UZ]odgk1pwupym|d~L~~~@|LyJuCp@jOc~]&TkMJF3?7"),
		lettres(-0.118547466935657, 3.37586827e-06, 2, "0V,[)=&_$e#Q###5$(%T'Z*7-A0v4s96=tBmG{M<RbX.^RcjhmmSqqubxy{U}M~[~~~V}A{@xVu-q$lBg3aYZd"),
		lettres(-0.1117955068425457, 3.76715247e-06, 2, "6q28.**P'U%>#j#####i%;'N*D-u1}6X;]A%FdLVRQXK_:drj/o#sDw.z8|Z~5~~~z~)|CyqvWrYm}hmc2]1Uu"),
		lettres(0.9213710873860923, 7.76925805e-07, 2, "9R@AGbO@W&_Wffm;s%wm{N}u~~~d}&y~u_p/iXb4Y3PnHE@18M1W+j'<$?###J%Y)L.t5b=[FHOgY;cal]to{}"),
		lettres(0.9838045793767667, 7.33503707e-07, 2, "EQ?H9[4=/R+H(&%O#l###/$3&/({,Y0|5~;UATGoN;Tf[*b4gym7qzv&yH|%}q~p~~~?|lzNwEsWo,j'dP^UWA"),
		lettres(-0.15066861689516314, 4.64629766e-06, 2, "5b12-2)i'#$z#Z###/#~%T'j*].)2(6R;G@[F.KoQ]WK^3cgi$mxrDv9yP|'}p~o~~~@|ozRwKs`o7j7df^qWc"),
		lettres(0.046028864326070826, 1.97081025e-06, 2, "wTzU|m~=~~~y~2|ez`x)u$qTmgi^e?`l[.VBQNLWGbBp>-9T5613-S*@'[%P#~#1###V$n&j)F,^0N4o9`>uDL"),
		lettres(0.05904014434927218, 2.81923042e-06, 2, "##)00)7Y?SG_OkWd`9g6mLrrw?zi}3~W~~~P}5{5x_uarJo)kdhOeRbw`f_&]t]<]7]c^_`&aicfeogzi{kem-"),
		lettres(0.7131435768967388, 3.61166835e-06, 2, "tklvd6Y~PVG;>L6K/S)}%|#[##$+&n+%0T7->PFINXVg_[f}m[sDx){]}z~~~g}4zFvFq=k5d<[bSZK=Bz:r3="),
		lettres(0.10925081301554418, 4.36959269e-06, 2, "h=_RUdM+Dq=56?0@+C'P$n#?###q%m(l,d1K6s<rC9IuP_WE^ve.jtp*t]xI{G}P~d~~~D|pzLw;sCnnigd9^O"),
		lettres(0.10485770536199034, 2.71856115e-06, 2, "_6VJNgG<@29W3[.J*/&k$N#6###n%X(9+`/i4F9L>nDEJ&OcU>Zh`~e~j`n~rvvCy?{c}N~Y~~~]}N{Pxdu+pc"),
		lettres(0.6417159669201065, 5.16319349e-06, 2, "0O9%B*KCTV^GfXmtt)x||M~O~~~${[wus#m-fG_,VKN^Fy?T8a2Q-6(x%g#h###P%8(0,3157+=bDmL9Sl[8cA"),
		lettres(-0.12156123713088678, 3.68277525e-06, 2, "39.m*{'k%C#h###0$5&0(z,W0y5{;TAUGsNDTv[AbShCmdrNvWyw|L~1~~~|~,|Jy~vqs+nlj(d}_aY:SoNQIH"),
		lettres(0.34219435632860795, 1.9790567e-06, 2, "##(u/t7e@2H{QoZOcbk2qdw,{4}p~~~[|hyOtyo?hnacY9QgJOCg=l8r5/2k1v2S4a8<=6CBJNREZldMm,uJ}2"),
		lettres(0.9202676261632287, 1.20818267e-06, 2, "WYQ,JGC_=+6u1:,D(E%I#Z###_%V(b,y278F?9FZN;V#^WejlGr9w1z}}Z~{~~}b{)w5r1l*e-]JT9KjC9:u2}"),
		lettres(-0.11198086764953351, 3.2467048e-06, 2, "-T)h&i$[#D###T${'7*<.(2O7M<uBaHbNoT}[%asgHlSq1u5xZ{@}>~S~~~d}c|$ycvosNoek^gBbv^HXzTZPK"),
		lettres(-0.15217879824883665, 4.39645627e-06, 2, ".p*v'd%=#e###3$8&1(u,H0]5L:n@WF_LvS6YM`Sf>k`pQtixC{5}<~T~~~^}P{Zy&uqr,mwiCdS_UYQTPO[J|"),
		lettres(0.9840676246354115, 5.96235105e-07, 2, "'4$x#Q###I$l'-*C.M3F9$?6EpLhSiZbbDh[n?s=wLzg}+~P~~~Z}J{Uy)v+reo'k2g1c)^zYpUiQjMtJ0FYC<"),
		lettres(0.05468129992090996, 4.19588002e-06, 2, "[gU]OBI$Bk<k712%-P)a&_$P#;###f%J(,+b0-5<;+AHH)NyUo]Wd&j&oLt3x,{2}B~Z~~~R};{=xcuWr&n3j-"),
		lettres(0.045950182262535354, 2.24670008e-06, 2, "hSm_r>vDyg|C~.~~~y}x|#y2uQq*k}fB`;XvRFKsEM?@9V4>/Z+X(=%j$&#.###a%*'4)z-<1+5@9r>]CQHIM9"),
		lettres(0.11074347721725947, 4.79359105e-06, 2, "%&%Y'*)P,m0z5s;KAVH*NoU_]Ecoiqo?t)x'{1}D~^~~~L}(zsw|tJp@kgfhaLZvU5OGIVCl>/8a3O.^*7&@##"),
		lettres(0.7071741385465425, 5.33957695e-06, 2, "AaHROkW8_[fbm4rywf{G}q~~~m}>zRvUqRkWdu]`U+MHEn>T7k1g,V(G%E#V###e%b(q--2D8M?7FNN#U[^,e:"),
		lettres(0.6353654478542492, 5.55194338e-06, 2, "qxk#cBZ3QiICA79^2q-)(N%6#E##$*&S*</25%;`BqJER%YVamhVn_syx>{]}t~~~{}k{Sx8t%o#i?c/[]U$NO"),
		lettres(0.0985210265334424, 4.79537517e-06, 2, "0;.L-?,s-3.90(2Z5p9d>1C+HJN)SuYl`^f>k_pVtxx[{T}[~k~~~7|Myiv/qalJfS`+X7Q)IjBN;A4N.((4##"),
		lettres(0.2279481212430935, 2.97067914e-06, 2, "~~wzp/gi_(U8LRD1<D5A/9*;&Q$)###?${'u+~1.7,=gDnL/SLZWb<hEmer2uZw}y9yHxOvVsfp+kmg&az[eVT"),
		lettres(-0.06750593492145618, 2.32586053e-06, 2, ".&2>7@<}C0I_PEW/^je0k,pNu2y'|%~%~~~v}h{WxGt@oJipcb]-U<NAGL@l:Q4g/[+;'i%4#Y###I$n'1*E.G"),
		lettres(-0.06223686518621854, 1.92438527e-06, 2, "2O5p9y>aC|IdOiU~]:cGi:nbsRw^zy}>~`~~~;|Qyiv,q[lHf[`FXpR.KHDm>N8T3/.C*@',$j#G###Z%6'k+<"),
		lettres(0.9635508222710597, 9.39555986e-07, 2, "##)z1a9zBTK8Sk[}d]kUqXvZzR}9~g~~~${qxWt;o)i-bUZXSFL2E->J8=2q.;*`(+&]&;&~(g+I.w3,7m<rB,"),
		lettres(0.98182576439822, 6.02298649e-07, 2, "D[D@C~C`CGC8C9CPD*E)FRHQK(N3QqV$ZW`IeHjEo0sTwGzX||~M~~~R}$zRw'r`mJgK`lXZP~I,A)9)1;)q##"),
		lettres(-0.08389391365222292, 2.74007673e-06, 2, "/b3O8&=6BwI$OEUr]@cXiRn{slws{-}H~e~~~7|Kybv#qRl@fS`=XfR$K;D`>?8E2{.5*3&~$d#D###]%7'i+5"),
		lettres(0.02688038276019896, 1.285253e-06, 2, "o:k-f4`^YYS5L]F'?[9P3r.p*W'2$f#@###k%`(Z,U1H7(=DD3K?RXYnamhFnEs[w~{E}c~w~~}{{qxgteoujF"),
		lettres(0.1405960081452187, 3.25990331e-06, 2, "Yp]4_vbuf#i,l'napprGs8s6r<pDmNi]du_EX8Q[JgCm=&6`0u+w'v%$#C##$$&G*.//5B<ZDlMfW4a~ktu]~~"),
		lettres(0.634629063525921, 5.79326645e-06, 2, "xNrAkFcnZoR^JNBW;14I.X)m&7#y###L%<(G,g218P?UG-NzVn_Offm@s*wo{L}r~~~q}Mzuw;rcmDgLa1YbS9"),
		lettres(0.0947408842741758, 5.58436416e-06, 2, ".51M589K>$BsGyM0RHWa]rbugel;pNt=w[zI|[~0~z~~~7|]z5v{ryn7hsc%[kU=NcH1Al;i6311,k)/&;$7##"),
		lettres(0.10557954022613358, 6.73047934e-06, 2, "$<(X-Y359@?qF_MYTU[Ebwi&n[sRw_zw}:~[~~~D|kz;vwrln$hbbx[tU`OGI6C7=Q843A/$+>(8%q$3#7###O"),
		lettres(0.710417055017894, 4.21824464e-06, 2, ":'@CG?NdV;^hevlQrBw8{&}^~|~~}e{2wIrWlhf,^oV,N2F:>Z7N1++a'I$O###%$V'Y,$1b8I@%H7PkYKbwj{"),
		lettres(-0.07070331093593359, 3.20161625e-06, 2, "c;h?m%qBu4xO{2}3~N~~~e}]{fy'u[qQllgXa|[)U$NxHxC-=X8K3g/U+w(r&J$]#O###4$(%['q*h.>2N76<M"),
		lettres(0.2240391890973596, 3.99730394e-06, 2, "JkOWTjZ9`pfFkfpdu1xy{v}z~~~|}p{[xBt*nxi#bMZOS9KxDg=q7L1c,g(c%b#j###H$|'`+H0.5c;}BpJ)QQ"),
		lettres(0.9643891331530429, 6.31355953e-07, 2, "k;fO`iY<R8JtCN<<5U/V*T&a$.###C%1(C,o2G8r@$GXOCW*_TfSlurMw-zi}?~f~~~*|%xrt^oLiHb]Z;RPJQ"),
		lettres(-0.06845759135871039, 3.4135188e-06, 2, "b&g%khp.t(wOzC|X~.~y~~~;|izOwMsgoFjLe(_=X:R*KtEk?v:B550W,T)1&N$T#E###J$`&a)J,w1(5m;)@h"),
		lettres(-0.09013897358383524, 4.28597289e-06, 2, "aKfVkHotswwIzB|Z~2~|~~~6|]z;w0s@nrirdG^XWTQFK9E7?K9~4|0L,Q)4&U$]#K###A$I&;(p,.0)4[9d?9"),
		lettres(0.9818977403253126, 5.96897569e-07, 2, "##)P0n8iA+IXR$Z3britp+uByS|W~G~~~A|KyFu9p-j1cT[KT+LcEO>c8S35.t+c)i)/)n+j.y328A>8D`KHR8"),
		lettres(0.14713013523714868, 3.40040625e-06, 2, "~~{Ev`q#jXcX[7SaL1Dq=x7U1s,~)%&$$$#$###x%d(9+H/(3&73;@?=BwF*H_JSK^K|KPJ:HAEnBn?O;|8J5&"),
		lettres(0.024119541235782773, 1.8577198e-06, 2, "8h4>0:,^)S&{$}#_###*#u%M'l*r.Z2}7v=<B~HxN{T|ZoaKffkXo}spw1yv|)}^~[~~~i}v|Jz?wWt5p6k_fW"),
		lettres(0.1010499469364312, 4.22714755e-06, 2, ":@A3H9ODVJ^=dljpp=u$xy{z}}~~~y}n{^xLt@oAiYc:[MTGM6F-?;8q3&-z)e&L$7#)##$%&,)1--1r7;=3CK"),
		lettres(0.6368230309228564, 5.22340975e-06, 2, ":O?FD}K+QTX/_af#kxq<uwye|U~A~~~O|myzu{pxjyd1[hSyKyD$<I5J/<*4&D#y###Y%e);..4/;(BaJdRvZ}"),
		lettres(0.7064209467902463, 5.83889984e-06, 2, "hvc_]kVMOqI-BJ;}5{0Q+n(#%5#Q###e%_(k-'2A8Q?HFpNWVF_&f=lyrjw[{A}n~~~o}BzWvZqVkYdu]_U+ML"),
		lettres(0.11930046614406406, 2.67401758e-06, 2, "?4GfO|Wj`%f^lRq[uwyE|#}m~l~~~I}+{&x<tppil*fqa/Z$SZM%FH?x9h4&.y*['5$h#B###c%F'~+H/S479D"),
		fixe(-0),
		fixe(0),
		fixe(0),
		fixe(0),
		lettres(7.400042857142857, 1.59236321e-06, 3, "~~~|onz`^xPNvA>t2.q~zookm`ZkPJiA:g2*d~wbog``V^PF[A6Y2'V~sTocR`RPPCNA3L2#I~oGo_E`OCP?AA/?1{<~k:o[8`K6P;4A+21x/~h-oW+`G)P7'A(%1t###"),
		lettres(-33.4, 1.06157547e-06, 3, "###%23'AC)PR+`c-os0#'2264AF6PV8`g:ow=#*?2:AAJCPZE`kGozJ#.L2>NANPP^R`nTo~W#2Y2B[AQ^Pb``rbp&e#6g2EiAUkPfm`vop)r#9t2IvAYxPjz`y|p-~~~"),
		lettres(136.2, 3.98090802e-07, 3, "###%23'AC)PR+`c-os0#'2264AF6PV8`g:ow=#*?2:AAJCPZE`kGozJ#.L2>NANPP^R`nTo~W#2Y2B[AQ^Pb``rbp&e#6g2EiAUkPfm`vop)r#9t2IvAYxPjz`y|p-~~~"),
		lettres(-17.599978571428572, 7.96181604e-07, 3, "~~~|onz`^xPNvA>t2.q~zookm`ZkPJiA:g2*d~wbog``V^PF[A6Y2'V~sTocR`RPPCNA3L2#I~oGo_E`OCP?AA/?1{<~k:o[8`K6P;4A+21x/~h-oW+`G)P7'A(%1t###"),
		fixe(-11.3),
		fixe(135.5),
		fixe(38),
		lettres(0.021267625324378238, 1.93890362e-08, 3, "x9um=`WN}8kC###$QuB&Klez~~~yt4lv.Y[pCXa1@p-#X=t(bPS{t~}t]w5?jn0RuZ:1S/qR:NOZa3yV5~JxuWKgjkQoR7Oh&0m)[(G%&nxr~xRzp]pPq_b?I8a9ee8#H"),
		lettres(-6.723911418435483, 3.4759277e-06, 3, "~~~|ooz``xPPvA@t21q~~ooom``kPPiAAg21d~~boo```^PP[AAY22V~~TooR``PPPNAAL22J##GooE``CPPAAA?22=##:op8``6PP4AA2220##-op+`a)PP'AA%22###"),
		lettres(0.38200256747392525, 4.76840669e-08, 3, "u[sjA}[:EK{x=4w0[;'_A#?D$+#)u;4)JAMnPWY`bEn*ix:x~)3~pnzPqqSxd{;U4:Eun7n6,S?%@4###%o]-Oy9..GGWVeGfB)r[2{1I~~~}dCwImlr{_7HO&P@%H2tX"),
		lettres(-95.72630917511798, 0.00138356125, 2, "4]*<$9#6'>0&<KK-ZGiUt~|I~~|It~iUZGK-<K0&'>#6$9*<4]B/Q:a=nTxQ~(~Wy~ppd/T@E*7.,&%)##&*-{"),
	} },
	{ a = 12.4, z = 14.7, n = 35, c = {
		lettres(-8.887487096774192, 2.85510219e-06, 3, "~~~|@Iy^qv|=t=eq[0nyWl;#iXKfvsd8>aUf^t2[5YXS%UqLS2tPP@MnhK03HMZEl&C-N@Jv=iA;*i8H55f]3((0EO-cw+%C(Bk%a6###"),
		fixe(133.2),
		lettres(-8.737487096774194, 2.85510219e-06, 3, "~~~|@Iy^qv|=t=eq[0nyWl;#iXKfvsd8>aUf^t2[5YXS%UqLS2tPP@MnhK03HMZEl&C-N@Jv=iA;*i8H55f]3((0EO-cw+%C(Bk%a6###"),
		fixe(84),
		fixe(42),
		fixe(0),
		lettres(-0.04501004326739127, 2.21765641e-06, 2, "~~}K{pz8x`w0uat8rkq;o]mmkgiDf^cS`&[0VuR@MNHLC@>4924D/v+w(Q%m#y###,$@&e"),
		lettres(0.8968645395181952, 2.04066981e-06, 2, "SXVAYG]ga?e&hol[p=shvvy_{w}Y~_~~~X}H{Ix^u)phkdf%_lX-Q.I{Bm;p5;/=*.%|##"),
		lettres(0.309395797104149, 2.79746438e-06, 2, "~~yztJnShBa|ZQT)MeGVAa<.6|2>.0*X'_%F#p#&###g%9'R*Q.32N7A<^B@H<NFTSZZaO"),
		lettres(-0.29667876107096813, 4.75182855e-06, 2, "viw1wcxFy7z4{8|=}<~.~f~~~p~4||{0x`uSqhmChEbt[{UdO7H^B+;h5i0=+S'_$p#8##"),
		lettres(0.2510466263053914, 5.06129243e-06, 2, ")H)F)6(o(;'R&_%d$k#{#A###(#Y$b&E(e+f/H3f8`>/D*JFPyW[_;egkqqJv=z9}/~i~~"),
		lettres(-0.6324899561027062, 1.56664146e-06, 2, "T6`'iVqSwi|.~S~~}Tz>uIo0gg_PUhLpD,;s4K.*)%%I#G##$7&}+00S6v>#ESM2T][Zbm"),
		lettres(0.7198565898123723, 2.50963872e-06, 2, "e`k]p{uUyA|5~,~~~p}_{Jx:t3o?ijcc]9UVNoH3Ak;i681>-%)N&b$`#K###B$L&?(w,6"),
		lettres(0.0632663140594037, 5.43181531e-07, 2, "K[@r7M/_)Z%M#;##$Z'x,l2|:4B3J]S8[edil.rTwm{e~0~~~6{mwsrSk~dP[ARrJJBH;1"),
		lettres(0.8707716294277718, 4.50312722e-06, 2, "/e*d&q$:###,$R'5+%/r5R;pB[I_PhWi_OemkYphu4xq{b}`~i~~~B|qzRwIsXo*j$dO^Z"),
		lettres(0.19289460704308528, 1.08091651e-05, 2, "~l~~~O}?{Qy+v.r]n_j:eN`FZ&TQNrI5CY>18|4//f+r(Z&&$6#4###a%6'Z*n.n3S8t>j"),
		lettres(0.077303003560395, 5.58273431e-06, 2, "wz{<}Z~q~~~%{}xxtzp3jhdm^OVzPBImCN=L7s2l.A*S'L%0#_###6$<&6(},V0u5u;OAT"),
		lettres(0.3631869771020841, 3.10281888e-06, 2, "CEQz_ojcsAyZ}O~~~:{NvupmiUaLWtO1FY>P7-0`+@'6$J#%##$A&x*b/L5&;7AhHANbTO"),
		lettres(0.8351975533552594, 1.95400354e-05, 2, "jok$k2k:k;k5k-p[zS~~zyw^w/ugsLp6k|f^`6WhOMFc=v5^.G(^$h#(##############"),
		lettres(-0.056900334053892464, 3.35571099e-05, 2, "~C~8~6~>~O~g~~wWclG&/A&Z&'$r#a###1$5&'(R+G.M1M476V8F9Y:-:/:/:/:/:/:/:/"),
		lettres(-0.27414843392489907, 5.30132638e-05, 2, "~~~h~R~C~:~9~;w]g=Pk?&8V7p6(3_1#.E+{)o($&T%F$S#v#O#7#)################"),
		lettres(0.014916398151857094, 5.575276e-05, 2, "&Z&@%v%G$s$E#|#B###i%1%n')*@/85L<aDWLtU<^Nf3m.s+wz{X}z~{~~~~~~~~~~~~~~"),
		lettres(-0.8760963689892639, 1.70477932e-05, 2, "}R}U}c}{~=~`~~{MsHlRjok2kKk}l=kli{fJa*Y%P_GT>C5k.E(X$f#(##############"),
		lettres(-0.2730492512718284, 5.99499303e-05, 2, "###4#@#F#C#8#-*,;{T/iDphqRsCufx1zC|0}O~E~r~~~r~S~.}e}H};}:}:}:}:}:}:}:"),
		lettres(0.023729664539641395, 1.79136848e-05, 2, "###6#I#X#b#e#e)85%BPM8Q?QcR^S~UbWkZD^Tb@f]k<p$tTxV{l}~~{~~~~~~~~~~~~~~"),
		lettres(0.396370147788935, 2.96096617e-05, 2, "v+v<vPvevww)w3zE~~~vy]vNv;u[tHrIoKk<ek^yUqLnC>9v1?*7%;#)##############"),
		lettres(0.22492243082504307, 4.11329252e-06, 2, "##0tAdSRe8rx|$~~|Dy6yc{Tzuy1vFr]mwh>atYnR<JSBt;a5<0+,R*y*t*t*t*t*t*t*t"),
		lettres(0.8226919187087616, 1.37849527e-05, 2, "~~~,})|#{%z9ylyhy}z/y~yny-w9t;p7k/e+^3UVMKE,<r5+.5(Z$i#(##############"),
		lettres(0.250238059433901, 3.03964639e-05, 2, "'&&d&3%P$g$$#F#####7#G#J$Y'^,<2796@yI/QQYnblj5pmvGzi}a~{~~~~~~~~~~~~~~"),
		lettres(0.05854000467342719, 9.72029024e-06, 2, "##$o'0)a,-.3/^0:/}/N/E/U0V3576<DBII-P5WM_`fWl}rdwU{@}q~{~~~~~~~~~~~~~~"),
		lettres(0.33684331330005624, 3.02819784e-06, 2, "Gd?=7a1(+Y'F$T#)##$>&v*d/Z5K<&C7JiRNZ-bMiAoPtly*|:~8~~~T|zz>verDmIh+bX"),
		lettres(-0.12206632772341544, 3.8716691e-06, 2, "^UX-RSLvG>Am<Q7P2p.^*{'u%P#r#$###r%W(0+U/e4W:'@$FDL{SaZDauh/mzs8wu{p~~"),
		lettres(-0.1141217086592963, 3.80995264e-06, 2, "]%UWO*H`BJ<P6}1{-T)n&q$c#H###P$t'/*4.#2N7S=(ByI)OAUY[ibehDmYrAvPz%|s~~"),
		lettres(0.9205643692269703, 9.73181644e-07, 2, "sDx0{g~'~~~V|jybuHp*irbwZMRfJvC8;y57/?*E&Y$,###C%4(M-.3%:$AuJJSE]LfHnz"),
		lettres(0.983665383489557, 6.75045881e-07, 2, "_.W(OzHxB/;e5m0R+}(<%Q#f###C$k'<*k/74O:K@{GpNxV&]|dVj`p.toxb{_}a~k~~~E"),
		lettres(-0.15400285825124602, 4.91122472e-06, 2, "]>V5P%IsCq>)8[3Y/,+6'~%R#p###%#w%`(9+Z/d4K9g?OEWKuR?Xe_|e|kYphuAy=|R~~"),
		lettres(0.04554997454277182, 2.31071468e-06, 2, "AnFtL-QLVp]5bLgRl@pithx5{%}0~O~~~]}E{7x6tEokjRdb^HVoP'I8BR<&5v08+0&d##"),
		lettres(0.05894399960823594, 2.64064488e-06, 2, "rMsKsisBr+o~m$i5dZ_AXPR9KgE1>b8P2k-e)M&3#}###?$}($,I209,A2J4S|_=ivtW~~"),
		lettres(0.7114650827152904, 4.61922406e-06, 2, "3e.A)l&<#|###L%E(f-J3D:@B(J?Rj[0d/kLqrw1{2}m~~~e}#ywuWp+i_bIY[QKI/@w9&"),
		lettres(0.11473746239191651, 3.65779791e-06, 2, "XDQ4I~B{<:6)0S+l'}%5#R###a%Q(O,R1Q7@=lDiL$SDZZbUi%nrsxx.{D}Z~m~~~3|Iyk"),
		lettres(0.10570184961936584, 3.20728868e-06, 2, "b-]eWiRDL_Fh@o;'5W0V,3(S%g#s###0$=&J)P-J207S=NCqJTQEX8_zfDlCqhvKz<}1~~"),
		lettres(0.6375260502774336, 5.46989322e-06, 2, "h5nMs|xR{{~1~~~I|Iy&tCnPg``(V{N]FC>J7.0b+?'2$E###($R'?+?0F6C=&D6KbS9Z`"),
		lettres(-0.11638987448640022, 2.26634868e-06, 2, "HA@K992s-M)-%u#q###C$s'P+0/e5,;1AfH`OkVw^ueRk_q.uny[|K~9~~~c}E{-w|t(oP"),
		lettres(0.3392355985081717, 2.77592626e-06, 2, "o>t=xO{h}z~~~o}Jzow*r<lUf'^{VONoG6?q8z2d-@(y%b#b###`%`(z-K3%9R@iHTP]Xk"),
		lettres(0.9190234040534272, 1.41915635e-06, 2, ":73z.J)q&B$'###;$p'_+]0_6V=5DCKnSGZsc'ifoftvy-|9~7~~~T|tz)v2q=kWe3^=V,"),
		lettres(-0.10489540823259583, 1.61091451e-06, 2, "N7F5>k8,27-7)2&+$&###$$'&+),-&1l7>=JD'J~R+Y2a%gPmIr]w%zP}#~P~~~Q},zpwm"),
		lettres(-0.14466353985466224, 2.53779661e-06, 2, "Gc@(9,2z-c)J&5$'###'$3&A)M-P2B7u>%DXKLRKYGa0gRmErUvyzJ|{~O~~~P}&z`wNsV"),
		lettres(0.9851567854299068, 4.19045029e-07, 2, "4C/~,.(p&7$B#:###Z%)'D*L.<2j7n=AC5I>OQUd[lb^h1m9qouoy2{m}b~h~~~E|vzVwH"),
		lettres(0.06669178787871921, 1.78237819e-06, 2, "~~u#j|a.V^McEL>%7R2$-T*/'k&J&$&I'T)4+6-I/[1]3=4K4~4t4,2c0g.E+i)-&]$R##"),
		lettres(0.051461417147317196, 1.04173315e-06, 2, "C}N3Wka[iRpBu{z<}8~m~~}n{Aw^rrm.fZ_PV~OAGe@D9Q3?-{)V&9$'###*$9&F)I-41U"),
		lettres(0.1081031277765748, 5.58816787e-06, 2, "(4%t$6#8###T$q&z)l-B1U6@;WA4G(M)S-Y(_ne>jHo*s9vqyq|5}r~m~~~H}%zrwvt4oi"),
		lettres(0.7050808810500775, 5.67849467e-06, 2, "eIkiqIv:z.|x~V~~~2|,xotHnzhXaPXtP{H~A79u3;-U(z%X#X###p&))X.<3|:NAVI$PX"),
		lettres(0.6429334983371982, 4.10240299e-06, 2, "IV@{9%1~,-'U$O###1$x(<-(3-:7B.JRS-[Xd^k~rFw]{T~%~~~K|Fxwt/n5g=_]VLN'Ea"),
		lettres(0.09302176689848674, 6.56149152e-06, 2, ",6(y&A$K#@###Q$q'%*$-k2<7J=0C@IoPTW=^ye@k<p_uAy3|-~)~~~t}h{]xYtgp0jye:"),
		lettres(0.18593002064612302, 4.85497597e-05, 2, "/`/C/)/l5RBQULkXwxzR~~~p~#}7|X|0{y{~z<vGr=o+mgkZe|^GT|LACx<&4v.d)Y%`##"),
		lettres(-0.18855570612351347, 1.55111086e-05, 2, "{N|4}${zvvq4l>h[fup%|O~%~<~S~i~w~~~}zepZdOY:TnTWSlRAP.M*I-D3>97I0((s##"),
		lettres(-0.1949612200119983, 2.06887853e-05, 2, "k;kbl3k^izjPmwr}v;yp~X~~~u~n~h~d~b~c}'xws`o#lvkziBeT`lZ4SgLID;;K2C)m##"),
		lettres(0.8060384563749659, 1.94532632e-05, 2, "~O~g~~~Lz;oo[w@e-D)u###F$x&A'N(:([(S+40q659s;=>DF)OSXtb2h{n*qQsAsis2r1"),
		lettres(0.7300477351467795, 3.04079099e-05, 2, "~~~s~i|yuXh9S[;%*p(<###;$E%E&1&`&q&d(c,}0{3X4W70=`EtN>V-]xcSgrjtlamKmV"),
		lettres(-0.25671862762505754, 2.32758975e-05, 2, "vVw)wavOr$n<lblomEt6}Q~W~a~k~t~{~~~~{mt/jnbq_C^j]-YSV-QrLhFj?y8F0Q)$##"),
		lettres(-0.01425593869798749, 1.229104e-05, 2, "O0NPMnLPH;@#5#)Q###q%,%Q%n&+&?&L&Q&N&)%G$z$n$o&/)a.a4g;eCZLKV8akl]vq~~"),
		lettres(0.16759206049876038, 6.18832951e-05, 2, "###N#u(O6]H{]Xp'yy{g~~~u~?}k}D}+|~}){qy+v6t)s3qRm*f~`&WcP;I$B/;p6C1x.o"),
		lettres(0.5665427263125234, 1.12938509e-05, 2, "~~{ixgtrlA[/D'-O#6###a%/'6)`,5.R0E1U1t1O1(151U2i63;?AZHSOZVJ]ac+gSjvm0"),
		lettres(0.09454883145334025, 3.23812865e-05, 2, "#)###*'z8eOdgWxW~~~i~4}B|@{8z6yDxmxYxhy'y/xsxYwnuUr'mRh7bF[>U8ONJ@F+C*"),
		lettres(0.10587889996647097, 3.42955859e-05, 2, "###8#Z(o:$Q2hjy3~~~C}R|X{`zrz<y|y~z@zr{9{1zaz@yTw:seo2incz]mVbPsKaGGDC"),
		lettres(0.6287108336490252, 1.38123867e-05, 2, "zb||~~~4tG`PDj,M##$K%~'K(])J)h)T(q'h&Q%s&5'0'h(},P1k8??SF}N8TyZp`hdRg("),
		lettres(-0.06328338544431344, 3.73855928e-05, 2, "###P$%$W%.%b&@1uCpQ|[9aRb3]oYTYLYIYLYSY^YlYyZX^Ob[fai=ihjVl1nSqbuWz+~~"),
		lettres(0.24095849722415313, 3.63642419e-05, 2, "###p$^%H&.&h'<'|,I:=Q*imq(wI}#|V|D|K|l}E~/~~~kymrgl?hJg+a_WrMFBD7O-9$#"),
		lettres(0.8293881810207597, 1.65784859e-05, 2, "~~~b~E~,}p}]}M~`z_mCV';124,,%z&X&r&g&8%E$;###%(^/t5X8X9n?7G&NpU/Y/ZOY5"),
		lettres(-0.05921520600944631, 3.40134896e-05, 2, "###[$:$u%T&2&r2KCsNqQ_OhNJJjH&H*H,H,H)H%GzGrH5JZN<R&TTU3W4Zi`_ffmyv/~~"),
		lettres(-0.07912041859457848, 4.91347241e-05, 2, "###S$)$]%5%h&D12BQOqW)YgY^URRIRERERFRJRORUR[S1UuYt^raLa~c=eai'mCrUxR~~"),
		lettres(0.7433102893558033, 2.93314667e-05, 2, "~C~O~[~g~q~x~~}?tCbsJ;1x*T'l$`%7%U%X%A$m$)#4##%})f,N-l.`3,9h@kG$KjNdOf"),
		lettres(0.14967880345750445, 6.09836161e-05, 2, "#U#E#7#-#&###)*6:SNwdFu$yP{v~6}v}f}d}p~-~Q~}~~|ryxwFuyu;r-lzfe`)XMR;Ll"),
		lettres(-0.052158305860415824, 1.05713074e-05, 2, "~~~#|z{pzcyUx8`qF+C}STgomDmWmumUmDmCmRmqn@nso=nyn(m.lTkpgi`kV_Ke?31F##"),
		lettres(-0.2949634197339009, 5.09929025e-05, 2, "|&|W}.}_~2~]~~vgcjK55W'Y$~%V&#&9&;&)%b%/$Q#s#=###+#D#W#d$F%Z'9)4+?-P/Z"),
		lettres(0.6396637776956565, 7.23834786e-06, 2, "G,LiQ~V_Z[^la6nz~~zi^z>b7=8$7q6p5,2o0>-l+Y)z))).)`)t)V)J)7(n(1'7&$$X##"),
		lettres(0.6372974563679167, 1.10716891e-05, 2, "~~z|w1s_pUmzkyo?p`bbD](i##%8'Z)q+d,|-Q-8,4*N(B&h&a'z)C){,Q1%7$=|EGLrSu"),
		lettres(-0.2961135365011626, 5.18067061e-05, 2, "}<}V}r~2~M~i~~vZcHJQ4S&>#c$H%)%Y%w%~%o%J$q$1#K###'#J#k#v$F%9&H'k)=*p,B"),
		fixe(-0),
		fixe(0),
		fixe(0),
		fixe(0),
		lettres(-10.117492314165496, 2.6958671e-06, 3, "~~~|@Iy^qv|=t=eq[0nyWl;#iXKfvsd8>aUf^t2[5YXS%UqLS2tPP@MnhK03HMZEl&C-N@Jv=iA;*i8H55f]3((0EO-cw+%C(Bk%a6###"),
		lettres(0.600008695652174, 2.65391807e-07, 3, "~~~|@Iy^qv|=t=eq[0nyWl;#iXKfvsd8>aUf^t2[5YXS%UqLS2tPP@MnhK03HMZEl&C-N@Jv=iA;*i8H55f]3((0EO-cw+%C(Bk%a6###"),
		fixe(133.62),
		lettres(-8.887487096774192, 2.85510219e-06, 3, "~~~|@Iy^qv|=t=eq[0nyWl;#iXKfvsd8>aUf^t2[5YXS%UqLS2tPP@MnhK03HMZEl&C-N@Jv=iA;*i8H55f]3((0EO-cw+%C(Bk%a6###"),
		fixe(0.38),
		fixe(133.53),
		fixe(25),
		lettres(0.021030514764765786, 1.9592535e-08, 3, "99TJINk=G~-v|8Rs6uc9WFCH*u-###6O)`-*|9'}#oqiU`x^JXX6VB.BG:'+Z_lxp+~l*y#|ma#W3~>&71h%::QXx[xc1~~~vOihhiRm:"),
		lettres(-8.875524321661292, 2.85522633e-06, 3, "~~~|@Jy^sv|@t=iq[5ny^l;*iXRfv|d8HaUq^t=[5fXS2Uq[S3(PPPMnyK0EHMoEl;C-d@K0=iX;+%8HN5fw3(C0El-d8+%a(C.%aV###"),
		lettres(0.3820864486639698, 4.76224716e-08, 3, "2c+(li#RD#MJ(^62Jb?d|NxK_?)m)0wZ2}cg~^Qz@[q9sdNBTO9E%66ts+ek$o1###&Lf.lp;(2Im,Y@`hnYtYL|=M~~~|H,tmyi+TYZd"),
		lettres(-95.68641373732942, 0.00137675836, 2, "-c9fHGW}gasi{q~~|pu[j5ZuKE<K/o'$##$<*b5NCGRpb~p,y_~Q~.xSnF`rPRA23V)?#Y"),
	} },
	{ a = 14.7, z = 18, n = 51, c = {
		lettres(-11.974677419354837, 4.09662908e-06, 3, "~~~}3E{ChyT/weQuuut*<r:_pK&n[Hlllj}3i1UgAyeR?cccat*`(L^8p[I6YYYWj}U{CT/gR@-PPPNatLr:K&^I7$GGGEWkCi1AyT@-w>>><Nb:`(8pK7$n5553EX1U{/gB-we,,,*<O(Lr&^9$n[###"),
		fixe(133.2),
		lettres(-11.793494623655915, 4.05524899e-06, 3, "~~~}1b{@EyO(w^humKs|/r.op=QnL5lZujjXhy<g+|e:_cIBaX&_gf]vI[),Y7lWFOUU3SdsQsUP&9N4yLC]JR@Hb#FpcE#FC2*A@j?OM=_0;mp9|S8/76=w4LY2[=0j}.ya-,D+;')Ig'XJ%h.#vn###"),
		fixe(84),
		fixe(42),
		fixe(0),
		lettres(0.07449707063376323, 8.76704218e-06, 2, "BLOYW<jTtHw&yc|)}v~~zLm__9S6N+M5JMF+@Y:S4J.k*#&I$2#0###8#D#D#D#D#D#D#D#D#D#D#D#D#D#D#D#D#D#D#D#D#D#D#D"),
		lettres(0.7576271353432685, 2.6697058e-05, 2, "{V}K}o~v~~~c~D~(}m}]}G|d{@yXxJx%vRsqo|jmd?[NRFH?=h3R*i$p##############################################"),
		lettres(0.12967112432393085, 6.26169025e-05, 2, "2W-C+I%R###3#D#W#i#x%^*'/J426f7P:.>HC{JKQVY)adi3p1v9{&~*~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~"),
		lettres(-0.018012401167437395, 1.35239342e-05, 2, "H_TJ[[jlrDuFxO{@}W~~|MsxiE`c[V[0Z'X&U$PzKsEw?A8M1k+l'##y##############################################"),
		lettres(0.012910121348510198, 1.94818906e-05, 2, "O-Zwb$o)u{x1zG|J~$~~|9sqirao]~]FZSWFS0M|H*Ae;44n.{)z&-#e##############################################"),
		lettres(0.8475802498963273, 5.63325529e-06, 2, "##OYO^I8GaH@I&IfJCJrLcQUXba:exdj_DV9M2D{??=`@vI1UOdqrE{|~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~"),
		lettres(-0.5204678225740479, 9.60217979e-06, 2, "##SfVKVKX}[-^F`VbFc^c`c>e4iJlsk?dQYHN9D,<l9h;xC[P1`_p${A~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~"),
		lettres(-0.07583000241554212, 7.88104341e-06, 2, "H1XW_rlWsnvKy2{c}e~~|7saixbJ_#^1ZAUwPPJ[D_>o9:3z.x*@&K#n##############################################"),
		lettres(0.7777915627957953, 1.05099699e-05, 2, "1v##$K%]%b%d%b%[%S%M%K%M%P%O%M&B)y/n7K@?ItSa^:g7o5uszw~(~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~"),
		lettres(0.09534082114212594, 5.97235198e-06, 2, "~~fP_yXNOyEt;G1`)k$`##$U&R&:$K$N%:&S(4*,,3.>0E2@4'5O6X7;7M7M7M7M7M7M7M7M7M7M7M7M7M7M7M7M7M7M7M7M7M7M7M"),
		lettres(0.05878075551965201, 2.94609881e-06, 2, "~~E4';##-K9hFEQv[.b(c|b3_v`5b?a~_|[ZW0QnKsEV?28|3;.B*R(,'E'E'E'E'E'E'E'E'E'E'E'E'E'E'E'E'E'E'E'E'E'E'E"),
		lettres(0.486998767439986, 1.52939053e-05, 2, "k~|~|t|K|r}B}q~?~b~w~~~x~o~q~x~2{#ugnhfH],R9H9>T5Z-w'x$/##############################################"),
		lettres(0.7576271353432685, 2.67355666e-05, 2, "sWu[x=ze{`};~6~Q~i~x~~~{~n~K}U|,zJyCx{wOtnpxkfe5]?S0H}>?3z+($}########################################"),
		lettres(0.06461199890842659, 9.26986609e-06, 2, "##F^]@hqjpv'~~|r{2z2yzzT{vyWoJb=U]O6NDL=HxDd@';E7*3Q0s/<.]._.x/(/(/(/(/(/(/(/(/(/(/(/(/(/(/(/(/(/(/(/("),
		lettres(-0.03930713890740665, 1.49388154e-05, 2, "##S}lZtVtSzj~~|PzPy9xsyIzoz;tGk0aRZXZ)Y?WvUjRvO>K*FKA]<{8l5O3B2`2`2`2`2`2`2`2`2`2`2`2`2`2`2`2`2`2`2`2`"),
		lettres(0.12996577213883784, 6.2581317e-05, 2, "@d<X6+0+-z(@#s#[#F#5#(###%$])).S3@5x6a9;=TC-I^PoXHa.hcoku}zr~#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~"),
		lettres(-0.8942236037291574, 1.98154712e-05, 2, "~~[~A00l-u011[1o2%242<2?2:1k0J.L,K+8+T-)/E1{4>5s6=5;2k/-*q&o#{########################################"),
		lettres(-0.16390740963804298, 2.00660442e-05, 2, "~~Qr:I0d/b(H##$u&H'A'W'-%}'2-o7=@MEsFTH.JnNKRnWi^&cFhUm9q6t8v-vcvcvcvcvcvcvcvcvcvcvcvcvcvcvcvcvcvcvcvc"),
		lettres(0.015488229901103566, 7.28765369e-06, 2, "~^ffH23=/t(X##%Z'a({)A(k'A(I/S9UC5HvIoLCPCU:ZV`yf0k.oqt?xH{r~7~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~"),
		lettres(0.4409617738920965, 2.87590736e-05, 2, "~~b$D+/K+V,|-Z.?.u/>/N/G/,.i.K-a,R+b,1.>1Q5(89:M;::>7P3)-`(@$B########################################"),
		lettres(0.0757995507003047, 1.28403202e-05, 2, "~~[)9P$&##'h,]1,4a6}7j6}4a1B.z/01b414H4i5B6-7#7|8z9w:o;]<?<o=0=9=9=9=9=9=9=9=9=9=9=9=9=9=9=9=9=9=9=9=9"),
		lettres(0.7795310026120574, 1.02998926e-05, 2, "xN[h>>'w###9#K#X#`#d#e#d#`#X#R#R#X#_$O().#5h>iHRRQ]>fNn_uPzd}|~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~"),
		lettres(0.4665142417309166, 1.80006396e-05, 2, "##FZfq{#~~~`~@~#}g}W}Q}W}g}}~1~0}|}k}2zSv-p6i1a<WvOGG0?S8{3n0T/Q/Q/Q/Q/Q/Q/Q/Q/Q/Q/Q/Q/Q/Q/Q/Q/Q/Q/Q/Q"),
		lettres(0.05995228794072905, 5.89440984e-06, 2, "~~y/jc]tVSPPJ5DA?W<N;G<O?XD$G0FpCO@;?n>o=2:z8>5A24.~+u)%&U$]#F########################################"),
		lettres(0.05067287666758703, 6.98255871e-05, 2, "RhRRR>R+QvRFW8_gg^n8r-s(u9vCv=v8v4v2v2v4v7v<uqt;r,o{nXn^o`qQt0wHzx}|~~zklPU7B35w.E)]&W$^#Q#%##########"),
		lettres(-0.9973635605251248, 0.00010976782, 2, "~p~w~|~~~}~n}j|@z|yzyEyo|3}0|j|E|${e{Q{H{K{X{AypwNt|sAs*rSqNonmDimdR[JO%>_0p)o&o%E$P#t#I#/#$##########"),
		lettres(-0.19098914494806, 1.7795535e-05, 2, "fzg8gDgBg2fSdGc*c`eMfyi<rlv`uHt.rxqzq>q$q.q[pPjC`WTrMaLvLLK_JWI4G@DM?^7M,G$<##'I0K=JMba$rq~6~~~~~~~~~~"),
		lettres(0.02817008155072053, 0.000108846031, 2, "~j~p~v~z~~~q}N{,x>u`s~scs9rxrtrprlrgrdrar`rarns4sRs`sasVr~qtp4mljWfA``WZKt>C3v-C)@&h%*#~#@#%##########"),
		lettres(0.05504273520141468, 0.000112822933, 2, "~~~}~|~{~y~v~j~T~:}{}f}g}l}c}[}R}I}@}:}6}6}9}?}B}1|i|G|D|G|F|5{cz_xbu#m__[Kr<L2X,M(X&($J#L#%##########"),
		lettres(-0.9879631684523577, 0.000105770168, 2, "~s~z~~~~~{~i}k|T{Lzaz9zj}L~T~-}_}8|t|_|T|V|f|Lzgx&u.s6r|rWqppbnzlDhFa|V]H7:r2T-W*5'c%l$G#M#%##########"),
		lettres(0.03353223192122804, 4.97920505e-05, 2, "%_%R%I%D%B%N&:'*'N'J':&^$*###6#H#X#e#k#m#j#b$'%b(7*y,c-'.,0+3(73<mDXOc`UsA~~~Uw2l}ajUEJMA,;[;:;:;:;:;:"),
		lettres(-0.07848715372040702, 3.28924822e-05, 2, "X7Y#YfZEZx[@[[^RbphFlPn[v8zg{A|*|v}d~E~o~~~r|uw<pjkdi9h7co[3Q%E>90.%%l##(02L:j?EA[B[C#C0C8C>C?C?C?C?C?"),
		lettres(0.7093905553354658, 3.49478227e-05, 2, "&V%[$i$$#H###+#[$<$h$w$u$l$`$O$=$+#x#m#g#h#o#z$($(#|#r$E'8,52s:iCILFU9^]f8lqrBvbyw|1}Y~I~p~}~~~~~~~~~~"),
		lettres(0.0, 2.4210808e-05, 2, "e&dScxc8bLb-e@kHrhyU}r~J~N~T~]~f~o~v~{~~~~~z~u~p~p~t~y~c}Dz|wWs;n.h9ahYiRNK'Cc<Z5~0)+&'($C#*##########"),
		lettres(0.0, 2.28362664e-05, 2, "c_chcccNc,c&f2l,sDz6~T~~~d~;}d}+|O{{{V{E{G{^|&|C|E|*{g{Mz4wstZpLkOen_UWnPkI]BS;c5@/Z*h&w$>#*##########"),
		lettres(0.049813701880159766, 7.59746231e-05, 2, "}$}R}}~G~j~~~U}N|(zaymyfylyuz%z2z?zJzRzVzVzQzHzBzAzHzOz;y&vns`o_jpe@_4WXP`IXBT;g5E/`*k&z$?#*##########"),
		lettres(-0.9970591745550638, 0.000108241285, 2, "~~~u~j~`~T~J~?~6~-}k|_{6y|y6y+zT}Q~]~r~|~z~k~Q~0}h}D}&|Y{,xuvRtdt7sZr;p4m>iQd_^HUBJ{>`3++?'8%9$5#W#4##"),
		lettres(0.051941572782376835, 6.85488941e-05, 2, "S8SUSrT/TFTYTiTtT{V2[<c?jOpBsLt^w+wswtwswpwkwew_wXwTwQw?uzspq[o|o]pPr<tjwfzj}I~~~Eygni]RJ0;V1R*y&h$8##"),
		lettres(0.029187201141492182, 0.000108264936, 2, "~~~v~m~e~^~V~P~L~H~'|Pz1wRu4sxsksCs5s8s:s;s;s9s7s3s.s*s*sDseszt$s}sKr=pQn*j}g1bP[fTHK'@;6D.~*(&r$p#[##"),
		lettres(-0.16513515438948947, 1.41226749e-05, 2, "[J[%ZUZ&YNXuX>WeW0V5TOT0V7Yz^<eZt,y6z2zZzMyjx[w.uPsxrWp^i@]yP4F1C]BR@;=29X5q26.i+D'j$E##%L,*6xF(XynO~~"),
		lettres(-0.9868838764699776, 0.000105910063, 2, "}>}4})|z|n|b|U|I|?{}z}yjxlx>xBy~}B~Y~r~~~{~k~M~(}Z}2|k|=zZx,uHsBrmr=q3oNm0j-f7a3YRPaEf:c2:,h)/&[$p#^##"),
		lettres(0.05668973890985367, 0.00011251782, 2, "~~~}~{~y~w~u~s~q~o~i~T~6}o}O}C}U}f}k}q}t}u}r}n}g}^}T}K}D}@}4|v|W|N|I|;{w{;z2xLulqWje_mP2AO6*.;)2%w#|##"),
		lettres(-0.03103280756999134, 2.66119249e-05, 2, "KCK?K@KGKUKlL,LPL|MwQ6WnaqjPnvqYz$|A{^{2zz{#{D{~|r}q~s~~z.r=jXeSd8`|YJPTFC;w25*.$b##&#,T2~6x8P8a877d7F"),
		lettres(0.031783347191044094, 4.42610225e-05, 2, "(8(B(L(W(b(l(v(~)()=)x*@*/)R({'I$7#4#(###&#1#C#W#m$%$4$P&,(f+h...i/e1i4w97>jEeNAY#frtG}v~~x_n.ajT+HQ@D"),
		lettres(0.12126590379615394, 0.000105981225, 2, "%]%D%*$i$J$*#f#E#&##$-&%(6*-+.+0+.+-+,+++++,+-+/+1+3+4+6+6+6+6+5+A-31$6R=DE3MVV+_Cg$mgsCwgzx}%~8~l~}~~"),
		lettres(0.0030215705248780845, 9.01609003e-05, 2, "|K|v}B}h~-~J~b~s~~~v~7}1{}{$zVz[zczhzlznznzkzgzazYzSzLzGzEzFzHzIzGz*y?w{utrwnyivcp[tT6L.Cy;~4].3(w%-##"),
		lettres(0.002748647876677923, 7.88794815e-05, 2, "~~~X~5}r}W}B}4},},}8}W}w~'}w}`}Q}E};}4}1}1}5}=}H}T}b}m}v}z}x}t}r}p}P|c{>y0v(qwlbfF_/V2MiE9<}5A.[)1%5##"),
		lettres(-0.04899951613529424, 2.87257964e-05, 2, "i8gufPe*cab>`}_g^X^^bkihqkxy}(}e~4~W~r~~~|~m~P~+}[}.|a|?|2|9|G|M|J{nzLx>u<qAlIfX_xWZOtG~@98x2>,Z('$l##"),
		lettres(0.22634256622709273, 4.3786988e-05, 2, "%X%)$W$/#h#J#5#(###'#4#J#i$3$a%8%p&O'0'n(f-e8CH,[#mJsiz<~~~e}d|(y|whu#p`lJi3g>fZcl_t[aZd^*d4ldrZh?Br#("),
		lettres(-0.8936858913909388, 0.000101115046, 2, "~$}u}l}e}`}[}Y}Y}[}_}d}k}s}|~+~7~D~R~b~r~~~V}d|c{gz}zt|Z}r}p}r}y~)~9~0}#{5yAx*wrwXw#v%tMr#n%g:YxC},n##"),
		lettres(-0.27663978611434487, 3.03271633e-05, 2, "qqqFp}p_pFp5p+p(p-p8pKpeq(qMqxrKs#sYt7truItyt=tUu~w~y+|_~~~w~m~a~W~R~%{cx2tLqxqFp4n+kDh1dU`KZ7R$C,0+##"),
		lettres(0.27103259906702865, 8.43335746e-05, 2, "~g~l~p~s~w~y~|~}~~~~~}~|~y~v~s~n~i~d~_~X~O}h{}xutCo:m3k2iXibj)jbkLl;m5nRoYp;pWpfqMrHs%rrqRnQi1`/Nd5f##"),
		lettres(0.35262276018093025, 7.63780021e-05, 2, "~~~x~r~l~f~a~[~X~U~S~Q~Q~R~T~W~Z~_~c~h~m~k}[zkv$oHhQf$czbEbicKd;e+eofmhEiajJjfk+m?pntex=zx{|zGszaX>9##"),
		lettres(-0.7533853955921603, 8.26869684e-05, 2, "}8}%|p|b|V|N|J|H|J|O|W|b|p}$}7}L}d}|~:~T~j~/|z{jztzCzJ|u~`~Z~Z~a~m~~~m}3z^w~v5utuGtQs5qJo%kUeyZWG-02##"),
		lettres(-0.006334801130615917, 6.77493778e-05, 2, "*)*0*6*:*=*>*=*;*8*3*.*')|)s)j)_)T)H)<)/(~(e(*&x%C#p#@#*###'#/#:#E#O#Z#n$*$C$T$a%H&m(p+^/R5)=VKid6z,~~"),
		lettres(-0.08288181189486228, 8.41504376e-05, 2, "A%A>AXAsB1BJBcBwC-C<CGCNCRCRCOCHC@C5C)BxC0HYRO_^l;v^y{|v~~~T}g|h{izqyXw=u)sKrWqznEh'_]TVI3<|0z',##&]+'"),
		lettres(0.6054125899553587, 4.65614001e-05, 2, "/i.x.,-@,],%+S+4*~*z+(+A+g,<,w-_.L/=000~1j2/1^/t,p)O'T&)$f#d#,###F$6%A&4&;%V$e%2)S1A;YG9S:_bilr(x<|O~~"),
		lettres(0.034815265312638906, 3.42054917e-05, 2, ">#<z;y:}:,9@8`8/7f7M7C7E7S7n878g9B:%:j;V<gB~My[Mj/tqyW|;~0~~~h}M{:xEu5s1s>u0w$w(u0qNl1e>])RgHa>B4;*|##"),
		lettres(0.03763986357811735, 3.81504724e-05, 2, ">*=K<n<6;];,:[:69t9^9N9G9H9P9_9t:3:Q:u;><-BNN>^2m&x5|B~.~~~r}e{bx{uprjq(qHs+tUtQr_o,izc>Z@Q<GR=Q3g*f##"),
		lettres(0.12412536681693334, 7.60601034e-05, 2, "{Z|5|j}?}l~5~T~k~y~~~z~n~Y~=}w}M|}|L{v{BzhyLw=tBq)nHmQm@mLmwn]oRpNqFr.rIr;qxqbqJoelIgZaBXiP,Fd<~3L*Z##"),
		lettres(-0.072756566187933, 6.88255496e-05, 2, "#O#?#2#)#$###&#.#9#I#]#s$1$L$j%,%K%j&+&G&a&x'1,#50=PCKG&H4F.CZC6BwBUB4AsA[AmCBEZGlI2IPJRLUO`S~Ysb|nP~~"),
		lettres(0.23620643879073602, 3.84145605e-05, 2, "###E#j$3$W${%>%Y%q&&&1&5&2&)%v%a%F%($c$@#y#V#7%=,0:'O6gTs4xg~~~z}L{>y#vru$rXmKgTb;^s^,[MYFX0X[[1`Te8f2"),
		lettres(0.6988666181766536, 3.2681385e-05, 2, "~0}~}p}c}W}M}E}?}<};}>}B}J}T}a}n}}~1~@~P~a~o~{~~|IuIi~ZVRFOGKfKwM4N{PnROSvUTXI[7^C_Y_q`3`-^jZJTBJG:p##"),
		lettres(-0.0678697529012624, 3.40714718e-05, 2, "#^#D#2#'###'#2#D#^#}$G$r%D%w&O'*'`(9(m)A)o*;*_3|DWPkU'SYQfNNJxJZJ`JlJyK)K5KqNHR,UlX;XrZQ^PbPg5lCqpwp~~"),
		lettres(-0.09045718801761839, 6.77098991e-05, 2, "#L#;#.#&###%#,#8#H#^#v$7$V$x%?%d&-&P&t'9'W'r(..@:,DUK%MvNMKpHgH?H(GiGMG7G&GDICL;O-PzQFRcU0X[^$cCi|rd~~"),
		lettres(0.7710638619807849, 2.60448678e-05, 2, "}O}[}i}v~'~4~A~M~X~c~l~t~y~}~~~}~z~t~m~c~V~J~<}%v(g&P>7O*A'+###+$:%y(4*k-:0)4&6|8F8w9d?(G]P{Y(_4_;V%?t"),
		lettres(0.04692952321033217, 6.93181856e-05, 2, "493j3@2t2N2-1l1S1A151010181F1Z1u282[3'3Q3}4L4y9:CuRed.s,yw|9~y~~~Q}j|i{TzCxpv<str5q<p`lzf9]AQjE}9N-5##"),
		lettres(-0.26824796499735737, 3.74125859e-05, 2, "~6~L~`~n~y~~~~~y~o~`~K~3}t}T}3|l|H|%{_{=z{z_zEu;mlk=n6sNv>vjw.w'vovSv0ueu@tut<s`s3rtr]q#mlhub#W]J{9l##"),
		lettres(-0.9149859314741892, 0.000126856274, 2, "|'|,|4|?|L|[|m}$}8}L}b}v~-~?~O~^~j~s~y~}~~~}~y|#thk.aTYUW3W6WTX0X{YtZo[a]@]b]c]P]F]M]*XqRwK&B&8j0,(c##"),
		lettres(0.28138425792023014, 4.83202799e-05, 2, "y[zJ{:|'|l}M~&~O~m~|~~~r~X~2}]|}|:{Mz^ynx~x6wPxb{3{[xXt(rJs5tAubw,xHyKz,zBz/yeyOyez5z/xVu%nve`X)HA69##"),
		lettres(0.28138425792023014, 5.6116623e-05, 2, "}A|d|&{Dzcz)yPy#xYx>x-x'x+x9xQxry=ykz@zt{K|#|T}t~~|xvgo,k?jNi}itj4jpkhlnmyn{oPoEnqnGn2lniidP[TPcC03W##"),
		lettres(-0.30798688702743293, 5.55978804e-05, 2, "wBw;w;wAwNwbw|x?xey3yaz6zj{A{v|L|~}N}w~>~Z~q~~xQh(Pr:H)[#O###7$-%W'N)X+d-Z/%/P/*.L.5.@/81/418F=nD:KERc"),
		fixe(-0),
		fixe(0),
		fixe(0),
		fixe(0),
		lettres(-14.243502199413484, 3.72350486e-06, 3, "~~~}1S{@)yNZw^1ulcs{8r-jp<?nJqlYFjhyhwNg*$e8UcG+aU]_e3]se[&:Y4lWCAUQsSaHQo{O~PN1&L?WJN-H]_Fl4DzgC-<A;n?JC=Xu;hJ9v}8)R68(4FY2U/0da.s6-%i+4>)Bp'QE%`w#oL###"),
		lettres(0.8500151515151515, 6.63488261e-07, 3, "~~~}3D{CgyT-wePuust*9r:[pJ~n[Dllgj}.i1PgAseR9cc[as~`(D^8h[I.YYPWjsU{9T/[R?~PPENahLr.K&PI6sGG9EW[Ci#AyE@-h>>.<NP:_s8p97$]55#3EE1Uh/g.-wP,+s*<:(L]&^#$nE###"),
		lettres(133.45000757575755, 3.3174413e-07, 3, "~~~}3D{CgyT-wePuust*9r:[pJ~n[Dllgj}.i1PgAseR9cc[as~`(D^8h[I.YYPWjsU{9T/[R?~PPENahLr.K&PI6sGG9EW[Ci#AyE@-h>>.<NP:_s8p97$]55#3EE1Uh/g.-wP,+s*<:(L]&^#$nE###"),
		lettres(-11.993494623655911, 4.05524899e-06, 3, "~~~}1b{@EyO(w^humKs|/r.op=QnL5lZujjXhy<g+|e:_cIBaX&_gf]vI[),Y7lWFOUU3SdsQsUP&9N4yLC]JR@Hb#FpcE#FC2*A@j?OM=_0;mp9|S8/76=w4LY2[=0j}.ya-,D+;')Ig'XJ%h.#vn###"),
		fixe(0.38),
		lettres(133.200003030303, 1.32697652e-07, 3, "~~~}3D{CgyT-wePuust*9r:[pJ~n[Dllgj}.i1PgAseR9cc[as~`(D^8h[I.YYPWjsU{9T/[R?~PPENahLr.K&PI6sGG9EW[Ci#AyE@-h>>.<NP:_s8p97$]55#3EE1Uh/g.-wP,+s*<:(L]&^#$nE###"),
		fixe(33),
		lettres(0.021029792970741965, 1.96052465e-08, 3, "Rjp8~0'pY*ewFb%mid~s_{mGr&pb0sLHS<?;8|xG+PezH{{r}G6uaKhIrO2Z2.?###,9pNlTt19~~~w]3icbUjw@Gg0vg0EwE&jhZc}Ci}PNvBEhs8P`m9fa1_)>5Q_=izne~MauRnghAQ~Y8>e'UX+#f"),
		lettres(-11.900879160370966, 4.0146965e-06, 3, "~~~}/~{<~yI~wV~ud~sq~q~~p/~n<~lI~jV~hd~fq~d~~c/~a<~_I~]V~Zd~Xq~V~~U/~S<~QI~OW#Me#Kr#J##H0#F=#DJ#BW#@e#>r#=##;0#9=#7J#5W#3e#1r#0##.0#,=#*J#(W#&e#$r####bQZ"),
		lettres(0.3820455770992047, 4.75182844e-08, 3, "Yp(J[F<*'/nU'5B#3,$43*.34@*A^}P]K`ZEmwsx+j~#^~~~z{yrC8f-jVZwGKu9>U-gN&'3#)4%/R,%>6|-Dh`Sr$cYxpChydt~[~~UNyP{p&:c4fSGfD>B6Um+cf$x_###&.H-{V9^^Gt%W+=fY,rk3"),
		lettres(-95.70409940680439, 0.0013793016, 2, "#g#6'c0c=5KpZ}izu4|N~~|Mu2iwZ{Kp=80i'm#B#u)D32@7O)_)lUw'}D~o{:s'g.WlH_:D.R&J##$Z+)5aC9R=b/o0xr~6~Zz#pu"),
	} },
	{ a = 18, z = 19.7, n = 26, c = {
		lettres(-11.424906451612896, 2.11026054e-06, 3, "~~~{CfweNt*6pJ{llci1KeR3asw^8`YYGU{0R?tNa]K&DGG,Chq@-X<NA8p)54n1UU-w=*<&&]j###"),
		fixe(133.2),
		lettres(-11.274906451612898, 2.11026054e-06, 3, "~~~{CfweNt*6pJ{llci1KeR3asw^8`YYGU{0R?tNa]K&DGG,Chq@-X<NA8p)54n1UU-w=*<&&]j###"),
		fixe(84),
		fixe(42),
		fixe(0),
		lettres(-0.15345627469309442, 1.73998394e-05, 2, "lbo3qct0vNxYzO|)}A~9~m~~~o~?}O|Dz~yGw_uksrh<8M##-SMP"),
		lettres(0.7422947132600696, 2.17842246e-05, 2, "w{y@zY{g|g}V~5~_~w~~~t~Y~/}P|c{gz^yGx'vZu,s]Vo8p&x##"),
		lettres(0.3127272196752512, 1.6237256e-05, 2, "###+#=#Y$%$V%5%z&k'd(c)g*o+z-+.8/D0M1R2Q3H,H=RT&kn~~"),
		lettres(-0.49322112566161663, 3.37030169e-05, 2, "kUnHq9s}vTxrzr|Q}i~Y~~~y~L}T|7zTxTv;sjq/nJh$FM.(###U"),
		lettres(0.20271164004405326, 3.73339345e-05, 2, "6T3c0r..+U)8'6%U$<#I###%#O$D%_'=)9+N-v0O3.:B^evs~~{&"),
		lettres(-0.639112884971858, 4.6237303e-06, 2, "NvJCEW@b;p702g.f+5(8%v$9#<###G$J&%(.*]-K0M>ZT<kdt<~~"),
		lettres(0.6095822286594278, 1.58190974e-05, 2, "z:{P|W}M~0~[~u~~~x~e~E}y}F|g{}{.z1y*wuvYu7s#PG/{##-B"),
		lettres(-0.004120773045542428, 8.95710921e-06, 2, "vownxoypzm{d|R}7}n~=~^~s~~~~~t~a~E~#}U})|Tr:>a##)EFu"),
		lettres(0.5855846299487445, 3.68478661e-05, 2, "}|}z}x}w}u}s}p}m}k}h}g}g}i}m}t}}~,~:~J~^~q~~xXhgKW##"),
		lettres(0.22902446354968847, 5.52132666e-05, 2, "##$:%R&j'})/*7+6,+,q-N-{.=.L.L.>-|-O,q,*+3&h3FIieR~~"),
		lettres(0.10008582357727254, 3.11279614e-05, 2, "###Y$1$a%1%W%{&<&T&i&w'%')'(&}&q&_&G&*%d%;$)0kGQd+~~"),
		lettres(0.24123540813704705, 1.76928322e-05, 2, "~~|Mynw-tJqnoAm%jxi*gPf7e9dWd8d5dNe&erfxh4r)lW^}En##"),
		lettres(0.7476944833550905, 2.13682399e-05, 2, "~~~r~U~)}H|Z{`zZyMx=w+uwtmskrrr*qJpxpVpBp9p:p=Q&3^##"),
		lettres(-0.15372632152227383, 1.61211259e-05, 2, "~~~E}Q|I{0yfx8vdu7sprXqRpap(oaoRoXopp;ppqSr>hx5N##1R"),
		lettres(-0.49492120015952107, 3.21924361e-05, 2, "~~~J}T|Bzty6wEuKsNqTocn#lQk7j4iIhvh^hZhki1ibh_Dr-1##"),
		lettres(0.3033555660739096, 1.43838762e-05, 2, "#[#4###'#@#o$U%O&['x)D*y,W.;/|1_3=4q6?7`8u9~6AJwe]~~"),
		lettres(-0.6330114487886505, 3.3844039e-06, 2, ";-A+G$LdR#VcZ_^e`iadaP`,]UXvT7N^H=AA9y2>*X##6RW1t4~~"),
		lettres(0.21957108260644714, 3.53566842e-05, 2, "###[$U%k'<(|*n,g.b0X2E4#5J6]7W898`8p8j8P8'7K9u`ox%~~"),
		lettres(-0.004763819791124422, 8.80962417e-06, 2, "|7{Nzcyuy+x?wYv}vPv2v&v,vEvqwRxCy@zF{S|d}s~~oT:Y##,f"),
		lettres(0.6095106944237147, 1.66900538e-05, 2, "}a~B~k~~~z~]~(}9|5z{yWx(vNtss;qcp5nlmPl@k<jElMIi,p##"),
		lettres(0.22321964578872489, 4.23536093e-05, 2, ")}*,*/**)z)h)N)/(h(?'o'@&l&:%e%4$a$6#l#K#3##*M<iZ}~~"),
		lettres(0.7078098622893904, 2.3804169e-05, 2, "u0t6sCrWqwqGq&pqpsq+qRr1s#t%u6vSwzyHzu|B}e~~wrlOPv##"),
		lettres(0.2915868898877239, 1.35062437e-05, 2, "laosr{urxQzl|`~%~n~~~P}@{Kxuudqzmci'd._(X}T$`tW]DA##"),
		lettres(0.08678729629276949, 2.4649138e-05, 2, ",F-*-b.5.Y.r.}.z.i.H-v-9,L+T*R)J(>'0&$$x#w##+@=2Zz~~"),
		lettres(0.40335218037796877, 4.55050581e-05, 2, "{u|v}e~m~~{}wwtZrqr&oAkYglddbqbDbcb<`1_V_V_V_VfL4a##"),
		lettres(-0.7248773934389621, 0.000117310222, 2, "dYe@f8g=h6gge~d%bgbgc#cOd8eEg2j)nrv3}W~~~~~~~~jU&p##"),
		lettres(-0.27132139571879976, 4.4232466e-05, 2, "eBepfIg(gXg>f)dNcDc=c;cEcodmf]ifnjv5}X~~~~~~~~ol3r##"),
		lettres(0.4881029433333476, 3.15624949e-05, 2, "W~VDU(S6RsX3_vdrg7hMlZr1wY{x~P~~}8x|sFr1r1r1r1yD+r##"),
		lettres(0.5989390066444542, 4.83110648e-05, 2, "tWtLtPtGtxw1yQ{'{^{||~~2~z~~~+|.x~t>nwmimimimitE1$##"),
		lettres(-0.5093821088344794, 8.46995752e-05, 2, "aKbLche8fQercJ`e^{^{_C`*a3ble1hdn.uw}T~~~~~~~~k[)]##"),
		lettres(-0.18141500472216812, 9.22899248e-05, 2, "9=9.8y8f8T8_95:#:Y:`:h:n:d::906s2X+]$G########7<zf~~"),
		lettres(-0.30206860826516463, 7.32958273e-05, 2, "~@~c~e~~}vxsrTm3jDi*dY]dT=J}A@7v/T)O&g&K&K&K&K##-=1O"),
		lettres(0.6952644742124082, 5.57391575e-06, 2, "~~{'sOiR[iXm`he%f_g<i8l4o^s.v>xwzt|3|o|x|x|x|x{8h=##"),
		lettres(0.036926281907317886, 3.63204935e-05, 2, "X=QxI-?`5d2<5b9{=-<w;<8a5E1a-q*4'#$X#5########)WJ-~~"),
		lettres(0.009893658373811263, 1.71753864e-05, 2, "##2~Hb`?wI~~w+mEf<e%at[rUPNCF|?y9l5-2L2)2)2)2)49>wOM"),
		lettres(0.6295164990169203, 4.93209082e-06, 2, "2$D&YLl6yw{:u;qeo~p8qjt'v^y0{>|y~&~a~{~~~~~~~~}:it##"),
		lettres(-0.6962620582689377, 0.000113854264, 2, "j<hVf@d/brbIb_c%c8bgaQ_e]z]O]d^1^u`#acdGhzpKz/~~]g##"),
		lettres(0.46396236378345607, 3.91512819e-05, 2, "}N~~}iz-wWw7y.zt{GxhtGp+lrkvi^egaH]bZAYgZX[=YCW7`.##"),
		lettres(0.5045858640388667, 2.98209104e-05, 2, "N+KnMvSUW6W]TgR&Q<UB[Yb0egfli|oCu3z5}[~~~2zot^p_vL##"),
		lettres(-0.2129581579083565, 3.71837658e-05, 2, "dwckbE`j_b_A_``(`8_c^D[GYFXoX^XNXYYD[/_Ke+n+yE~~b3##"),
		lettres(-0.46918259352751057, 7.98445613e-05, 2, "h{fSc>`/^<]^]}^S^p^0[FXqVBUcV'VlW}Yg]<a$fco<yo~~^T##"),
		lettres(0.646211836492132, 4.23385959e-05, 2, "w9t%r^rprrrprkros4u=woyYzAzP{N|}~@~~~c}>zdvKoxkvr'##"),
		lettres(-0.3061969612633687, 7.49737655e-05, 2, "u||T~~~I~.~'~6~8}]y^stnTk(j*fw`{X0O3E[<#3&+q'r&|##.D"),
		lettres(-0.1814150047221681, 8.91535258e-05, 2, "8T9*9S9{:6:>:9:3:1:I;%;w<n=)=<=X=p=o=7;T7u1)'h##D3~~"),
		lettres(-0.10502449283711524, 3.48415223e-05, 2, "##6KMHcvrgwXs)mdjTg_e{g+jpl-jxhXeHab]eXlU8RBPIOjY:~~"),
		lettres(0.6574535584795149, 1.08231227e-05, 2, "##Eke5x@~~|`tpn@k,h^gLh_kjlpmUnupYrHt/uZviwVx&x4vtk/"),
		lettres(0.6426113332311415, 3.35058911e-06, 2, "h5fpVs:P##'5HXc3n=ufxluIl)hmjImHq-twxA{*}$~6~n~~{3Wo"),
		lettres(0.03343433264634902, 3.72052904e-05, 2, "~~meW_Bo3X.<3'8n<8?@A,?s;t:C9A7B4]1K.(*d'a%5#U##$G)e"),
		lettres(0.29472573573408806, 4.0083642e-05, 2, "##:vS@hit)w#}>~~~>}V}p}0{Qy[v4qHlKh?fXcn]PTeMIH7F<L,"),
		lettres(-0.07438539329733541, 2.24093264e-05, 2, "%z*J5dE<U7a_k(qlzM~~r:^DG94C'o#d#n#^###{&Q*d0|::H3Hj"),
		lettres(-0.05714916025361688, 1.27931749e-05, 2, "##1$BqRE^GeKiPliqvtkmMb+SzH-?B;.9Y8-7&6u7&8[=$EqTr~~"),
		lettres(0.7739497180877642, 2.14331903e-05, 2, "~~oYY}Ct5)0D&M#2###E$o'l*w-*0y6}=FBMDNGoO5Wj`Feagbah"),
		lettres(0.9145847814285513, 1.02361286e-05, 2, "m8kFd]W5KMCu2]++&=##)~/w1.-y/j:?FbO-QhV|c7o`yd~~}zhG"),
		lettres(-0.08169680234501508, 2.37989625e-05, 2, "##*&6jFVV-b9kEqyzO~~rO_*HP5y)P%D%M%<$]%W(0,N2|<?IC_n"),
		lettres(-0.02027172089355889, 6.75049333e-06, 2, "~~qr[@FE72.=+])9$r##)95GD1PNYaaEe|iikfm/ocpom5`7BET0"),
		lettres(-0.20136765448318492, 7.10662484e-05, 2, "[1^ye'lcr-tv{0}E~?~~}e|o|q}]|Cx)rvnzmWjydUZaP9Du9?##"),
		lettres(0.6602335742176516, 9.74657564e-06, 2, "##=7VxkrvjvWr4nbq_t#gBcCj.un}<~~|mw8u0r`lIc?W<KI?|?("),
		lettres(0.018452352093808695, 2.14596707e-05, 2, "Wz`/dkdraIVEFC9>6$3c#5##4*R_sd~~mFW7PWO+KGF0?}9V3V*?"),
		lettres(-0.0015474809023821997, 2.28463224e-05, 2, "SKI1Ao?zBaLy]qjBm5o1~M~~oDP_/S##5TKmReQWNfJbEy@~<D5/"),
		lettres(0.6422945761371512, 1.11294513e-05, 2, "~~ikR6@36^85<5=>9e6u<Y@'@190*P##-S7V9q=%DmO^]#iMtiwK"),
		lettres(-0.07658199114395028, 2.26960243e-05, 2, "&r')'F'n(C''#a##%a+C4lCRP'[Jevkkq4y&~~tOkMlnt5u/tntF"),
		lettres(0.24584297320881981, 4.60827384e-05, 2, "$G#}#R###>-H>7Q[dxq&tu{S~^~~~~~t~i~D|hy.t6p&mvlgh'a1"),
		lettres(0.7738040478232135, 2.3096787e-05, 2, "~3~H~b~~~wy;mR[aH'8z41*i%l$l$.#i#E##$b+h3|9`;c=,C1KO"),
		lettres(-0.06278088393142638, 1.30332582e-05, 2, "###0#L#v$u'A*&1L:~CEJsU1]Sd$iFlfomtCxTt4pDroy&z:|2~~"),
		lettres(-0.0861301837563709, 2.43582926e-05, 2, "#Y#j$*$O%/$x###x'h-t73ELQR]NfYl;qPy-~~tql1mNtYuOu1tX"),
		lettres(0.9173868138583222, 8.09095701e-06, 2, "~s~w~{~~~~|vuQiCX|M;K5<S462;/5,o*4%'##7@JaVRZO^-i6wW"),
		lettres(0.15008877302734705, 2.78265104e-05, 2, "#####-#>#a'M2hC]Umc8fOsOy`z?{F|2}(~~~vrNdKX-Q~NtB/.$"),
		lettres(-0.03850234447173052, 9.26109091e-06, 2, "~~~k~G}q|}|*zktnlUe.^8S7L^FzBJ?g=F:A7T8I9u6&.a,y))##"),
		lettres(0.08146703629742989, 2.31431457e-05, 2, ",b-J.>/=0_:?T_r>~~|@p'ft_9X<OoA/3L-S-5##'<.g/b.n,1'n"),
		lettres(0.6693855935066197, 7.70703502e-06, 2, "5O1k-8'{##,;DSYxi1rvu*u}wGym{[z#w^y{~~vpw={b}W|Dv=l/"),
		lettres(0.6301759302064275, 1.14687339e-05, 2, "v5x$z7|i~~xZbb@M(=##.&5:9h;^>[D|HyGOCjI8I;F4DjE|KrU@"),
		lettres(-0.07818131984352229, 2.43024686e-05, 2, "wbxgz${P|itJWJ5e#K##0+:1BSI-R-b'oPu5uS~~{)t*s3s,q%m^"),
		fixe(-0),
		fixe(1),
		fixe(0),
		fixe(0),
		lettres(-13.374906451612896, 2.11026054e-06, 3, "~~~{CfweNt*6pJ{llci1KeR3asw^8`YYGU{0R?tNa]K&DGG,Chq@-X<NA8p)54n1UU-w=*<&&]j###"),
		lettres(-0.7499999999999999, 1.99040801e-07, 3, "###&^;*<R-wk1V&55>8pU<Nn@.*CiAGGYK&qNb-R@DU{]YYu^90atHeR`i1xlm3pKKt*dwe{{D7~~~"),
		fixe(132.62),
		lettres(-11.374906451612896, 2.11026054e-06, 3, "~~~{CfweNt*6pJ{llci1KeR3asw^8`YYGU{0R?tNa]K&DGG,Chq@-X<NA8p)54n1UU-w=*<&&]j###"),
		fixe(0.4),
		fixe(132.82),
		fixe(36),
		lettres(0.02132798054749858, 1.92737309e-08, 3, ")<9GbtoyW~~~z9|o)~]*wFP98W59q)N};oV.~1gz:Ep+Q]<_>71%CP###=Lehjo~B8zRQmSdY|#CH#"),
		lettres(-11.412943676499994, 2.11038468e-06, 3, "~~~{ChweQt*<pK&llli1UeR?at*^8pYYYU{CR@-NatK&^GGGCi1@-w<Nb8pK5551U{-we*<O&^9###"),
		lettres(0.38217460597504327, 4.74557689e-08, 3, "rUh{9)~~~}Fov[/kMa]:kL`I=Q;0W7'EH####zd*.>4koBcBR6=bQromPyS'~SK~7xx_HnL.`niPCd"),
		lettres(-95.72957795130824, 0.00138111551, 2, "q#c}SnD=67+;$c#<'5/|<XKT[*jGul|y~~{dsNg:WNGt9>-K%d##"),
	} },
	{ a = 19.7, z = 22, n = 36, c = {
		lettres(-13.576519354838709, 2.85510219e-06, 3, "~~~|GEyljw51tYUq~yoGAllej5-gYPd~ubG<_la]5(YYLV~pTG8Ql[O5$LYGI~lGG3DlWB4{?YC<~g:G/7lR54w2Y>/~c-G**lN(4r%Y:###"),
		fixe(133.2),
		lettres(-13.426519354838707, 2.85510219e-06, 3, "~~~|GEyljw51tYUq~yoGAllej5-gYPd~ubG<_la]5(YYLV~pTG8Ql[O5$LYGI~lGG3DlWB4{?YC<~g:G/7lR54w2Y>/~c-G**lN(4r%Y:###"),
		lettres(84.0, 0.00483091787, 2, "####################################*v=wO<_Tl=v(|J~|~~~~~~~~~~~~~~~~~~~~"),
		lettres(42.0, 0.00990338164, 2, "############################,V6xABKYUM_gh5o_usz^}g~}~~~~~~~~~~~~~~~~~~~~"),
		lettres(0.0, 0.0149758454, 2, "#############?$q'T+:/p52;*ALH0O#Ut]`d4j@oxtqx{|-~2~}~~~~~~~~~~~~~~~~~~~~"),
		lettres(-0.0860681871793316, 9.5790393e-05, 2, "##+c7QF_bA~w~x~|~~~t~R}m|^zyxbutrXnujyftbw_7[%XOVmV.V.V.V.V.V.V.V.V.V.V."),
		lettres(0.40111601130659585, 4.66990847e-05, 2, "t=xd~~wmJH###Q%}*:/|6g>3EsMJTRZqa4eKhUjWk`l#krkNk,jwjwjwjwjwjwjwjwjwjwjw"),
		lettres(-0.0807779619283492, 9.18036623e-05, 2, "c5f$icrd~~sEs5r?pbnBk;gMb}]qW2Q(JbD6=p7i20-4)(%u#o#$####################"),
		lettres(-0.49150804999684244, 0.00013289831, 2, "##&h/*:GE3I&I9J?L4NjQzUZY^^uc:gVkfoZs/v9xt{'|f}z~c~~~~~~~~~~~~~~~~~~~~~~"),
		lettres(-0.6254024720596473, 0.00013571906, 2, "~~zGqYf@Z8ULU9T5RDOqLhI4E=A3=#8s4w19-x+%(W&X%'#z#;######################"),
		lettres(-0.7053133677816131, 9.08659612e-05, 2, "/^0c1H,m##/^/m0^224G7A:}?AD@ItOtV4]Zc|j(octbxr|)~1~}~~~~~~~~~~~~~~~~~~~~"),
		lettres(0.37277930306223217, 4.27746835e-05, 2, "dapZ~~|oLz###W&D+41`9DArJdSO[ld@jmp,t0v}xgy]yuylyYyOyOyOyOyOyOyOyOyOyOyO"),
		lettres(0.025175991928916435, 8.23583495e-05, 2, "##(@1)?C^*~~~~~{~p~Q}q|g{)xiumr7n)iNdZ__YpUFQTNPLOKaKaKaKaKaKaKaKaKaKaKa"),
		lettres(0.0, 0.000120755346, 2, "X;Io;$.7%]##################~n~~~V}T|$z+wyugsbq}pmpAp@p@p@p@p@p@p@p@p@p@"),
		lettres(0.0, 0.000119523249, 2, "c,k}qMsttItItWuEvdxGz:|,}f~~############################################"),
		lettres(0.0, 5.85518865e-05, 2, "g3rDyh}P~k~~~F{Dv#nNd|XcKw=y############################################"),
		lettres(-0.06443092991104979, 7.35591745e-05, 2, "P_Ft<r46.H,],],],],],],],],]##/3;FG?R]^(gCo@ulz_}i~}~~~~~~~~~~~~~~~~~~~~"),
		lettres(0.403257273107567, 4.65651532e-05, 2, "u<t3y&~~uFD_##%O)j/P6>=hEMM'T1ZP`re.h9j;kCkdkUk2jlj[j[j[j[j[j[j[j[j[j[j["),
		lettres(-0.13237522015357067, 0.00010138303, 2, "##(]1+<PK5gE~x~|~~~t~U}s|j{2y&vFs;okl&h6dM`}]zZUX|X@X@X@X@X@X@X@X@X@X@X@"),
		lettres(-0.4949397377195327, 0.000133312765, 2, "###L'U09;ZF+IHJNLBNwR*UgYh^~cAg^kko`s3v;xv{(|g}z~c~~~~~~~~~~~~~~~~~~~~~~"),
		lettres(-0.08077796192834923, 9.14795043e-05, 2, "`McbfPjIt9~~sNrXp{nZkRgdc5^'WCQ7JoDA=y7o25-8)*%v#o#$####################"),
		lettres(-0.7015110969328648, 9.04067498e-05, 2, ".g/?0H0{+K##/H091k4%6}:^?$D%I[O_U}]KcoizoZt]xo|'~0~}~~~~~~~~~~~~~~~~~~~~"),
		lettres(-0.6254024720596474, 0.000137406967, 2, "~~}]xgofdSXeT]SYQkO>L9HeDs@n<b8Z4c1)-l*x(Q&T%%#y#;######################"),
		lettres(0.0030605995462143587, 8.50277007e-05, 2, "##&6+X4KByc4~~~|~q~S}t|m{4x{v,r[nYj0eJ`^Z}VaRyO~N'M:M:M:M:M:M:M:M:M:M:M:"),
		lettres(0.3749889955153658, 4.29184534e-05, 2, "`'d]q+~~yyFN##%k*Y1'8fA4J#Rh[&cTj#o=s?v/wuxjy&xzxhx^x^x^x^x^x^x^x^x^x^x^"),
		lettres(0.0, 0.000120755346, 2, "W9cBkqp~s2sZsitTurwSyE{5|n~)~n~~~V######################################"),
		lettres(0.0, 0.000118830654, 2, "eKWxI.:1-K%3######################~~}K{Oy>w(t|s9r'qVqVqVqVqVqVqVqVqVqVqV"),
		lettres(0.0, 6.57776612e-05, 2, "SdJF?E48*j$]######################@qMPY1dVmMtdz/}Z~}~~~~~~~~~~~~~~~~~~~~"),
		lettres(-0.09882379925788899, 7.03842296e-05, 2, "`rl8u<{0~&~~~[|-w_qFiN`,TMHp<O/j##2J2J2J2J2J2J2J2J2J2J2J2J2J2J2J2J2J2J2J"),
		lettres(-0.4032681196700708, 0.00013017739, 2, "##('.o8NE|U9o<~~~~~~~~~~~~~~}O{Py0vPs_pfmqk3hqg$eke=e=e=e=e=e=e=e=e=e=e="),
		lettres(0.5760936754026285, 3.47897875e-05, 2, "R#Q}U|fY}^~~O0##############,64}<LBLFwIwK]L@L?KzKTKAKAKAKAKAKAKAKAKAKAKA"),
		lettres(-0.06850573269674085, 6.63742667e-05, 2, "[<eNm$rMu~{R~~s8s8s8s8s8s8s8kscQYiPsH+?c7{1-+F'#$0#$####################"),
		lettres(-0.4996905019938009, 0.000133117545, 2, "#{###/'s5/FXW5^h^h^h^h^h^h^hbtg7kHoBrwv(xhz{|a}w~b~~~~~~~~~~~~~~~~~~~~~~"),
		lettres(-0.6195486732284142, 0.000147155845, 2, "~~}V{-t^fxU@ER?'?'?'?'?'?'?';E7T3q0I-?*X(<&G$z#v#:######################"),
		lettres(-0.5407221412010332, 6.94998076e-05, 2, "'z$m#0##%,%w&k3F3F3F3F3F3F3F:3AzJ-RLZec_j~qQv|{2}u~}~~~~~~~~~~~~~~~~~~~~"),
		lettres(0.5558049951793415, 3.28786192e-05, 2, ",$/V:=SOv>~~P$##############-K7S@;GMM&Q$SWT|UQUTUFU=U=U=U=U=U=U=U=U=U=U="),
		lettres(-0.20541508580002904, 0.000104963406, 2, "##%t*F1P=4M*ks~~~~~~~~~~~~~~|tz1v}sMoekvh3dgah_F]o]5]4]4]4]4]4]4]4]4]4]4"),
		lettres(0.0, 0.000120772938, 2, "c:[cQIDQ7/+j$Y##############~b~~~b}l|FzXxSvHtIrjq^q2q2q2q2q2q2q2q2q2q2q2"),
		lettres(0.0, 0.000119286031, 2, "B/Swefrjzf~2~{~~~~~~~~~~~~~~############################################"),
		lettres(0.0, 1.9155641e-05, 2, "PVaVofyV~;~~~+}g}g}g}g}g}g}g############################################"),
		lettres(-0.08183726005354021, 8.59037416e-05, 2, "~~v^iUX.G+8]/Q-N-N-N-N-N-N-N##-I7uB.KqTo]pddj?nQq4r9r:r:r:r:r:r:r:r:r:r:"),
		lettres(0.5760936754026285, 3.48240708e-05, 2, "H{R(Q~VghQ~~}3G`############,54|<JBIFtItKYL<L<KvKPK>K>K>K>K>K>K>K>K>K>K>"),
		lettres(-0.4638170183746806, 0.000137490059, 2, "##(7-+3d=/J4Xms$~~~~~~~~~~~~}V{byMvzt:qOnil8j&h=g.f`f_f_f_f_f_f_f_f_f_f_"),
		lettres(-0.5044904353327262, 0.000133697247, 2, "##$>#@#c)%6{H9Xk^u^u^u^u^u^uc#gAkPoHr{v,xjz||b}x~c~~~~~~~~~~~~~~~~~~~~~~"),
		lettres(-0.06850573269674085, 6.52998748e-05, 2, "RF^)g>nkt/w]}k~~tStStStStStSm(dUZ`Q[Hc@28>1B+S')$2#$####################"),
		lettres(-0.5402944817602309, 6.94481579e-05, 2, ".8'S$T###$%>%U(G3A3A3A3A3A3A:.AvJ)RIZcc]j}qPv|{1}u~}~~~~~~~~~~~~~~~~~~~~"),
		lettres(-0.6195486732284142, 0.000152850383, 2, "~~{Lz+wSplc$R3Bv>#>#>#>#>#>#:N6j37/w,x*>(*&<$s#s#9######################"),
		lettres(-0.22858913674199713, 0.000107762204, 2, "##%W(O-&4<@*O|o~~~~~~~~~~~~~|yz<w4sip-lGhjeIbQ`6^b^*^)^)^)^)^)^)^)^)^)^)"),
		lettres(0.5558049951793413, 3.23736193e-05, 2, "#D,J0=<7W4yw~~I$############-Z7q@fH&McQgTAUhV>VAV3V)V)V)V)V)V)V)V)V)V)V)"),
		lettres(0.0, 0.000120772938, 2, "3eC8Tpf7rbz-}5}q}s}s}s}s}s}s~b~~~b######################################"),
		lettres(0.0, 0.00011918905, 2, "g*ca[cP|Ci6<+($:##################~~}V{fy_wQuPsnr`r5r4r4r4r4r4r4r4r4r4r4"),
		lettres(0.0, 7.95516765e-05, 2, "~~zEpvbDOJ=1-y$c##################9>CmMPV0^Wd[i0l'm4m5m5m5m5m5m5m5m5m5m5"),
		lettres(-0.08144177192166241, 2.89807917e-05, 2, "W4awlMu^{p~a~~~E~5~5~5~5~5~5awB%##AtAtAtAtAtAtAtAtAtAtAtAtAtAtAtAtAtAtAt"),
		lettres(-0.6096370283270885, 0.000127328712, 2, "~~}axOu]t#r&m%UY&g###################{&M(}+D-N/10=0h0h0h0h0h0h0h0h0h0h0h"),
		lettres(-0.914771149923259, 0.000110754357, 2, "~~Y0>L5G0R,/'k##8n<w<w<w<w<w<w<w<w<w</:Q9@8T8)7n7d7a7a7a7a7a7a7a7a7a7a7a"),
		lettres(-0.396653872521655, 5.37906236e-05, 2, "~~s,ex]0SWH(6k##8g<u<u<u<u<u<u<u<u<u@|JzT:]VdUizmMnsntntntntntntntntntnt"),
		lettres(-0.5451525415087811, 0.000173856281, 2, "~~zUpvkGg3b$YjJ)0>.n.n.n.n.n.n.n.n.n-`*|(]&b%/$##=######################"),
		lettres(-0.5660860531607969, 0.000186518931, 2, "~~zIpCjEei`EX-HW/'-U-U-U-U-U-U-U-U-U,Q**'~&9$t#t#9######################"),
		lettres(-0.4427101490954534, 5.92278776e-05, 2, "~~diP}K9GP@k3i##91=?=?=?=?=?=?=?=?=?@yIqR4Y_`zeni#j<j=j=j=j=j=j=j=j=j=j="),
		lettres(0.01024977368341981, 0.000106659622, 2, "##Fgb$kHpluYz2~~i%dsdsdsdsdsdsdsdsdsekgei2j3jpk8kJkPkPkPkPkPkPkPkPkPkPkP"),
		lettres(-0.25767282043072354, 0.00010259191, 2, ")%&&%W$M#-##'JAQzN~~~~~~~~~~~~~~~~~~}dzEw)s{q7o&mXl~l~l~l~l~l~l~l~l~l~l~"),
		lettres(0.6851653312147006, 3.77293139e-05, 2, "##/bA2She>qly[}P~q~~~~~~~~~~~~~~~~~~~9{CwErqnAjIgafSfRfRfRfRfRfRfRfRfRfR"),
		lettres(0.0, 3.95266414e-06, 2, "~~xinoaxR/Bz5&*1#w######################################################"),
		lettres(0.0, 4.36548837e-06, 2, "~~xinoaxR/Bz5&*1#w######################################################"),
		lettres(0.06975647374412526, 7.93474788e-05, 2, "~~x|o>bWRqCV5M*B#y##################'414:6B&HLM>PJQ`QaQaQaQaQaQaQaQaQaQa"),
		lettres(-0.9374464841679483, 0.00012544849, 2, "~~qSKP<'7^37*y##%T6z;s;s;s;s;s;s;s;s;39g8c8#7X7D7;7878787878787878787878"),
		lettres(-0.6096370283270884, 0.000128216678, 2, "}l~~zgrGjxbdW[K/=Q'E#################{&K(z+?-H/*050_0_0_0_0_0_0_0_0_0_0_"),
		lettres(-0.545152541508781, 0.000173468067, 2, "~~~xwoq,njkoc_R,@r16.p.p.p.p.p.p.p.p-b*}(^&b%/$##=######################"),
		lettres(-0.2853054674693985, 4.17820863e-05, 2, "~~v4X0?h/M'3'c,]$1##'''''''''''''''',=90E.OnXn`ie>g,g.g.g.g.g.g.g.g.g.g."),
		lettres(-0.38187269843085353, 5.6418102e-05, 2, "~~ptGc0|&X##&1.(,d/52j2j2j2j2j2j2j2j6W?yHbPRW/]9`Yaxayayayayayayayayayay"),
		lettres(-0.5660860531607969, 0.000186271232, 2, "~y~~w[o{lYhn`BOE?&/v-V-V-V-V-V-V-V-V,R*+'~&:$t#t#9######################"),
		lettres(-0.20849628455234365, 9.66527151e-05, 2, "%M###8)%/d7=@GLX]AyE~~~~~~~~~~~~~~~~}]z,vXs<pEn(lQkuktktktktktktktktktkt"),
		lettres(-0.08162488495498224, 0.000120215781, 2, "##/fRrb:fPk]uL~~|wk#e{e{e{e{e{e{e{e{fihNiij`k:kYkjkpkpkpkpkpkpkpkpkpkpkp"),
		lettres(0.0, 0.00012047875, 2, "&(*J6/FWXUiduP|-~Y~~~~~~~~~~~~~~~~~~~i##################################"),
		lettres(0.0, 0.000118968911, 2, "axai`Z]+U4J{>d2[(y#Y##################~~}f|>zry[xhxFxFxFxFxFxFxFxFxFxFxF"),
		lettres(0.0, 8.94163478e-05, 2, "~~~h}(wumh^dKe9z+f#s##################82@3G-LnQ-StT}T~T~T~T~T~T~T~T~T~T~"),
		lettres(-0.09994898161411463, 1.65308289e-05, 2, "~~|cv9lE`?RiGY?.9k7@7)7)7)7)7)7)7)7)##fKfKfKfKfKfKfKfKfKfKfKfKfKfKfKfKfK"),
		fixe(-0),
		fixe(1),
		fixe(0),
		fixe(0),
		lettres(-14.97651935483871, 2.85510219e-06, 3, "~~~|GEyljw51tYUq~yoGAllej5-gYPd~ubG<_la]5(YYLV~pTG8Ql[O5$LYGI~lGG3DlWB4{?YC<~g:G/7lR54w2Y>/~c-G**lN(4r%Y:###"),
		lettres(-0.019999999999999962, 1.59235084e-07, 3, "###%Y[(57*lp-GK0#(2Y`55<7lt:GP=#,?YeB5@DlyGGTJ#1LYiO5EQl}TGYW#5YYn]5I_m&bG^e#:gYrj5Nlm*oGcr#>tYww5Rym/|Gg~~~"),
		fixe(133.86),
		lettres(-13.576519354838709, 2.85510219e-06, 3, "~~~|GEyljw51tYUq~yoGAllej5-gYPd~ubG<_la]5(YYLV~pTG8Ql[O5$LYGI~lGG3DlWB4{?YC<~g:G/7lR54w2Y>/~c-G**lN(4r%Y:###"),
		fixe(0.4),
		fixe(133.865),
		fixe(23),
		lettres(0.02186938126820965, 1.85118133e-08, 3, "A6#.@#)U>:4s_=4zd0~Hex$'k~dT`.:ga-L44dYRDBtP|~~~w~Yjw7VAv<$&&>x###9*^a~[|4M}Pgtdvf.TP0v<C94+,<M4XLow.Q~pdx?~"),
		lettres(-13.564556579725807, 2.85522633e-06, 3, "~~~|GFyllw54tYYq~~oGGlllj54gYYd~~bGG_ll]55YYYV~~TGGQllO55LYYJ##GGGDllB55?YY=##:GG7lm5552YY0##-GG*lm(55%YZ###"),
		lettres(0.38211101131841724, 4.76063362e-08, 3, "PEAALc444*%7$*.###&vD/Cy;K%ImpXugh'#scD{WP~nj})qvS:kvG^DLNG^?_N2g=)*0#f[#=7'lR0iZ=6'Ki[Zo{iiPu${|Dc~~~|[;uN|"),
		lettres(-95.72957795130824, 0.0013788311, 2, "##%S,l7}EtTzdTq(z-~f~Fy0oVbcR|C~6G+d%(#6&B./9eGoVvf>rKz}~~~%x3n,`uQ#B(4e"),
	} },
	{ a = 22, z = 23.7, n = 26, c = {
		lettres(-15.16684193548387, 2.11026054e-06, 3, "~~~{CfweNt*6pJ{llci1KeR3asw^8`YYGU{0R?tNa]K&DGG,Chq@-X<NA8p)54n1UU-w=*<&&]j###"),
		fixe(133.2),
		lettres(-15.016841935483876, 2.11026054e-06, 3, "~~~{CfweNt*6pJ{llci1KeR3asw^8`YYGU{0R?tNa]K&DGG,Chq@-X<NA8p)54n1UU-w=*<&&]j###"),
		fixe(124),
		fixe(124),
		fixe(124),
		fixe(0.3595178),
		fixe(0.7024777),
		fixe(-0.08077796),
		fixe(0.60889),
		fixe(-0.6254025),
		fixe(0.04705679),
		fixe(0.7055393),
		fixe(0.3299572),
		fixe(0.8386706),
		fixe(0),
		fixe(0),
		fixe(0.544639),
		fixe(0.7024777),
		fixe(0.3595178),
		fixe(0.60889),
		fixe(-0.08077796),
		fixe(0.04705679),
		fixe(-0.6254025),
		fixe(0.3299572),
		fixe(0.7055393),
		fixe(0),
		fixe(0.8386706),
		fixe(0.544639),
		fixe(0),
		fixe(0.3700896),
		fixe(0.7037805),
		fixe(-0.06850573),
		fixe(0.6025228),
		fixe(-0.6195487),
		fixe(0.03473627),
		fixe(0.7062531),
		fixe(0.3408217),
		fixe(0.8480481),
		fixe(0),
		fixe(0),
		fixe(0.5299193),
		fixe(0.7037805),
		fixe(0.3700896),
		fixe(0.6025228),
		fixe(-0.06850573),
		fixe(0.03473627),
		fixe(-0.6195487),
		fixe(0.3408217),
		fixe(0.7062531),
		fixe(0),
		fixe(0.8480481),
		fixe(0.5299193),
		fixe(0),
		fixe(0.4503429),
		fixe(0.7064655),
		fixe(0.03010827),
		fixe(0.5451525),
		fixe(-0.5660861),
		fixe(-0.06389321),
		fixe(0.7042142),
		fixe(0.4237294),
		fixe(0.9135455),
		fixe(0),
		fixe(0),
		fixe(0.4067366),
		fixe(0.7064655),
		fixe(0.4503429),
		fixe(0.5451525),
		fixe(0.03010827),
		fixe(-0.06389321),
		fixe(-0.5660861),
		fixe(0.4237294),
		fixe(0.7042142),
		fixe(0),
		fixe(0.9135455),
		fixe(0.4067366),
		fixe(0),
		fixe(-0),
		fixe(1),
		lettres(0.0, 0.000120772947, 2, "##########&wW>~o~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~"),
		lettres(0.0, 0.000120772947, 2, "##########################(SZ`~~~~~~~~~~~~~~~~~~~~~~"),
		lettres(-16.1, 6.63469337e-08, 3, "###&^;*<R-wk1V&55>8pU<Nn@.*CiAGGYK&qNb-R@DU{]YYu^90atHeR`i1xlm3pKKt*dwe{{D7~~~"),
		lettres(1.4500041176470588, 9.28857072e-08, 3, "~~~{CfweNt*6pJ{llci1KeR3asw^8`YYGU{0R?tNa]K&DGG,Chq@-X<NA8p)54n1UU-w=*<&&]j###"),
		lettres(132.5, 5.3077547e-08, 3, "###&^;*<R-wk1V&55>8pU<Nn@.*CiAGGYK&qNb-R@DU{]YYu^90atHeR`i1xlm3pKKt*dwe{{D7~~~"),
		lettres(-14.449994117647059, 1.32693867e-07, 3, "~~~{CfweNt*6pJ{llci1KeR3asw^8`YYGU{0R?tNa]K&DGG,Chq@-X<NA8p)54n1UU-w=*<&&]j###"),
		fixe(0.38),
		lettres(132.39999999999998, 2.65387735e-08, 3, "###&^;*<R-wk1V&55>8pU<Nn@.*CiAGGYK&qNb-R@DU{]YYu^90atHeR`i1xlm3pKKt*dwe{{D7~~~"),
		fixe(32),
		lettres(0.021202016399237203, 1.94124861e-08, 3, "xUjm;%V]<7W3###'48G]Npf(~~~x*vioOU6??#N/L90HVHB8l|v~<h|,5s`-b|?H(B3xR2KaHI}mPg"),
		lettres(-15.15487916037097, 2.11038468e-06, 3, "~~~{ChweQt*<pK&llli1UeR?at*^8pYYYU{CR@-NatK&^GGGCi1@-w<Nb8pK5551U{-we*<O&^9###"),
		lettres(0.3820969459668178, 4.74178722e-08, 3, "updj75ZeYK&~<%w/K`&iR###$Y,+CX6P#Dc;T=YdL>qGDzZJ~~~~(%wtLm6%_<^Nf|?G,2(~(??#<^"),
		lettres(-95.71389454605611, 0.00137733538, 2, "4Z*)$(#='o12>3MC]vk~v}}W~~{*r=e_U`F(7c,:%)##&=.U:oIa"),
	} },
	{ a = 23.7, z = 26.4, n = 41, c = {
		lettres(-16.384999999999998, 1.616392e-06, 3, "~~~z<duVHpq.l.ogH=bVi]RuWEDR6~M0ZH;$C`%?JL;b#88+4bZ1/`-e7*U;'ji%Ra#w}#,`###################################################"),
		fixe(133.2),
		lettres(-16.235000000000003, 1.616392e-06, 3, "~~~z<cuV>ppCl+Ng=qbH9]ITWDYR?bMBtHV`D'`?qM;zf8<)4f=1<w-~v*|y(B=&6g$ah#f2#9d#(t#$*##.#######################################"),
		fixe(124),
		fixe(124),
		fixe(124),
		fixe(0.3595178),
		fixe(0.7024777),
		fixe(-0.08077796),
		fixe(0.60889),
		fixe(-0.6254025),
		fixe(0.04705679),
		fixe(0.7055393),
		fixe(0.3299572),
		fixe(0.8386706),
		fixe(0),
		fixe(0),
		fixe(0.544639),
		fixe(0.7024777),
		fixe(0.3595178),
		fixe(0.60889),
		fixe(-0.08077796),
		fixe(0.04705679),
		fixe(-0.6254025),
		fixe(0.3299572),
		fixe(0.7055393),
		fixe(0),
		fixe(0.8386706),
		fixe(0.544639),
		fixe(0),
		fixe(0.3700896),
		fixe(0.7037805),
		fixe(-0.06850573),
		fixe(0.6025228),
		fixe(-0.6195487),
		fixe(0.03473627),
		fixe(0.7062531),
		fixe(0.3408217),
		fixe(0.8480481),
		fixe(0),
		fixe(0),
		fixe(0.5299193),
		fixe(0.7037805),
		fixe(0.3700896),
		fixe(0.6025228),
		fixe(-0.06850573),
		fixe(0.03473627),
		fixe(-0.6195487),
		fixe(0.3408217),
		fixe(0.7062531),
		fixe(0),
		fixe(0.8480481),
		fixe(0.5299193),
		fixe(0),
		fixe(0.4503429),
		fixe(0.7064655),
		fixe(0.03010827),
		fixe(0.5451525),
		fixe(-0.5660861),
		fixe(-0.06389321),
		fixe(0.7042142),
		fixe(0.4237294),
		fixe(0.9135455),
		fixe(0),
		fixe(0),
		fixe(0.4067366),
		fixe(0.7064655),
		fixe(0.4503429),
		fixe(0.5451525),
		fixe(0.03010827),
		fixe(-0.06389321),
		fixe(-0.5660861),
		fixe(0.4237294),
		fixe(0.7042142),
		fixe(0),
		fixe(0.9135455),
		fixe(0.4067366),
		fixe(0),
		lettres(-0.92, 0.000111111111, 2, "~~~~~~~~~u}5y]tMn#fS^BTeK{CB;23f-?(5$c#*##########################################"),
		lettres(0.0, 0.000120772947, 2, "~~~~~~~~~~~~~~~~~~~~~~~~~~~]z}t%jW_GR@F-:Y0T(i$'##################################"),
		fixe(1),
		fixe(1),
		lettres(-11.75, 3.31754183e-07, 3, "###%<%'U()o*,,,.E.0_02x35557N79h9<%<>>>@W@BqCE.EGGGIaIKzLN7NPPPRjRU'TW@WYYY[s[_0^aIaccce|eh9hjRjlllo)nqBps[suuux2wzKy|e|~~~"),
		lettres(-0.9999999999999999, 1.9905251e-07, 3, "###%<%'U()o*,,,.E.0_12x35557N79h:<%<>>>@W@BqCE.EGGGIaIKzLN7NPPPRjRU'TW@WYYY[s[_0_aIaccce|eh9hjRjlllo)nqBps[suuux2wzKy|e|~~~"),
		lettres(133.64999999999998, 2.25592845e-07, 3, "###%<%'U')o*,,,.E.0_02x35557N79h:<%<>>>@W@BqCE.EGGGIaIKzLN7NPPPRjRU'TW@WYYY[s[_0^aIaccce|eh9gjRjlllo)nqBqs[suuux2wzKz|e|~~~"),
		lettres(-15.3, 3.9810502e-07, 3, "~~~|e|zKyx2wuuus[sqBqo)nllljRjh9he|ecccaIa_0^[s[YYYW@WU'URjRPPPN7NKzLIaIGGGE.EBqC@W@>>><%<9h97N75552x30_0.E.,,,)o*'U(%<%###"),
		lettres(0.42000000000000004, 3.9810502e-08, 3, "~~~|e|zKyx2wuuus[sqBpo)nllljRjh9ge|ecccaIa_0^[s[YYYW@WU'TRjRPPPN7NKzKIaIGGGE.EBqC@W@>>><%<9h:7N75552x30_1.E.,,,)o*'U(%<%###"),
		lettres(132.61999999999998, 1.72512175e-07, 3, "###%<%'U()o*,,,.E.0_02x35557N79h9<%<>>>@W@BqBE.EGGGIaIKzKN7NPPPRjRU'UW@WYYY[s[_0_aIaccce|eh9hjRjlllo)nqBqs[suuux2wzKz|e|~~~"),
		fixe(43),
		lettres(0.01909530531884573, 3.78360208e-08, 3, "OJ_XPcV8?O{@E^o5yF'F9###+iD=uVIA%HsbFB|DmSBktA#kAS^GXNUm6hhpvUL}3[~tk~~~~{m~{3~{1~{1~{1~{1~{1~{1~{1~{1~{1~{1~{1~{1~{1~{1~{1"),
		lettres(-16.372943676499997, 1.616392e-06, 3, "~~~z<duVHpq.l.ogH=bVi]RuWEDR6~M0ZH;$C`%?JL;b#88+4bZ1/`-e7*U;'ji%Ra#w}#,`###################################################"),
		lettres(0.38220757016209406, 4.72426771e-08, 3, "####?O(qp2}D@R0OuJ`A/n&^xJZ~?_~~~zHWoz_aujS@)H#4@2a<Cv<FQ?LlDAQIY.MtqP3]PN`PN`PN`PN`PN`PN`PN`PN`PN`PN`PN`PN`PN`PN`PN`PN`PN`"),
		lettres(-94.58018719079838, 0.00124400686, 2, "ClU$f.s9{r~~|;t$g3V:E+4`(?###T(w1T;SE'LVQ,RDPfM2KMKMKMKMKMKMKMKMKMKMKMKMKMKMKMKMKM"),
	} },
}
-- Une courbe douce qui passe par toutes les mesures.
local function lire(p: Plan, t: number): { number }
	local n = p.n
	local f = math.clamp((t - p.a) / (p.z - p.a), 0, 1) * (n - 1)
	local i = math.min(math.floor(f), n - 2)
	local u = f - i
	local u2, u3 = u * u, u * u * u
	local h1, h2, h3, h4 = 2 * u3 - 3 * u2 + 1, u3 - 2 * u2 + u, 3 * u2 - 2 * u3, u3 - u2
	local ka, kb = if i == 0 then 1 else 0.5, if i == n - 2 then 1 else 0.5
	local r = table.create(#p.c, 0)
	for j, c in p.c do
		local v = c.v
		if #v == 0 then r[j] = c.lo
		else
			local a, b, d, e = v[math.max(i, 1)], v[i + 1], v[i + 2], v[math.min(i + 3, n)]
			r[j] = b * h1 + (d - a) * ka * h2 + d * h3 + (e - b) * kb * h4
		end
	end
	return r
end
-- colonnes : 1 px, 2 pz, 3 ax, 4-6 angles de l'anneau, 7-78 bras (6 x haut, avant, pince x 4), 79 plateforme, 80 portes, 81-82 machoires, 83-85 camera, 86-88 regard, 89 champ, 90 hauteur du bassin, 91-92 sa place, 93 cap des hanches
local BRAS = { { 1, 3, 32 }, { -1, 3, 32 }, { 1, 2, 30 }, { -1, 2, 30 }, { 1, 1, 14 }, { -1, 1, 14 } } :: { { number } } -- cote, segment, place sur le segment (degres)
-- ===== les objets
local objets: { Objet } = {}
local function objet(cle: string, nom: string, lum: boolean?, os: string?): Objet
	local o: Objet = { cle = cle, nom = nom, lum = lum == true, obj = nil, req = 0, t = 0, essais = 0, niv = 0, vu = true, os = os, colle = false, libre = false }
	objets[#objets + 1] = o
	return o
end
local PORTES: { Objet } = { objet("porte", "tower_mac_porte"), objet("porte", "tower_mac_porte") }
local SEGMENTS, LUEURS = {} :: { Objet }, {} :: { Objet }
for k = 1, 3 do
	for _ = 1, 2 do
		SEGMENTS[#SEGMENTS + 1] = objet("anneau", "tower_mac_segment" .. k)
		LUEURS[#LUEURS + 1] = objet("anneau", "tower_mac_lum_anneau", true)
	end
end
local MEMBRES = {} :: { { Objet } }
for b = 1, 6 do MEMBRES[b] = { objet("bras", "tower_mac_bras1"), objet("bras", "tower_mac_bras2"), objet("bras", "tower_mac_pince") } end
local PLATEAU, PLATEAU_L = objet("plateau", "tower_mac_plateau"), objet("plateau", "tower_mac_lum_plateau", true)
local EMPREINTES = { objet("plateau", "tower_mac_empreinte"), objet("plateau", "tower_mac_empreinte") }
local MACHOIRES = {} :: { Objet }
for i = 1, 4 do MACHOIRES[i] = objet("plateau", "tower_mac_machoire") end
local PORTEUR = objet("porteur", "tower_mac_empreinte") -- Jason est accroche a lui, quatre metres sous le sol : rien ne pousse Jason, rien ne le retient
local COEUR, COEUR_L = objet("corps", "tower_mac_coeur", false, "SKEL_Spine4"), objet("corps", "tower_mac_lum_coeur", true, "SKEL_Spine4")
local COEUR_D: V, COEUR_R: M = { 0.032862, 1e-06, -0.216735 }, { -2e-06, 0.986193, 0.165602, 1, 2e-06, 0, 0, 0.165602, -0.986193 }
local YEUX, TORSE = objet("corps", "tower_mac_lum_yeux", true, "SKEL_Head"), objet("corps", "tower_mac_lum_torse", true, "SKEL_Spine4")
local T_YEUX, T_TORSE = 7.3, 12.8
local function plaque(nom: string, os: string, to: number, tf: number, bras: number, d: V, r: M): Plaque
	return { nom = nom, os = os, to = to, tf = tf, bras = bras, d = d, r = r, o = objet("corps", "tower_arm_" .. nom, false, os) }
end
local PLAQUES: { Plaque } = { -- quand elle quitte le corps, quand elle disparait, quel bras l'emporte, sa place dans la pince
	plaque("casque_av", "SKEL_Head", 7.3, 9.6, 2, { -0.06003, 0.018804, 0.408927 }, { 0.015789, -0.613884, -0.789239, 0.3371, -0.739856, 0.582217, -0.941336, -0.275245, 0.195259 }),
	plaque("col_av", "SKEL_Neck0", 7.3, 9.6, 2, { -0.102253, 0.009865, 0.53445 }, { 0.431141, -0.645831, -0.630095, -0.054054, -0.715566, 0.69645, -0.900664, -0.266208, -0.34342 }),
	plaque("casque_dos", "SKEL_Head", 7.55, 9.6, 1, { -0.023812, 0.003583, 0.407954 }, { -0.006961, 0.937322, 0.348394, 0.681113, 0.259532, -0.684637, -0.732145, 0.23253, -0.640229 }),
	plaque("col_dos", "SKEL_Neck0", 7.55, 9.6, 1, { -0.003939, -0.115271, 0.463611 }, { -0.204557, 0.932081, 0.298968, 0.942733, 0.2698, -0.196116, -0.263458, 0.24173, -0.933893 }),
	plaque("g_epaule", "SKEL_L_Clavicle", 8.12, 9.6, 4, { 0.038229, 0.093866, 0.439482 }, { -0.153099, -0.055771, -0.986636, -0.523129, -0.842465, 0.128797, -0.838389, 0.535856, 0.099805 }),
	plaque("d_epaule", "SKEL_R_Clavicle", 8.52, 9.6, 3, { -0.032119, 0.092024, 0.441767 }, { 0.112204, -0.058877, 0.991939, -0.521068, 0.846503, 0.109186, -0.846108, -0.529119, 0.064302 }),
	plaque("torse_dos", "SKEL_Spine4", 11.2, 12.4, 1, { -0.011476, 0.058574, 0.337075 }, { 0.013679, 0.992414, 0.122177, 0.974191, 0.014306, -0.225272, -0.225311, 0.122106, -0.966605 }),
	plaque("torse_av", "SKEL_Spine4", 12.8, 14.7, 2, { -0.093258, 0.0648, 0.443258 }, { -0.02635, -0.480559, -0.876566, 0.522005, -0.754437, 0.397913, -0.852535, -0.447087, 0.270734 }),
	plaque("ventre_av", "SKEL_Spine1", 13.55, 14.7, 5, { 0.045699, 0.03639, 0.391746 }, { 0.058809, -0.889217, 0.453691, 0.974468, -0.047515, -0.219442, 0.216688, 0.455012, 0.863719 }),
	plaque("ventre_dos", "SKEL_Spine1", 13.85, 14.7, 6, { 0.053098, 0.057294, 0.384561 }, { -0.086069, 0.748762, -0.657227, 0.989621, -0.011944, -0.143207, -0.115077, -0.662731, -0.739963 }),
	plaque("d_bras", "SKEL_R_UpperArm", 15.3, 18, 1, { 0.002552, 0.179397, 0.337414 }, { 0.008052, 0.452473, 0.891742, -0.946553, 0.291008, -0.139112, -0.322448, -0.842961, 0.430633 }),
	plaque("g_bras", "SKEL_L_UpperArm", 15.5, 18, 2, { -0.00676, 0.177379, 0.340646 }, { 0.058243, 0.463244, -0.884315, -0.94038, -0.271887, -0.204362, -0.335103, 0.843495, 0.419789 }),
	plaque("d_avantbras", "SKEL_R_Forearm", 16.1, 17.45, 3, { 0.087514, 0.080009, 0.443938 }, { -0.465295, 0.515566, 0.719508, -0.493103, 0.52407, -0.694406, -0.735085, -0.677895, 0.010381 }),
	plaque("d_bouts", "SKEL_R_Finger22", 16.1, 17.45, 3, { -0.114561, -0.068357, 0.145505 }, { -0.407477, 0.760852, 0.505042, -0.912891, -0.324635, -0.24747, -0.024333, -0.561887, 0.826856 }),
	plaque("d_doigts", "SKEL_R_Finger21", 16.1, 17.45, 3, { -0.085287, -0.04796, 0.178516 }, { -0.602248, 0.796741, 0.050017, -0.419632, -0.262651, -0.868864, -0.679122, -0.54426, 0.492519 }),
	plaque("d_main", "SKEL_R_Hand", 16.1, 17.45, 3, { -0.032235, -0.046897, 0.254755 }, { -0.384987, -0.037997, 0.92214, -0.52892, 0.827879, -0.186707, -0.756326, -0.559618, -0.33882 }),
	plaque("d_pouce", "SKEL_R_Finger01", 16.1, 17.45, 3, { -0.110793, -0.05968, 0.245841 }, { -0.864567, 0.192624, 0.464133, -0.112199, 0.826306, -0.551932, -0.489831, -0.529258, -0.692785 }),
	plaque("g_avantbras", "SKEL_L_Forearm", 16.45, 17.75, 4, { -0.087624, 0.079971, 0.442767 }, { 0.465295, 0.514741, -0.720099, -0.493103, -0.524866, -0.693805, -0.735085, 0.677907, 0.009603 }),
	plaque("g_bouts", "SKEL_L_Finger22", 16.45, 17.75, 4, { 0.114453, -0.068396, 0.144336 }, { 0.407447, 0.760847, -0.505074, -0.912905, 0.3246, -0.247467, -0.024338, 0.561914, 0.826838 }),
	plaque("g_doigts", "SKEL_L_Finger21", 16.45, 17.75, 4, { 0.085178, -0.047998, 0.177347 }, { 0.602252, 0.796735, -0.050061, -0.41964, 0.262614, -0.868871, -0.679113, 0.544287, 0.492502 }),
	plaque("g_main", "SKEL_L_Hand", 16.45, 17.75, 4, { 0.032125, -0.046935, 0.253585 }, { 0.384986, -0.038041, -0.922138, -0.528916, -0.827891, -0.186666, -0.756329, 0.559598, -0.338846 }),
	plaque("g_pouce", "SKEL_L_Finger01", 16.45, 17.75, 4, { 0.110682, -0.059721, 0.244672 }, { 0.864577, 0.192578, -0.464134, -0.112222, -0.826324, -0.551902, -0.489809, 0.529248, -0.692809 }),
	plaque("bassin_av", "SKEL_Pelvis", 16.9, 18, 5, { 0.068542, 0.131555, 0.402115 }, { -0.027294, 0.777144, 0.62873, -0.998069, 0.013926, -0.060541, -0.055805, -0.629168, 0.775263 }),
	plaque("bassin_dos", "SKEL_Pelvis", 17.1, 18, 6, { 0.029892, 0.076367, 0.40165 }, { 0.01456, -0.723436, -0.690238, -0.999798, -0.020115, -7e-06, -0.013879, 0.690098, -0.723583 }),
	plaque("d_cuisse", "SKEL_R_Thigh", 18.22, 19.7, 3, { 0.01295, 0.235587, 0.312437 }, { -0.120749, -0.026927, 0.992318, -0.991825, -0.038273, -0.121728, 0.041256, -0.998904, -0.022085 }),
	plaque("g_cuisse", "SKEL_L_Thigh", 18.52, 19.7, 4, { -0.069244, 0.212821, 0.340189 }, { 0.413485, 0.014237, -0.910399, -0.906394, -0.088539, -0.413051, -0.086486, 0.995971, -0.023705 }),
	plaque("d_mollet", "SKEL_R_Calf", 18.88, 19.7, 5, { -0.100835, 0.194507, 0.252545 }, { 0.422322, -0.030266, 0.905941, -0.873731, -0.279679, 0.397963, 0.241328, -0.959616, -0.144559 }),
	plaque("g_mollet", "SKEL_L_Calf", 19.18, 19.7, 6, { 0.122442, 0.183469, 0.254382 }, { -0.543938, 0.002791, -0.839121, -0.799785, 0.300873, 0.519441, 0.253918, 0.95366, -0.161424 }),
	plaque("g_botte", "SKEL_L_Foot", 22.52, 99, 0, { -14.02, 0.305, 132.3028 }, { -0.904921, -0.098966, 0.413913, -0.089945, 0.995091, 0.041281, -0.415967, 0.000127, -0.90938 }),
	plaque("d_botte", "SKEL_R_Foot", 23.14, 99, 0, { -14.6, 0.495, 132.3028 }, { -0.904921, 0.098964, 0.413913, 0.089945, 0.995091, -0.041277, -0.415966, -0.000123, -0.90938 }),
}
-- Il descend les marches dans la vraie armure, a sa vraie taille (plus grande que Jason, qui est cache) ; au gros plan sur le casque, les plaques ajustees sur Jason prennent la suite.
local GRANDE: Plan = { a = 0, z = 6, n = 181, c = {
	lettres(-0.7321699790315388, 7.0840193e-06, 3, "~~~~A/}^<|y8|7p{Rwzp=z2jyT5xzExGewrtw@zvkyv9rudeu2St]?t+)sTns#UrM<qx#qEfppJp>,ohho6Dn`xn.8mVym$0lK}ktVk@&jhSj41i](i)DhR4g|_gJtfv}fG(eu8eGRdw]dKLc|ycR$c(ZbZbb24af(a=9`qd`ID_~4_V-_/(^c{^;x]q)]IF[~q[WM[16Zg*Z@)Yv3YOHY)jX`:X9lWp9WIZW#sVYDV4.Uk)UE/T|:TVCT1DSh7SAqRx4RQ3R*jQ_wQ7TPk[PB/Ou2OJhN|yNQgN'5MWCM,5L[kL0-K`8K35Jc-J5}IepI8bHhSH;9GjmG=6FlLF>REmIE?-DmYD>qClwC=oBkXB<5Ai_A9z@g,@7-?c~?3a>`->/A=ZD=*8<T|<$X;O-:zV:Hz9t;9BU8mn8<(7g>75X6`w6/@5Yp5)E4Sx4#O3N*2yc2HB1t%1Bg0nL0=3/hv/7Z.c=.1z-]V-,1,Ve,&;+Pm*|A*Jt)vL)E'(pa(?@'k#'9d&eI&4/%_p%.S$Y4$(o#SJ###"),
	lettres(0.3736180201981175, 6.37071719e-06, 2, ".E)w&T$E#L#n%L(?,?1B79=sE$LNT'[Qc_j;p2u5y5|)}d~*}2{#w^s4migQ`]X?PhI2Aj:l4H.m*1&V$2###.$R'1*z/l5U<(C/JVR0Y`avh`ngs}x6{A}9}u}:{Bx6syn`hSaeYIQrJ9Bm;h5</U*h'#$J#*#%$8&c*B/(4d;/B1IWQ3Xha*gzn3sYx%{C}O~C}z|;yDu@p;jAcc[UT,LUE.>$7J1V,V(X%g$-#g$`&o*4._4*:AA7HUP-Wd`+g*mNs*wg{A}g~v~l}Gzjv}r0lFeu^oVGNoG?@*9A3:.%)l&b$k$0$k&b)m.&3;9C@-GBNrVK^seylKr5w'zp}N~s~~}p{Jwqs3mXg4`6Wn"),
	lettres(133.9152483058998, 0.000101743012, 2, "~~~p~a~Q~B~3~#}l}U}>}'|q|d|`|d|q}-}L}m~+~;~@~;~/}x}d}P}D}>}=}A}H}Q}W}Q}-|0zMx.uLrupmo=n:mMlkl-kPj}jXj@j+ifi%gke~cnaX_W]t[PZCYKXkXDX0X%WqWHVPU#S#PlNcLuKGJ1I,H9GYG3FyFiFPEvDjC'@r>U<J:]917x6y635a5E575+4o473(18.u,D*$($&E%'$$#?###)#J$#$`%=%l&/&@&E&C&<&1&%%r%c%S%H%B%B%J%]%w&7&N&]&a&_&Y&S&K&?&/%v%a%N%B%>%A%N%f&&&B&U&_&^&W&O&F&:&+%u%`%J%9%.%,%4%F%c&(&D&W&_&^&W&P&G&<&-"),
	lettres(0.662860080779762, 4.48553385e-06, 2, "~~~~~}~|~{~z~x~v~s~p~m~j~f~b~^~X~S~O~I~D~?~9~4~.~(}~}y}s}m}g}a}[}U}P}J}E}@}<}7}3}/}+}'}$|}|z|x|v|t|s|r|q|q|q|q|r|s|u|v|y|{{;vToCf>Z|O{Du:F1,)`$h###(#-#3#8#>#C#I#N#T#Y#`#e#j#o#t#y#~$&$*$.$2$5$8$;$>$@$B$D$E$G%W(r-w4I<%DGM6V/_rh)oLudzT}^~e~a~[~W~R~M~H~C~=~8~2~,~'}}}w}q}k}e}`}Y}T}N}I}D}?}:}6}1}-}*}&}#|||z|w|u|t|s|r|q|q|q|r|r|t|u|w|y||}#}&})}-}1}5}:}>}C}H}M}S}X}_}e"),
	lettres(-0.03498456295472728, 8.45033009e-06, 2, "PPQrS7TXUzW>X_Y~[@]^^z`9aSbmd(e>fRgehuj(k4l?mGnMoQpRqPrLsFt<u0u|vjwTx;x|y]z:zp{F{v|E|n}6}W}u~2~H~Z~i~t~{~~~}~y~q~f~U~B~+}m}J|y|C{bzzz2yCxRwcvtv+uCt[sqs(r7qDpOoWn]m`lak_j[iUhMgDf8e+cybhaV`C_/]v[_ZGY/WrVXU>T$RfQJP/NoMQL3JpIOH.FjEHD(BeAG@->p=Y<C;09z8j7[6O5E4>38251507/<.D-N,[+l+#*9)S(p(4'W'#&L%{%O%)$b$A$%#i#S#B#5#+#%###%#*#3#@#P#e#}$<$[%#%I%t&E&w'O(+(g)I*/*t+`,O-A"),
	lettres(0.7132499860569708, 4.22454812e-06, 2, "%@%@%@%?%=%<%:%7%4%1%.%*%&$~$y$t$o$j$d$_$X$R$L$F$?$9$3$,$&#|#v#p#i#d#^#W#R#M#H#C#?#;#7#3#0#-#+#(#'#%#$#######$#$#&#'#)#+#.$z)w1F:cE5P:[9fVoZvl{V}@}G}M}S}Z}b}h}o}u}|~'~-~3~:~@~F~K~Q~V~[~a~e~i~m~q~t~w~y~{~}~~}vzmv#olhM`?V^MjE#<`5*.Y)S&7%%$|$x$s$n$h$c$]$V$P$J$D$>$7$1$+$$#z#t#n#h#b#[#V#P#K#F#B#>#9#6#2#/#,#*#(#&#%#$#######$#%#&#(#*#,#/#2#5#9#=#A#F#K#P#U#Z#a#g#m#s#y"),
	lettres(-0.03568938156621652, 8.62105262e-06, 2, "PPO/MjLHK'IcHBG#EaDCC'Ah@M?4=y<c;N:<9,7y6m5b4Y3S2O1N0P/T.Z-e,q,%+7*L)f)%(D'g'1&Z&+%[%3$k$I$,#o#X#F#8#-#&###$#(#0#;#K#_#v$4$N$f$|%5%L%g&*&M&y'N(.(r)a*R+G,?-;.9/:0=1C2L3X4f5v7,8@9W:p<-=I>g@)AIBkD2EUFzHCIiK4LZN&OMPuR?SeU-VNWoY2ZO[k^)_B`[atc1dGe^fqh'i7jEkQl[mcniolplqjres]tRuEv5v~whxMy1ymzIz~{T|&|Q|x}?}`}|~8~M~_~l~v~|~~~|~w~n~a~P~<~$}e}E|~|W|-{[{*zQyvy:xWwrw-vAuQt`"),
	lettres(-0.7209998053650181, 7.08401128e-06, 3, "~~~~A0}^=|y9|7r{Ryzp?z2lyT6xzFxGfwrtw@zvkyv9rudeu2Tt]@t+*sTos#VrM>qx%qEgppKp>-ohho6Cn`vn.6mVvm$,lKyktRk?~jhNj4-i]%i)AhR2g|_gJtfv}fG)eu9eGTdw_dKNc|zcR%c([bZcb25af)a=:`qe`IF_~6_V._/)^c|^<$]qG]J)]#}[Y,[3EZikZC=YypYSJY.&Xd[X>1Wt[WM~W(;V^jV8TUoPUIWU$cTZlT5mSl_SF;R|ZRUYR/4Qd@Q;{Pp&PFUOyXOO3O%DNV2N+^M[kM0]La6L4TKd_K7VJg?J9xIiMI;yHkEH=`GlkG>iFmYF??EmtE?BDmaD>rClwC=oBkXB<3Ai]A9w@g(@7)?cz?3]>`)>/>=ZA=*6<Tz<$X;O-:zV:Hz9t<9BV8mo8<)7g?75X6`w6/A5Yp5)E4Sx4#P3N+2yd2HC1t&1Bg0nL0=3/ht/7X.c:.1v-]Q-,,,V_,&5+Pg*|<*Jo)vH)E$(p^(??'j~'9d&eI&40%_q%.S$Y5$(o#SJ###"),
	lettres(0.37400282229327186, 6.27951929e-06, 2, ".i*,&U$3#*#<$h'O+E0A65<mC}KQS3Zjc)iso}u7yL|T~H~~~<|>y+tioIi8bEZ&RIJiC:</5X/m*z'2$U#5#/$C&p*Q/:4{;JBQI}Q^Y;a^hUnnt9xc|$~/~}~S|lyoudpVjScl[SS{L=Dg=R6p0u+p'p$}#D#'$$&9)b.83h:+A(HMP,Wh`5g7m]s8wu{K}n~w~e}9zQv[q`kle4^$UOMnF7>x8.2$,j(T%L#X###e%c(v-82W8i?[F{NWV8^gerlHr4w'zo}K~l~r}^{1wOrgm&fV_OW$OCGf@C9K33-h)>%}#r#$#M%5(2,=1J7M>5EMM&Td]:dNk1q,v1z1}$~]~z}}{hx?sin9gv`yXS"),
	lettres(133.82968213938543, 0.000101726463, 2, "~~~p~a~Q~B~3~#}l}U}>}'|q|d|`|d|q}-}L}m~+~;~@~;~/}x}d}P}D}>}=}A}H}Q}W}Q}-|0zMx.uLrupmo=n9mMljl-kPj|jXj@j*ifi%gke}cnaX_W]t[OZCYKXkXEX1X'WsWKVSU&S&PoNfLxKKJ4I0H<G]G6F|FmFSEyDnC*@u>X<M:`947{6|665d5H5:5.4r4:3+1;.w,G*'(&&G%($$#@###(#J#~$_%<%k&.&>&D&B&;&0&$%q%b%R%G%A%A%I%[%u&6&M&[&`&^&X&Q&I&>&-%u%`%M%A%<%@%M%d&%&@&T&]&]&V&N&D&8&*%s%_%I%8%-%+%2%E%b&&&C&U&]&[&V&O&F&:&,"),
	lettres(0.45131481899691583, 1.83735539e-06, 2, "~;~L~^~l~w~}~~~z~q~e~X~K~A~;~9~<~D~O~]~k~v~}~~~x~j~T~9}v}S}2|p|W|F|>|@|K|_|y}<}]}}~>~W~j~w~}~~~{~v~p~k~h~h~j~o~u~z~~~}~x~m|swnp:fm[.OoDV9|0c)D$X###9#V#w$<$[$x%2%A%I%J%E%<%0%$$u$m$i$j$o$x%'%3%>%F%J%J%D%:%+$w%r(t-`3x;BCZLHUH_;gao;uezc}r~w~i~S~9}w}Y}=}&|r|j|j|s}'}>}X}u~5~M~c~r~{~~~}~x~r~k~f~d~d~g~m~s~z~~~}~x~l~X~?}|}Y}5|o|P|8|({~|&|4|K|i}/}S}x~;~V~k~x~~~}~x~p~g~_"),
	lettres(-0.021632295752493674, 5.08731981e-06, 2, "iafTbr^gYAThP1KcGPCd@J=l;s:f:I:{<C>WAUE8ISN?SMXr_Bdii~nts?w1z?|d~<~~~o}n{|yCv(r3mpi0d:_>YKTmPTLhIWG*ECDKDDE/FfI+L2OrT)X`^QcMhDm'qEu6xM{&|r}u~-}T|2z%w.sUoFjheh`TZ9U$O}K<G&CC@A>'<U;s<$<|>cA.D3GjKjP(TPXy^:b?e|i/kcmXnfo(nWm9k+h1dP`6ZGU4OfJ1D]?>:?5k1o.U,&*B)P)S*I,..Y1h5O9b>7B{GhLLPxU&X_[`^~`Ua=a4`9^NZyWbSnOKJaE^@P;F6L1o-_*&'+$v#R###C$W&])M-$115l:m@'EDJ]OcTIXa]C`CbY"),
	lettres(0.8835547709730698, 1.03894205e-06, 2, "*^+:+s,G,m-%-(,v,X,1+b+8*r*]*V*a*{+E+r,B,i-$-(,p,A+W*W)I(3&{%q$z$A$&$,$R%8&4'?(Q)b*h+_,B,l-%-(,z,i,T,D,:,9,A,Q,f,x-'-',q,J-F0}6`=uF4O(X&a^iGontDvPwCxKyazy|0}6~(~_~z~~~l~K}}}Q}*|k|^|`|s}6}^~+~R~o~~~|~h~B}m}2{Qx(s2m2fD_)VSN~Gb@n:Z5:1#.+,m,<+P*T)M(E'D&R%w%Z%[%z&U'E(C)F*G+?,(,Z,y-)-$,q,Z,E,4,+,,,7,J,a,v-'-',p,G+c*i)^(E')%m$b#m#7###1#a$Q%Y&q(3)N*^+],D,p-'-&,q,U,6+v"),
	lettres(-0.03954650040624679, 9.72973937e-06, 2, "8x<&?bCiH/LaQ7U_Ym^WandJfBgNgkg9erc``d](WmS(MzHZC2=l8Z3i/E+V(J&($P#l#z${&l)E,^0O4m9L>>C5H%L[PqTZWiZ8[y]q]w]1ZWX8U4QRMCHmC~?):15I0|,{)P&c$]#F###P$t'+*+-k2*6s<%AHFsL<QNVAZe_Rb^d~fTg9g,f-dAan^`Y{UoQGLnH7Ci?W;l8U5y4(2|2f3A4l7*:.=sB6G&L8Q`W3]_bygtlEp>sTv&wexUxRw^uzsPpElahQd$_?YVTvPMLGHmEnCRA|A8AAB;D%FTIiMYQyVa[_ahfnkep>tKx%zy}-~N~~~^}J{FxXu)p{lDgGb5[xVdQbM#HkE/B2?y"),
	lettres(-0.7301286031513429, 7.08399194e-06, 3, "~~~~A2}^A|y@|7{{S(zpKz2xyTBxzPxGnwrzw@~vkzv9qudcu2Qt]=t+)sTos#YrMCqx-qEqppVp>9ohto6Nna#n.=mV{m$.lKxktPk?{jhKj4+i]$i)BhR6g|egJ|fw,fG4euEeG`dwidKVc}$cR(c(]bZbb22af&a=7`qc`IE_~8_V2_/0^d)^</]qR]J4]$,[Y5[3MZipZC?YypYSHY.#XdWX>.WtZWM~W(>V^oV8[UoYUIcU$nTZwT5wSlgSFAR|^RUZR/3Qd>Q;wPp#PFROyWOO4O%GNV9N+fM[uM0hLaAL4`KdhK7^JgDJ9{IiMI;wHkBH=[GlhG>gFmYF?@EmyE?IDmjD>}Cm&C=zBkcB<<AicA9{@g)@7(?cw?3Y>`%>/:=Z?=*6<T}<$^;O5:za:I)9tG9Bb8mx8<07gD75[6`w6/?5Ym5)A4St4#M3N)2ye2HG1t,1Bo0nV0==/i#/7c.cB.1|-]U-,-,V^,&2+Pc*|8*Jk)vE)E#(p`(?C'k)'9m&eS&4:%_{%.^$Y<$(t#SL###"),
	lettres(0.37552325189354335, 5.91226663e-06, 2, "1$+z'w%&#F#&#}&4)Y..3[9y@vH>OyWX`&g)mPs.wl{E}j~v~g}=zXveqkkyeB^3U_M~FG?*8;20,t(]%Q#[###b%^(o-/2L8[?MFlNGV)^Wedl;r)vzzi}F~k~s}a{7wWrqm2fd_^W3ORGu@Q9X3>-r)F&&#u#%#K%1(+,41?7@>'E>LsTT]+d@k$p}v'z*|{~Z~{~${mxGssnEh(a+XcQ(IHA{:x4P.s*5&[$7#+#:$d'H+<066(<_CnKBS#ZYbwifoqu-yD|O~E~~~?|Cy2troTiEbSZ5RYJxCI<=5f/x+''8$Z#6#.$@&j*I/04o;=BCInQNY,aOhHnct/xZ{{~,~|~U|pyvumpbjacz[c"),
	lettres(133.57240912911692, 0.000101726419, 2, "~~~p~a~Q~B~3}~}l}U}>}'|p|d|`|d|q}-}L}m~+~;~@~;~/}x}d}P}D}=}=}A}H}Q}W}Q}-|0zMx.uLrupmo=n9mMljl-kPj|jXj@j*ifi%gke}cnaX_W]t[OZCYKXkXEX1X'WsWJVSU&S&PoNfLxKKJ4I/H<G]G6F|FmFSEyDnC*@u>X<M:`947{6|665d5H5:5.4r4:3+1:.w,G*'(&&F%($$#@###(#J#~$_%<%k&.&>&D&B&:&0&#%q%b%R%G%A%A%I%[%u&6&M&[&`&]&W&Q&I&=&-%u%`%M%A%<%@%M%d&%&@&T&]&]&V&N&D&8&)%s%^%I%8%-%+%2%E%b&&&C&U&]&[&V&O&F&:&,"),
	lettres(0.7187283507065199, 1.26874411e-08, 2, "VqfIr]{+~q}Ow0lT^uNe?h2a(|#f#U(L1t>jM`]skbvS}5~x{QsBgCWuHY:4.>&;#$$v+d6aDVSlc_pLyh~Q~2xknzalQlB_5)*X$F#3'+/b;}JYYti-t`|9~~|Yu@j#ZwK^<w0G'R#:$-)}45A[Pe`kn.x8}z~_z9q7d]TrEZ7W,D%9##%v-]9=GVVrfJr^{,~q}Nw/lS^tNd?f2_(z#d#S(J1r>hM^]rkavS}5~x{RsCgDWwHZ:5.@&=#&$x+f6cDWSmc`pLyi~Q~2xjnzakQkB]5'*V$D#1')/`;{JXYsi,t`|9~~|YuAj$ZxK_<y0I'T#<$/*#47A^Pf`ln/x8}{~_z8q7d[TqEX7V,B%7"),
	lettres(-0.01228065120442214, 2.96637623e-06, 2, "o8i%b0YkR2JPC#;u5D/Z*l''$O#2#0$I&y*_/J51;_BhJ9QvYSavhmo&tJxp|.~4~~~P|eyeuVpFjAcV[=SdL%DN=<6[0c+a'd$v#A#'$(&B)n.F3y:>A>HePDX$`LgMmqsJx'{V}t~y~c}3zHvNqPkZd|]jU8MVE|>a7u1m,Y(H%D#T###i%k)%-G2i8|?rG6NoVP^~f-l]rFw5zz}R~o~q}X{(wCrWlqfB_9ViO+GM@,952{-V)1%s#m###Q%<(=,K1[7a>JEdM>T|]RdfkFq?v@z=},~`~z}y{`x3sZn(gc`dX<P]H}AT:S40.V){&K$.#)#>$o'X+R0Q6G=&D7KiSK[&c@j,p4uGyX|^~L"),
	lettres(0.6949468403604284, 2.84188002e-08, 2, "@TOV_cm7w[}d~lzjr*edV(Fj8Y--%^##%Q,t8<FHUbeEqoz[~i}lwnmQ`'Ox@t3Z)Y#~#H'x1&=dLP[gjeuq|s~~{|t1hIY+Il;:/.&i#.$Z+(5gCKR]bWoXy5~A~GyFosbwS#Cm6'+<$e#-&].u:zIKXgh,sw{p~}|}v)k$]+Lq>%1=(*#K#u)G3?@SOU_bm6wZ}d~lzjr+eeV)Fk8Z-.%_#$%S,u8=FIUceFqoz[~i}kwmmQ`&Ow@s3Y)X#|#F'w1%=bLO[fjeuq|s~~{|t1hIY,Im;<//&k#/$[+)5hCLR^bWoYy6~A~GyEorbwR~Cl6&+;$d#+&[.s:yIJXfh,sw{p~}|}v)k%],Lr>&1>"),
	lettres(-0.01810303137059543, 4.37290945e-06, 2, "+*/{5i<ACNJ~R`Z;bZiKoZtwy6|E~@~~~D|MyBu+onibbrZTRyK;Ch<X5~01+8'E$c#:#,$8&]*7.v4T:|B$IMQ.Xia2h.nKsxxJ{p~&~{~Y|zz(v%pzj|d;]&TNLlE7=}7:1:,/((%/#J#%#v&()H-t3B9]@VG{OXW9_efkm8rvw[{:}c~t~j}Ezgvwr&l8e`^RV#NAFf?F8U2F-*(k%[#a###]%S(_,v238??/FLN(Uf^9eHl#qpviz[}>~g~u}i{Dwjs+mLg%_}WSOsH8@o9s3U.))V&1#{#&#G%''y+|1'7%=fD{LRT5[jd$jgpguryy|r~V~|~+{yxXt-n_hDaJY&QHIhB<;64i/+*E&g"),
	lettres(-0.7367274673478447, 7.08407658e-06, 3, "~~~~A1}^?|y<|7t{R{zp?z2kyT4xzCxGawrnw@tvksv9ludau2Pt]>t+*sTps#YrMAqx)qEjppMp>.ohho6An`sn.1mVqm$'lKsktMk?zjhLj4-i]&i)DhR6g|cgJxfw%fG,eu:eGSdw]dKKc|vcQ|c(VbZ_b21af'a=:`qf`IH_~9_V3_/.^d%^<(]qI]J*]#}[Y*[3CZihZC8YylYSGY.$XdZX>1Wt_WN&W(@V^oV8YUoUUI[U$fTZmT5mSl]SF9R|VRUUR/0Qd>Q;zPp&PFWOy[OO8O%INV9N+dM[pM0bLa9L4UKd^K7TJg<J9uIiJI;wHkDH=`GlmG>lFm_F?DEm{E?IDmgD>xCl|C=rBkYB<3AiZA9u@g&@7'?cy?3]>`+>/A=ZE=*<<U%<$`;O5:z^:I$9tA9BZ8mp8<)7g>75W6`v6/@5Yp5)G4S{4#T3N02yk2HK1t/1Bo0nT0=9/hy/7[.c<.1v-]Q-,+,V_,&5+Ph*|?*Jt)vN)E+(pg(?H'k,'9m&eQ&46%_v%.W$Y7$(p#SJ###"),
	lettres(0.3789468862308613, 5.08529464e-06, 2, "2s-O),%o#k###R%@(C,S1e7l>VEqMJU,]^dokNqFvFzB}/~b~y}v{Zx,sQmygV`VX0PPHqAJ:J4(.O)u&F$+#(#?$r'_+Z0Z6R=2DCKuSV[0cJj5p<uMy^|a~N~~~6|2xutQo.hub$Y_R&JEBt;k5;/S*f'#$L#1#1$L'#*f/S5;;kBtJER&Y_b$huo.tQxu|2~6~~~N|ay^uMp<j5cJ[0SVKuDC=26R0Z+Z'_$r#?#($+&F)u.O4(:JAJHqPPX0`VgVmysQx,{Z}v~y~b}/zBvFqFkNdo]^U,MJEq>V7l1e,S(C%@#R###k%o),-O2s9,?}GBN{V[_-f6lfrMw;z~}T~p~p}Tz~w;rMlff6_-"),
	lettres(133.31461264980067, 0.000101726697, 2, "~~~p~a~Q~B~3}~}l}U}>}'|p|d|`|d|q}-}L}m~+~;~@~;~/}x}d}P}D}=}=}A}H}Q}W}P}-|0zMx.uLrupmo=n9mMljl-kPj|jXj?j*iei$gke}cnaX_W]t[OZCYKXkXEX1X&WsWJVSU&S&PoNfLxKKJ4I0H<G]G6F|FmFSEyDmC*@u>X<M:`947{6|665d5H5:5.4r4:3+1:.w,G*'(&&F%($$#@###(#J#~$_%<%k&.&>&D&A&:&0&#%q%a%R%G%A%A%I%[%u&6&M&[&`&]&W&Q&I&=&-%u%`%M%A%<%@%M%d&%&@&T&]&]&V&N&D&8&)%s%^%I%8%-%+%2%E%b&&&C&U&]&[&V&O&F&:&+"),
	lettres(0.7559331684952679, 1.35147464e-08, 2, "-|9hH+WFfvr~{?~u}Bvpl-^EN3?92;(c#]#](c2:?9N3^Dl,vo}A~t{?s#fvWFH+9h-}&,#%%*,'7/E+TAd0ppz#~W~(xQnTa=Q:B/4]*<$9#6'=0&<KK-ZFiUt~|I~~|Iu#iVZHK/<M0('@#8$;*>4^B0Q;a>nTxQ~(~Wy~ppd/T@E*7.,&%)##&*-z9fH)WDfur~{>~t}Bvpl-^FN4?;2<(e#_#_(e2<?:N4^El-vp}B~u{>r~fuWEH*9f-{&*##%(,&7-E)T@d.poy~~W~(xQnTa>Q;B04_*>$;#8'?0(<LK.ZHiVu#|I~~|It~iUZGK-<K0&'>#6$9*<4]B.Q9a<nSxP~(~Wz#pqd0TAE+"),
	lettres(-0.01306553319568903, 3.15609786e-06, 2, "&1)U.(3U9r@nH7OrWR_|g$mLs*wi{C}i~u~h}?z[viqql$eI^:UgN(FM?08@24,w(_%S#]###a%[(k-*2E8T?FFeN@U~^Qe_l7r%vwzf}E~j~t}c{:w[rvm9fk_fW:OYG|@W9^3C-u)I&(#v#%#J%.((,/1979=|E7LlTM]%d;j{pyv$z(|z~Y~{~&{pxKsynKh/a3XjQ/INB%:}4T.w*8&^$8#,#9$b'E+8005}<WCgK:RyZSbqiaomu*yB|M~D~~~@|Ey6two[iLbZZ<RaK#CO<B5j/|+*';$[#7#-$>&g*E/+4h;6B;IgQGY%aIhCn^t,xW{y~+~|~V|syyurphjhd%[jT5LSD|=f7&1(+}"),
	lettres(0.6544524129018157, 8.3202752e-09, 2, "v`}:~v{Is4g1WbHF:$.3&7#(%$+u6wDoT(ctp^ys~T~-x_niaVQTBH4r*K$@#4'3/p<4JoZ-i>tm|@~~|Ru3inZcKJ<f0<'L#<$6*14JAtP}a&n@xD~#~[z.q'dGT[ED7D,6%1##%}-j9OGlW+f]rl{3~r}Iw#lC^`NO?T2Q(s#e#[(Y2*?$Mw^-ktva};~v{Is4g0W`HD9~.1&5#%$}+s6tDlT&crp[yr~S~-x_njaWQVBJ4u*N$C#7'6/s<6JqZ/i@tn|@~~|Ru3imZbKH<d09'J#9$4*.4HArP{a$n?xC}~~[z/q(dHT]EF7G,9%4#&&$-m9QGnW-f_rm{4~s}Iw#lB^_NN?R2O(q#b#X(V"),
	lettres(-0.00916527776510033, 2.21403922e-06, 2, "^OU|N>Fc?D8R2D-((j%Z#a###]%T(a,x258B?2FON+Ui^<eKl%qrvkz]}?~h~u}h{Bwhs)mJf~_zWOOpH5@l9p3S.')T&0#{#&#G%('z+~1*7(=iD~LUT8[ld'jipiusyz|s~V~|~*{xxVt+n]hAaGY#QEIeB9;44f/)*C&f$=#-#7$]'<+,/}5l<DCQK%RcZ>b]iNo]tyy7|F~@~~~D|Ly@u)oli_boZQRvK8Ce<U5|0/+6'D$b#9#,$9&_*9.x4V;#B'IQQ1Xla5h1nMszxL{q~&~{~Y|yz'v#pwjyd8]#TKLiE5=z7818,.('%.#J#%#w&))J-v3D9`@YG~O[W<_hfmm;rxw^{;}d~t~j}D"),
	lettres(-0.7368146442419349, 7.08439254e-06, 3, "~~~~A1}^=|y6|7h{Rhzp%z2JySkxywxG8wrGw@QvkVv9VudRu2Jt]=t+-sTus#]rMBqx$qE_pp;p=qohHo5zn`Mn-imVOm#glK^kt?k?sjhLj41i].i)LhR<g|egJufvwfFvet~eG6dw<dK*c|VcQ`c(@bZOb2)af&a=?`qo`IT_~D_V;_/1^c~^;z]q9]Io]#a[Xh[3%ZiKZB~Yy[YS>Y-~Xd`X><WtlWN4W(MV^yV8^UoRUIQU$TTZVT5RSlASEzR|@RUDR/&Qd:Q;}Pp0PFfOymOOIO%XNVCN+hM[nM0WLa)L4@KdFK7<Jg&J9cIi>I;rHkGH=jGl|G?#FmtF?XEn0E?TDmlD>vClsC=cBkFB;{AiFA9d@fv@6}?cz?3f>`:>/U=Z^=*T<U;<$r;OA:zd:I#9t99BM8m`8;t7g/75K6`p6/@5Yy5)V4T44#o3NL2z+2He1tB1B}0nZ0=8/hs/7P.c/.1i-]F-,%,V_,&=+Pw*|T*K3)vm)EJ(q)(?c'kA'9{&eX&47%_q%.N$Y-$(g#SE###"),
	lettres(0.38200256747392525, 4.34720592e-06, 2, "2r-N)+%o#k###R%@(B,R1d7k>UEpMIU,]^dpkOqGvGzB}/~b~y}v{Zx-sRmzgW`WX0PPHqAI:I4'.N)t&F$+#(#?$r'_+Y0Y6Q=1DCKuSW[1cKj6p=uNy_|a~N~~~6|2xvtRo/hwb$Y_R&JDBs;j5:/R*e&~$L#1#1$L&~*e/R5:;jBsJDR&Y_b$hwo/tRxv|2~6~~~N|ay_uNp=j6cK[1SWKuDC=16Q0Y+Y'_$r#?#($+&F)t.N4':IAIHqPPX0`WgWmzsRx-{Z}v~y~b}/zBvGqGkOdp]^U,MIEp>U7k1d,R(B%@#R###k%o)+-N2r9*?}GBN{V]_.f7lgrNw<{#}T~p~p}T{#w<rNlgf7_."),
	lettres(133.22729435171658, 0.00010172733, 2, "~~~p~a~Q~B~3~#}l}U}>}'|p|d|_|c|q},}L}m~+~;~@~<~/}y}d}P}D}=}=}@}H}P}V}P},|0zMx.uLrupmo=n9mMljl-kPj|jXj?j*iei$gke}cnaX_W]t[PZCYKXkXEX1X&WsWJVSU%S&PoNfLxKKJ5I0H<G^G6F|FmFSEyDmC*@u>X<M:`947{6|665d5H5:5.4s4:3+1:.w,G*'(&&F%($$#@###(#J$#$_%<%k&.&?&D&B&:&0&#%q%a%R%G%A%A%I%[%v&6&M&[&`&^&X&Q&I&=&-%u%`%M%A%<%@%M%d&%&A&T&^&]&V&N&D&8&)%s%^%H%7%-%+%3%E%b&'&C&V&^&[&V&O&F&:&+"),
	lettres(-0.03743998950820629, 9.04366415e-06, 2, "{sxOs~nQh6a:XrQ6IUB+;&4Y.{*;&`$:#,#9$`'A+30+5w<PC`K3RqZMbki[oiu&y>|K~C~~~A|Hy:t|obiSbbZDRhK*CV<H5o0$+.'>$^#8#-$<&d*@/%4b;/B4I_Q@X{aCh>nYt(xT{v~)~|~W|uy}uwpnjnd,[rT=LZE&=l7+1-,$'|%)#H#&#z&.)Q.#3O9k@gH/OkWK_vf{mGs&wf{A}g~u~h}Az`vnqvl*eP^AUnN0FS?68E28,{(c%U#^###`%X(g-%2?8M??F]N9Uw^JeXl2q}vszc}C~i~t}e{=war|m?fr_mWBOaH&@^9c3G-y)L&+#x#%#I%,($,*1373=uE/LdTF[{d5jvptu}"),
	lettres(0.7061147982213813, 1.19773142e-07, 2, "/);4IeY$hBt,{z~~|uuujk[nLV=j1+'{#H#{)U3T@mOp_{mKwj}j~jz_qteLUjFO8B,y%T##%Z-(8RFcU|e^r%zg~l}fw`m<_iO^@Z3E)K#x#K('18={Lj]$j{v%|{~}{ss|h2XmIQ;#.x&_#,$b+65|CeRwbpomyB~F~Cy9o_b_RdCR5m+,$]#.&g/*;4IeY$hCt,{z~~|uuujk[mLV=i1*'z#G#{)T3S@lOp_{mKwj}j~jz_qteLUjFP8C,y%U#$%[-)8SFcU}e^r%zg~l}fw_m<_iO]@Z3E)J#w#J('18=zLj]$jzv$|{~}{ss|h2XnIR;$.y&_#-$b+75|CeRwbpomyB~F~By9o_b^RdCR"),
	lettres(-0.03743998656678938, 9.04366344e-06, 2, "9c@^H&OaWB_mfrm?r|wa{=}e~t~i}Czcvsq}l2eX^JUwN9F]??8M2?-%(g%X#`###^%U(c,{288E?6FSN0Un^AePl*qvvnz`}A~h~u}g{Awfs&mGf{_vWKOkH/@g9k3O.#)Q&.#z#&#H%)'|,$1-7+=lE&LZT=[rd,jnpnuwy}|u~W~|~){vxTt(nYh>aCX{Q@I_B4;/4b/%*@&d$<#-#8$^'>+.0$5o<HCVK*RhZDbbiSobt|y:|H~A~~~C|Ky>u&oii[bkZMRqK3C`<P5w0++3'A$`#9#,$:&`*;.{4Y;&B+IUQ6Xra:h6nQs~xO{s~'~{~X|xz%u}ptjvd5[{TFLdE/=u7313,*($%,#I#%"),
	lettres(0.7061147983602053, 1.19773127e-07, 2, "h2s|{s~}|{v$jz]$Lj=z18('#J#w)J3E@ZO]_im<w_}f~lzgr%e^U}Fc8S-)%[#$%U,y8CFPUjeLqtz_~j}jwjmK_{Op@l3S)T#{#G'z1*=iLV[mjkuu|u~~{zt,hCY$Ie;4/*&g#.$]+,5mCRRdb_o_y9~C~FyBombpRwCe5|+6$b#,&_.x;#IQXmh2s|{s~}|{v%j{]$Lj={18('#K#x)K3E@ZO^_im<w`}f~lzgr%e^U|Fc8R-(%Z##%T,y8BFOUjeLqtz_~j}jwjmK_{Op@m3T)U#{#H'{1+=jLV[njkuu|u~~{zt,hBY$Ie;4/)&f#-$]+,5lCRRdb^o_y9~B~FyBombpRwCe5|+7$b#-"),
	lettres(-0.7258248438795167, 7.08343631e-06, 3, "~~~~@g}]H|wq|5v{PHzm6z//yP$xudxB[wmHw;5ve~v3nu^bu,YtVWt%]sOgrzwrI/qtGqBbpm{p<4ogEo5On`On.3mW4m$ZlLWku4k@Zjhzj4Bi[yi(rhQ8g{5gHtftIfCyeqTeC>drwdF>cwGcL2b~VbTRb,#a_{a7A`l(`D)_y@_Qe_+4^``^9<]o7]HL[~t[XM[30ZitZC[YzAYS}Y.UXe#X>@WtOWMNW'>V]?V6TUlxUFJT|~TVTT1'SgKS@aRvcROLR(wQ^$Q5dPizP@eOt*OJ*N|gNR*N(,MXnM.8L_DL37KcmK7/Jg7J:,IimI<DHkkH={GltG>VFm&F>?ElGE=@Dk+D;eCi5C9UBflB6xAc|A3x@`o@0b?]Q?-8>Xm>);=T[=$u<P+;|8;K@:wB:F>9r49A$8lh8;I7g%75W6a+6/Y5Z-5)V4Sx4#73MM2x`2Fo1q~1@/0k<09I/dW/2h.]z.,2-VK-%i,P0+{[+J3*up*DY)pN)?M(kT(:e'fz'67&bR&1l%^&%-7$X@$(A#S7###"),
	lettres(0.32277591089359065, 6.18981086e-06, 2, "/,*E&g$>#-#8$^'>+00(5t<NC^K1RoZJbhiWoet~y;|H~B~~~C|Ky?u'oji_bpZSRyK<Ci<Y6#01+8'E$b#9#,$:&a*=.~4_;-B2I]Q=Xxa?h:nUt$xP{t~(~|~X|xz%u}pvjyd9]$TMLmE8=~7;1;,0((%.#J#%#x&+)N-|3L9i@eH-OhWH_sfwmCr~wb{>}e~t~i}Czdvtq~l4e]^PU~NAFf?H8V2G-+(k%[#a###^%V(d,~2=8K?=FZN7Uu^GeTl.qyvpza}A~h~u}g{Awfs'mIf~_{WROsH8@p9t3V.))V&1#{#&#H%)'},'1170=sE-LbTC[xd1jrppuyy~|u~W~|~){vxTt)n[hAaHY%"),
	lettres(133.76444619575565, 0.000101727309, 2, "~~~p~a~R~D~6~&}p}Z}D}.|x|m|i|m|{}7}V}w~5~E~I~D~7~$}k}V}I}B}@}C}J}R}W}Q}-|0zMx.uLrvpno@n<mQlol3kVk(jajIj4ipi/guf,cxac_a]}[XZJYRXqXJX6X*WvWLVTU&S&PoNfLxKKJ5I0H>G`G9G$FqFYF$DuC2@~>c<W:k9>8*7*6@5n5Q5B564z4A301?.{,J*)((&G%($$#@###(#J$#$`%>%n&1&C&I&H&B&8&,%z%k%]%Q%K%K%S%f&#&>&U&c&f&c&]&U&L&@&/%v%a%M%A%<%@%M%e&&&B&V&a&a&[&T&K&@&2%}%h%S%B%8%5%=%O%k&/&K&^&d&b&[&S&I&=&-"),
	lettres(-0.49743266572616757, 4.50714685e-06, 2, "-Y2x9*?wG8NqVR_(f6llrYwJ{2}a~t~h}<zRvUqQkTdo]WT~M?Eg>Q7l1k,_(Q%N#]###]%N(Q,_1k7l>QEgM?T~]WdokTqQvUzR}<~h~t}a{2wJrYllf6_(VRNqG8?w9*2x-Y):%~#u#%#G%$'n+g0b6S=-D;KkSL[*cHj9pEu]yn|o~V~|~%{jx<s^n%gX`RX'PFHgAB:G4+.X*&&U$7#,#7$X'1*s/[5>;hBlJ:QxYVa}hxo7t_y)|@~@~~~@|@y)t_o7hxa}YVQxJ:Bl;h5>/[*s'1$X#7#,$7&U*&.X4+:GABHgPFX'`RgXn%s^x<{j~%~|~V|oynu]pEj9cH[*SLKkD;=-6S0b+g'n%$"),
	lettres(0.4683899862849023, 4.50255809e-06, 2, ".B3{:GALHxPYX8`]gXmusGwz{K}j~u~j}Gzpw.rDlbf8_3VeO(GH@#9'2i-A(x%a#a###a%a(x-A2i9'@#GHO(Ve_3f8lbrDw.zp}G~j~u}j{KwzsGmugX`]X8PYHxAL:G3{.B)e&7#|#%#J%2(3,D1Z7g>WEvMRU5]edskLq>v:z3|}~Y~|~+|#xgtFo(hvb)YgR/JLBx;i54/F*U&o$?#-#9$e'N+J0N6K=1DHK}S`[8cNj4p5uByO|R~D~~~D|RyOuBp5j4cN[8S`K}DH=16K0N+J'N$e#9#-$?&o*U/F54;iBxJLR/Ygb)hvo(tFxg|#~+~|~Y|}z3v:q>kLds]eU5MREv>W7g1Z,D(3%2"),
	lettres(-0.512763893639212, 6.62438177e-06, 2, "sWmygM`FWuP7HXA5:<3~.Q)~&R$6#,#7$W'.*n/T54;ZB_J,QiYIaphno/tYy&|?~?~~~?|?y&tYo/hnapYIQiJ,B_;Z54/T*n'.$W#7#,$6&R)~.Q3~:<A5HXP7Wu`FgMmysWx8{h~$~|~V|nykuWp>j/c<ZxS>K[D-<}6H0Y+a'j$~#G#%#u%|)6-S2o8{?jG*NbVD^wf+lcrRwF{0}a~t~h};zOvPqJkJdc]ITpM0EX>D7a1c,X(M%L#[###[%L(M,X1c7a>DEXM0Tp]IdckJqJvPzO};~h~t}a{0wFrRlcf+^wVDNbG*?j8{2o-S)6%|#u#%#G$~'j+a0Y6H<}D-K[S>Zxc<j/p>uWyk|n"),
	lettres(0.519292956891631, 5.97408609e-06, 2, "tVo?i6bIZ/RTJqC=<*5K/W*a&t$A#-#9$g'T+V0a6d=ODkLFT)[]cojOpJuPyW|V~E~~~E|VyWuPpJjOco[]T)LFDk=O6d0a+V'T$g#9#-$A&t*a/W5K<*C=JqRTZ/bIi6o?tVxq|(~-~|~Y}%z;vGqRkge6^,UZMxF=>v8$1n,Q(:%5#K#%#}&<)n.Q45:cAnI@Q#X]a#gvn0sXx*{Q}l~u~j}Jzvw:rWl{fV_VW.OMGl@C9B2~-O)$%e#b###b%e)$-O2~9B@CGlOMW._VfVl{rWw:zv}J~j~u}l{Qx*sXn0gva#X]Q#I@An:c45.Q)n&<#}#%#K%5(:,Q1n8$>vF=MxUZ^,e6kgqRvGz;}%"),
	lettres(-0.7001161982191958, 7.07913465e-06, 3, "~~~~=Y}U_|m,|&v{=$zTGyo$y/oxPmwwKwBRvk6v7Yuafu/]tZAt*msW$s(vrVEr)BqWaq+6pYpp-Fo[eo.an]0n-mmY5m(ElQFkzCkEDjlXj63i[?i%5hJ(gp,g9Xf`if+reT0d~kdMYcz]cKub{LbO=b%IaWla0F`f.`?u_wW_S&_0,^iX^F=^$:]^T];{[v@[SL[17ZjNZF,Y~%YX2Y2OXg|X?[WsMWITV{zVQ-V'5UX9U.BT`UT5zShXS>SRqoRHPQ|WQT(Q,vPb,P:UOp8OI0O#:NXPN2jMi#MB(LwnLP3L)$K]8K3gJfNJ;DIlHI?ZHnxH@;Gm_G=/FhmF6hEa)E-uDVBD#UCK`BtmBA-AjcA7b@b2@09?Z{?+F>WL>),=VA=),<WE<+);Z+;.A:^a:1}9b.94}8dK86F7dg75J6bJ61d5];5+%4S~3}63Hi2pf2;51b?1,30Qw/xa/BW.ig.4>-[D-(&,PF+zQ+HI*t3*Ci)q2)BA(q6(Cc'sa'G$&wX&K8%{l%O/%#,$QW$$K#QZ###"),
	lettres(0.1369458138399138, 6.16559708e-06, 2, "1/+z'o$w#?#)$6&c*J/?52;nC'J^RCY~b?i-o8tQxn|&~,~{~[})zBvSqdk~eT^PV)NKFo?L8T2=,v(U%G#R#$#s&+)X.93x:JAVI,PnXN`tgmn*sSx&{N}k~u~k}Mz}wErhm5ft_zWWO|HB@v9s3N-v)A%x#l###Y%T(l-82e9)@,GWO;V{_JfMltrQw6zt}H~i~v}o{Wx3shnEh5aEY*QPIrBD;84c.y*1&Q$-#'#D%'(&,:1T7g>_F'MeUJ]|e,k`qLvCz8}#~X~|~/|-xzteoRiPbkZVS%KECp<[5z0$+%'0$O#1#4$Z'B+@0H6K=7DTL3Sv[OcejGpDuLyT|T~D~~~G|Zyau^p]jid2]&"),
	lettres(133.75043367597945, 0.000101744006, 2, "~~~s~g~[~P~F~:~+}v}c}O}?}5}3}8}F}^}|~>~V~c~e~[~J~4}v}`}N}D}@}A}F}M}R}L})|.zMx0uQr~pzoOnPmim.lPkxkKk*jpj[j:iUh?fOd=b%_}^9[mZ[Y`X{XPX9X+WtWIVPT~R~PlNdLxKMJ:I9HIGoGLG;G0FxFDE<CWAI?.=#;69e8N7M6a6.5l5X5H5,4K381C.},I*'($&C%$#}#>###+#O$,$l%M&%&H&^&h&i&f&^&S&F&7&)%y%q%o%u&'&=&U&i&s&r&k&b&X&L&>&,%r%]%J%?%<%B%R%m&1&Q&j&w&{&y&u&o&f&X&H&4%|%j%^%Y%_%n&*&G&`&n&q&k&b&V&J&;&*"),
	lettres(-0.049297350850435274, 1.04408697e-05, 2, "xiu^r(n+iraRTqJ-@N8+1(+H'5$J#.#;$s'x,I2C9`B?L2W.czjfnvrmv?y@{h}S~]~~~]}S{hy@v?rmnvjfczW.L2B?9`2C,I'x$s#;#.$J'5+H1(8+@NJ-TqaRirn+r(u^xi{?}8~M~}~i}m|1yqvzsToekWfFYIN<D4;=3d-P(d%D#M#&$'&S*L/n6W>cH+R[_.i#m;q=t{x3zq|v~<~y~r~(|TzDwWt:pQlIh.[iPJF-<|5-.])U%w#f###f%w)U.]5-<|F-PJ[ih.lIpQt:wWzD|T~(~r~y~<|vzqx3t{q=m;i#_.R[H+>c6W/n*L&S$'#&#M%D(d-P3d;=D4N<YIfFkWoesTvzyq|1}m"),
	lettres(0.5957560964475188, 1.81119547e-05, 2, "-j3)9,?aFWNHVq_qg7mksHx#{O}l~u~j}Jztw3rDlTem^>U4LbE2>@7q1z,n(^%T#^###^%T(^,n1z7q>@E2LbU4^>emlTrDw3zt}J~j~u}l{Ox#sHmkg7_qVqNHFW?a9,3)-j)F&)#x#%#H%)'x+v0q6Z<~CkJ{SR[edCk:q<v>z8}$~Y~|~-|'xltIn}hYaFXPP.G|A%:E47.i*4&^$:#,#8$^';+%/l5H;aBGIEQoZ-btizp1uEyT|U~E~~~E|UyTuEp1izbtZ-QoIEBG;a5H/l+%';$^#8#,$:&^*4.i47:EA%G|P.XPaFhYn}tIxl|'~-~|~Y}$z8v>q<k:dC[eSRJ{Ck<~6Z0q+v'x%)"),
	lettres(-0.25359180636147094, 5.21733427e-06, 2, "&)%B$X#r#7*;8PF6S&__iir-xP|i~m~X|+wFpXgs]KPVCS5b'F#B$#$f%O&6&q'B'`'j'`'B&q&6%O$f$##B'F5bCSPV]KgspXwF|+~X~m|ixPr-ii__S&F68P*;#7#r$X%B&)&f':'['i'c'I&{&C%^$t$0#M$Q2q@nN&Z2ewn~v4{@~;~z}CyRsUkWamUMHr;>-/#-#f$J%4%x&Z'2'U'h'f'P')&O%k%&$=#Y##0#>)KMWqcum@tvzM}q~~}qzMtvm@cuWqKM>)0####Y$=%&%k&O')'P'f'h'U'2&Z%x%4$J#f#--/;>HrUMamkWsUyR}C~z~;{@v4n~ewZ2N&@n2q$Q#M$0$t%^&C&{'I"),
	lettres(0.6302394832906201, 1.59038887e-05, 2, "u2p1j?ch[^T7LYDz=T6[0K+8'3$K#.#;$t't,31Z7z>~FNN/Ue^,e-kTq8v(yv|e~I~~~I|eyvv(q8kTe-^,UeN/FN>~7z1Z,3't$t#;#.$K'3+80K6[=TDzLYT7[^chj?p1u2y7|9~2~|~]}0zUvvr;lgfK_TW5O`H#@M9?2m-3(_%D#N#&$(&R*@/?5@<-CKK(RdZ2bDi'o't8xO{f}s~v~k}S{1wes;mwgi`{XbQ4ISAz:c4'.7)M%w#g###g%w)M.74':cAzISQ4Xb`{gimws;we{1}S~k~v}s{fxOt8o'i'bDZ2RdK(CK<-5@/?*@&R$(#&#N%D(_-32m9?@MH#O`W5_TfKlgr;vvzU}0"),
	lettres(-0.6575058700847097, 7.06624286e-06, 3, "~~~~4/}A=|Kd{Taz^Tyh_xuCx*#w?tv[ou{quADtfWt1`s[cs-cr^Vr52qk<qFVq$ap`1p?Ro|8o[jo;Xnv3nR*n,am`:m3bl`sl-okS_jwRj;aiYJhv5h4KgMbfgPf$Qe>AdY]cwyc;Kb^Ob'EaOD`{^`N?`%G_Zt_8Z^uG^W|^={^%z]kJ]Ts]?x]+;[r@[[T[DG[+JZl;ZMWZ--YeeY>?XpuXCTWpHW=eVenV/HUS}Tx{T@lSezS.rRT|Q}_QK8Pw}PJ+O{bORnO-LNfPNDlN&8MeVMIMM/ULrFLXNL?AL%KKf?KHOK)VJd7J?3It9II@HxBHG5Go}G8rF[+E{~E=zDZHCvrC5lBPiAm;A-m@Ko?li?2x>WZ>$#=N:<|A<P.<'W;]O;8_:rf:QB:2'9oC9Oi90h8ll8JK8':7]s75#6fJ68%5ce5/I4T43w33:^2Wr1t612.0K)/dV.}-.:8-TJ,q2,2q+Ro*vF*?i)i))8F(gc(<w'qr'L=')s&e7&Du&&D%d-%DY%%=$`a$=?#tj#Li###"),
	lettres(0.04414344254530726, 6.16559689e-06, 2, "1/+z'o$w#?#)$6&c*J/?52;nC'J^RCY~b?i-o8tQxn|&~,~{~[})zBvSqdk~eT^PV)NKFo?L8T2=,v(U%G#R#$#s&+)X.93x:JAVI,PnXN`tgmn*sSx&{N}k~u~k}Mz}wErhm5ft_zWWO|HB@v9s3N-v)A%x#l###Y%T(l-82e9)@,GWO;V{_JfMltrQw6zt}H~i~v}o{Wx3shnEh5aEY*QPIrBD;84c.y*1&Q$-#'#D%'(&,:1T7g>_F'MeUJ]|e,k`qLvCz8}#~X~|~/|-xzteoRiPbkZVS%KECp<[5z0$+%'0$O#1#4$Y'B+@0H6K=7DTL3Sv[OcejGpDuLyT|T~D~~~G|Zyau^p]jid2]&"),
	lettres(133.49517362038665, 0.000101693714, 2, "~~~l~Y~I~<~1~(}{}q}g}]}U}S}U}^}l~$~<~R~b~e~^~N~8}{}b}N}B}>}A}I}S}_}e}^}6|6zNx+uErmpfo:n=mZm&lRl&k_kEk5k$j`ixh[fedIb(_w^+[YZEYIXgXBX0X)WyWTV_U2S1PxNkLxKGJ-I&H3GWG7G*G%FuFKELCpAh?P=F;V:%8d7X6c6(5]5D514p463&18.x,K*.(0&Q%2$,#D###$#B#t$T%4%i&4&P&b&m&s&s&p&g&Y&I&9&*%|%y%~&/&A&Q&Y&Z&W&T&Q&L&D&7&$%j%U%F%=%=%F%Y%v&8&Q&b&l&r&w&z&z&t&i&V&@&+%u%i%d%j%z&4&H&T&X&V&R&N&H&@&5"),
	lettres(0.061131402741641215, 1.19740039e-05, 2, "xBu#q/lph8`)T%Ig@G8314+S'<$M#.#;$v($,U2O9fB3KfV4bBi2mfqzuexz{T}K~Z~~~Z}K{Txzueqzmfi2bBV4KfB39f2O,U($$v#;#.$M'<+S1483@GIgT%`)h8lpq/u#xB{*}.~J~}~g}g{}yRvHrgnYj,d^XDMhD$;@3o-](m%H#N#&$*&Y*V/z6a>`GkQv]ng=kyp?t;wfzX|j~8~x~q}~|Fz(w*sRoMk%fAZWOmEt<|57.i)`%|#h###h%|)`.i57<|EtOmZWfAk%oMsRw*z(|F}~~q~x~8|jzXwft;p?kyg=]nQvGk>`6a/z*V&Y$*#&#N%H(m-]3o;@D$MhXDd^j,nYrgvHyR{}}g"),
	lettres(0.6981848422823357, 1.76050524e-05, 2, ",+0S5V;$@dHbRP[ae#lArSwR{:}e~u~i}Az[v[qEjzcHYuPWFa?V9u4Q/X+='i%1#T###T%1'i+=/X4Q9u?VFaPWYucHjzqEv[z[}A~i~u}e{:wRrSlAe#[aRPHb@d;$5V0S,+(G%Y#k#%#C$h'2*R.a3O8l>HD^N]X+akiSp4uayw|u~W~|~({rxDs[m`fU^HTFJbAr</6[1O,x))&*$(#+#5$F&Z)j-k2N7c=<C$LaV:`-h(nztay2|G~B~~~B|Gy2tanzh(`-V:LaC$=<7c2N-k)j&Z$F#5#+$(&*)),x1O6[</ArJbTF^HfUm`s[xD{r~(~|~W|uywuap4iSakX+N]D^>H8l3O.a*R'2$h"),
	lettres(-0.318588614251965, 2.54196563e-06, 2, "IcB&9J09&k)S7wEhRa_EiVq}xJ|g~m~W|(w?pLg`]0P3C'5)&](b2-;6C_K+Q9UoXaY]XaUoQ9K+C_;62-(b&]5)C'P3]0g`pLw?|(~W~m|gxJq}iV_ERaEh7w)S&k099JB&IcP.U'X9YXY$VTR=LJE7<{3|*W#e26@>M]Yrebnpv,{<~:~z}AyMsKkGaTU.HI:g,K$u.D7]@EH:N{T4WhYNY<W4S<MeFi>b5n,N##/A=SK'WRc_m1tnzI}p~~}pzItnm1c_WRK'=S/A##,N5n>bFiMeS<W4Y<YNWhT4N{H:@E7].D$u,K:gHIU.aTkGsKyM}A~z~:{<v,npebYrM]@>26#e*W3|<{E7LJR=VT"),
	lettres(0.4421228290493692, 2.23390708e-05, 2, "vorcmuhSbhZSQyI?@z9022,='e$]#/#>%-(Q-D3O:^BXK%S`]7cxi^nvsXwVzi}+~R~~~R}+ziwVsXnvi^cx]7S`K%BX:^3O-D(Q%-#>#/$]'e,=2290@zI?QyZSbhhSmurcvoz4|c~?~|~b}L{>x;tJotjfe,^uUGLhD9<34p.O)E%a#S#&$5&|+:0u7a?AGZP5XoaUgGlrqkv(yX|;~(~w~n}j{mxzu;pqkmf:`CW-NNEx=g68/a*=&=#p###p&=*=/a68=gExNNW-`Cf:kmpqu;xz{m}j~n~w~(|;yXv(qklrgGaUXoP5GZ?A7a0u+:&|$5#&#S%a)E.O4p<3D9LhUG^ue,jfottJx;{>}L"),
	lettres(-0.6994044723968199, 7.0542309e-06, 3, "~~~~+F}.T|.${+Lz%lxz|wwQvy5v%gu69tKzsgFs*wrOeqzwqNQq(FpcBpF'p.$ou]od1oSboE9o3#nz)nc9nHfn+Zmevm>9lnIl<Akb&k%gj@liWahk~g|Ng.{f<DeG|dPlc[ibjsa|da6w`R'_sS_=^^jU^@A]xy]Z6]Aw].`[{z[q.[iF[cn[_^[XA[Ng[Ce[6G[&%ZmxZTUZ7OYqNYIFXy8XG4WmSW2dVP?UlBU)]TABST.RhkQ~:Q:EPUpOv9O>%NgQN8rMl5MGNM(XLjALSPLAeL3JL(#Kz[KrCKh]KY1KHxK6/J|)Jb+JBeI{WIRJI%2HMbGr0G4pFO7EfsDzKD/eC?RBIpAT/@`y?o0?$W>9t=S[<s3<:q;dl;7#:kE:Gk:)|9lX9V,9Ct94/9%y8sn8`<8JC8377u/7VJ74X6j36={5ij53S4TC3qR3-K2A`1Ro0bb/p'.x{.$d--v,9M+H6*Zr)r{)2y(T*'{Z'KW&}|&X`&9I%zt%dS%Pg%@c%2R%%3$nk$Y[$CI$*G#iq#H6###"),
	lettres(0.004924072651286887, 6.16559685e-06, 2, "1/+z'o$w#?#)$6&c*J/?52;nC'J^RCY~b?i-o8tQxn|&~,~{~[})zBvSqdk~eT^PV)NKFo?L8T2=,v(U%G#R#$#s&+)X.93x:JAVI,PnXN`tgmn*sSx&{N}k~u~k}Mz}wErhm5ft_zWWO|HB@v9s3N-v)A%x#l###Y%T(l-82e9)@,GWO;V{_JfMltrQw6zt}H~i~v}o{Wx3shnEh5aEY*QPIrBD;84c.y*1&Q$-#'#D%'(&,:1T7g>_F'MeUJ]|e,k`qLvCz8}#~X~|~/|-xzteoRiPbkZVS%KECp<[5z0$+%'0$O#1#4$Y'B+@0H6K=7DTL3Sv[OcejGpDuLyT|T~D~~~G|Zyau^p]jid2]&"),
	lettres(133.2579025206809, 0.000105892287, 2, "{K{F{D{G{Q{g|+|P|w}?}b~%~A~X~k~w~~~~~t~Z~1}V|u|2{LztzKz.yxyoynysyzz#yyyVx`w+twrNp5nJmAlqlcl`lalclilqlwltlUkgj:h+eNbf`1]uZ{YAX)W3VXV8V%UmUCTMS$Q,N}L}K=IxHqH$GHG,G5GUH$HGHMGzFjE&C&A'?6=R;y:M908%7,6B5a4~4/2l0u.T,')h'm&6$x#x#<###.#X$=%/&%&}'s(`)D)}*P*u+0+8+1*x*W*.)^)0(c(A($'c'D'.&s&_&N&@&1%{%g%Q%@%5%3%<%Q%u&H&|'Z(9(q)J)~*O*t+/+7+.*r*N*$)Q)%(Y(9'|'c'F'0&v&a&N&>&.%z"),
	lettres(-0.06796201754106272, 1.98138907e-06, 2, "+)/:429d?cGOPnYxcMk.qcw%{$}^~t~g}7z@v(pNiaanX0N{E[>N8U3/.C*A'1$q#M###M$q'1*A.C3/8U>NE[N{X0aniapNv(z@}7~g~t}^{$w%qck.cMYxPnGO?c9d42/:+)'e%9#a#%#>$P&[)]-O2.7I=:CiM+VA`/h3o6u'yX|h~U~{~#{_wxrrlSe)[bRaIC@y:s5803+q(@%`#w#*#2$4&.({,_1/6?<(B4K7TQ^Jf^mus}xk|8~>~~~>|8xks}muf^^JTQK7B4<(6?1/,_({&.$4#2#*#w%`(@+q0358:s@yICRa[be)lSrrwx{_~#~{~U|hyXu'o6h3`/VAM+Ci=:7I2.-O)]&[$P"),
	lettres(0.723093832030402, 1.61307062e-05, 2, ",q1a72=.CDK4T:]peglhrhw]{>}f~u~i}Bz`vgq^kJd7[3RNIBB,;v6%0_+}(1%A#X###X%A(1+}0_6%;vB,IBRN[3d7kJq^vgz`}B~i~u}f{>w]rhlheg]pT:K4CD=.721a,q(q%n#q#%#E$u'Q+0/`4v:c@qGOPaYNbaj(pNuny}|w~X~|~){uxLsnn&g6_OV$M&D]>C8@2f-i)W&A$0#,#6$P&v*B.c3m9P?YEvNrWia+h_o<tpy9|I~B~~~B|Iy9tpo<h_a+WiNrEv?Y9P3m.c*B&v$P#6#,$0&A)W-i2f8@>CD]M&V$_Og6n&snxL{u~)~|~X|wy}unpNj(baYNPaGO@q:c4v/`+0'Q$u"),
	lettres(-0.013211688197818068, 2.12162583e-06, 2, "|`z~x`uWqckocSY(NrDO:V1g*Z%_#7#P&K+s3F<OFUPy[%e=m?rSv:y4{E|w}y~V~u~~~u~V}y|w{Ey4v:rSm?e=[%PyFU<O3F+s&K#P#7%_*Z1g:VDONrY(cSkoqcuWx`z~|`}j~M~q~~~x~_~+}1{fybvvsBnhg#]{R~H[>K5,-7'B#s#($z)I028cBKLkW(aej<potsx-zX|E}X~C~l~}~{~f~8}F|)z0wSt.owh`_rU&Jc@J6s._(A$D##$D(A._6s@JJcU&_rh`owt.wSz0|)}F~8~f~{~}~l~C}X|EzXx-tspoj<aeW(LkBK8c02)I$z#(#s'B-75,>KH[R~]{g#nhsBvvyb{f}1~+~_"),
	lettres(0.5131351227925652, 2.10446045e-05, 2, "v{run2hvc8ZtR#I6@j8z2#,2'_$Z#/#>%+(K-93?:LBIJzSk]^dFi~o1siwbzo}.~R~~~R}.zowbsio1i~dF]^SkJzBI:L3?-9(K%+#>#/$Z'_,22#8z@jI6R#Ztc8hvn2ruv{z;|g~?~|~c}N{CxEtZp/k)eT_FUVLdD+;~4`.C)=%^#S#&$3&w+10g7O?0GOP8Y-b(glm1r#v5y`|?~)~w~o}l{qy&uIq*l.fa`tWANMEk=U6(/S*5&9#n###n&9*5/S6(=UEkNMWA`tfal.q*uIy&{q}l~o~w~)|?y`v5r#m1glb(Y-P8GO?07O0g+1&w$3#&#S%^)=.C4`;~D+LdUV_FeTk)p/tZxE{C}N"),
	lettres(-0.7513359690391601, 7.087162e-06, 3, "~~~~C3}b]}$-|AF{`5{#?zDNyiJy4zxaCx1;w]ew,avW.v&'uOLtyDtElsnls:Irbgr-mqTep|TpGCoo:o:@nb[n.#mU4l}?lHTkp~k<njf-j2~i]Si+mhVuh'qgTeg'TfVDf+7e]*e2VdeRd;ncoBcF#bycbPBb'vaZ>a1R`dR`:=_lp_B1^t<^IK]{{]Qq])3[[|[4:Zi(ZAFYw9YPZY+LXbhX=JWuLWPeW-4Vf.VBPU|1UX|U6lTpOTLvT)ySbJS=>RtJRMfR'-QZRQ1vPd;P8eOiAO<5NkKN=0MkJM<GLj3L:tKhZK9LJgRJ8tIg[I9kHiEH<=GlNG?xFpYFDLEuIEILDzNDNHD#3CRdC&xBUiB)1AW(A)I@V8@'L?S$>~r>M$=wU=DS<n%<:/;by;.U:V(9~V9J48s#8?-7hZ75T6_}6-|5XU5([4T14%-3QN3#42P41~I1Ol0~90Oc/~(/O9.}6.Mr-{1-K',wP,FN+q}+@$*jZ*7i)aT).#(V4(#3'K(&sv&?k%hk%4}$^K$+9#TH###"),
	lettres(0.2745613257090803, 4.34895997e-06, 2, "4E.a)z&D$&#&#G%-(-,?1V7e>WEwMSU5]cdokFq6v1z*|v~U~}~3|2y#thoQiJb_ZDRjK*CQ<=5]/g*m&}$G#/#7$`'I+F0K6I=1DIK~Sa[7cKj/p-u9yF|J~@~~~K|ayfubp]jdd([rT?L[E#=b6v0q+d'_$n#<#+$;&i*P/B52;iBxJMR/Yfb&hqn}t>x^{w~&~{~_}.zHvWqek{eJ^AUpN1FQ?-861~,_(E%<#N#%#x&2)`.>3y:FAMHyPZX8`ZgSmns?wq{C}d~s~m}R{&wJrim2fl_lWCOcH%@V9T32-^)/%l#f###^%Z(r-=2f9&@#GIO)Ve_1f4l[r<w%zg}A~g~w}s{]x8sjnCh.a8"),
	lettres(133.2251450785662, 0.000101690938, 2, "~~~l~X~F~6~&}r}a}M}9}&|t|m|o|y}1}N}t~>~^~r~z~x~m~Z~D~0}|}r}m}k}m}p}p}c}8|6zNx*uDrjp`o0n,mAlal&kMj~j`jMj>j#iDh5fMdBb1`4^R]0[$Z,YIX}XfXUX@WoVrU=S7PzNlLxKFJ,I$H/GNG(FoFaFKEuDnC/A$>j<e:}9W8H7N6i6>6&5u5j5Q4t3b1n/J,q*K(D&_%9$/#E###$#A#s$P%-%Z%{&2&:&;&8&3&,&$%w%n%i%i%n%{&5&Q&p'-':'='8'0'%&t&c&L&2%r%Y%G%=%<%E%X%s&1&D&M&N&K&G&A&:&1&%%r%d%X%S%V%d%z&=&a&~'5';'7'/'$&r&a&L"),
	lettres(0.04665531783442325, 9.5547524e-06, 2, "asZBTQOuL|L'M9PHU&YxZOZ([b]u]b^R`Dc%f5iUlxp>sWtkt>sBrms4tlwr|e~Jzju;nGf9]FTSMtI7GaJ-P`Z:d7b7`;_s_4^B^?^b^s^9[MXhU8PrLiIPG@FHF{I9GVCu>g8>1J-U-F1F9gF;V&fRfhc^c>cIc8cpdkeMe3cP`V[|WDRbNXKEI8HGI-IDE8?77e.z'-###''T0P=TM9Z*V0SlTUV>Xf]Kb$f}k|p_tpxU{w~O~~~,|X{%ytySz=|S}jy+rwl(ds]ZUVO6J-FoEiG,JdP$UgW]Xn[y_ha?cefujWnGr%u>x?{:}z~k~0|f{/yoy8yb{V~#yvt)mIfE_2W)PSK+GAEfFPIYNZ"),
	lettres(0.6529980892114411, 3.03757805e-05, 2, "WT`=fakSngp?p=njk|hSgAfOd/aq`B]|YcU[PwKqFWA+;S8>756x6M532[.>'H%_,g6YAkMRXgbxj0o2q]q;n#h6b&bgbyat`}`1^[[aYkXPX0XUYa[]^N_l`G`-^dZl]GaQg:m|t`y4{9ziwYqOhC^'^6`@`4_Y_0]x[9YVXNXEY0Z?]8_5`aaLaG`:]fZs_$dIk<rmyB}G~~~2zntel+d9gFi&hQg>eUbd^~Y]TsOzK$F)@|<99N8)796C4v2F.>'{#1(E0P9zCmMMVF_/e?ifl=m'l/iqfyf-eTc[ae`N^LZaW7SBO>K3FwB==P:D8`7c6o5S3=/W)j##'2.d7rA^KCTO]Td-hzkzm.lXjV"),
	lettres(-0.2055984376811217, 9.26989536e-06, 2, "[}X*U_TdU-VaY2]C`td%cHaaaL`p_$^+^4_<a4cefbj.mvoQo.n/m]n?p[u%|=~bxWpAgO^iV7QKN|NdP_ThZlc6ilgZdsc2a<_;]t[sZkY'V<RZN-HjCa?H<<:N:<<%:/6e2i.x,J.%2p9}C*N,ZwhTi#fAe^e;dZdMdQd<c5`o]8WwRYM*H#C_@8>'=M<i8,21+s&$##$X)S0|:LEpR]^8ZOXQXjYp[L_&b?e~inmTq%t<wKz*z`yix4vZuYu`wI{^~dx/o7eb[NS9LOG[DwDMF,IUNFT&YP[>]:_iaubsdOfdiEl:o'q`t4vqyQzHyjx?vauKu3vNz)~~yFpzgV^@TuMmHPE?DCETHZM1Rc"),
	lettres(0.3736922942707025, 4.37318836e-05, 2, "T~M5F>@i<{;-;<=?@lDqF1G%ITKxMHOlS$Vx[<`ie9icn$pJq7qIqhrbtRwU|3}?x]qai+_3S`J2B)<+909o>0E0L$K6JwK{LoMZO.Q%RqT&T<ShROPAN7L_KsL(MQPUNpJECn;W2`,G)h+*0B93DaP#OqM^MiNBNkP#QaS>T?TCSPR7P.MvL1K.K%L-NbPRM*F{>`4b+4%*##%)+*4P@%I<EhCnDHEmGkJwNqS;Wr]EadeqiymWo^paq;qurytewV{m~u{Sv#o+g;^zUWMgG&B'?/>I?jBcF6G4GpI~L(MDOMR=U`Y?]}aWe1hvl]n}p8pyqVrOt+vbz[~~|@w9p_i'`nWIOGHDBy?Q><?2An"),
	lettres(-1.0005422271311153, 7.20053619e-06, 3, "~~~}i+|Y={TIz[Fyp;y5Txe/xCmx+9w`iw6kvtVvT2v.4uj+uNtu9mu(?ttTte=tURtFDt'KsUYs#UrMsq~fqZzqC4q:Dpn(okQnUMm5okk}jF>i.fh%2g,DfGiezlehrejCenAe>)dngdL)d)YcbecD0c)SbjFbIaa~yaQK`{K`B)_f._0x^^$^4y]qp]^A])A[>NZGcYIUXKgW`}W-gVlAVdRVsIW<%Wg_WBeVlOVJ*V,;UiMUO9U91T~STc0T>~SpdSA[RhyR1tQYBQ)uPZjP7nOzJOZONrKMwtLqSKdyJ_iIo.I6wHo`H`nHg8I#zI4VHLGGp@GH+G&DFdrFNXF?XF4rF,FF$AEwREmsEd4EV$E;?Ds4DIeC}$CVDC6bB{{BqxB]<AgE@^L?J&>1S<t/;]v:Mq9IR8RC7jL73l6g@6HQ6/R5bN56f4ra4Qb4,q3i~3Os3;I3)k2t~2d/2Rf2D$25Y1wX1Rj1)j0Z]02i/lB/QQ/Co/:`.Jv-Eh,4b*yK)`B(HH'7e&1%%7)$K6#n[#BR###"),
	lettres(0.26520994715493207, 3.88574493e-06, 2, "48/T,T+C,7/B4o<OEbNyR)ShXC]A_<b>f9jno[t7xE|$~~~c{Ev[q]m4ihghgyczX'LKAU7e/Y*J'B&B(.-S6}CbObMgK?KAK|M0OQRNU9VzVzU>R*MIHMCh?F;C7`4F/o+F'd$l##$2&o*}1U;OHqVGR.I5D-@a>.=D=u>z?b?K>2<B9e715/3c2f2-1k16/X.P.E/02&7/<qC?KLV$cTlR`{ThLyFhB#?;>8>X?~B/DnH#KnOaQyS2T,U@W4Z(_<eLj[g^c?_?[>YJXZX_YIZk]c`4c1f4h$c;[hWhS?MFI#F8DwDgEFFaHdK`O?QcS#StTuVJXs]Zc3itgac]_`[WYWXZXQY/ZD]/_Kb<eC"),
	lettres(132.7437550210929, 0.000107595991, 2, "zA{V|n}x~c~~~j~(|}{n{A{#zGyxygyQy8x}xfxNx6wxw`wLw9w%vmv]vPvLvXv`vPvPvlwDw|x/wbvXturcp.mKk7jij9iPhuhKg{gMfsf*d{cJab`'^[]G[=Z4Y'WoWgXGYc[Q^L_A^Z[5WHRpN2J@I.HSGaFzFMF%EXE*DFCEA{@5>P=$;j:a9^8U7G6]7)8::.<S>e?L>?;@6y1o,i(}(J'o&|&>%r%O%5$~$n$^$K$7#}#l#b#Z#R#I#?#6#4#?#U#P#Z$'$s&%'G(p*4+8+n+o+<*?)5(c(='^',&o&Q&4%t%X%<$y$W$8#{#m#b#W#K#<#-###'#@#=#E#j$V%b'&(P)u+%+e+q+H*R"),
	lettres(0.134505511169389, 7.12761398e-06, 2, "nVo}o&kPeB[nQDEe9~010?3Z3U4q8~;d=)=F='<N;y;N;5=3@yE0HzK|N*O1NqQ-W__}g?n>t.w$vqs9kh`6P+>z0[5y=lC-GWK8MPNzP>R@UGY8^HbXeth/iUjCjajRlDoSscxP}/~~|aucj+Y1Ek3,6eAkI)NfSUVlY#Zv^?ahf#j@nTqisXt*sPq~ocmXmYndpZrut6rSm$cNU+D71:##.p;^DaKjQ>TwW#W{X2W{WVV|V&U5UnW3XOY7Y+WxUXQpNbPBRsUJWYY&YIXDUTPkJ1A}8x02)k-<3m7@;zC'HbLrOkQmS@TOU3U3TaU>VeX5Y7YJX]V]S9O/P?R[U.WAXvYRXkVDR'KnC{;)2."),
	lettres(0.2718375651113128, 5.45200773e-05, 2, "IdMFRIXP`9g8n+tKyu}l|vz?y*w$s<o~m9j}i(g?eYcwb6_4Z$URQDMzKJIwI`H6DRAB?B>]?hCoI~Q`ZJdnn>w*}AzGu^q[mgj%fkck`^[tW.QFJrCp=1782.-i*$&o$A###7%()/1g=+I]VOd4p9y{x_s;o6kbhDeWc)`L]5WuRNL>EQ>q8n3T.|+$'W$o#2#'$d(3.~9bF0S&`elnwi~~z7t;ockvhifKdjcUbWa^`Y_K^;[oY<V#RNO,L1IqHCG|GaDnBOAMB(D?H.MCSiZ}cVk&qzwi{ez_wxvUtMppmak&hpfve%c-a6_N]oZ<V{SAOhLQIrH&G<GKDhBAA.AOCNG&L%R9YBauiIpMvV"),
	lettres(-0.12394884234764128, 1.35507139e-05, 2, "XwVFRMMIG[AD:|4c.u*7*0+Y+P,3.Z0U1|2w3X434r5^6X9@=cB^GAK=N9P'P>REWb]Ua3cGc]`fZbT-LAC^:H1@*B,n0j3k6^9A;O=F?OBDFMKjR/Y:a3gKlxqeuvyS|a~^~~}`z&qlf}Z.MvAT5F+;-/3%72:Y=f@,B&C}FTJ6O(Tg[1bSh?mDqhuWxv{^}N}h|1xdqog,YuMLA85B*>##)$/q4~97<a?+@`AZB1BTBvC<CUD'EmHIKAN*PEQzRWQsQ;THW<XsXlW%S`NwI)BQ;b5#.s)h&F(5+]-Q0%4'7H:(<+=d?-@LA_BUC;E#GZJ[MYP5R0S1RuQYTMWEY/Y=WiT_P/JMD$=56N07*o"),
	lettres(0.6659086828416267, 3.36631982e-05, 2, "d|aU[eURN.Ek<r3p+L%&&U*p,q0.5m:X>KATD-FIH]JgLpPGU*Yn^zb3dNenf(g<j6lSmon-m%i`dF]?SHHg<Y/u%m*a208,=UBTFfJMN7RRW`^IdMjFoPs^vxyS{[}>~N~}~d}[{Av>nadgWeIc:'+I-P5c;M@9DUH&K)N2QqVP[|bhhWmkr-uZxLzj|d~3~}~~~-|;xHqTh*[NN#>v.|##+&4;:r@$D*F~I'JRKdLqN,ONPrRRUAXn]F``cKeWf|gJglj2l#lgl4j?g'bB[1SWJqAE7k.~(X*A.c0m3|99=^A2D%FOHnK1MKOOQHT;Wm[S`'c,eTg7g}g|j7l/m$l_j~g}cV]aUDLqCQ9v0q"),
	lettres(-0.9789075300715151, 7.53034539e-06, 3, "~~~}TA|&dzSfy(~wa*vFYu;/tA=s]_s@]s3Jr~OrtPrt0rt0rt0rt0rt0rt0rt0rt0rskro4re{rWyrH9r7Pr'gqw>qpXqRlpmJoq5nc3mFHk|zjPti$:gU.f1Vdt[cjDbrqb60b&lb,Ib2[b5Ob5Ob5Ob5Ob5Ob5Ob5Ob5Ob3;b*{ayUahNaToaCIa6Oa1B`ea`'&_3$^1_]&{Zr}YaiXR@WJdVMyUa(U*,Tq)Tv'T|MU$<U$IU$IU$IU$IU$IU$IU$IU#tTz4To-T_mTLzT:sT+PS}ySkNS/wR9WQ1%OvoNVUM2iKk$JJuI4zH,iG6tFWuFIDFN}FU4FX'FX'FX'FX'FX'FX'FX'FX'FX'FX'FVhFQ-FGZF:xF,*ExGEiXE]TEU7EC;Dd>CnHBf4AN7@,,>^K=/o;]q:2,8j47Od6D95JG4fi4Ig4<U4+Y3}Z3};3};3};3};3};3};3};3};3};3|W3wk3o#3bu3SE3Cg34Z3'q2{J2q@2:31HF0CT//8-k(,A[*pQ)A?'q^&K)%/6#|`###"),
	fixe(0.305),
	lettres(132.30579951457065, 0.000108467462, 2, "}}~+}w}K|c{fzWyBx,w#vOv-uQu)u'u'u'u'u'u'u'u'u*uNv4w)w}xlyJysz*z[{e|q}u~h~~}j{@w|t'oyl%hffRf$eYe+dpdpdpdpdpdpdpdpe&edf_gahXi=ifitjvl1mEnFnXkwfp`0WdPFJ+EmD^D<CiCJCICICICICICICICMCzDkEjFgGTH,HHHoI~K8LDM;LWI+CS<`5>.=(P$q$3#h#9#####################-#X$>%0%~&g'C'j(#(@)6*-*w+T+x,'+r+G*_)a(S'=&(${$K$)#L#$###################(#M$0$|%o&Z'9'd'|(2)%)y*j+J+s,'+x+Q*n)t(j'T&>"),
	lettres(-0.04844235322793665, 2.51931522e-07, 2, ";c/e']#[#0%,'|*4*a*a)t$m#+${%)%)%)%)%)%)%)%)%3&s+H4#A3R*e>u/~5~'y+pvfcZZObEc=56L1S.?,`,H,H+b(d&'%)%)%)%)%)%)%)%)%n)J1[?KR*gAw~~~|8tbi}]iPPEB<'4{0+->,H,H,))C&M%-%)%)%)%)%)%)%)%8'H-986HN],p$|d~NyYpfeMX>LTB/9`3C/2,v,H,H+b(d&'%)%)%)%)%)%)%)%)%)%)%O'e,f5LB3R*d1sF}3~Cw`kFZuJ[;c/e']#[#0%,'|*4*a*a)t$m#+${%)%)%)%)%)%)%)%)%)%='*+L3F?ANf`kp_{o~oyRn3_/Mo>O1n(w$-##$X'G)s*a"),
	lettres(0.8928871229347016, 1.23615994e-05, 2, "S3_XiKqDw9{7}]~k~~~~~_zrs`n#mkmkmkmkmkmkmkmkmUjYdJZ9NQA;45)M#R#[&r,=38;&C)JoQsWv]da,bzc9c9d,gvk{mkmkmkmkmkmkmkmklEfx][O{A;2l'W##$l)i0}9PBLK-RsYA_3b7c9c9c^g%k:mcmkmkmkmkmkmkmkmLijb=V=H[9|,u$O#A&S,H4+<cEMMeT}Zs`2bac9c9d,gvk{mkmkmkmkmkmkmkmkmkmkl{i?btXqMbA;4~*]$3#I'l0$:oFyS3_XiKqDw9{7}]~k~~~~~_zrs`n#mkmkmkmkmkmkmkmkmkmCj;dFZqP(Cl7C,L%(#,&W..8RDNPj]Hg[oyv7zV}:~^~~"),
	lettres(0.009194775380304882, 4.35897137e-07, 2, "ayVrL4AN7D.U'j#k####$=/K=mFAF]F]F]F]F]F]F]F]FyJiQuZxeVnbvE{x~h~d}4zRvurPmSh;b}]~X`UCSMS1S1R:N$I'F]F]F]F]F]F]F]F]HQO/XgdMnbw/|p~~~1{jx,sFmxh(b3[gW9T6S1S1RgO%IyFgF]F]F]F]F]F]F]G*KkT0_Eins-z6~>~p}BzMvJqPk|f1`NZCV<ShS1S1R:N$I'F]F]F]F]F]F]F]F]F]F]GfLBSS]2f3nbuy{B~K~m|gxZr[j|ayVrL4AN7D.U'j#k####$=/K=mFAF]F]F]F]F]F]F]F]F]G6K3QzZEdGm)t[zJ~&~z}@yXszl[cpXyNBCY9>02(y$@##"),
	lettres(0.0841470517064707, 4.3907947e-05, 2, "^@S#HN>>4}-*'/#a####$--s:tBsC0C0C0C0C0C0C0C0CKG-N(W.b1l'th{<~d~^|lyZuCp@jke&_IY8TnQPOZO?O?NHJ:ELC0C0C0C0C0C0C0C0DyKCTv`}l'u^|E~~}}{,viqAk6dn^XWzSFPCO?O?NuK8F?C:C0C0C0C0C0C0C0CXH+P=Z`feq%y:~1~m|~yTtoo5i(bk[lVSRIOuO?O?NHJ:ELC0C0C0C0C0C0C0C0C0C0D5H]OaXFbml't9zY~A~i|:wCpLg|^@S#HN>>4}-*'/#a####$--s:tBsC0C0C0C0C0C0C0C0C0CdGQN,VU`wj:rfyQ}o~y|{xQq|ij`@U+JW@<6h.R(0$/##"),
	lettres(-0.7300084256963011, 7.08457282e-06, 3, "~~~~AV}_4|zb|9q{UQzsMz6QyXMy#.xLtwxFwFevquv?uujhu8Mtc't0SsYws(8rQNq{bqHqpr}p@+oj4o7<naDn.<mV_m#[lK>kspk?Cjg~j3si],i)nhS.g~.gLwfyYfJ:ey#eKod|JdPcd&TcWuc.bbasb8Eal1aC2`wD`Nc`',_ZT_2|^g@^>m]s[]Kg]%/[Yk[3_ZieZB{YyCYRtY-QXd6X=|WthWNQW)8V`:V:WUr,ULiU(LT`,T:ZSqvSKvS&TR[gR5LQj[QB4Pv,PLEP#*OT;O)~NZ=N/6M_lM3*Lc,L5vKeSK8%JgIJ9jIi-I;QHj{H=CGlaG>yFn1F@>EoFEAFDp=DB(CpbCB0BpIBANAo?A?x@m>@=L?jE?:$>f?>5?=a%=/R<Yn<(y;Ry:}o:K_9vI9D38ny8<h7g]75[6`g6/'5YU5)34Sv4#h3Nc2zh2Iu1v-1EF0qa0@|/m9/<M.hZ.7`-cZ-2K,^1,,j+W<+&c*Q&)|@)JU(ug(Cw'o)'=7&hE&6S%ad%/u$Z,$)C#S_###"),
	lettres(0.42597253134453417, 6.18981079e-06, 2, "/#*?&c$<#-#8$^'=+-0#5m<DCPK#R`Z;bXiJoYtvy6|E~@~~~C|Jy=u#odiUbdZFRjK,CY<L5s0(+1'@$`#9#,$:&`*;.z4W;#B&INQ.Xia1h-nJsxxJ{p~&~{~X|xz$uzppjqd.[tT?L^E)=p7/11,((#%,#I#%#x&+)L-x3E9`@XG|OYW9_dfim7ruw[{:}c~t~i}Czcvqqyl-eR^CUpN2FV?98I2<-#(f%X#_###^%U(b,z278B?1FMN(Ue^8eGk~qpviz[}?~h~u}g{@wds#mBft_oWDOdH)@b9g3K-})P&-#y#%#H%)'|,$1+7(=hD}LST4[id#jfpfuqyy|s~V~|~){vxRt%nTh8a<Xt"),
	lettres(133.76551799023488, 0.000101725595, 2, "~~~p~`~P~@~1}{}h}P}8|}|i|[|V|Y|g|~}A}c}}~1~6~2~&}q}]}J}?}9}:}>}F}P}V}P}-|1zMx.uKrtpko;n6mIlel'kIjujPj7i}i[hvg`esccaN_M]k[GZ;YDXeX@X-X#WpWIVRU%S&PoNfLxKKJ4I/H:GZG3FxFhFNEsDfB~@m>O<C:U9)7q6q6,5Y5>515&4k443%16.t,D*%(%&F%'$$#@###(#I#}$]%:%h&*&:&>&;&3&(%w%h%W%H%<%6%6%?%Q%l&-&E&S&X&W&S&N&F&;&,%t%_%M%A%<%@%M%c&#&>&Q&Y&W&Q&H&=&1%}%j%T%?%-%#$|%(%;%W%y&;&N&V&U&Q&K&C&8&*"),
	lettres(0.46011338437414057, 4.50714514e-06, 2, ".C3|:HANHzPZX:`_gYmvsHw{{K}j~u~j}Hzpw.rElcf9_5VgO)GJ@$9)2j-B(x%a#a###a%a(x-B2j9)@$GJO)Vg_5f9lcrEw.zp}H~j~u}j{Kw{sHmvgY`_X:PZHzAN:H3|.C)e&7#|#%#J%2(3,D1[7h>XEwMTU6]fdtkMq?v:z3|}~Y~|~,|#xgtGo)hwb*YiR0JNBy;k55/G*V&o$@#-#9$e'N+K0O6L=2DIL#Sb[:cOj5p6uByO|R~D~~~D|RyOuBp6j5cO[:SbL#DI=26L0O+K'N$e#9#-$@&o*V/G55;kByJNR0Yib*hwo)tGxg|#~,~|~Y|}z3v:q?kMdt]fU6MTEw>X7h1[,D(3%2"),
	lettres(0.46838980757779103, 4.50255607e-06, 2, "tFo(hvb)YgR/JLBx;i54/F*U&o$?#-#9$e'N+J0N6K=1DHK}S`[8cNj4p5uByO|R~D~~~D|RyOuBp5j4cN[8S`K}DH=16K0N+J'N$e#9#-$?&o*U/F54;iBxJLR/Ygb)hvo(tFxg|#~+~|~Y|}z3v:q>kLds]eU5MREv>W7g1Z,D(3%2#J#%#|&7)e.B3{:GALHxPYX8`]gXmusGwz{K}j~u~j}Gzpw.rDlbf8_3VeO(GH@#9'2i-A(x%a#a###a%a(x-A2i9'@#GHO(Ve_3f8lbrDw.zp}G~j~u}j{KwzsGmugX`]X8PYHxAL:G3{.B)e&7#|#%#J%2(3,D1Z7g>WEvMRU5]edskLq>v:z3|}"),
	lettres(0.4579145722644525, 6.62437908e-06, 2, "tMo2i&b7YwR?J]C*;v5>/N*Z&q$@#-#9$f'Q+P0V6V=>DWL1Sq[Hc]j@p>uHyS|T~E~~~E|TySuHp>j@c][HSqL1DW=>6V0V+P'Q$f#9#-$@&q*Z/N5>;vC*J]R?Ywb7i&o2tMxk|%~,~|~Y}#z7v@qGkXe$]tUEMcF)>e7r1c,I(6%3#J#%#}&9)i.I4(:SAZI,PjXH`lgen#sOx#{N}k~u~j}Izsw3rLlmfF_BVuO8GW@1932r-G({%b#b###b%b({-G2r93@1GWO8Vu_BfFlmrLw3zs}I~j~u}k{Nx#sOn#ge`lXHPjI,AZ:S4(.I)i&9#}#%#J%3(6,I1c7r>eF)McUE]te$kXqGv@z7}#"),
	lettres(0.51929270999233, 5.97409189e-06, 2, ".Q45:cAnI@Q#X]a#gvn0sXx*{Q}l~u~j}Jzvw:rWl{fV_VW.OMGl@C9B2~-O)$%e#b###b%e)$-O2~9B@CGlOMW._VfVl{rWw:zv}J~j~u}l{Qx*sXn0gva#X]Q#I@An:c45.Q)n&<#}#%#K%5(:,Q1n8$>vF=MxUZ^,e6kgqRvGz;}%~Y~|~-|(xqtVo?i6bIZ/RTJqC=<*5K/W*a&t$A#-#9$g'T+V0a6d=ODkLFT)[]cojOpJuPyW|V~E~~~E|VyWuPpJjOco[]T)LFDk=O6d0a+V'T$g#9#-$A&t*a/W5K<*C=JqRTZ/bIi6o?tVxq|(~-~|~Y}%z;vGqRkge6^,UZMxF=>v8$1n,Q(:%5"),
	lettres(-0.736192042641119, 7.08892139e-06, 3, "~~~~Df}e~})O|Hx{i}{/AzR`yy`yG$xu#xF5wsYwC2vnrv<`ufZu2etZ(t%dsKhrr>r;MqaEq*2pN|otwo>/ndgn.`mT[l{nlFJkn]k:Ujd@j2%i]gi-QhZCh-<g]=g1AfcGf9LemEeDgdyAdP|d)Rc]qc4qbhLb>Zaq<aFL`x0`LE_}4_P]_$i^Sv^(F]X?]-i[_o[5YZi.Z@LYu]YN`Y)SXa6X<`WukWRNW0_VkSVJ#V)sUexUDzU$gT`*T=lSwcSS_S/RRf5R>ZQrcQHHPylPL}O|+OM;Nz_NJFMv_MEXLqEL@3Kl1K;KJh3J8PIfOI89HglH;%GkuG@FFrIFGxEzmEPwE(/DZ?D1>CczC9.BjdB>VAn[A@m@o)@?F?kb?9x>d3>0Q=X&=#s<J0;q#;:Y:a):*X9P=8w@8Ao7iy75i6_G6,w5WE5'c4Sq4%k3SK3&h2UZ2)t1YK1./0^n02@/bR/5;.dK.5{-cg-3d,_r,.3+Wb+%I*MJ)um)@](h%(2+'W|&~j&H^%od%:+$av$-<#U<###"),
	lettres(0.6120030640191972, 6.16559727e-06, 2, "/O*k'-$X#8#+$2&I)n.93[9l@[GwOPW/_]fim>s(wp{O}t~z~]|zy{ugpLj:cBZzS<KVD%<u6A0T+^'i$~#H#%#r%t)'-<2N8P?6FJM|U[^1eEl'q}v|zq}Q~p~m}Fz_vaqXkUdj]LTnM+EQ><7Y1],T(L%L#]###Y%F(@,C1D78=oD{LKT*[`c|jjprv'z2}*~b~x}k{>wVrblof3^zVCN^G#?b8t2i-O)3%{#u#&#E$x'_+M0=6#<LCPJxRUZ2bTiLodu+yK|Y~N~}~.{vxHshn)gV`JWuP3HRA-:43w.M){&R$6#,#6$S'$*[/94l;-B'IIQ%X_a+h.nRt+x`|)~5~~~G|Ly5tio<hxauYI"),
	lettres(133.75516823712672, 0.000101708877, 2, "~~~m~Z~G~4}|}g}O}5|v|[|E|6|0|3|@|X|y}?}]}o}x}w}o}a}P}B}:}7}:}A}J}U}[}U}1|3zNx,uFrkp_o+n#m2lJkek)jQj+imiUi4hOg:eNcAa/_2]R[2Z*Y7X[X9X*X#WrWLVVU*S*PsNhLxKHJ/I&H/GKF|FaFMF0EQDBBX@E>(;x:.8_7K6N5h5<5%4w4p4]4)2z12.r,E*'((&J%+$'#B###&#D#u$Q%*%T%o%|%}%w%l%_%O%?%/$|$r$m$o$z%3%Q%r&2&D&L&O&N&K&F&=&/%x%c%P%C%=%>%H%[%t&0&?&C&>&4&(%w%h%V%B%,$s$b$X$X$c$x%<%b&'&>&I&L&K&H&B&9&-"),
	lettres(-0.03715252668534803, 1.04408588e-05, 2, "r3kIc>XvNEBs8~4f0d-&)n'0%+#e#(#/#y%L']*I-g1O5W9sE8PVZte%ltsDxK|*~;~~~;|*xKsDlte%ZtPVE89s5W1O-g*I']%L#y#/#(#e%+'0)n-&0d4f8~BsNEXvc>kIr3wT{M}z~{~S|]y=tPn=fd]mReGW;Z6I2<.L+'(0%p$4#8#$#S$i&b)8,C/y3v8/@NL0VtaRivpyvXzl}V~s~f}.z)uWo^hA_bToIs>'7;3+/4+b(a&9$M#D###D$M&9(a+b/43+7;>'IsTo_bhAo^uWz)}.~f~s}VzlvXpyivaRVtL0@N8/3v/y,C)8&b$i#S#$#8$4%p(0+'.L2<6I;ZGWRe]mfdn=tPy=|]"),
	lettres(0.5957562692253591, 1.81119513e-05, 2, "tIn}hYaFXPP.G|A%:E47.i*4&^$:#,#8$^';+%/l5H;aBGIEQoZ-btizp1uEyT|U~E~~~E|UyTuEp1izbtZ-QoIEBG;a5H/l+%';$^#8#,$:&^*4.i47:EA%G|P.XPaFhYn}tIxl|'~-~|~Y}$z8v>q<k:dC[eSRJ{Ck<~6Z0q+v'x%)#H#%#x&))F-j3)9,?aFWNHVq_qg7mksHx#{O}l~u~j}Jztw3rDlTem^>U4LbE2>@7q1z,n(^%T#^###^%T(^,n1z7q>@E2LbU4^>emlTrDw3zt}J~j~u}l{Ox#sHmkg7_qVqNHFW?a9,3)-j)F&)#x#%#H%)'x+v0q6Z<~CkJ{SR[edCk:q<v>z8}$"),
	lettres(0.2103917659455541, 5.21734147e-06, 2, "6I@4KSX/fctr~t~;}V|m|){FzozKz9z;zPzx{Q|6|{}d~G~~q~cxUSI0>,4a-+'S$0##$0'S-+4a>,I0UScxq~~~~G}d|{|6{QzxzPz;z9zKzo{F|)|m}V~;~ttrfcX/KS@46I.K(N$^#'#f&a+m3#<*FoR{a3o0}O~S}q}-|C{^{&zWz>z8zFzg{;{x|_}H~/~jwfiPZkM{BB88/t)P%8#4#H%v*Z1H:.DUPJ^Ml?zZ~_}~};|Q{k{0z_zAz7zAz_{0{k|Q};}~~_zZl?^MPJDU:.1H*Z%v#H#4%8)P/t88BBM{ZkiPwf~j~/}H|_{x{;zgzFz8z>zW{&{^|C}-}q~S}Oo0a3R{Fo<*3#+m&a"),
	lettres(0.6302394494006912, 1.59038959e-05, 2, "/?5@<-CKK(RdZ2bDi'o't8xO{f}s~v~k}S{1wes;mwgi`{XbQ4ISAz:c4'.7)M%w#g###g%w)M.74':cAzISQ4Xb`{gimws;we{1}S~k~v}s{fxOt8o'i'bDZ2RdK(CK<-5@/?*@&R$(#&#N%D(_-32m9?@MH#O`W5_TfKlgr;vvzU}0~]~|~2|9y7u2p1j?ch[^T7LYDz=T6[0K+8'3$K#.#;$t't,31Z7z>~FNN/Ue^,e-kTq8v(yv|e~I~~~I|eyvv(q8kTe-^,UeN/FN>~7z1Z,3't$t#;#.$K'3+80K6[=TDzLYT7[^chj?p1u2y7|9~2~|~]}0zUvvr;lgfK_TW5O`H#@M9?2m-3(_%D"),
	lettres(-0.7889352052452068, 7.10172655e-06, 3, "~~~~N)}z.}IT|vc|Gv{wL{K]z~izW3z2ryi+y?bxpIxA1wkpw6NvZ4u|/u>VtZmsv8s3<rKKqd6p|.p8boRFnnbn/jmN^lp_l80k_Ck,LjXSj,Yi_Xi8DhpdhNAh.ugm$gO;g39fsLfV,f8`eubeSle0bdg1d>'co@c@}bm/b9yaa^a*U`N&_qP_7[^Z/]~R]G9[nd[;?ZgBZ9*YjcYB<XyrXWHX8lWxlW_0WFRW0qVxeVeVVQlV>nV+%UqsUYoU@KU$ATa2T=gSssSIPRx[RGDQp&Q8yP[NO}*O@;N_UM}PM?_L_TL#`KEOJjGJ4gI^iI._H^PH43GiYGDZF~}F_HF@RF#tEd#EGDE+JDjaDKWD+cCeZC?}BtUBI0Aw^AEy@n%@6'?W8>vs>7B=R(<lQ<)4;A_:ZJ9u'94$8Pi7pd7636ZK6&b5Q$5#D4S_4+f3bF3>@2y42XU29w1wj1XW19m0ux0SO00&/f9/<m.mS.>>-i'-3o,Wg+y|+<l*YS)uW)3E(LH'f4'#9&=)%X0$ux$8k#Z(###"),
	lettres(0.7048051657936877, 6.1655973e-06, 2, "/O*k'-$X#8#+$2&I)n.93[9l@[GwOPW/_]fim>s(wp{O}t~z~]|zy{ugpLj:cBZzS<KVD%<u6A0T+^'i$~#H#%#r%t)'-<2N8P?6FJM|U[^1eEl'q}v|zq}Q~p~m}Fz_vaqXkUdj]LTnM+EQ><7Y1],T(L%L#]###Y%F(@,C1D78=oD{LKT*[`c|jjprv'z2}*~b~x}k{>wVrblof3^zVCN^G#?b8t2i-O)3%{#u#&#E$x'_+M0=6#<LCPJxRUZ2bTiLodu+yK|Y~N~}~.{vxHshn)gV`JWuP3HRA-:43w.M){&R$6#,#6$S'$*[/94l;-B'IIQ%X_a+h.nRt+x`|)~5~~~G|Ly5tio<hxauYI"),
	lettres(133.50091768166547, 0.000101720223, 2, "~~~d~G~-}p}X}C}.|t|_|J|;|3|1|5|B|X|t}4}J}V}Y}T}K}>}1}*})}0}<}K}[}k}s}l}B|=zPx$u5rRp?nemZlll,kLjsjFj'imiXi7hPg7eEc1`t^q]0ZkYcXtXAX(W}X#W{W]VlUAS@Q)NtL|KCI}HlGmG)FXF>F.EsE?D7BS@E>+;{:08]7D6@5R4}4a4S4L4<3k2g1'.q,M*6(=&b%B$;#P#)###8#a$5$f%1%L%]%c%c%`%X%N%B%3%#$q$g$c$g$u%1%O%k&$&1&:&B&H&L&K&C&3%{%f%R%E%=%>%H%Y%l%x%|%z%u%o%i%`%T%D%0$v$b$S$M$P$`$z%?%`%y&,&6&>&D&G&F&@"),
	lettres(-0.1602751055522588, 1.19739667e-05, 2, "r'k@cAY6O+D3:d6(1b-f*;'H%7#i#)#0$#%Z'y*w.N2S6|;`FIQ4[-e%ljs8xA|%~9~~~9|%xAs8lje%[-Q4FI;`6|2S.N*w'y%Z$##0#)#i%7'H*;-f1b6(:dD3O+Y6cAk@r'wJ{G}w~{~R|Xy4tDn2fa]}S9H]=C7u3G/:+X(N&$$:#:#$#V$s&w)_,~0r519iAxL|W:aYinpmvMze}S~s~f}+y}uKoQh;_nU;Jm?_8o4;0',<)'&L$U#F###F$U&L)',<0'4;8o?_JmU;_nh;oQuKy}}+~f~s}SzevMpminaYW:L|Ax9i510r,~)_&w$s#V#$#:$:&$(N+X/:3G7u=CH]S9]}fan2tDy4|X"),
	lettres(0.6981853590528805, 1.76050503e-05, 2, "s[m`fU^HTFJbAr</6[1O,x))&*$(#+#5$F&Z)j-k2N7c=<C$LaV:`-h(nztay2|G~B~~~B|Gy2tanzh(`-V:LaC$=<7c2N-k)j&Z$F#5#+$(&*)),x1O6[</ArJbTF^HfUm`s[xD{r~(~|~W|uywuap4iSakX+N]D^>H8l3O.a*R'2$h#C#%#k%Y(G,+0S5V;$@dHbRP[ae#lArSwR{:}e~u~i}Az[v[qEjzcHYuPWFa?V9u4Q/X+='i%1#T###T%1'i+=/X4Q9u?VFaPWYucHjzqEv[z[}A~i~u}e{:wRrSlAe#[aRPHb@d;$5V0S,+(G%Y#k#%#C$h'2*R.a3O8l>HD^N]X+akiSp4uayw|u"),
	lettres(0.29753972555160985, 2.5419847e-06, 2, "6Y@LKsXWg:uU},s]jDa[XgR'LmI9GRGeInMeS<Z8c?l3uR~~r`dMUzIN>B4p-3'W$1##$1'W-34p>BINUzdMr`~~uRl3c?Z8S<MeInGeGRI9LmR'Xga[jDs]},uUg:XWKs@L6Y.U(S$`#'#g&e+u31<?G/SDacok~<wIn%e&[jTVNdJLG}GHHhKzPsW>_{hVqh{6xMj*[9N@B[8J0$)V%:#4#I%y*b1T:ADqPn^zlx{Dy?otfk^BUvOiK2HAGDHAK2OiUv^Bfkoty?{Dlx^zPnDq:A1T*b%y#I#4%:)V0$8JB[N@[9j*xM{6qhhV_{W>PsKzHhGHG}JLNdTV[je&n%wI~<okacSDG/<?31+u&e"),
	lettres(0.4421229335348806, 2.23390906e-05, 2, "0u7a?AGZP5XoaUgGlrqkv(yX|;~(~w~n}j{mxzu;pqkmf:`CW-NNEx=g68/a*=&=#p###p&=*=/a68=gExNNW-`Cf:kmpqu;xz{m}j~n~w~(|;yXv(qklrgGaUXoP5GZ?A7a0u+:&|$5#&#S%a)E.O4p<3D9LhUG^ue,jfottJx;{>}L~b~|~?|cz4vorcmuhSbhZSQyI?@z9022,='e$]#/#>%-(Q-D3O:^BXK%S`]7cxi^nvsXwVzi}+~R~~~R}+ziwVsXnvi^cx]7S`K%BX:^3O-D(Q%-#>#/$]'e,=2290@zI?QyZSbhhSmurcvoz4|c~?~|~b}L{>x;tJotjfe,^uUGLhD9<34p.O)E%a"),
	lettres(-0.9339430391394102, 7.11639473e-06, 3, "~~~~Y#~5v}po}Pi}3Y|rW|R6|4<{si{WB{9%zrEzJ%yybyG;xljx0GwKIvc>uvYu*{t92sF&rMWqU6p_Lok4nz7n1$mGhlcvl'vkM$jxIjL5j&AiaaiD{i-ihvUhf^hX7hKwh;Eh*]gtSg`7gG~g-5fjEfF1ezBeLrdwldADccvc%ub@xaYa`qt`(l_:u^Nd]f/]#{[AoZe:Z0^Y^9Y47XlZXMDX4?W|4WlYWa&WX4WS@WPMWNUWG`W?$W4<W&ZVq:VZXV@)U|BUV3U+LTV9S|jSAOR^{QwoQ1qPErOV%NdKMrnM'0L:<KP}JlrJ0HIT|I#kHR|H,FGfwGIDG1EFyQFi/FZRFNkFCzF58F#gEl:ET~E;9DyIDV%D.gC^CC+fBOtAp)A._@E0?X4>iO=ws='R</E;85:C#9P^8bu7xE76Z6Uz5{^5Io4zK4SE42K3r@3YW3E[34f3&'2t[2dh2PA2;82#^1dn1E00~-0UD0(_/Qu.w/.:W-UU,mR,%(+5r*Dc)Qm(Yv'co&nW%|#%0u$Es#`L###"),
	lettres(0.7440243807388406, 6.16559731e-06, 2, "/O*k'-$X#8#+$2&I)n.93[9l@[GwOPW/_]fim>s(wp{O}t~z~]|zy{ugpLj:cBZzS<KVD%<u6A0T+^'i$~#H#%#r%t)'-<2N8P?6FJM|U[^1eEl'q}v|zq}Q~p~m}Fz_vaqXkUdj]LTnM+EQ><7Y1],T(L%L#]###Y%F(@,C1D78=oD{LKT*[`c|jjprv'z2}*~b~x}k{>wVrblof3^zVCN^G#?b8t2i-O)3%{#u#&#E$x'_+M0=6#<LCPJxRUZ2bTiLodu+yK|Y~N~}~.{vxHshn)gV`JWuP3HRA-:43w.M){&R$6#,#6$S'$*[/94l;-B'IIQ%X_a+h.nRt+x`|)~5~~~G|Ly5tio<hxauYI"),
	lettres(133.27717600075397, 0.000104387342, 2, "~~~9}J|[{q{/zRz&yYy4xpxWxHxAxDxQxiy-yOyoz-z@zPz_zy{={e|9|n}H}{~J~j~x~k~1|pzcwotWqJnjlfk8j3i<hMghg2fhfMf7ese3c~b;`5^/[@YtXmX/WmWkX&XNX|YAYAXfWFUGS&P^NGLEJSHqGEF2E9DcD=CqC0A|@8>*;n9g7}6U5F4M3n3M3E3O3h4'4(3W2K0k.s-%+E)x(Z'I&H%_%0$t$k$k$l$i$g$`$S$D$6$'#t#d#S#E#;#6#;#J#h$6$i%D&'&b'>'v(M(z)=)L)I)7(t(L'|'M&~&X&9%x%Y%=%%$i$S$@$/#z#g#Q#<#,###$#2#O#{$T%2%s&S'1'i(@(m)2)E"),
	lettres(0.05155648984695677, 1.98141326e-06, 2, "//5M<xE?N@W^a(g.liqnv0ya|A~*~w~o}m{sy&uBprkbey_mUjLOCV;C4,.$)6%i#c###c%i)6.$4,;CCVLOUj_meykbpruBy&{s}m~o~w~*|Ayav0qnlig.a(W^N@E?<x5M//*)&B#~#&#K%9(H,z2k9nArJ`Sv^8dgjWostQxD{E}P~c~|~@|hz<vxrgmoh=b>YQP3G)>S6s0>*|&}$C#-#:$j'a+y1R8@@3HqR&[EcRiKnrs^w`zp}0~S~~~S}0zpw`s^nriKcR[ER&Hq@38@1R+y'a$j#:#-$C&}*|0>6s>SG)P3YQb>h=morgvxz<|h~@~|~c}P{ExDtQosjWdg^8SvJ`Ar9n2k,z(H%9"),
	lettres(0.7230939059119236, 1.61307064e-05, 2, "snn&g6_OV$M&D]>C8@2f-i)W&A$0#,#6$P&v*B.c3m9P?YEvNrWia+h_o<tpy9|I~B~~~B|Iy9tpo<h_a+WiNrEv?Y9P3m.c*B&v$P#6#,$0&A)W-i2f8@>CD]M&V$_Og6n&snxL{u~)~|~X|wy}unpNj(baYNPaGO@q:c4v/`+0'Q$u#E#%#q%n(q,q1a72=.CDK4T:]peglhrhw]{>}f~u~i}Bz`vgq^kJd7[3RNIBB,;v6%0_+}(1%A#X###X%A(1+}0_6%;vB,IBRN[3d7kJq^vgz`}B~i~u}f{>w]rhlheg]pT:K4CD=.721a,q(q%n#q#%#E$u'Q+0/`4v:c@qGOPaYNbaj(pNuny}|w"),
	lettres(-0.0043562136577688015, 2.12161287e-06, 2, "i>_UT6Iy@<7e12-.)t'H%[$H#^#5#$#&#;#i$Z%x'q*M-s2*9AB/K{V>aVk.sBy`}]~~}]y`sBk.aVV>K{B/9A2*-s*M'q%x$Z#i#;#&#$#5#^$H%['H)t-.127e@<IyT6_Ui>qoxW}'~y~.z_tjlucUXEN#D&:~39._++(?&;$p#v#B#)###0#S$7%A'#)A,I0>62>MGyR/]QgJp:wF|B~j~P{Uv.nZeQZKP(E|<d4b/M+g(m&[%*$(#J#,###,#J$(%*&[(m+g/M4b<dE|P(ZKeQnZv.{U~P~j|BwFp:gJ]QR/Gy>M620>,I)A'#%A$7#S#0###)#B#v$p&;(?++._39:~D&N#XEcUlutjz_"),
	lettres(0.513134993691653, 2.10446038e-05, 2, "0g7O?0GOP8Y-b(glm1r#v5y`|?~)~w~o}l{qy&uIq*l.fa`tWANMEk=U6(/S*5&9#n###n&9*5/S6(=UEkNMWA`tfal.q*uIy&{q}l~o~w~)|?y`v5r#m1glb(Y-P8GO?07O0g+1&w$3#&#S%^)=.C4`;~D+LdUV_FeTk)p/tZxE{C}N~c~|~?|gz;v{run2hvc8ZtR#I6@j8z2#,2'_$Z#/#>%+(K-93?:LBIJzSk]^dFi~o1siwbzo}.~R~~~R}.zowbsio1i~dF]^SkJzBI:L3?-9(K%+#>#/$Z'_,22#8z@jI6R#Ztc8hvn2ruv{z;|g~?~|~c}N{CxEtZp/k)eT_FUVLdD+;~4`.C)=%^"),
	lettres(-0.7308542009381734, 7.081604e-06, 3, "~~~~?.}Xw|r;|.){F9z`cy|By?+xbqx.*wVRw$=vMKux#uE~tqGt@6slHs;{rhmr8uqf2q6Tpcyp4>oaRo1Tn^>n-RmWkm&2lNikw_kB{jjmj5Bi[ei'+hM^guUgA$fj8f7Gebee2>d_yd1Yca<c4|bf^b<;aolaG2`|?`U.`/S_fH_@^^x,^R_^.G]fN]Ai[z0[UR[1jZioZDYY|$YV#Y0TXfXX?-Wt/WK^W#dVVdV.gUboU9}Tn8TEYSz*SQcS*KR_?R7=QlAQDGPyKPQEP*3O^sO6MNjwNB6Mv>MM/M$bLVvL-fK`/K5*JfUJ:RIj~I={HmJH?;GmNG>*Fk/F:cEfnE5WDa'D/ACYOC([BRmA~,ALY@xA@GD?sf?CK>pJ>@^=n)=>c<lP<=L;kS;<`:jl:;u9is9:b8h=88[7e_75B6ac60c5[@5*Q4T83~R3KH2tz2A51j716+0^v0*e/R[.{c.H#-q[->Y,h|,6l+b*+0o*]'*,e)Xm)*<(W*()0'VG'(k&V6&(Y%Ur%'y$Tg$&7#R@###"),
	lettres(0.489429288785155, 4.34896031e-06, 2, "3$-c)C&*#{#&#B$s'X+I0<6&<VC`K1RpZObtikp#uBy[|e~R~|~){oxAscn(gZ`SX(PFHiAF:M43.b*0&^$=#.#4$N&{*V/84o;5B5I^Q>X|aJhLnotCxr|5~;~~~C|Fy/tdo;h{a~YWQxJ<Bp;m5E/e*|':$`#:#*$.&D)i.73^9s@iH.OiWL_|g+m[s@x'{]}{~{~Y|tytubpJj<cI[*SMKlD>=26Z0k+p'w%+#K#$#n%o(~-92O8V?BF]N7Uw^OedlDr:w4{$}Y~r~j}AzWvZqUkWdp]WU#M@Ej>U7r1t,h(Z%V#a###U%@(;,?1D7==yE/LbTE[~d?k+q0v=zB}3~e~v}f{8wPr_lof8_)"),
	lettres(133.22944362464767, 0.000101763722, 2, "~~~u~i~]~O~@~/}w}_}C}(|l|Z|O|M|T|g}$}?}T}a}c}[}M};}'|r|h|f|j|s}#}2}>}>|}|*zLx2uSs$pyoKnGmYltl3kRjzjPj2iriJh`gDeQc<a$^{]9ZpYcXlX1WjWYWRWHW&V4TiRpPcN`LxKOJ=I;HJGlGEG.FxF]E~DmC$@j>G<5:B8l7Q6M5`5-4l4[4O473^2P0d.H+y)_'d&.$r#u#:###-#S$/$m%L%{&=&L&N&H&<&-%v%b%K%6%%$u$q$t%&%=%X%o%}&&&&&$%~%{%t%j%[%L%@%:%;%D%U%p&3&P&e&m&j&b&U&G&6%}%e%I%.$s$c$[$_$m%*%I%e%x&$&$%~%{%v%p%g"),
	lettres(-0.12940076647542673, 9.29596873e-06, 2, ">4=h<*9>5T2V1$0=/q/?.A,9(a#9##&o,(2991@VH(O#TfXWZ)X{U;OMIAIqH*E1DbE1EKFKHnLUPqTVWGYp[M]:]>[UYkVeVuZ)_~fMn0ssv<tfnrdbUtFc?AD^EoE^EnEODaCzC|E=GzKDOvTlY1][_|a'`V`)cXheo+vT|b~~}4w)l`^NM9B%F?G8F6E9CxAx?e=q<~=Z?^BBE;HUKZN4P5QIQXPNN%PHTnZoc4k_sYyZ|j|@wxokd_W<N[NGKWH2FIDGAR=}:,6;2e/L,@)/'>'?(M*,+^,[,Z+:(2)z/O61=EDqL@SGYW_9atb1_}Z]TxOaOIM8IuGlElBs?8;37-3E0%,t)h'V'B(E)z"),
	lettres(0.6402242569889132, 3.06693743e-05, 2, "TEQsN5IECG>,:I7u6%4H2[/_*h##$*,.67A,K{V7`Fh&mtqpsrs}r8njjPifgAcza}`S^v]l]k^t`IaRb#bCb=an`{_Z]NY0Y^^jdwl<t&z#}N~E|ax8p{gcbmf$f*e&d2bl`t^s]=[][z]m_Va`cHdTdxdEbYa'cqhZn[u<zw~2~~}By(qwhGa:d[e9dDcNb6`8]rZRXfWwX'XQXyYTYqYbXzWLTxQ)KcM'Q_XXazjsrsx||n~@}TzQuEnoiyi~hFf:e$cHa$]vY:U=Q6M#HNCM?K=.;s;&:#88530<(b(m/C8*AgKWT~^Pebk6nzpsq'o`m.jRj[iKgGe{dHb&^vZ3V-QzMgI>DK@.=Z<;;F"),
	lettres(0.12277943648768862, 9.58561694e-06, 2, "CcD4CAA&==9t7n6[5g4j3=0@+6###;)w1t9sA6GKL:OKP{PwORL~IVEUAzC[CkC+D8F,GhItM.QUVU[1`$cKf#g[hAh.fhctd*f}jknbqtqhnTi/a~X6MqBm=;AUC2CwDyE_F&FNGRI]LxP}V*[Va[eui2k9kkl(ogtAy,}L~~|Cvenoe$XCKUBKEXFLEzEMDhCYB@AAA5BDDoH$KROKS9VcYZ[c]Y[qY/]%b>h}p.vp{2|4z3uXnwfZ]+R;KDK8I*FUEKD6BC?~=>:V7z5K2r/}.3.//80m282y2@/h*;+w3J<LEcNCUu[o`nb^bB`-[=V?PrL8K~J?GpFKE8CD@y>.;78M5u3B0V.L.4/20b"),
	lettres(0.3994476279206331, 4.20020987e-05, 2, "WWYs^4bJgLkenVpNqss(tDvOyt~~~=xzqhiB`3UbLID&=18>5l5k85<`AqB`EBI(K,LUN1O6O-MoL%J`I{IHIBIjJ^L)NAQoQAL}F4=J3C+&&,%3(D/G9UDyJIFpFeGoHfJ2L2N7OkPEOzNyLxJOHDFvF>FkHdJCG,AK9q0i(R#j##&>-J7kCnKtH5GPHLIIJlLuOBQeSMT7T&SPR|R9QmQpRKSoV6Yq_j^NY,R2I0>Z46+a&,$3&%+93(;}B+B$CxFGGkITL.ODS(VvZd_OcFgUjilWmRn1nxp:rQv&{;{4vap<h_`6VHMjEw?O:~8f8g:h>,AFA;BbE*FeHKK%NAR/V-Z%^pbcfij7l4m7mu"),
	lettres(-0.750876613883871, 6.93616745e-06, 3, "~~~~N{~%s}_A}Bf|~0|RG{~({KRzxOzN1z-fyuYyrdy8yx0TvuVuV@t5frs+qY_pK@oJ'nWGmttmDKm#`lkol]Bl0[klWkR4k,Xj^+j3?ia,i)4hD[g]Kfxif=5e`Ae*`dULd)[c_%c>bc)UbShadR`ef_]d^QV]U`[p7[Cr[.][/{[GI[mb[nb[/GZeUZGOZ)&YjIYR^Y<:X~/X[ZX2+W_vW)-VK*Up,U<@Tk*TD6T(1SfTS&SR3FQ60P3AO9-NSkN(BMmoMm#N&>NL;N]eMvmMHhM'0LaQLASL'YKl3KS%K60JmAJ?xIlFI;HHeGH4&Gb_G8$FoMFP{F<cF2ZERbDZjCPlB:Y@zG?dF>]Z=iR=-;<aY<KY<GH<M`<EA;py;M);.M:df:@o:#~9hP9Sn9Ax90D8{,8k=8^*8H38'-7YA7-G6^C66o5t55`r5]H5'v4%Z2o]1T4067.t{-[],L@+I>*TO)oR);y(r6(Tf(8d'bi':V&vM&Po&-8%l2%Sx%A&%0<${h$k($Z5$LU$:8#v}#N=###"),
	lettres(0.5025176274084017, 4.36284982e-06, 2, "&Q&I%q$l#<##$n(.,>0l5-8O:<9W?AIES)[Dc#h)k`mmnBm'i^cy[#QJH,G(C9>';X:88k869C<C@^E>J#NyS`X,]FaXeciTnSsuxO|/~t~~}LzQuEm3a^S>M0TwX+Y(Y?X?V:SkQaP[PtR,TRWKZ2]S_XaIc*e#g{jOl9mDlJi>e9`)X#NTCL=<GtOUTtYF]f__`V`{aRbndvg<iUkomdo.p/pdpcoun(m}n1mvltk%gEbR]RWOQ|KJCl<*8o?mCjG-L<PoSzUcV;U}U'SMQ,MkJ|ICHHGZFPDbAn=O6y5|9C=8@SBqD3D_DFCTB6@G>-;P918e?ID,GTLDQ*T@V.VdVEUISvQcNXKVIoHpH$"),
	lettres(132.73600543329425, 0.000108127913, 2, "z/yiy<xix;www`wIw2vvv^vJvFv^vVv<v>vjwdy&zY|5}Y~X~~~j~#|p{a{U{,zRz?z5yyyNxawFuWsEq1oBm|lxl%k,j(hrhFhbi]k4m5n`nkm:j5f+aU]HZ&Y^XnX$WOW(V_V4UYTfSNQqP6NiMVLSKTJRIEHOHfI`K4M3NmO%MPJDF)A<<j9i978E7K6g645_5-4Q3c2R0s.m,X*V(o'D&-%%$.#J###T$^&;(I+*-q081k281R/o-P+()M);(b(('f'K'.&m&Q&5%t%S%4$u$e$]$T$I$;$,#}#|$6$>$<$P%+&&'<(b*-+C,8,X,E+`*Z)Y)B(l(.'f'I'+&k&O&5%v%W%8$x$d$Y$P$G"),
	lettres(-0.19924747691672623, 7.32435685e-06, 2, "{$v(rEovnTl`i^f(bH_$[)XyWwXJTnN7GHA3<-8e7M8p=*D4MsYXgWtZ~~{>zu{wxht(opk,e.^'UoOZJjG'DLB^A:@+?->L<&7q2T,S&O###z)s4VCTU|jDs>gD`HZqW/TgSHRMQ0NpKRGpCx@Y>H=>=(=M>I?6>0<)955r3G3p8)@DLY]BnwyimKcq[pUkPuM>JVH-E:AQ=$8]5%2D1+142P4r80<6@sBFB1@V>);:9<9P<kCNMKZ-iSwW~{vrs&o_i/b{^9YqWPUmTSSbSLT&T(S#QTP<O`P#QMT8XYY>W7TaR;PDO<ODP}TFYaa`ixr^zH~Ww,rAnvh{b]]pYKW2U[TLS[S>SeS|S%QVP<"),
	lettres(0.23497368114705705, 5.99174359e-05, 2, "r^nKj_gCd_ad^-Y6UDQrNyLmKcL#J)FyDkD4EAH1LUR<X|a5hSoUu|{E~~|]{Gz]wwt;pWlCg1`oXcQHJICw>:9N5H1p.[+e)-';&j's*n1{<8GuSt``kouLyLsvo{ljimg8d}be`$[MVtQTKREK?u;(6t3;0*-E+G*g+V-q38<5FyR=^_i_sTy,syoHkjhIeIbp`K]vYkU`PJJMD5=s7{2a.)*5'1%%#s#)##$&&I*?0s:$D`OqZtf=o_w>{1wxvUu:r<o4lVjEhPfie%c=aa`=^IZeWRT5Q)NILMKHKZJ*GTEpEMFXI3M1RCXQ`8g-mfs^x@ztw}v3tsr3o%lEj6hHfke0cNaq`I^f[.W}Tb"),
	lettres(0.00358479904752825, 1.40621249e-05, 2, "|8xZuBrVpDm`iteN`x[^WxU2SdT-Q,L0H>F;F7H-KcPdVj^MeJlGs.y?~,|`|a}?{ly3vKr|n4gv`RWlP:I'B_=-8<3x/w,9(e%z$e%='s/%9CD|P{]}iltJxxrro$l5iagdf5dgbk_nZZULODI(C8>-9^5c24/*,W+M,$.03b=&H)S]`<kmvM|BulpEl4hEe,bL`2]pYzU|PkJmDP>)8'2_-y)}&v$q#v#*##$.&h+'2<<3GGRw_-i_s9{5~~zpxpw%sMovm&jmi*g]f?e-d1cYbP`C]ZYaV|TmSMS:T`SBP9MtLzM_OzSeXf__f+l[roxD|b~mz|xLv]sDoelmjWhvgVfAe3d4cUb^`^]zZ("),
	lettres(0.657393265894596, 3.59993932e-05, 2, "7c=wC9G_K.NiR}W>[A_lbTdMeLe4fni=jok*i}gPcX^6VHNDED;o28)E##'8)F*e/;5,:d@gGcONWK_lf0kNobrzuQwYyDzr|'|h|i|$zCvEosg/[KN~A*3-,^5P;D?rCuG:J.LxP0T5Y,_Idyj$n;qatIv`xSz%{#{:zfyHv>pShN^LQ]D663-?5T<9A=EeIQL_ONRDUlZ*`0eOjZo>s<vSy2{8|m}v~X~|~~~P}D{Jwur9jQ`wTlHZ;|0<)o/71K3P8'<U@7C4E`GvJ,L;N:OxR-U2X[]'`0bbdTeWeSfwi&jEjZi[gEco^vW]P-Gb>k6).Z*>/02'4+84<k@NCGEjGtIzL&N%OiQiTdX.[T"),
	lettres(-0.5218963056033139, 6.69068077e-06, 3, "~~~~~~~~~~~~~~z~{V~sF~g1~Vh~EL~3z~$:}tW}o*}C)|Ow{E:z'7xTyvxSu8,sPlqkfp/$nWkm31k|:k#5j@.j0vizjiiRicwicwicwicwicwicwicwicwiaUiWXiI&i6Fh}phj=hZ3hS$h,ygBIfBUe1}cqDbLDa%[_[l^=S]*O['?Z8`Yd5YggYnuYtrYv.Yv.Yv.Yv.Yv.Yv.Yv.Yu{Yp_YdrYRtY>]Y)kXshXh;XVgW{=W,TV('TrBSV|R8MPvDO]7NLWMJzL[vL({L$@L+2L1eL3sL3sL3sL3sL3sL3sL3sL3sL3sL2)L*dKzOKjKKW)KDDK3lK((J~KJC`IH|H7&FnRE;*CZFAv,@4v>TJ<~E;YE:H.9N:8qM8h+8T/8DM8A48A48A48A48A48A48A48A48A48A08=i85X8)C7uz7d_7R17BM76j71<6c(5qB4hU3Kh1|}0F<.ed-%=+B+)e1(4S&n:%]E$az$$$#pz#^o#LV#F|#F|#F|#F|#F|#F|#F|#F|#F|#F|#D[#=B#1r###"),
	fixe(0.495),
	lettres(132.30579951457065, 0.000108473383, 2, "u'u'u'u'u'u?uuvawSxCy'yXyyz*zd{]|P}8}j~(~(}h}2|A{<z*xpw]v_vEutu<u'u'u'u'u'u'u'u'u8usvlwlxdyIytz*zu|.}A~F~~},xcrRkCd&]GWBTuT`T2SfS]S]S]S]S]S]S]S^T'TqUqVpWbX<XZY#Z4[K]Y^Q]^XwS+L#DP=N7s4c4@3r3E3636363636363636363C3u4c5Y6O787l8/8;95:A;K<I=2<p;-8=4c0b,^(z&($N$:#d#/#####################;#q$]%O&?'#'T'u(&(`)W*L+4+f,$,#+d+.*=)8(&&l%X$Y$A#p#8#####################3#e$M%?"),
	lettres(0.04635544447518365, 2.51850397e-07, 2, "|||||||||{{xxer>gzXjH+7B)p#6%Q.d<WL`]^kUv'|P~~~A{oy&wLwFwFz(~^~8|||||||||||||||||;xpq)ctPv<|+p#7$u+V5WAEMSXqcSk0pYs~uRu[u[wHzU|Z|||||||||||||||x{6u|kVZWFi38%e#J(=1?<nI7U2`_i+o<s=u@u[u[vpy{|A|||||||||||||||||||Kyjsfi=YIG[5p(2##'`3LCTT{f'rm{+~i~W|'y'wIwFwF{2~}}k|||||||||||||||||||{{xxer>gzXjH+7B)p#6%Q.d<WL`]^kUv'|P~~~A{oy&wLwFwFz(~^~8|||||||||||||||||||||<yWstjB"),
	lettres(0.8928888017694944, 1.23614026e-05, 2, "mkmkmkmkmikpg)_VTZHm<90Q'M#/$]*c4,?XKtWucglqs{y'|C~7~{~~~~}^x9pjmkmkmkmkmkmkmkmklLg7^<Q(Bh4E(k#0$8(Z/?7M@7HrPiWR]laGc.c9c9eGi_m*mkmkmkmkmkmkmkmcjac_WvJ7;>-f$i#<&L,J4<=)E~NBU][N`]buc9c9dchklWmkmkmkmkmkmkmkmkmkljhQa,UmI?;v/O&E##&&-s8~EoRy`,jNrZxI|1~6~}~~~~|tvioVmkmkmkmkmkmkmkmkmkmikpg)_VTZHm<90Q'M#/$]*c4,?XKtWucglqs{y'|C~7~{~~~~}^x9pjmkmkmkmkmkmkmkmkmkmklMh9a<Vj"),
	lettres(-0.0128021896068902, 4.35922291e-07, 2, "ZDZDZDZDZAWmR%J.A68>07)_%,#)#i&a+W2::OC~NDY.danCvK|4~t~~~~z;l__]ZDZDZDZDZDZDZDZDXYR5Ht>F4:+f%g#)#W%_)%-K2_8B>1C`HIKyMeMpMpP0U(YIZDZDZDZDZDZDZDZ9V@N;D#9>/`(5#n#/$['U+a0e6F<?B)G4K2MNMpMpOFT$XhZDZDZDZDZDZDZDZDZDY$ScK^B68`0%)-$W##$I(<.?6<?rJ^V*bMm&uv|1~x~~~~w{id]rZDZDZDZDZDZDZDZDZDZAWmR%J.A68>07)_%,#)#i&a+W2::OC~NDY.danCvK|4~t~~~~z;l__]ZDZDZDZDZDZDZDZDZDZDXZSFKnC%"),
	lettres(0.08414683183726604, 4.39075869e-05, 2, "C0C0C0C0C3EYK4S$].fWoPw(|K~w~)zVtnm7d7Y9NkDA:J1[*K%I#,####'+31?/C0C0C0C0C0C0C0C0DqK$T;`+k#t^{b~w~>{kwkr`lkfT`AYXTfQ4OJO?O?M%H8D(C0C0C0C0C0C0C0C;G%NtY8ePp0xh}~~p}&yStdnzh`b<[8U|Q|OaO?O?MkI9DcC0C0C0C0C0C0C0C0C0DKIVQO[*f4ofwb}*~~};x`q`hk^SROG:<N2m*w%K#(####)-5o@lC0C0C0C0C0C0C0C0C0C3EYK4S$].fWoPw(|K~w~)zVtnm7d7Y9NkDA:J1[*K%I#,####'+31?/C0C0C0C0C0C0C0C0C0C0DoIrQ@Z9"),
} }
local GRANDES: { Objet } = {}
for i, n in { "casque", "col", "torse", "ventre", "bassin", "g_epaule", "g_bras", "g_avantbras", "g_main", "g_cuisse", "g_mollet", "g_botte", "d_epaule", "d_bras", "d_avantbras", "d_main", "d_cuisse", "d_mollet", "d_botte" } do GRANDES[i] = objet("grande", "tower_arm_v_" .. n) end
local G_YEUX, G_TORSE = objet("grande", "tower_mac_lum_yeuxv", true), objet("grande", "tower_mac_lum_torsev", true)
local T_JASON = COUPES[2] - 0.12 -- il reparait dans l'armure, juste avant le changement de plan : ses gestes sont deja a jour
local BOTTES: { V } = { { -14.075, 0.305 }, { -14.655, 0.495 } } -- les deux berceaux
local REPERES: { [string]: M } = { -- orientation de quatre plaques au premier instant, pour verifier la pose
	casque_av = { -0.019999, -0, 0.9998, 2e-06, -1, 0, 0.9998, 2e-06, 0.019999 },
	torse_av = { 0.033756, 0.03224, 0.99891, -0.009157, -0.999428, 0.032566, 0.999388, -0.010246, -0.033442 },
	ventre_av = { 0.142924, -0.021811, 0.989493, -0.014959, -0.999691, -0.019875, 0.989621, -0.011961, -0.143206 },
	bassin_av = { 0.001728, 0.075783, 0.997123, 0.022733, 0.996864, -0.075803, -0.99974, 0.022798, 0 },
}
local palier = 1
local function palier_heure(): number -- meme regle que les lampes de la tour
	local h, m = call("CLOCK::GET_CLOCK_HOURS", "->i32"), call("CLOCK::GET_CLOCK_MINUTES", "->i32")
	local t = (if type(h) == "number" then h else 12) + (if type(m) == "number" then m else 0) / 60
	if t < 5.8 or t >= 19 then return 1 end
	if t < 6.5 or t >= 18.3 then return 2 end
	if t < 7.8 or t >= 17.2 then return 3 end
	return 4
end
local FORCES: V = { 1, 8, 64, 400 }
local function montrer(o: Objet, oui: boolean)
	if o.vu == oui or o.obj == nil then return end
	o.vu = oui
	call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", o.obj, oui)
end
local function lacher(o: Objet)
	if o.req > 0 then call("VISE::_CREATE_RELEASE", "u32->b", o.req); o.req = 0 end
end
local function oter(o: Objet)
	lacher(o)
	if existe(o.obj) then
		if o.colle then call("ENTITY::DETACH_ENTITY", "h,b,b->", o.obj, true, false) end
		call("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(o.obj :: string))
	end
	o.obj, o.t, o.essais, o.niv, o.vu, o.colle, o.libre = nil, 0, 0, 0, true, false, false
end
local function mettre(o: Objet, p: V, m: M) -- place et orientation dans le repere de la tour
	local h = o.obj
	if h == nil then return end
	if not o.libre then
		o.libre = true
		if o.colle then o.colle = false; call("ENTITY::DETACH_ENTITY", "h,b,b->", h, true, false) end
		call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", h, true)
	end
	local x, y, z = monde(p)
	local a, b, c = angles(mul({ cc, -ss, 0, ss, cc, 0, 0, 0, 1 }, m))
	call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", h, x, y, z, false, false, false, 0)
	call("ENTITY::SET_ENTITY_ROTATION", "h,v3,i32,b->", h, a, b, c, 2, true)
	montrer(o, true)
end
-- Demande les objets au jeu, dix a la fois, caches sous la terrasse ; renvoie combien sont la.
-- Le jeu s'arrete net au 401e objet cree par des scripts : la tour et cette scene se partagent PLAFOND places (memes chiffres dans tower.luau) et se disent ce qu'elles ont.
local PLACES, PLAFOND = "tower:places", 290
local tour_n, tour_t = 190, 0
local entree_n = 0 -- l'armure qui tombe du ciel (voltage_entree.luau)
local garage_n, garage_t = 0, 0 -- le garage de la scene du premier vol
pcall(vise.events.on, PLACES, function(m: any)
	if type(m) ~= "table" then return end
	if m.qui == "tour" then tour_n, tour_t = tonumber(m.n) or 0, 0 elseif m.qui == "garage" then garage_n, garage_t = tonumber(m.n) or 0, 0 elseif m.qui == "entree" then entree_n = tonumber(m.n) or 0 end
end)
local function compter(): number
	local n = 0
	for _, o in objets do
		if o.obj ~= nil then n += 1 end
		if o.req > 0 then n += 1 end
	end
	return n
end
local function dire_places(n: number, veut: boolean) pcall(vise.events.emit, PLACES, { qui = "armure", n = tostring(n), veut = if veut then "1" else "0" }) end
local function avancer(liste: { Objet }, pas: number): number
	local places = PLAFOND - tour_n - garage_n - entree_n - compter()
	local la, demandes = 0, 0
	for _, o in liste do if o.req > 0 then demandes += 1 end end
	for _, o in liste do
		if o.obj ~= nil and not existe(o.obj) then o.obj, o.niv, o.vu, o.colle, o.libre = nil, 0, true, false, false end
		if o.obj ~= nil and o.lum and o.niv ~= palier then oter(o) end -- l'heure a tourne : la meme lampe, plus forte ou plus douce
		if o.obj ~= nil then la += 1
		elseif o.req > 0 then
			o.t += pas
			local etat, h = call("VISE::_CREATE_RESULT", "u32->i32,h", o.req)
			if etat == 2 and vise.native.handle_valid(h) then
				lacher(o)
				o.obj, o.t, o.vu, o.colle, o.libre = h, 0, true, false, false
				call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", h, true)
				call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", h, false, false, false)
				call("ENTITY::SET_ENTITY_LOD_DIST", "h,i32->", h, 250)
				if o.cle ~= "porte" and o.cle ~= "porteur" then montrer(o, false) end
				la += 1
			elseif etat ~= 1 or o.t > 40 then
				lacher(o); o.t = 0
			end
		elseif o.essais < 5 and demandes < 10 and places > 0 then
			places -= 1
			o.essais += 1; demandes += 1; o.niv = palier; o.t = 0
			local x, y, z = monde({ -8, CY, ZA - 4 })
			local r = call("VISE::_CREATE_OBJECT_TRACKED", "u64,v3,b->u32", vise.mm3_64(if o.lum then o.nom .. "_" .. palier else o.nom), x, y, z, false)
			o.req = if type(r) == "number" then r else 0
			if o.essais == 5 then log(o.nom .. " : le jeu ne le cree pas") end
		end
	end
	return la
end
-- ===== les gestes de Jason, joues par VI-Emotes
local anim_pret, anim_essais, anim_t = false, 0, 0
local NOMS_CLIPS = {} :: { string }
for i = 1, #COUPES - 1 do NOMS_CLIPS[i] = "tower_desarme_" .. i end
local function emettre(m: { [string]: string }) pcall(vise.events.emit, EMO, m) end
local function hexa(h: string): string
	return (string.gsub(h, ".", function(c) return string.format("%02x", string.byte(c)) end))
end
vise.events.on("voltage:pose_status", function(m: any)
	if type(m) == "table" and m.cmd == "ready" and not anim_pret then anim_pret = true end
end)
local function membres_libres(ped: string, oui: boolean)
	call("PED::SET_PED_CAN_ARM_IK", "h,b->", ped, oui)
	call("PED::SET_PED_CAN_HEAD_IK", "h,b->", ped, oui)
	call("PED::SET_PED_CAN_PLAY_AMBIENT_ANIMS", "h,b->", ped, oui)
	call("PED::SET_PED_CAN_PLAY_AMBIENT_BASE_ANIMS", "h,b->", ped, oui)
	call("PED::SET_PED_CAN_PLAY_GESTURE_ANIMS", "h,b->", ped, oui)
end
-- Le jeu relance ses poses d'attente (bras croises, mains sur les hanches) par-dessus les gestes si on ne les bloque pas a chaque image : le coude se tordait et la peau sortait de l'armure (vu le 29/12). Deux reglages durables de Jason en plus, rendus a la fin.
local ATTENTES, attentes_avant = { 739, 903 }, {} :: { [number]: boolean }
local attentes_ped: string? = nil
local function rendre_attentes()
	local h = attentes_ped
	attentes_ped = nil
	if h == nil or not existe(h) then return end
	for _, n in ATTENTES do call("PED::SET_PED_CONFIG_FLAG", "h,i32,b->", h, n, attentes_avant[n] == true) end
end
local function tenir_gestes(ped: string)
	membres_libres(ped, false)
	if attentes_ped ~= ped then
		rendre_attentes()
		attentes_ped = ped
		for _, n in ATTENTES do attentes_avant[n] = call("PED::GET_PED_CONFIG_FLAG", "h,i32->b", ped, n) == true end
	end
	for _, n in ATTENTES do call("PED::SET_PED_CONFIG_FLAG", "h,i32,b->", ped, n, true) end
end
-- ===== la scene
type Scene = { etat: string, t: number, ok: number, robot: string, ped: string?, hex: string, plan: number, voix: number?, porte: boolean, rate: number, dz: number, dx: number, dy: number, da: number, but: V, cache: boolean, clip: number, vus: number, loin: number, x: number }
local scene: Scene? = nil
local noir, noir_but = 0, 0
local cam: number? = nil
local function rendre_camera()
	if cam == nil then return end
	local c = cam
	cam = nil
	call("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", false, false, 0, true, false, 0)
	call("CAMERA::SET_CAM_ACTIVE", "i32,b->", c, false)
	call("CAMERA::DESTROY_CAM", "i32,b->", c, false)
end
local function filmer(v: { number }, coupe: boolean): (number, number, number)
	local px, py, pz = monde({ v[83], v[84], v[85] })
	local bx, by, bz = monde({ v[86], v[87], v[88] })
	local wx, wy, wz = bx - px, by - py, bz - pz
	local l = math.sqrt(wx * wx + wy * wy + wz * wz)
	local a, c = math.asin(wz / l), math.atan2(-wx, wy)
	local vieille = cam
	if vieille == nil or coupe then -- une camera neuve par plan : le jeu coupe net
		local n = call("CAMERA::CREATE_CAMERA_WITH_PARAMS", "u32,v3,v3,f32,b,i32->i32", vise.joaat("DEFAULT_SCRIPTED_CAMERA"), px, py, pz, a, 0, c, v[89], true, 2)
		if type(n) == "number" and n ~= 0 then
			cam = n
			call("CAMERA::SET_CAM_ACTIVE", "i32,b->", n, true)
			if vieille ~= nil then
				call("CAMERA::SET_CAM_ACTIVE", "i32,b->", vieille, false)
				call("CAMERA::DESTROY_CAM", "i32,b->", vieille, false)
			end
			call("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", true, false, 0, true, false, 0)
		end
	end
	if cam ~= nil then
		call("CAMERA::SET_CAM_COORD", "i32,v3,b->", cam, px, py, pz, false)
		call("CAMERA::SET_CAM_ROT", "i32,v3,i32,b->", cam, a, 0, c, 2, false)
		call("CAMERA::SET_CAM_FOV", "i32,f32->", cam, v[89])
	end
	return px + wx / l, py + wy / l, pz + wz / l
end
local function lampe(p: V, r: number, g: number, b: number, portee: number, force: number)
	local x, y, z = monde(p)
	call("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", x, y, z, r, g, b, portee, force * FORCES[palier])
end
-- Les plaques sont dessinees dans le repere de l'os vu par Blender ; celui du jeu est tourne d'un quart de tour autour de l'os.
local QUARTS: V = { math.pi / 2, 0, -math.pi / 2, math.pi }
local quart = math.clamp(math.floor(tonumber(vise.storage.get("quart") or 1) or 1), 1, 4)
local function coller(o: Objet, ped: string)
	local h = o.obj
	if h == nil or o.os == nil then return end
	local os = call("PED::GET_PED_BONE_INDEX", "h,u32->i32", ped, vise.joaat(o.os))
	if type(os) ~= "number" or os < 0 then log((o.os :: string) .. " : os introuvable"); return end
	local q = rx(QUARTS[quart])
	local d, m: M = { 0, 0, 0 } :: V, q
	if o == COEUR or o == COEUR_L then d, m = plus(d, q, COEUR_D), mul(q, COEUR_R) end
	local a, b, c = angles(m)
	call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", h, false)
	call("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", h, ped, os, d[1], d[2], d[3], a, b, c, false, false, false, false, 2)
	o.colle, o.libre = true, false
end
local function coller_tout(ped: string)
	for _, q in PLAQUES do coller(q.o, ped) end
	for _, o in { COEUR, COEUR_L, YEUX, TORSE } do coller(o, ped) end
end
-- L'ecart, en degres, entre une plaque dans le jeu et la ou le calcul la voit.
local function ecart(q: Plaque, m: M): number?
	local h = q.o.obj
	local x0, y0, z0 = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", h, 0, 0, 0)
	local x1, y1, z1 = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", h, 1, 0, 0)
	local x2, y2, z2 = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", h, 0, 1, 0)
	if type(x0) ~= "number" or type(x1) ~= "number" or type(x2) ~= "number" then return nil end
	local w = mul({ cc, -ss, 0, ss, cc, 0, 0, 0, 1 }, m)
	local a = (x1 - x0) * w[1] + (y1 - y0) * w[4] + (z1 - z0) * w[7]
	local b = (x2 - x0) * w[2] + (y2 - y0) * w[5] + (z2 - z0) * w[8]
	return math.deg(math.acos(math.clamp(math.min(a, b), -1, 1)))
end
local function porter(s: Scene, x: number, z: number) -- amene Jason a cet endroit, tourne vers l'interieur
	s.x = x
	local ped = s.ped :: string
	if s.porte then
		local h = PORTEUR.obj
		local px, py, pz = monde({ x + s.dx, CY + s.dy, z + s.dz - 4 })
		call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", h, px, py, pz, false, false, false, 0)
		call("ENTITY::SET_ENTITY_HEADING", "h,f32->", h, CAP + math.pi / 2 + s.da)
	else
		local px, py, pz = monde({ x + s.dx, CY + s.dy, z + s.dz })
		call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", ped, px, py, pz, false, false, false, 0)
		call("ENTITY::SET_ENTITY_HEADING", "h,f32->", ped, CAP + math.pi / 2 + s.da)
		call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", ped, 0, 0, 0)
	end
end
local function accrocher(s: Scene)
	local ped, h = s.ped :: string, PORTEUR.obj
	s.porte = false
	if h == nil then return end
	call("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", ped, h, -1, 0, 0, 4, 0, 0, 0, false, false, false, false, 2)
	s.porte = call("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY", "h,h->b", ped, h) == true
	if not s.porte then s.rate += 1 end
end
local function cacher(s: Scene, oui: boolean)
	if s.cache == oui or s.ped == nil then return end
	s.cache = oui
	call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", s.ped, not oui)
end
local function dessiner(v: { number }, t: number) -- toutes les machines et les plaques deja parties
	local anneau = t > 1.75 and t < 21.35
	local ax = v[3]
	local pinces = {} :: { { p: V, m: M } }
	local c0: V = { ax, CY, ZA + HA }
	for k = 1, 3 do
		local r = rx(-math.rad(v[3 + k]))
		for j = 1, 2 do
			local i = (k - 1) * 2 + j
			if anneau then
				local m = if j == 1 then r else mul(DEMI, r)
				mettre(SEGMENTS[i], c0, m); mettre(LUEURS[i], c0, m)
			else montrer(SEGMENTS[i], false); montrer(LUEURS[i], false) end
		end
	end
	for b, k in BRAS do
		local a = math.rad(v[3 + k[2]] + k[3])
		local i = 7 + (b - 1) * 12
		local h, w, g = tourne(v[i], v[i + 1], v[i + 2], v[i + 3]), tourne(v[i + 4], v[i + 5], v[i + 6], v[i + 7]), tourne(v[i + 8], v[i + 9], v[i + 10], v[i + 11])
		local p1: V = { ax + XBR, CY + k[1] * RB * math.sin(a), ZA + HA + RB * math.cos(a) }
		local p2 = plus(p1, h, { 0, 0, L1 })
		local p3 = plus(p2, w, { 0, 0, L2 })
		pinces[b] = { p = p3, m = g }
		local o = MEMBRES[b]
		if anneau then mettre(o[1], p1, h); mettre(o[2], p2, w); mettre(o[3], p3, g) else for j = 1, 3 do montrer(o[j], false) end end
	end
	local marche = t < COUPES[2]
	if marche then
		local g = lire(GRANDE, t)
		for i, o in GRANDES do
			local j = (i - 1) * 7
			local p: V, m = { g[j + 1], g[j + 2], g[j + 3] }, tourne(g[j + 4], g[j + 5], g[j + 6], g[j + 7])
			mettre(o, p, m)
			if i == 1 then mettre(G_YEUX, p, m) elseif i == 3 then mettre(G_TORSE, p, m) end
		end
	else
		for _, o in GRANDES do montrer(o, false) end
		montrer(G_YEUX, false); montrer(G_TORSE, false)
	end
	for _, q in PLAQUES do
		if marche then montrer(q.o, false)
		elseif t >= q.tf then montrer(q.o, false)
		elseif t >= q.to then
			if q.bras > 0 then local g = pinces[q.bras]; mettre(q.o, plus(g.p, g.m, q.d), mul(g.m, q.r))
			else mettre(q.o, { q.d[1], q.d[2], q.d[3] + v[79] }, q.r) end
		elseif q.o.colle then montrer(q.o, true) end
	end
	montrer(YEUX, not marche and t < T_YEUX and YEUX.colle)
	montrer(TORSE, not marche and t < T_TORSE and TORSE.colle)
	local nu = t > T_TORSE - 0.1
	montrer(COEUR, nu and COEUR.colle); montrer(COEUR_L, nu and COEUR_L.colle)
	local ouv = v[80]
	for i, c in { 1, -1 } do mettre(PORTES[i], { TRAPPE_X, CY + c * (0.45 + 0.90 * ouv), ZA + 0.004 - 0.05 * math.min(1, ouv * 12) }, if c > 0 then UN else DEMI) end
	local bas = t >= COUPES[6]
	local z = ZA - 0.012 + v[79]
	if bas then mettre(PLATEAU, { TRAPPE_X, CY, z }, UN); mettre(PLATEAU_L, { TRAPPE_X, CY, z }, UN) else montrer(PLATEAU, false); montrer(PLATEAU_L, false) end
	for i = 1, 2 do
		local e = BOTTES[i]
		for j, c in { 1, -1 } do
			local o = MACHOIRES[(i - 1) * 2 + j]
			local r = rx(-(1 - v[80 + i]) * 1.5)
			if bas then mettre(o, { e[1] + 0.02, e[2] + c * 0.135, z + 0.004 }, if c > 0 then mul(DEMI, r) else r) else montrer(o, false) end
		end
		if bas then mettre(EMPREINTES[i], { e[1], e[2], z + 0.008 }, UN) else montrer(EMPREINTES[i], false) end
	end
end
local function eclairer(v: { number }, t: number)
	local x, z = v[1], v[2] - 1
	lampe({ x - 1.7, CY - 1.1, z + 2.1 }, 255, 236, 214, 5, 115)
	lampe({ x - 1.3, CY + 1.5, z + 0.7 }, 200, 220, 255, 4, 40)
	if t >= COUPES[9] then lampe({ x + 1.7, CY + 1.3, z + 2.2 }, 255, 222, 190, 5, 70) end
	if t > 1.75 and t < 21.35 then lampe({ v[3], CY, ZA + 2.75 }, 70, 150, 255, 4.5, 40) end
	if t >= COUPES[6] then lampe({ TRAPPE_X, CY, ZA + 0.25 + v[79] }, 70, 150, 255, 2.6, 22) end
end
local function finir(raison: string, entiere: boolean, dechargement: boolean?)
	local s = scene
	if s == nil then return end
	scene = nil
	rendre_camera()
	pcall(vise.events.emit, "tower_armure:scene", { on = "0" })
	if s.voix ~= nil and not entiere then pcall(vise.audio.stop, s.voix) end
	call("MAP::_SET_SHOW_MINIMAP_OVERRIDE", "b->", true)
	if s.ped ~= nil then
		emettre({ cmd = "stop", ped = s.hex })
		if existe(s.ped) then
			if s.porte then call("ENTITY::DETACH_ENTITY", "h,b,b->", s.ped, true, true) end
			cacher(s, false)
			rendre_attentes()
			membres_libres(s.ped, true)
			call("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", s.ped, false)
			-- partie rechargee ou voyage rapide : il est ailleurs, on ne le touche pas
			local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", s.ped, true)
			if type(x) == "number" and s.plan > 0 then
				local lx, ly, lz = local_tour(x, y, z)
				if math.abs(lx) < 40 and math.abs(ly) < 40 and math.abs(lz - ZA) < 12 then
					local v = lire(PLANS[s.plan], s.t)
					s.porte, s.dz, s.dx, s.dy, s.da = false, 0.02, 0, 0, 0
					porter(s, v[1], v[2])
				end
			end
		end
	end
	for _, o in objets do if o.cle ~= "porte" then oter(o) end end
	for i, c in { 1, -1 } do mettre(PORTES[i], { TRAPPE_X, CY + c * 0.45, ZA + 0.004 }, if c > 0 then UN else DEMI) end
	noir_but = 0
	if dechargement then noir = 0 end
	log(string.format("scene finie (%s) a %.1f s%s", raison, s.t, if s.rate > 0 then string.format(", Jason porte image par image (%d essais)", s.rate) else ""))
end
local function demarrer(robot: string)
	scene = { etat = "noir", t = 0, ok = 0, robot = robot, ped = nil, hex = "", plan = 0, voix = nil, porte = false, rate = 0, dz = 0, dx = 0, dy = 0, da = 0, but = { 0, 0, 0, 0 }, cache = false, clip = 0, vus = 0, loin = 0, x = 0 }
	noir_but = 1
	pcall(vise.events.emit, "tower_armure:scene", { on = "1" })
	log("scene demandee : on attend Jason")
end
local function jouer_clip(s: Scene, n: number)
	s.clip = 0
	emettre({ cmd = "play", clip = NOMS_CLIPS[n], ped = s.hex, loop = "0", hold = "1", blend = if s.etat == "joue" and n > 1 then "0.05" else "0" })
end
local function installer(s: Scene, ped: string)
	s.etat, s.t, s.ped, s.hex, s.plan = "cale", 0, ped, hexa(ped), 1
	tenir_gestes(ped)
	call("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", ped, true)
	call("MAP::_SET_SHOW_MINIMAP_OVERRIDE", "b->", false)
	local v = lire(PLANS[1], 0)
	s.porte = true
	porter(s, v[1], v[2])
	accrocher(s)
	porter(s, v[1], v[2])
	jouer_clip(s, 1)
	coller_tout(ped)
	filmer(v, false)
end
-- Dans le jeu, Jason ne tombe pas pile ou le calcul le voit (quelques centimetres a cote, un peu de travers) : on compare son bassin et ses hanches au calcul et on corrige en douceur.
local function point_os(ped: string, nom: string): V?
	local os = call("PED::GET_PED_BONE_INDEX", "h,u32->i32", ped, vise.joaat(nom))
	if type(os) ~= "number" or os < 0 then return nil end
	local x, y, z = call("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, os)
	if type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number" then return nil end
	local a, b, c = local_tour(x, y, z)
	return { a, b, c }
end
local function recaler(s: Scene, dt: number, vite: boolean)
	local ped = s.ped :: string
	local wx, wy, wz = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
	local b, l, r = point_os(ped, "SKEL_Pelvis"), point_os(ped, "SKEL_L_Thigh"), point_os(ped, "SKEL_R_Thigh")
	if b == nil or l == nil or r == nil or type(wx) ~= "number" or type(wy) ~= "number" or type(wz) ~= "number" then return end
	local px, py, pz = local_tour(wx, wy, wz)
	local k = if vite then 0.5 else math.min(1, dt * 1.5)
	local ez, ex, ey = s.but[1] - (b[3] - pz), s.but[2] - (b[1] - px), s.but[3] - (b[2] - py)
	local ea = math.rad(s.but[4]) - math.atan2(l[2] - r[2], l[1] - r[1])
	ea = (ea + math.pi) % (2 * math.pi) - math.pi
	if math.abs(ez) < 0.3 then s.dz += (ez - s.dz) * k end
	if math.abs(ex) < 0.25 and math.abs(ey) < 0.25 then s.dx += (ex - s.dx) * k; s.dy += (ey - s.dy) * k end
	if math.abs(ea) < 0.4 then s.da = math.clamp(s.da + ea * k, -0.35, 0.35) end
end
local function verifier(s: Scene) -- pendant l'ecran noir : les plaques sont-elles dans le bon sens ?
	local l = {} :: { number }
	for _, q in PLAQUES do
		local m = REPERES[q.nom]
		if m ~= nil then local e = ecart(q, m); if e ~= nil then l[#l + 1] = e end end
	end
	if #l == 0 then log("plaques : sens non mesure"); s.vus = 9; return end
	table.sort(l)
	local e = l[(#l + 1) // 2]
	if e < 40 then
		s.vus = 9
		vise.storage.set("quart", quart)
		log(string.format("plaques en place, ecart %.0f degres (quart %d), Jason recale de %.1f / %.1f / %.1f cm et %.1f degres", e, quart, s.dx * 100, s.dy * 100, s.dz * 100, math.deg(s.da)))
	else
		s.vus += 1
		log(string.format("plaques de travers de %.0f degres (quart %d)", e, quart))
		if s.vus < 5 then
			quart = quart % 4 + 1
			for _, q in PLAQUES do if q.o.obj ~= nil then call("ENTITY::DETACH_ENTITY", "h,b,b->", q.o.obj, true, false) end end
			for _, o in { COEUR, COEUR_L, YEUX, TORSE } do if o.obj ~= nil then call("ENTITY::DETACH_ENTITY", "h,b,b->", o.obj, true, false) end end
			coller_tout(s.ped :: string)
			s.t = 0.2
		end
	end
end
local ped_joue: string?, modele: string = nil, ""
local entree_avant, suppr_avant = true, true
local function suivre(s: Scene, dt: number, ped: string)
	s.t += dt
	if s.etat == "noir" then
		if ped ~= s.robot and modele == JASON then
			s.ok += dt
			if s.ok > 0.45 and noir >= 1 then installer(s, ped) end
		else
			s.ok = 0
			if s.t > 7 then finir(if ped == s.robot then "le robot n'a pas rendu la place a Jason" else "ce n'est pas Jason", false) end
		end
		return
	end
	if ped ~= s.ped then finir("changement de personnage", false); return end
	if call("ENTITY::IS_ENTITY_DEAD", "h->b", ped) == true then finir("Jason est mort", false); return end
	tenir_gestes(ped)
	-- le jeu l'a emmene ailleurs (voyage rapide, partie rechargee) : on ne le ramene pas de force
	local qx, qy = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
	if s.etat == "joue" and type(qx) == "number" and type(qy) == "number" then
		local lx, ly = local_tour(qx, qy, 0)
		if math.abs(lx - s.x) > 6 or math.abs(ly - CY) > 6 then
			s.loin += dt
			if s.loin > 0.3 then finir("Jason n'est plus sur la terrasse", false) end
			return
		end
		s.loin = 0
	end
	if s.porte and call("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY", "h,h->b", ped, PORTEUR.obj) ~= true then
		if s.rate < 4 then accrocher(s) else s.porte = false end
	end
	if s.etat == "cale" then
		local v = lire(PLANS[1], 0)
		porter(s, v[1], v[2])
		s.clip += dt
		local w = lire(PLANS[1], s.clip)
		s.but = { w[90], w[91] - w[1], w[92] - CY, w[93] } -- le geste avance deja derriere l'ecran noir
		dessiner(v, 0)
		filmer(v, false)
		if s.t > 0.25 then recaler(s, dt, true) end
		if s.t > 0.55 and s.vus < 5 then verifier(s); return end
		if s.t < 0.7 then return end
		s.etat, s.t = "joue", 0
		cacher(s, true)
		jouer_clip(s, 1)
		local x, y, z = filmer(v, false)
		local perso = false
		for _, f in { SON_PERSO, SON } do
			local bon, voix = pcall(vise.audio.play_at, f, x, y, z, { near = 9, far = 120, volume = 0.5 })
			if bon and type(voix) == "number" then s.voix = voix; perso = f == SON_PERSO; break end
		end
		noir_but = 0
		log("scene lancee" .. (if s.voix == nil then " (sans son)" elseif perso then " (son personnel)" else ""))
	end
	local entree = vise.input.is_key_down(ENTREE) == true
	local ok, rond = pcall(vise.input.pad_is_down, "B")
	entree = entree or (ok and rond == true)
	local passer = entree and not entree_avant
	entree_avant = entree
	if passer then noir = 1; finir("passee", false); return end
	if s.t >= FIN then noir = 1; finir("complete", true); return end
	noir_but = if s.t > FIN - 0.35 then 1 else 0
	local n = s.plan
	while n < #PLANS and s.t >= COUPES[n + 1] do n += 1 end
	local coupe = n ~= s.plan
	s.plan = n
	if not s.cache then recaler(s, dt, false) end
	if s.t >= T_JASON then cacher(s, false) end
	local v = lire(PLANS[n], s.t)
	s.but = { v[90], v[91] - v[1], v[92] - CY, v[93] }
	if coupe then jouer_clip(s, n) end
	porter(s, v[1], v[2])
	dessiner(v, s.t)
	eclairer(v, s.t)
	local x, y, z = filmer(v, coupe)
	if s.voix ~= nil then pcall(vise.audio.move, s.voix, x, y, z) end
end
local attente, sans, dit, pret, aide = 0, 0, false, false, false
local autre_film = 0 -- secondes : la scene du premier vol (voltage_armure) est en cours, on ne dit et ne fait rien
pcall(vise.events.on, "voltage_film:etat", function(m: any) if type(m) == "table" then autre_film = if m.en_cours == "1" then 300 else 0 end end)
-- l'armure mise avec VISE seul (voltage_telephone.luau) : nil = il n'est pas la, vrai = tu la portes, faux = tu viens de demander a l'enlever
local corps: boolean? = nil
pcall(vise.events.on, "voltage:armure", function(m: any) if type(m) == "table" then corps = m.robot == "1" end end)
local depuis_aide = 99 -- secondes depuis que le message SUPPR etait affiche
local portes_la, tete_t = false, 0
local dire_t = 0
vise.on_tick(function(dt: number)
	langue.tic(dt)
	if not tout_lu then tout_lu = decoder() end
	local s = scene
	noir = if noir < noir_but then math.min(noir_but, noir + dt / 0.18) else math.max(noir_but, noir - dt / 0.45)
	depuis_aide = if aide then 0 else depuis_aide + dt
	autre_film = math.max(autre_film - dt, 0)
	tour_t += dt
	garage_t += dt
	if garage_t > 5 then garage_n = 0 end
	if tour_t > 5 then tour_n = 0 end -- la tour n'est pas la
	dire_t += dt
	if dire_t >= 0.25 then dire_t = 0; dire_places(compter(), dit) end
	local ped = call("PLAYER::PLAYER_PED_ID", "->h")
	if not vise.native.handle_valid(ped) then
		if s ~= nil and s.etat ~= "noir" then finir("plus de personnage", false) end
		return
	end
	if ped ~= ped_joue or (s ~= nil and s.etat == "noir") then
		local ancien, robot_avant = ped_joue, modele == ROBOT
		ped_joue = ped
		local m = call("ENTITY::GET_ENTITY_MODEL", "h->u64", ped)
		modele = if type(m) == "string" then string.upper(m) else ""
		-- VicePeds garde la touche SUPPR pour lui, on ne la voit pas : c'est l'echange robot -> Jason sur la piste qui lance la scene
		if s == nil and robot_avant and ancien ~= nil and ancien ~= ped and pret and depuis_aide < 1 and corps ~= true then -- corps vrai : Jason n'est la que le temps d'une sauvegarde
			if modele == JASON then
				aide, noir = false, 1
				demarrer(ancien)
				return
			end
			log("personnage inconnu apres le robot : " .. modele)
		end
	end
	if s ~= nil then suivre(s, dt, ped); return end
	local suppr = vise.input.is_key_down(SUPPR) == true
	local appui = suppr and not suppr_avant
	suppr_avant = suppr
	if aide and pret and appui and corps ~= true then
		aide = false
		demarrer(ped)
		return
	end
	attente -= dt
	if attente > 0 then return end
	local pas = 0.1 - attente
	attente = 0.1
	aide = false
	local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
	if type(x) ~= "number" or (x == 0 and y == 0) then return end
	local lx, ly, lz = local_tour(x, y, z)
	local d = math.sqrt((lx - 2) ^ 2 + (ly - CY) ^ 2)
	if not anim_pret and d < 400 and anim_essais < 60 then
		anim_t -= pas
		if anim_t <= 0 then anim_t = 2; anim_essais += 1; emettre({ cmd = "hello" }) end
	end
	-- les deux portes de la trappe restent la tant qu'on est dans le coin
	if d < 260 then
		if avancer(PORTES, pas) == 2 and not portes_la then
			portes_la = true
			for i, c in { 1, -1 } do mettre(PORTES[i], { TRAPPE_X, CY + c * 0.45, ZA + 0.004 }, if c > 0 then UN else DEMI) end
		elseif not existe(PORTES[1].obj) or not existe(PORTES[2].obj) then portes_la = false end
	elseif d > 320 and (PORTES[1].obj ~= nil or PORTES[2].obj ~= nil or PORTES[1].req > 0 or PORTES[2].req > 0) then
		for _, o in PORTES do oter(o) end
		portes_la = false
	end
	-- les machines et les plaques : seulement quand le robot est pres de la terrasse
	local robot = modele == ROBOT
	local en_haut = lz > 135.5 and lz < 144 and lx > -40 and lx < 0 and math.abs(ly) < 20 -- au dernier etage, ses meubles prennent les places de la scene
	local film = autre_film > 0
	if film then sans = math.max(sans, 6) end -- ses 96 pieces et la tour depassaient les 400 objets du jeu : il plantait
	if film or not robot or en_haut or d > LOIN or lz < ZA - 60 or lz > ZA + 140 then
		pret = false
		sans += pas
		if sans > 6 and dit then
			dit = false
			for _, o in objets do if o.cle ~= "porte" then oter(o) end end
			log("machines rangees")
		end
		return
	end
	sans = 0
	if d > PRES and not dit then return end
	if not dit then
		dit = true
		for _, o in objets do o.essais = 0 end
		emettre({ cmd = "preload", clips = table.concat(NOMS_CLIPS, ",") })
	end
	palier = palier_heure()
	local la = avancer(objets, pas)
	if la == #objets and tout_lu and not pret then log(string.format("%d pieces pretes", la)) end
	pret = la == #objets and tout_lu
	if not pret or not anim_pret then return end
	if math.sqrt((lx - PISTE[1]) ^ 2 + (ly - PISTE[2]) ^ 2) > PISTE[3] or math.abs(lz - ZP - 1.05) > 0.9 then return end
	local v = call("ENTITY::GET_ENTITY_SPEED", "h->f32", ped)
	aide = autre_film <= 0 and type(v) == "number" and v < 3 and call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", ped, true, false, false) == false
end)
local bandes = 0
vise.ui.on_hud(function()
	local s = scene
	if s == nil and noir <= 0 and bandes <= 0 and not aide then return end
	local w, h = vise.ui.viewport_size()
	local u = h / 1080
	local film = s ~= nil and s.etat == "joue"
	bandes = math.clamp(bandes + (if film then 0.08 else -0.08), 0, 1)
	local y = math.max(0, (h - w / 2.39) / 2) * bandes
	if y >= 1 then
		vise.ui.draw_rect(0, 0, w, y, 0, 0, 0, 1, 0)
		vise.ui.draw_rect(0, h - y, w, y, 0, 0, 0, 1, 0)
	end
	local function ligne(t: string, py: number, px: number, a: number)
		vise.ui.draw_text_px(w / 2 + px * 0.07, py + px * 0.07, t, px, 0, 0, 0, a * 0.7, 1, 1)
		vise.ui.draw_text_px(w / 2, py, t, px, 0.93, 0.97, 1, a, 1, 1)
	end
	if film and s ~= nil and s.t > 0.8 and s.t < 4 then ligne(langue.t("ENTREE ou ROND : passer"), h - math.max(y * 0.5 + 9 * u, 40 * u), 18 * u, 0.6) end
	if aide and noir <= 0 then ligne(langue.t(if corps == true then "TRIANGLE / Y (ou F) maintenu : enlever l'armure" else "SUPPR : enlever l'armure"), 905 * u, 24 * u, 0.92) end
	if noir > 0 then vise.ui.draw_rect(0, 0, w, h, 0, 0, 0, noir, 0) end
end)
vise.on_unload(function(raison)
	if raison == "shutdown" then return end
	finir("script recharge", false, true)
	for _, o in objets do oter(o) end
	dire_places(0, false)
end)
log("pret : pose-toi en robot sur la piste de la tour, puis enleve l'armure")
