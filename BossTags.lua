-- Which bosses are rare spawns ("rare") and which are optional / summoned / event bosses ("opt").
-- Keyed by boss name as shown in the sidebar. Bosses not listed are normal bosses.
local _, T = ...
local R, O = "rare", "opt"
T.BossTags = {
	-- Wailing Caverns
	["Deviate Faerie Dragon"] = R, ["Mutanus the Devourer"] = O,
	-- Deadmines
	["Miner Johnson"] = R,
	-- Shadowfang Keep
	["Deathsworn Captain"] = R,
	-- Blackfathom Deeps
	["Lorgus Jett"] = R,
	-- Stockade
	["Bruegal Ironknuckle"] = R,
	-- Gnomeregan
	["Dark Iron Ambassador"] = R,
	-- Razorfen Kraul
	["Earthcaller Halmgar"] = R, ["Blind Hunter"] = R,
	-- Scarlet Monastery
	["Azshir the Sleepless"] = R, ["Fallen Champion"] = R, ["Ironspine"] = R,
	-- Razorfen Downs
	["Ragglesnout"] = R, ["Henry Stern"] = O,
	-- Zul'Farrak
	["Zerillis"] = R, ["Dustwraith"] = R, ["Sandarr Dunereaver"] = R, ["Gahz'rilla"] = O,
	-- Maraudon
	["Meshlok the Harvester"] = R, ["The Nameless Prophet"] = O, ["Kolk"] = O, ["Gelk"] = O, ["Magra"] = O,
	-- Sunken Temple
	["Atal'alarion"] = O, ["Avatar of Hakkar"] = O,
	-- Blackrock Depths (Ring of Law picks one or two at random)
	["Pyromancer Loregrain"] = R, ["Panzor the Invincible"] = R, ["Warder Stilgiss"] = R, ["Verek"] = R,
	["Gorosh the Dervish"] = O, ["Grizzle"] = O, ["Eviscerator"] = O, ["Ok'thor the Breaker"] = O,
	["Anub'shiah"] = O, ["Hedrum the Creeper"] = O,
	-- Lower Blackrock Spire
	["Burning Felguard"] = R, ["Spirestone Butcher"] = R, ["Spirestone Battle Lord"] = R,
	["Spirestone Lord Magus"] = R, ["Bannok Grimaxe"] = R, ["Crystal Fang"] = R, ["Ghok Bashguud"] = R,
	["Urok Doomhowl"] = O,
	-- Upper Blackrock Spire
	["Jed Runewatcher"] = R,
	-- Dire Maul
	["Tsu'zee"] = R, ["Lord Hel'nurath"] = O,
	-- Scholomance
	["Kirtonos the Herald"] = O, ["Death Knight Darkreaver"] = O,
	-- Stratholme
	["Skul"] = R, ["Hearthsinger Forresten"] = R, ["Stonespine"] = R,
	["Postmaster Malown"] = O, ["Black Guard Swordsmith"] = O, ["Crimson Hammersmith"] = O,
	-- Scourge invasion / tier 0.5 summons (shown as lists)
	["Sever"] = O, ["Scorn"] = O, ["Lady Falther'ess"] = O, ["Revanchion"] = O, ["Lord Blackwood"] = O, ["Balzaphon"] = O,
	-- Zul'Gurub (Edge of Madness rotates; Gahz'ranka is fished up)
	["Gri'lek"] = O, ["Hazza'rah"] = O, ["Renataki"] = O, ["Wushoolay"] = O, ["Gahz'ranka"] = O,
	-- Ruins of Ahn'Qiraj
	["Moam"] = O, ["Buru the Gorger"] = O, ["Ayamiss the Hunter"] = O,
	-- Temple of Ahn'Qiraj
	["Bug Trio"] = O, ["Viscidus"] = O, ["Princess Huhuran"] = O, ["Ouro"] = O,
	-- WoW Forever dungeons (from Wowhead / Method / guide sites, Nov 2026)
	["Lordaeron Captain"] = R, ["Viktor the Vile"] = O,            -- Ruins of Lordaeron (Viktor: campfire event)
	["Lyn the Ignored"] = O,                                       -- City of Dalaran
	["Gill"] = R, ["Primeval Elemental"] = O,                      -- Drowned City (Primeval: hidden, summoned)
	["Moontouched Wanderer"] = R, ["Gortek the Apprentice"] = R,   -- Blackmaw Hold
	["Tunnelweb Matriarch"] = R,                                   -- Blackmaw Hold (stealthed spider rare)
}
