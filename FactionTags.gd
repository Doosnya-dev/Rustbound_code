class_name FactionTags
extends RefCounted

const PREWAR_RUSSIA = "prewar_russia"
const PREWAR_USA = "prewar_usa"
const PREWAR_COALITION = "prewar_coalition"

const SS = "ss"
const ONC = "onc"
const OVP = "ovp"
const RED_RISE = "red_rise"

const CRIP_KRIP = "crip_krip"
const IRON_SYNDICATE = "iron_syndicate"
const RAIDERS_WILD = "raiders_wild"
const WATER_BARON = "water_baron"

const CHILDREN = "children"
const BLOOD_BROTHERS = "blood_brothers"
const TRUTH_SEEKERS = "truth_seekers"
const VEIL_COVENANT = "veil_covenant"

const TRADE_FED = "trade_fed"
const ENCLAVE = "enclave"
const AI_ECHO = "ai_echo"

const ASH_CLANS = "ash_clans"

const MUTANTS_UNITED = "mutants_united"
const MUTANTS_FERAL = "mutants_feral"

static func get_all() -> Array[String]:
	return [
		PREWAR_RUSSIA, PREWAR_USA, PREWAR_COALITION,
		SS, ONC, OVP, RED_RISE,
		CRIP_KRIP, IRON_SYNDICATE, RAIDERS_WILD, WATER_BARON,
		CHILDREN, BLOOD_BROTHERS, TRUTH_SEEKERS, VEIL_COVENANT,
		TRADE_FED, ENCLAVE, AI_ECHO,
		ASH_CLANS,
		MUTANTS_UNITED, MUTANTS_FERAL
	]

static func is_valid(faction_tag: String) -> bool:
	return faction_tag in get_all()
