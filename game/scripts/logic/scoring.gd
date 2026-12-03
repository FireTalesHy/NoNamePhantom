class_name Scoring
## Calcul des récompenses et de la note d'une mission (risque / récompense).

const KILL_PENALTY := 150
const RATINGS := ["BOUCHER", "MERCENAIRE", "PROFESSIONNEL", "OMBRE", "FANTÔME"]

static func rating_rank(r: String) -> int:
	return RATINGS.find(r)

## stats : {success, kills, kos, detections, alarms, enemies, loot, reward, bonus}
static func evaluate(s: Dictionary) -> Dictionary:
	var out := s.duplicate()
	var undetected: bool = int(s.detections) == 0 and int(s.alarms) == 0
	var rating := "MERCENAIRE"
	if undetected and int(s.kills) == 0:
		rating = "FANTÔME"
	elif undetected:
		rating = "OMBRE"
	elif int(s.kills) <= int(ceil(int(s.enemies) * 0.3)):
		rating = "PROFESSIONNEL"
	elif int(s.enemies) > 0 and float(s.kills) / float(s.enemies) >= 0.7:
		rating = "BOUCHER"
	var base: int = int(s.reward) if s.success else 0
	var stealth: int = int(s.bonus) if (s.success and undetected) else 0
	var ghost: int = int(round(int(s.bonus) * 0.5)) if (s.success and rating == "FANTÔME") else 0
	var penalty: int = int(s.kills) * KILL_PENALTY
	var loot: int = int(s.loot) if s.success else 0
	out.rating = rating if s.success else "ÉCHEC"
	out.base = base
	out.stealth_bonus = stealth
	out.ghost_bonus = ghost
	out.penalty = penalty
	out.loot = loot
	out.total = max(0, base + stealth + ghost + loot - penalty)
	return out
