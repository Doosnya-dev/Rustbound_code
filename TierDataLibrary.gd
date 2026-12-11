extends RefCounted
class_name TierDataLibrary

static var _tiers: Dictionary = {}

static func load_tiers():
	_tiers.clear()
	for i in range(5):
		var path = "res://resources/tiers/tier_%d.tres" % i
		var tier = load(path)
		if tier and tier is TierData:
			_tiers[i] = tier
		else:
			# fallback: создаём дефолтный T3
			var default = TierData.new()
			default.tier = i
			_tiers[i] = default

static func get_tier(tier: int) -> TierData:
	if _tiers.is_empty():
		load_tiers()
	return _tiers.get(tier, _tiers.get(3, TierData.new()))
