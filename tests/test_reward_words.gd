extends RefCounted
## What a reward card says.


## 0.11.85: the railcar's line on the reward card was never written, and the
## card showed its id. Every unlock a job gives has its words.
func test_every_unlock_has_its_words(t: TestCase) -> void:
	var c := ContentDB.new()
	for table: String in ["jobs", "spoiler_jobs", "town_favors", "creature_jobs"]:
		for r: Dictionary in c.rows(table):
			for x: Dictionary in r.get("rewards", []):
				if str(x.get("kind", "")) == "unlock":
					t.check(c.has("text", "jt_r_unlock_" + str(x["what"])), "%s gives %s, and the card can say so" % [r["id"], x["what"]])
